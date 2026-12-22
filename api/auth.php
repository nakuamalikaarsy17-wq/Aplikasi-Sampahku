<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('GET');

$user = null;
$userId = filter_var($_SESSION['user_id'] ?? null, FILTER_VALIDATE_INT);
if ($userId !== false && $userId !== null && $userId > 0) {
    try {
        $query = database()->prepare('SELECT id, name, email, role FROM users WHERE id = :id');
        $query->execute(['id' => $userId]);
        $account = $query->fetch();
        if ($account !== false &&
            in_array($account['role'], ['admin', 'masyarakat'], true) &&
            ($account['role'] !== 'admin' ||
                (app_admin_email() !== '' && strtolower((string) $account['email']) === app_admin_email()))) {
            $user = [
                'id' => (int) $account['id'],
                'name' => $account['name'],
                'email' => $account['email'],
                'role' => $account['role'],
            ];
        }
    } catch (PDOException $error) {
        error_log('SampahKu mobile session lookup failed: ' . $error->getMessage());
        respond(500, ['error' => 'Sesi akun tidak dapat diperiksa.']);
    }
}

respond(200, ['user' => $user, 'csrf_token' => app_csrf_token()]);
