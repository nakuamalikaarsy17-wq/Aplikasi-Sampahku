<?php
declare(strict_types=1);
require_once __DIR__ . '/check_auth.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    require_form_csrf();
    $name = trim((string) ($_POST['name'] ?? ''));
    $email = strtolower(trim((string) ($_POST['email'] ?? '')));
    $password = $_POST['password'] ?? '';

    if ($name === '' || app_text_length($name) > 120 ||
        !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 190 ||
        !is_string($password) || strlen($password) < 12 || strlen($password) > 4096) {
        $error = 'Lengkapi nama dan email dengan benar. Kata sandi harus minimal 12 karakter.';
    } elseif ($email === app_admin_email()) {
        $error = 'Email tersebut tidak tersedia untuk pendaftaran masyarakat.';
    } else {
        try {
            $query = app_db()->prepare(
                "INSERT INTO users (name, email, password_hash, role)
                 VALUES (:name, :email, :password_hash, 'masyarakat')"
            );
            $query->execute([
                'name' => $name,
                'email' => $email,
                'password_hash' => password_hash($password, PASSWORD_DEFAULT),
            ]);
            header('Location: login.php');
            exit;
        } catch (PDOException $error) {
            if ($error->getCode() === '23000') {
                $error = 'Email sudah terdaftar.';
            } else {
                error_log('SampahKu registration failed: ' . $error->getMessage());
                http_response_code(500);
                $error = 'Pendaftaran tidak dapat diproses saat ini.';
            }
        }
    }
}

$csrfToken = app_csrf_token();
?>
<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Daftar — SampahKu</title>
<style>
*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:#f3f6f0;color:#203329;font:15px system-ui,Segoe UI,Arial,sans-serif}.card{width:min(430px,calc(100% - 32px));background:#fff;border:1px solid #e4eae3;border-radius:22px;padding:32px;box-shadow:0 18px 50px #234b3010}.brand{color:#247a4b;font-size:14px;font-weight:800;letter-spacing:.08em}.card h1{margin:18px 0 6px}.sub,.foot{color:#758278}.field{display:grid;gap:8px;margin:16px 0}.field label{font-weight:700;font-size:13px}.field input{width:100%;padding:13px;border:1px solid #dce5dc;border-radius:11px;font:inherit}.btn{width:100%;border:0;border-radius:11px;background:#247a4b;color:white;padding:13px;font:700 14px system-ui;cursor:pointer}.error{background:#fde8e5;color:#a74336;padding:11px;border-radius:10px;font-size:13px}.foot{text-align:center;font-size:13px}.foot a{color:#247a4b;font-weight:700}
</style>
</head>
<body><main class="card">
<div class="brand">♻ SAMPAHKU</div><h1>Buat akun masyarakat</h1><p class="sub">Akun yang didaftarkan selalu berperan sebagai masyarakat.</p>
<?php if (isset($error)): ?><p class="error" role="alert"><?= htmlspecialchars($error, ENT_QUOTES, 'UTF-8') ?></p><?php endif; ?>
<form method="post" action="register.php">
<input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrfToken, ENT_QUOTES, 'UTF-8') ?>">
<div class="field"><label for="name">Nama lengkap</label><input id="name" name="name" required maxlength="120" autocomplete="name"></div>
<div class="field"><label for="email">Email</label><input id="email" name="email" type="email" required maxlength="190" autocomplete="email"></div>
<div class="field"><label for="password">Kata sandi (minimal 12 karakter)</label><input id="password" name="password" type="password" required minlength="12" maxlength="4096" autocomplete="new-password"></div>
<button class="btn" type="submit">Daftar</button></form>
<p class="foot">Sudah punya akun? <a href="login.php">Masuk</a></p>
</main></body></html>
