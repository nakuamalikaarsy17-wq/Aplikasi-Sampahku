<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('GET');
$adminId = require_user_id();
$pdo = database();
require_admin($pdo, $adminId);

try {
    $query = $pdo->query(
        'SELECT w.id, w.user_id, u.name AS user_name, w.method_type, w.provider_name,
                w.account_number, w.account_name, w.amount, w.status, w.created_at
         FROM withdrawals w
         INNER JOIN users u ON u.id = w.user_id
         ORDER BY (w.status = \'pending\') DESC, w.created_at DESC, w.id DESC
         LIMIT 200'
    );
    respond(200, ['withdrawals' => $query->fetchAll(), 'csrf_token' => app_csrf_token()]);
} catch (PDOException $error) {
    error_log('SampahKu admin withdrawals fetch failed: ' . $error->getMessage());
    respond(500, ['error' => 'Daftar penarikan tidak dapat dimuat.']);
}
