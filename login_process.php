<?php
declare(strict_types=1);
require_once __DIR__ . '/check_auth.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST');
    http_response_code(405);
    exit('Metode request tidak didukung.');
}
require_form_csrf();

$email = strtolower(trim((string) ($_POST['email'] ?? '')));
$password = $_POST['password'] ?? '';
if (!filter_var($email, FILTER_VALIDATE_EMAIL) || !is_string($password) ||
    $password === '' || strlen($password) > 4096) {
    header('Location: login.php?error=1');
    exit;
}

$query = app_db()->prepare(
    'SELECT id, name, email, password_hash, role FROM users WHERE email = :email LIMIT 1'
);
$query->execute(['email' => $email]);
$user = $query->fetch();

$authenticated = $user !== false && password_verify($password, $user['password_hash']);
$adminEmail = app_admin_email();
$validRole = $authenticated
    && in_array($user['role'], ['admin', 'masyarakat'], true)
    && ($user['role'] !== 'admin' || ($adminEmail !== '' && strtolower((string) $user['email']) === $adminEmail))
    && !($adminEmail !== '' && strtolower((string) $user['email']) === $adminEmail && $user['role'] !== 'admin');

if (!$validRole) {
    usleep(250000);
    header('Location: login.php?error=1');
    exit;
}

session_regenerate_id(true);
$_SESSION = [
    'user_id' => (int) $user['id'],
    'name' => $user['name'],
    'email' => $user['email'],
    'role' => $user['role'],
    'csrf_token' => bin2hex(random_bytes(32)),
];
header('Location: ' . ($user['role'] === 'admin' ? 'admin_dashboard.php' : 'index.php'));
exit;
