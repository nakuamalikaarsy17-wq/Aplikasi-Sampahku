<?php
declare(strict_types=1);

ini_set('display_errors', '0');
ini_set('log_errors', '1');
ini_set('session.use_strict_mode', '1');
ini_set('session.use_only_cookies', '1');
header('Cache-Control: no-store, private');
header('X-Content-Type-Options: nosniff');

if (session_status() !== PHP_SESSION_ACTIVE) {
    $isHttps = isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== '' && $_SERVER['HTTPS'] !== 'off';
    session_set_cookie_params([
        'httponly' => true,
        'secure' => $isHttps,
        'samesite' => 'Lax',
    ]);
    session_start();
}

function app_db(): PDO
{
    static $pdo;
    if ($pdo instanceof PDO) {
        return $pdo;
    }

    $host = getenv('SAMPAHKU_DB_HOST') ?: '127.0.0.1';
    $port = getenv('SAMPAHKU_DB_PORT') ?: '3306';
    $name = getenv('SAMPAHKU_DB_NAME') ?: 'sampahku_db';
    $user = getenv('SAMPAHKU_DB_USER') ?: 'root';
    $password = getenv('SAMPAHKU_DB_PASSWORD') ?: '';

    try {
        $pdo = new PDO(
            "mysql:host={$host};port={$port};dbname={$name};charset=utf8mb4",
            $user,
            $password,
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
            ]
        );
    } catch (PDOException $error) {
        error_log('SampahKu database connection failed: ' . $error->getMessage());
        http_response_code(500);
        if (defined('SAMPAHKU_API_REQUEST')) {
            header('Content-Type: application/json; charset=utf-8');
            header('Cache-Control: no-store');
            echo json_encode(['error' => 'Layanan database tidak tersedia.']);
            exit;
        }
        exit('Layanan database tidak tersedia.');
    }

    return $pdo;
}

function app_admin_email(): string
{
    $email = strtolower(trim(getenv('SAMPAHKU_ADMIN_EMAIL') ?: 'admin.sampahku@gmail.com'));
    return filter_var($email, FILTER_VALIDATE_EMAIL) ? $email : '';
}

function app_text_length(string $value): int
{
    $length = preg_match_all('/./us', $value, $matches);
    return $length === false ? PHP_INT_MAX : $length;
}

function app_admin_is_authorized(PDO $pdo, int $userId): bool
{
    $query = $pdo->prepare('SELECT email, role FROM users WHERE id = :id');
    $query->execute(['id' => $userId]);
    $user = $query->fetch();
    return $user !== false
        && $user['role'] === 'admin'
        && app_admin_email() !== ''
        && strtolower((string) $user['email']) === app_admin_email();
}

function app_csrf_token(): string
{
    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf_token'];
}

function app_valid_csrf(mixed $token): bool
{
    return is_string($token)
        && isset($_SESSION['csrf_token'])
        && is_string($_SESSION['csrf_token'])
        && hash_equals($_SESSION['csrf_token'], $token);
}
