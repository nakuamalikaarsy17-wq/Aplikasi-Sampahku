<?php
declare(strict_types=1);

ini_set('display_errors', '0');
ini_set('log_errors', '1');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');
define('SAMPAHKU_API_REQUEST', true);
require_once __DIR__ . '/../includes/app.php';

function respond(int $status, array $payload): void
{
    http_response_code($status);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function require_method(string $method): void
{
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== $method) {
        header('Allow: ' . $method);
        respond(405, ['error' => 'Metode request tidak didukung.']);
    }
}

function database(): PDO
{
    return app_db();
}

function require_user_id(): int
{
    $userId = filter_var($_SESSION['user_id'] ?? null, FILTER_VALIDATE_INT);
    if ($userId === false || $userId === null || $userId < 1) {
        respond(401, ['error' => 'Silakan login untuk menggunakan saldo.']);
    }
    return $userId;
}

function require_csrf(): void
{
    $sessionToken = $_SESSION['csrf_token'] ?? '';
    $requestToken = $_SERVER['HTTP_X_CSRF_TOKEN'] ?? '';
    if (!is_string($sessionToken) || $sessionToken === '' ||
        !is_string($requestToken) || !hash_equals($sessionToken, $requestToken)) {
        respond(403, ['error' => 'Token keamanan tidak valid. Muat ulang halaman dan coba lagi.']);
    }
}

function request_json(): array
{
    $payload = json_decode(file_get_contents('php://input'), true);
    if (!is_array($payload)) {
        respond(400, ['error' => 'Format JSON tidak valid.']);
    }
    return $payload;
}

function api_positive_decimal(mixed $value): ?string
{
    if (!is_string($value) && !is_int($value) && !is_float($value)) {
        return null;
    }

    $raw = is_float($value) ? json_encode($value) : trim((string) $value);
    if (!is_string($raw) || !preg_match('/\A\d{1,8}(?:\.\d{1,2})?\z/', $raw)) {
        return null;
    }

    [$whole, $fraction] = array_pad(explode('.', $raw, 2), 2, '');
    $whole = ltrim($whole, '0');
    $whole = $whole === '' ? '0' : $whole;
    if (strlen($whole) > 8) {
        return null;
    }
    $fraction = str_pad($fraction, 2, '0');
    if ((int) $whole === 0 && (int) $fraction === 0) {
        return null;
    }

    return $whole . '.' . $fraction;
}

function api_coordinate(mixed $value, float $minimum, float $maximum): ?string
{
    if (!is_string($value) && !is_int($value) && !is_float($value)) {
        return null;
    }

    $raw = is_float($value) ? json_encode($value) : trim((string) $value);
    if (!is_string($raw) || !preg_match('/\A-?\d{1,3}(?:\.\d{1,7})?\z/', $raw)) {
        return null;
    }

    $coordinate = (float) $raw;
    if (!is_finite($coordinate) || $coordinate < $minimum || $coordinate > $maximum) {
        return null;
    }

    return number_format($coordinate, 7, '.', '');
}

function require_admin(PDO $pdo, int $userId): void
{
    try {
        if (!app_admin_is_authorized($pdo, $userId)) {
            respond(403, ['error' => 'Akses khusus admin.']);
        }
    } catch (PDOException $error) {
        error_log('SampahKu admin authorization failed: ' . $error->getMessage());
        respond(500, ['error' => 'Otorisasi admin tidak dapat diperiksa.']);
    }
}

function require_masyarakat(PDO $pdo, int $userId): void
{
    try {
        $query = $pdo->prepare('SELECT role FROM users WHERE id = :id');
        $query->execute(['id' => $userId]);
        if ($query->fetchColumn() !== 'masyarakat') {
            respond(403, ['error' => 'Fitur ini hanya tersedia untuk akun masyarakat.']);
        }
    } catch (PDOException $error) {
        error_log('SampahKu user authorization failed: ' . $error->getMessage());
        respond(500, ['error' => 'Otorisasi pengguna tidak dapat diperiksa.']);
    }
}
