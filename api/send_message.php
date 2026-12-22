<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('POST');
require_csrf();
$senderId = require_user_id();
$pdo = database();
$input = request_json();

$message = $input['message'] ?? null;
if (!is_string($message)) {
    respond(422, ['error' => 'Isi pesan tidak valid.']);
}
$message = trim($message);
$messageLength = app_text_length($message);
if ($message === '' || $messageLength > 4000) {
    respond(422, ['error' => 'Pesan wajib diisi dan maksimal 4000 karakter.']);
}

try {
    $senderQuery = $pdo->prepare('SELECT role FROM users WHERE id = :id');
    $senderQuery->execute(['id' => $senderId]);
    $senderRole = $senderQuery->fetchColumn();

    if ($senderRole === 'masyarakat') {
        require_masyarakat($pdo, $senderId);
        $receiverQuery = $pdo->prepare(
            "SELECT id FROM users
             WHERE role = 'admin' AND LOWER(email) = :email
             LIMIT 1"
        );
        $receiverQuery->execute(['email' => app_admin_email()]);
        $receiverId = $receiverQuery->fetchColumn();
        if ($receiverId === false) {
            respond(503, ['error' => 'Admin bantuan belum dikonfigurasi.']);
        }
        $receiverId = (int) $receiverId;
    } else {
        require_admin($pdo, $senderId);
        $receiverId = filter_var($input['conversation_id'] ?? null, FILTER_VALIDATE_INT);
        if ($receiverId === false || $receiverId === null || $receiverId < 1) {
            respond(422, ['error' => 'Pilih percakapan masyarakat terlebih dahulu.']);
        }
        $receiverQuery = $pdo->prepare(
            "SELECT id FROM users WHERE id = :id AND role = 'masyarakat'"
        );
        $receiverQuery->execute(['id' => $receiverId]);
        if ($receiverQuery->fetchColumn() === false) {
            respond(404, ['error' => 'Pengguna tujuan tidak ditemukan.']);
        }
    }

    $insert = $pdo->prepare(
        'INSERT INTO chat_messages (sender_id, receiver_id, message, is_read)
         VALUES (:sender_id, :receiver_id, :message, 0)'
    );
    $insert->execute([
        'sender_id' => $senderId,
        'receiver_id' => $receiverId,
        'message' => $message,
    ]);
    respond(201, ['id' => (int) $pdo->lastInsertId(), 'status' => 'sent']);
} catch (PDOException $error) {
    error_log('SampahKu chat send failed: ' . $error->getMessage());
    respond(500, ['error' => 'Pesan tidak dapat dikirim.']);
}
