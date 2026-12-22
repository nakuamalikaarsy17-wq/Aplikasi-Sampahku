<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('GET');
$userId = require_user_id();
$pdo = database();
require_masyarakat($pdo, $userId);

try {
    $userQuery = $pdo->prepare('SELECT name FROM users WHERE id = :id');
    $userQuery->execute(['id' => $userId]);
    $accountName = $userQuery->fetchColumn();
    if ($accountName === false) {
        respond(401, ['error' => 'Sesi login tidak lagi valid. Silakan login kembali.']);
    }

    $balanceQuery = $pdo->prepare(
        "SELECT COALESCE(SUM(CASE WHEN entry_type = 'credit' THEN amount ELSE -amount END), 0)
         FROM wallet_entries WHERE user_id = :id"
    );
    $balanceQuery->execute(['id' => $userId]);
    $balance = $balanceQuery->fetchColumn();

    $historyQuery = $pdo->prepare(
        'SELECT id, method_type, provider_name, account_number, account_name, amount, status, created_at
         FROM withdrawals WHERE user_id = :id ORDER BY created_at DESC, id DESC'
    );
    $historyQuery->execute(['id' => $userId]);
    $history = [];
    foreach ($historyQuery->fetchAll() as $row) {
        $digits = preg_replace('/\D+/', '', $row['account_number']);
        $row['account_number'] = str_repeat('*', max(4, strlen($digits) - 4)) . substr($digits, -4);
        $history[] = $row;
    }
} catch (PDOException $error) {
    error_log('SampahKu wallet fetch failed: ' . $error->getMessage());
    respond(500, ['error' => 'Saldo dan riwayat tidak dapat dimuat.']);
}

respond(200, [
    'balance' => (string) $balance,
    'account_name' => $accountName,
    'csrf_token' => app_csrf_token(),
    'withdrawals' => $history,
]);
