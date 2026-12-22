<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('POST');
require_csrf();
$adminId = require_user_id();
$pdo = database();
require_admin($pdo, $adminId);
$input = request_json();

$transactionId = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT);
$status = $input['status'] ?? '';
if ($transactionId === false || $transactionId === null || $transactionId < 1 ||
    !in_array($status, ['dijadwalkan', 'dalam_perjalanan', 'tiba_di_lokasi', 'selesai', 'ditolak'], true)) {
    respond(422, ['error' => 'ID transaksi atau status tidak valid.']);
}

$actualWeight = $status === 'selesai'
    ? api_positive_decimal($input['actual_weight_kg'] ?? null)
    : null;
if ($status === 'selesai' && $actualWeight === null) {
    respond(422, ['error' => 'Masukkan berat akhir yang valid sebelum menyelesaikan setoran.']);
}

try {
    $pdo->beginTransaction();

    $transactionQuery = $pdo->prepare(
        'SELECT id, user_id, method, weight_kg, total_amount, status
         FROM transactions WHERE id = :id FOR UPDATE'
    );
    $transactionQuery->execute(['id' => $transactionId]);
    $transaction = $transactionQuery->fetch();
    if (!$transaction) {
        $pdo->rollBack();
        respond(404, ['error' => 'Setoran tidak ditemukan.']);
    }
    if (in_array($transaction['status'], ['selesai', 'ditolak'], true)) {
        $pdo->rollBack();
        respond(409, ['error' => 'Setoran ini sudah diproses atau tidak dapat diverifikasi.']);
    }

    $transitions = $transaction['method'] === 'jemput'
        ? [
            'menunggu' => 'dijadwalkan',
            'dijadwalkan' => 'dalam_perjalanan',
            'dalam_perjalanan' => 'tiba_di_lokasi',
            'tiba_di_lokasi' => 'selesai',
            'diterima' => 'selesai',
        ]
        : [
            'menunggu' => 'tiba_di_lokasi',
            'tiba_di_lokasi' => 'selesai',
            'diterima' => 'selesai',
        ];

    if ($status !== 'ditolak' && ($transitions[$transaction['status']] ?? null) !== $status) {
        $pdo->rollBack();
        respond(409, ['error' => 'Tahapan setoran tidak sesuai. Muat ulang data sebelum melanjutkan.']);
    }

    if ($status === 'selesai') {
        $update = $pdo->prepare(
            'UPDATE transactions
             SET status = :status, weight_kg = :weight,
                 total_amount = ROUND(CAST(:final_weight AS DECIMAL(10,2)) * price_per_kg, 2),
                 verified_by = :admin_id, updated_at = CURRENT_TIMESTAMP
             WHERE id = :id'
        );
        $update->execute([
            'status' => $status,
            'weight' => $actualWeight,
            'final_weight' => $actualWeight,
            'admin_id' => $adminId,
            'id' => $transactionId,
        ]);
    } else {
        $update = $pdo->prepare(
            'UPDATE transactions SET status = :status, updated_at = CURRENT_TIMESTAMP WHERE id = :id'
        );
        $update->execute(['status' => $status, 'id' => $transactionId]);
    }

    if ($status === 'selesai') {
        $amountQuery = $pdo->prepare('SELECT total_amount FROM transactions WHERE id = :id');
        $amountQuery->execute(['id' => $transactionId]);
        $finalAmount = $amountQuery->fetchColumn();
        if ($finalAmount === false || (float) $finalAmount <= 0) {
            $pdo->rollBack();
            respond(422, ['error' => 'Nilai setoran harus lebih dari nol sebelum saldo dikreditkan.']);
        }

        $existingCredit = $pdo->prepare(
            "SELECT id FROM wallet_entries
             WHERE transaction_id = :transaction_id AND entry_type = 'credit'
             LIMIT 1"
        );
        $existingCredit->execute(['transaction_id' => $transactionId]);
        if ($existingCredit->fetchColumn() !== false) {
            $pdo->rollBack();
            respond(409, ['error' => 'Kredit saldo untuk setoran ini sudah tercatat.']);
        }

        $credit = $pdo->prepare(
            "INSERT INTO wallet_entries (user_id, transaction_id, entry_type, amount, description)
             VALUES (:user_id, :transaction_id, 'credit', :amount, :description)"
        );
        $credit->execute([
            'user_id' => $transaction['user_id'],
            'transaction_id' => $transactionId,
            'amount' => $finalAmount,
            'description' => 'Kredit hasil setoran ' . $transactionId,
        ]);
    }

    $pdo->commit();
    respond(200, [
        'id' => (int) $transactionId,
        'status' => $status,
        'weight_kg' => $status === 'selesai' ? $actualWeight : $transaction['weight_kg'],
        'total_amount' => $status === 'selesai' ? $finalAmount : $transaction['total_amount'],
    ]);
} catch (PDOException $error) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('SampahKu deposit verification failed: ' . $error->getMessage());
    respond(500, ['error' => 'Verifikasi setoran tidak dapat diproses.']);
}
