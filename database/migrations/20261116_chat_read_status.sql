-- Jalankan satu kali pada database yang sudah memiliki tabel chat_messages.
ALTER TABLE chat_messages
  ADD COLUMN is_read TINYINT(1) NOT NULL DEFAULT 0 AFTER message,
  ADD INDEX idx_chat_thread (sender_id, receiver_id, id),
  ADD INDEX idx_chat_unread (receiver_id, is_read, sender_id);
