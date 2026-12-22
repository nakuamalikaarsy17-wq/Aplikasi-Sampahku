<?php
declare(strict_types=1);
require_once __DIR__ . '/includes/app.php';

function require_auth(): array
{
    $userId = filter_var($_SESSION['user_id'] ?? null, FILTER_VALIDATE_INT);
    if ($userId === false || $userId === null || $userId < 1) {
        header('Location: login.php');
        exit;
    }

    $query = app_db()->prepare('SELECT id, name, email, role FROM users WHERE id = :id');
    $query->execute(['id' => $userId]);
    $user = $query->fetch();
    if (!$user || !in_array($user['role'], ['admin', 'masyarakat'], true)) {
        $_SESSION = [];
        session_regenerate_id(true);
        header('Location: login.php');
        exit;
    }

    if ($user['role'] === 'admin' && !app_admin_is_authorized(app_db(), (int) $user['id'])) {
        $_SESSION = [];
        session_regenerate_id(true);
        http_response_code(403);
        exit('Akses admin tidak diizinkan.');
    }

    $_SESSION['user_id'] = (int) $user['id'];
    $_SESSION['name'] = $user['name'];
    $_SESSION['email'] = $user['email'];
    $_SESSION['role'] = $user['role'];
    return $user;
}

function require_page_role(string $role): array
{
    $user = require_auth();
    if ($user['role'] !== $role) {
        header('Location: ' . ($user['role'] === 'admin' ? 'admin_dashboard.php' : 'index.php'));
        exit;
    }
    return $user;
}

function require_form_csrf(): void
{
    if (!app_valid_csrf($_POST['csrf_token'] ?? null)) {
        http_response_code(403);
        exit('Token keamanan tidak valid. Muat ulang halaman dan coba lagi.');
    }
}
