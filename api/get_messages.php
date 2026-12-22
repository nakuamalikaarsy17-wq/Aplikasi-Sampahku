<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

require_method('GET');
$userId = require_user_id();
$pdo = database();

try {
    $roleQuery = $pdo->prepare('SELECT role FROM users WHERE id = :id');
    $roleQuery->execute(['id' => $userId]);
    $role = $roleQuery->fetchColumn();

    if ($role === 'masyarakat') {
        require_masyarakat($pdo, $userId);
        $adminQuery = $pdo->prepare(
            "SELECT id FROM users
             WHERE role = 'admin' AND LOWER(email) = :email
             LIMIT 1"
        );
        $adminQuery->execute(['email' => app_admin_email()]);
        $adminId = $adminQuery->fetchColumn();
        if ($adminId === false) {
            respond(503, ['error' => 'Admin bantuan belum dikonfigurasi.']);
        }

        $conversationId = (int) $adminId;
        $markRead = $pdo->prepare(
            'UPDATE chat_messages SET is_read = 1, read_at = CURRENT_TIMESTAMP
             WHERE sender_id = :admin_id AND receiver_id = :user_id AND is_read = 0'
        );
        $markRead->execute(['admin_id' => $conversationId, 'user_id' => $userId]);
        $messages = load_conversation_messages($pdo, $userId, $conversationId);
        respond(200, [
            'mode' => 'conversation',
            'conversation_id' => $conversationId,
            'messages' => $messages,
        ]);
    }

    require_admin($pdo, $userId);
    if (!array_key_exists('conversation_id', $_GET)) {
        $query = $pdo->prepare(
            "SELECT u.id AS conversation_id, u.name AS user_name, u.email,
                    (SELECT cm.message FROM chat_messages cm
                     WHERE (cm.sender_id = u.id AND cm.receiver_id = :last_admin_a)
                        OR (cm.sender_id = :last_admin_b AND cm.receiver_id = u.id)
                     ORDER BY cm.id DESC LIMIT 1) AS last_message,
                    (SELECT cm.created_at FROM chat_messages cm
                     WHERE (cm.sender_id = u.id AND cm.receiver_id = :time_admin_a)
                        OR (cm.sender_id = :time_admin_b AND cm.receiver_id = u.id)
                     ORDER BY cm.id DESC LIMIT 1) AS last_message_at,
                    (SELECT COUNT(*) FROM chat_messages cm
                     WHERE cm.sender_id = u.id AND cm.receiver_id = :unread_admin AND cm.is_read = 0) AS unread_count
             FROM users u
             WHERE u.role = 'masyarakat'
               AND EXISTS (
                   SELECT 1 FROM chat_messages cm
                   WHERE (cm.sender_id = u.id AND cm.receiver_id = :exists_admin_a)
                      OR (cm.sender_id = :exists_admin_b AND cm.receiver_id = u.id)
               )
             ORDER BY last_message_at DESC, u.id DESC
             LIMIT 200"
        );
        $query->execute([
            'last_admin_a' => $userId,
            'last_admin_b' => $userId,
            'time_admin_a' => $userId,
            'time_admin_b' => $userId,
            'unread_admin' => $userId,
            'exists_admin_a' => $userId,
            'exists_admin_b' => $userId,
        ]);
        respond(200, ['mode' => 'inbox', 'conversations' => $query->fetchAll()]);
    }

    $conversationId = filter_var($_GET['conversation_id'], FILTER_VALIDATE_INT);
    if ($conversationId === false || $conversationId === null || $conversationId < 1) {
        respond(422, ['error' => 'ID percakapan tidak valid.']);
    }

    $userQuery = $pdo->prepare(
        "SELECT id FROM users WHERE id = :id AND role = 'masyarakat'"
    );
    $userQuery->execute(['id' => $conversationId]);
    if ($userQuery->fetchColumn() === false) {
        respond(404, ['error' => 'Percakapan tidak ditemukan.']);
    }

    $markRead = $pdo->prepare(
        'UPDATE chat_messages SET is_read = 1, read_at = CURRENT_TIMESTAMP
         WHERE sender_id = :user_id AND receiver_id = :admin_id AND is_read = 0'
    );
    $markRead->execute(['user_id' => $conversationId, 'admin_id' => $userId]);
    $messages = load_conversation_messages($pdo, $userId, (int) $conversationId);
    respond(200, [
        'mode' => 'conversation',
        'conversation_id' => (int) $conversationId,
        'messages' => $messages,
    ]);
} catch (PDOException $error) {
    error_log('SampahKu chat fetch failed: ' . $error->getMessage());
    $sqlState = (string) ($error->errorInfo[0] ?? $error->getCode());
    if ($sqlState === '42S22') {
        respond(500, [
            'error' => 'Skema chat belum diperbarui. Jalankan database/migrations/20261116_chat_read_status.sql.',
        ]);
    }
    if ($sqlState === '42S02') {
        respond(500, ['error' => 'Tabel chat_messages tidak ditemukan. Impor skema database SampahKu terlebih dahulu.']);
    }
    respond(500, ['error' => 'Pesan tidak dapat dimuat.']);
}

function load_conversation_messages(PDO $pdo, int $currentUserId, int $otherUserId): array
{
    $query = $pdo->prepare(
        'SELECT id, sender_id, receiver_id, message, is_read, created_at
         FROM chat_messages
         WHERE (sender_id = :current_a AND receiver_id = :other_a)
            OR (sender_id = :other_b AND receiver_id = :current_b)
         ORDER BY id DESC LIMIT 200'
    );
    $query->execute([
        'current_a' => $currentUserId,
        'other_a' => $otherUserId,
        'other_b' => $otherUserId,
        'current_b' => $currentUserId,
    ]);
    return array_reverse($query->fetchAll());
}
