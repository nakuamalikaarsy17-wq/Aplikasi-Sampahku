<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('POST');
require_csrf();
$input = request_json();

$name = trim(is_string($input['name'] ?? null) ? $input['name'] : '');
$email = strtolower(trim(is_string($input['email'] ?? null) ? $input['email'] : ''));
$password = $input['password'] ?? null;
if ($name === '' || app_text_length($name) > 120 ||
    !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 190 ||
    !is_string($password) || strlen($password) < 12 || strlen($password) > 4096) {
    respond(422, ['error' => 'Lengkapi nama dan email dengan benar. Kata sandi harus minimal 12 karakter.']);
}
if ($email === app_admin_email()) {
    respond(422, ['error' => 'Email tersebut tidak tersedia untuk pendaftaran masyarakat.']);
}

try {
    $query = database()->prepare(
        "INSERT INTO users (name, email, password_hash, role)
         VALUES (:name, :email, :password_hash, 'masyarakat')"
    );
    $query->execute([
        'name' => $name,
        'email' => $email,
        'password_hash' => password_hash($password, PASSWORD_DEFAULT),
    ]);
} catch (PDOException $error) {
    if ($error->getCode() === '23000') {
        respond(409, ['error' => 'Email sudah terdaftar.']);
    }
    error_log('SampahKu mobile registration failed: ' . $error->getMessage());
    respond(500, ['error' => 'Pendaftaran tidak dapat diproses saat ini.']);
}

respond(201, ['message' => 'Pendaftaran berhasil. Silakan masuk dengan akun Anda.']);
