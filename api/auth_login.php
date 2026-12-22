<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('POST');
require_csrf();
$input = request_json();

$email = strtolower(trim(is_string($input['email'] ?? null) ? $input['email'] : ''));
$password = $input['password'] ?? null;
if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 190 ||
    !is_string($password) || $password === '' || strlen($password) > 4096) {
    respond(422, ['error' => 'Email atau kata sandi tidak valid.']);
}

try {
    $query = database()->prepare(
        'SELECT id, name, email, password_hash, role FROM users WHERE email = :email LIMIT 1'
    );
    $query->execute(['email' => $email]);
    $account = $query->fetch();
} catch (PDOException $error) {
    error_log('SampahKu mobile login failed: ' . $error->getMessage());
    respond(500, ['error' => 'Login tidak dapat diproses saat ini.']);
}

$authenticated = $account !== false && password_verify($password, $account['password_hash']);
$adminEmail = app_admin_email();
$validRole = $authenticated
    && in_array($account['role'], ['admin', 'masyarakat'], true)
    && ($account['role'] !== 'admin' || ($adminEmail !== '' && strtolower((string) $account['email']) === $adminEmail))
    && !($adminEmail !== '' && strtolower((string) $account['email']) === $adminEmail && $account['role'] !== 'admin');

if (!$validRole) {
    usleep(250000);
    respond(401, ['error' => 'Email atau kata sandi tidak valid.']);
}

session_regenerate_id(true);
$_SESSION = [
    'user_id' => (int) $account['id'],
    'name' => $account['name'],
    'email' => $account['email'],
    'role' => $account['role'],
    'csrf_token' => bin2hex(random_bytes(32)),
];

respond(200, [
    'user' => [
        'id' => (int) $account['id'],
        'name' => $account['name'],
        'email' => $account['email'],
        'role' => $account['role'],
    ],
    'csrf_token' => $_SESSION['csrf_token'],
]);
