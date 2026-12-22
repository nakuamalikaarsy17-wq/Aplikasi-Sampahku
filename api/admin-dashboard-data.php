<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('GET');
$adminId = require_user_id();
$pdo = database();
require_admin($pdo, $adminId);

try {
    $statsQuery = $pdo->query(
        "SELECT
            COALESCE((SELECT SUM(weight_kg) FROM transactions WHERE status = 'selesai'), 0) AS total_weight_kg,
            COALESCE((SELECT SUM(balance) FROM (
                SELECT user_id,
                    SUM(CASE WHEN entry_type = 'credit' THEN amount ELSE -amount END) AS balance
                FROM wallet_entries GROUP BY user_id
            ) customer_balances), 0) AS total_customer_balance,
            (SELECT COUNT(*) FROM withdrawals WHERE status = 'pending') AS pending_withdrawals,
            (SELECT COUNT(*) FROM users WHERE role = 'masyarakat') AS active_users"
    );
    $stats = $statsQuery->fetch();

    $depositsQuery = $pdo->query(
        'SELECT t.id, t.transaction_code, t.method, t.collection_point_id,
                t.location_name, t.address, t.latitude, t.longitude, t.scheduled_at,
                t.weight_kg, t.price_per_kg, t.total_amount, t.status, t.notes, t.created_at,
                u.name AS user_name, wt.name AS waste_name
         FROM transactions t
         INNER JOIN users u ON u.id = t.user_id
         INNER JOIN waste_types wt ON wt.id = t.waste_type_id
         ORDER BY (t.status = \'menunggu\') DESC, t.created_at DESC, t.id DESC
         LIMIT 200'
    );

    $usersQuery = $pdo->query(
        "SELECT id, name, email, phone, created_at
         FROM users WHERE role = 'masyarakat'
         ORDER BY created_at DESC, id DESC
         LIMIT 500"
    );

    respond(200, [
        'stats' => $stats,
        'deposits' => $depositsQuery->fetchAll(),
        'users' => $usersQuery->fetchAll(),
    ]);
} catch (PDOException $error) {
    error_log('SampahKu admin dashboard data fetch failed: ' . $error->getMessage());
    respond(500, ['error' => 'Data dashboard tidak dapat dimuat.']);
}
