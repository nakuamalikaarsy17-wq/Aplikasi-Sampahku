-- Starter schema SampahKu (MySQL/MariaDB)
-- Jalankan di phpMyAdmin setelah membuat database bernama sampahku_db.
CREATE DATABASE IF NOT EXISTS sampahku_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE sampahku_db;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(190) UNIQUE,
  phone VARCHAR(30),
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin','masyarakat') NOT NULL DEFAULT 'masyarakat',
  address TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Admin tidak dibuat dengan password statis di skema. Jalankan
-- `php database/create_admin.php "Admin Utama"` setelah mengatur
-- SAMPAHKU_ADMIN_EMAIL dan SAMPAHKU_ADMIN_PASSWORD; script memakai
-- password_hash() dan hanya mengizinkan provisioning admin pertama kali.
CREATE TABLE IF NOT EXISTS waste_types (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL UNIQUE,
  description VARCHAR(255),
  price_per_kg DECIMAL(12,2) NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS collection_points (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  address TEXT NOT NULL,
  latitude DECIMAL(10,7) NOT NULL,
  longitude DECIMAL(10,7) NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_collection_points_active (is_active, name),
  CONSTRAINT fk_collection_points_admin FOREIGN KEY (created_by) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  transaction_code VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT UNSIGNED NOT NULL,
  waste_type_id BIGINT UNSIGNED NOT NULL,
  method ENUM('antar','jemput') NOT NULL DEFAULT 'antar',
  collection_point_id BIGINT UNSIGNED NULL,
  location_name VARCHAR(120) NULL,
  address TEXT NULL,
  latitude DECIMAL(10,7) NULL,
  longitude DECIMAL(10,7) NULL,
  scheduled_at DATETIME NULL,
  weight_kg DECIMAL(10,2) NOT NULL DEFAULT 0,
  price_per_kg DECIMAL(12,2) NOT NULL DEFAULT 0,
  total_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  status ENUM('menunggu','diterima','dijadwalkan','dalam_perjalanan','tiba_di_lokasi','selesai','ditolak') NOT NULL DEFAULT 'menunggu',
  notes TEXT,
  verified_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_transactions_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_transactions_type FOREIGN KEY (waste_type_id) REFERENCES waste_types(id),
  CONSTRAINT fk_transactions_collection_point FOREIGN KEY (collection_point_id) REFERENCES collection_points(id) ON DELETE SET NULL,
  CONSTRAINT fk_transactions_admin FOREIGN KEY (verified_by) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS pickup_requests (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  pickup_code VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT UNSIGNED NOT NULL,
  waste_type_id BIGINT UNSIGNED NOT NULL,
  estimated_weight_kg DECIMAL(10,2) NOT NULL DEFAULT 0,
  address TEXT NOT NULL,
  scheduled_at DATETIME NULL,
  notes TEXT,
  status ENUM('menunggu','dijadwalkan','dalam_perjalanan','selesai','ditolak') NOT NULL DEFAULT 'menunggu',
  handled_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_pickup_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_pickup_type FOREIGN KEY (waste_type_id) REFERENCES waste_types(id),
  CONSTRAINT fk_pickup_admin FOREIGN KEY (handled_by) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS wallet_entries (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  transaction_id BIGINT UNSIGNED NULL,
  entry_type ENUM('credit','debit') NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  description VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_wallet_user (user_id),
  CONSTRAINT fk_wallet_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_wallet_transaction FOREIGN KEY (transaction_id) REFERENCES transactions(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS withdrawals (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  method_type ENUM('bank','ewallet') NOT NULL,
  provider_name VARCHAR(80) NOT NULL,
  account_number VARCHAR(40) NOT NULL,
  account_name VARCHAR(120) NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  status ENUM('pending','success','rejected') NOT NULL DEFAULT 'pending',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_withdrawals_user_created (user_id, created_at),
  CONSTRAINT fk_withdrawals_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS chat_messages (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  sender_id BIGINT UNSIGNED NOT NULL,
  receiver_id BIGINT UNSIGNED NOT NULL,
  message TEXT NOT NULL,
  is_read TINYINT(1) NOT NULL DEFAULT 0,
  read_at TIMESTAMP NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_chat_thread (sender_id, receiver_id, id),
  INDEX idx_chat_unread (receiver_id, is_read, sender_id),
  CONSTRAINT fk_chat_sender FOREIGN KEY (sender_id) REFERENCES users(id),
  CONSTRAINT fk_chat_receiver FOREIGN KEY (receiver_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS scan_records (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  admin_id BIGINT UNSIGNED NOT NULL,
  waste_type_id BIGINT UNSIGNED NULL,
  image_path VARCHAR(255),
  predicted_label VARCHAR(100),
  confidence DECIMAL(5,2),
  actual_weight_kg DECIMAL(10,2),
  transaction_id BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_scan_admin FOREIGN KEY (admin_id) REFERENCES users(id),
  CONSTRAINT fk_scan_type FOREIGN KEY (waste_type_id) REFERENCES waste_types(id),
  CONSTRAINT fk_scan_transaction FOREIGN KEY (transaction_id) REFERENCES transactions(id)
);

INSERT IGNORE INTO waste_types (name, description, price_per_kg) VALUES
('Plastik','Botol dan kemasan plastik',4000),
('Kertas','Kertas bekas dan koran',2500),
('Kardus','Kardus kering dan bersih',1800),
('Logam','Kaleng dan aluminium',7000),
('Kaca','Botol kaca utuh',1000);
