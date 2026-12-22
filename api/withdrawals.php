<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('POST');
require_csrf();
$userId = require_user_id();
$pdo = database();
require_masyarakat($pdo, $userId);
$input = request_json();

$providers = [
    'bank' => ['BCA', 'Mandiri', 'BRI', 'BNI'],
    'ewallet' => ['DANA', 'OVO', 'GoPay', 'ShopeePay'],
];
$method = $input['method_type'] ?? '';
$provider = $input['provider_name'] ?? '';
$accountNumber = $input['account_number'] ?? null;
$amount = $input['amount'] ?? null;

if (!is_string($method) || !isset($providers[$method]) ||
    !is_string($provider) || !in_array($provider, $providers[$method], true)) {
    respond(422, ['error' => 'Metode atau penyedia penarikan tidak valid.']);
}
if (!is_string($accountNumber) ||
    !preg_match('/\A[0-9+\-\s]{6,30}\z/', trim($accountNumber))) {
    respond(422, ['error' => 'Nomor rekening atau nomor HP tidak valid.']);
}
$accountNumber = trim($accountNumber);
if (!is_int($amount) || $amount < 10000 || $amount > 9999999999) {
    respond(422, ['error' => 'Minimal penarikan Rp 10.000 dan nominal harus berupa rupiah bulat.']);
}

try {
    $pdo->beginTransaction();

    // Locking the account serializes withdrawal requests for this user.
    $userQuery = $pdo->prepare('SELECT name FROM users WHERE id = :id FOR UPDATE');
    $userQuery->execute(['id' => $userId]);
    $accountName = $userQuery->fetchColumn();
    if ($accountName === false) {
        $pdo->rollBack();
        respond(401, ['error' => 'Sesi login tidak lagi valid. Silakan login kembali.']);
    }

    $balanceQuery = $pdo->prepare(
        "SELECT COALESCE(SUM(CASE WHEN entry_type = 'credit' THEN amount ELSE -amount END), 0)
         FROM wallet_entries WHERE user_id = :id"
    );
    $balanceQuery->execute(['id' => $userId]);
    if ((float) $balanceQuery->fetchColumn() < $amount) {
        $pdo->rollBack();
        respond(422, ['error' => 'Saldo tersedia tidak mencukupi.']);
    }

    $withdrawalQuery = $pdo->prepare(
        "INSERT INTO withdrawals (user_id, method_type, provider_name, account_number, account_name, amount, status)
         VALUES (:user_id, :method_type, :provider_name, :account_number, :account_name, :amount, 'pending')"
    );
    $withdrawalQuery->execute([
        'user_id' => $userId,
        'method_type' => $method,
        'provider_name' => $provider,
        'account_number' => $accountNumber,
        'account_name' => $accountName,
        'amount' => $amount,
    ]);
    $withdrawalId = (int) $pdo->lastInsertId();

    $debitQuery = $pdo->prepare(
        "INSERT INTO wallet_entries (user_id, entry_type, amount, description)
         VALUES (:user_id, 'debit', :amount, :description)"
    );
    $debitQuery->execute([
        'user_id' => $userId,
        'amount' => $amount,
        'description' => 'Penahanan saldo penarikan #' . $withdrawalId,
    ]);

    $pdo->commit();
    respond(201, ['id' => $withdrawalId, 'status' => 'pending', 'amount' => $amount]);
} catch (PDOException $error) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('SampahKu withdrawal creation failed: ' . $error->getMessage());
    respond(500, ['error' => 'Permintaan penarikan tidak dapat diproses.']);
}
