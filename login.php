<?php
declare(strict_types=1);
require_once __DIR__ . '/check_auth.php';

if (isset($_SESSION['user_id'])) {
    $userId = filter_var($_SESSION['user_id'], FILTER_VALIDATE_INT);
    if ($userId !== false && $userId !== null && $userId > 0) {
        $userQuery = app_db()->prepare('SELECT id FROM users WHERE id = :id');
        $userQuery->execute(['id' => $userId]);
        if ($userQuery->fetchColumn() !== false) {
            $user = require_auth();
            header('Location: ' . ($user['role'] === 'admin' ? 'admin_dashboard.php' : 'index.php'));
            exit;
        }
    }
}

$csrfToken = app_csrf_token();
$error = isset($_GET['error']) ? 'Email atau kata sandi tidak valid.' : '';
?>
<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Masuk — SampahKu</title>
<style>
*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:#f3f6f0;color:#203329;font:15px system-ui,Segoe UI,Arial,sans-serif}.card{width:min(430px,calc(100% - 32px));background:white;border:1px solid #e4eae3;border-radius:22px;padding:32px;box-shadow:0 18px 50px #234b3010}.brand{color:#247a4b;font-size:14px;font-weight:800;letter-spacing:.08em}.logo{font-size:30px}.card h1{margin:18px 0 6px;font-size:27px}.sub{color:#758278;margin:0 0 24px}.field{display:grid;gap:8px;margin:17px 0}.field label{font-weight:700;font-size:13px}.field input{width:100%;padding:13px;border:1px solid #dce5dc;border-radius:11px;font:inherit}.field input:focus{outline:2px solid #a8c7ad;border-color:#247a4b}.btn{width:100%;border:0;border-radius:11px;background:#247a4b;color:white;padding:13px;font:700 14px system-ui;cursor:pointer}.error{background:#fde8e5;color:#a74336;padding:11px;border-radius:10px;font-size:13px}.foot{margin:18px 0 0;text-align:center;color:#758278;font-size:13px}.foot a{color:#247a4b;font-weight:700}
</style>
</head>
<body>
<main class="card">
  <div class="brand"><div class="logo">♻</div>SAMPAHKU</div>
  <h1>Selamat datang</h1>
  <p class="sub">Masuk untuk mengelola akun dan saldo bank sampah.</p>
  <?php if ($error !== ''): ?><p class="error" role="alert"><?= htmlspecialchars($error, ENT_QUOTES, 'UTF-8') ?></p><?php endif; ?>
  <form action="login_process.php" method="post">
    <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrfToken, ENT_QUOTES, 'UTF-8') ?>">
    <div class="field"><label for="email">Email</label><input id="email" name="email" type="email" required maxlength="190" autocomplete="username"></div>
    <div class="field"><label for="password">Kata sandi</label><input id="password" name="password" type="password" required autocomplete="current-password"></div>
    <button class="btn" type="submit">Masuk</button>
  </form>
  <p class="foot">Belum punya akun masyarakat? <a href="register.php">Daftar di sini</a></p>
</main>
</body>
</html>
