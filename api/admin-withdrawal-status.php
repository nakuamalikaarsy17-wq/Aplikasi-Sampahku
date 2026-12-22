<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('POST');
require_csrf();
$adminId = require_user_id();
$pdo = database();
require_admin($pdo, $adminId);
$input = request_json();

$withdrawalId = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT);
$status = $input['status'] ?? '';
if ($withdrawalId === false || $withdrawalId === null || $withdrawalId < 1 ||
    !in_array($status, ['success', 'rejected'], true)) {
    respond(422, ['error' => 'ID penarikan atau status tidak valid.']);
}

try {
    $pdo->beginTransaction();
    $withdrawalQuery = $pdo->prepare(
        'SELECT id, user_id, amount, status FROM withdrawals WHERE id = :id FOR UPDATE'
    );
    $withdrawalQuery->execute(['id' => $withdrawalId]);
    $withdrawal = $withdrawalQuery->fetch();
    if (!$withdrawal) {
        $pdo->rollBack();
        respond(404, ['error' => 'Permintaan penarikan tidak ditemukan.']);
    }
    if ($withdrawal['status'] !== 'pending') {
        $pdo->rollBack();
        respond(409, ['error' => 'Permintaan ini sudah diproses.']);
    }

    if ($status === 'rejected') {
        $userLock = $pdo->prepare('SELECT id FROM users WHERE id = :id FOR UPDATE');
        $userLock->execute(['id' => $withdrawal['user_id']]);
        if ($userLock->fetchColumn() === false) {
            $pdo->rollBack();
            respond(404, ['error' => 'Pengguna penarikan tidak ditemukan.']);
        }

        $refund = $pdo->prepare(
            "INSERT INTO wallet_entries (user_id, entry_type, amount, description)
             VALUES (:user_id, 'credit', :amount, :description)"
        );
        $refund->execute([
            'user_id' => $withdrawal['user_id'],
            'amount' => $withdrawal['amount'],
            'description' => 'Pengembalian penarikan #' . $withdrawalId,
        ]);
    }

    $update = $pdo->prepare(
        'UPDATE withdrawals SET status = :status WHERE id = :id AND status = \'pending\''
    );
    $update->execute(['status' => $status, 'id' => $withdrawalId]);
    if ($update->rowCount() !== 1) {
        $pdo->rollBack();
        respond(409, ['error' => 'Status penarikan sudah berubah.']);
    }

    $pdo->commit();
    respond(200, ['id' => (int) $withdrawalId, 'status' => $status]);
} catch (PDOException $error) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('SampahKu withdrawal status update failed: ' . $error->getMessage());
    respond(500, ['error' => 'Status penarikan tidak dapat diperbarui.']);
}
