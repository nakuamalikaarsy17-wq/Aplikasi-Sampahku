<?php
declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}
require_once __DIR__ . '/../includes/app.php';

$email = app_admin_email();
$password = getenv('SAMPAHKU_ADMIN_PASSWORD') ?: '';
$name = trim($argv[1] ?? 'Admin Utama');
if ($email === '' || !filter_var($email, FILTER_VALIDATE_EMAIL) ||
    strlen($password) < 16 || strlen($password) > 4096 || $name === '' || app_text_length($name) > 120) {
    fwrite(STDERR, "Set SAMPAHKU_ADMIN_EMAIL dan SAMPAHKU_ADMIN_PASSWORD (minimal 16 karakter), lalu jalankan php database/create_admin.php \"Admin Utama\".\n");
    exit(1);
}

$pdo = app_db();
$pdo->beginTransaction();
try {
    $existingAdmin = $pdo->query("SELECT id FROM users WHERE role = 'admin' LIMIT 1 FOR UPDATE")->fetchColumn();
    if ($existingAdmin !== false) {
        throw new RuntimeException('Admin sudah ada; provisioning awal hanya dapat dilakukan sekali.');
    }
    $existingEmail = $pdo->prepare('SELECT id FROM users WHERE email = :email');
    $existingEmail->execute(['email' => $email]);
    if ($existingEmail->fetchColumn() !== false) {
        throw new RuntimeException('Email admin sudah digunakan. Periksa akun tersebut secara manual.');
    }

    $insert = $pdo->prepare(
        "INSERT INTO users (name, email, password_hash, role)
         VALUES (:name, :email, :password_hash, 'admin')"
    );
    $insert->execute([
        'name' => $name,
        'email' => $email,
        'password_hash' => password_hash($password, PASSWORD_DEFAULT),
    ]);
    $pdo->commit();
    fwrite(STDOUT, "Akun admin berhasil dibuat untuk {$email}.\n");
} catch (Throwable $error) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    fwrite(STDERR, $error->getMessage() . "\n");
    exit(1);
}
