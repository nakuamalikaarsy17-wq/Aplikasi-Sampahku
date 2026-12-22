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

ALTER TABLE transactions
  ADD COLUMN collection_point_id BIGINT UNSIGNED NULL AFTER method,
  ADD COLUMN location_name VARCHAR(120) NULL AFTER collection_point_id,
  ADD COLUMN address TEXT NULL AFTER location_name,
  ADD COLUMN latitude DECIMAL(10,7) NULL AFTER address,
  ADD COLUMN longitude DECIMAL(10,7) NULL AFTER latitude,
  ADD COLUMN scheduled_at DATETIME NULL AFTER longitude,
  MODIFY COLUMN status ENUM(
    'menunggu',
    'diterima',
    'dijadwalkan',
    'dalam_perjalanan',
    'tiba_di_lokasi',
    'selesai',
    'ditolak'
  ) NOT NULL DEFAULT 'menunggu',
  ADD CONSTRAINT fk_transactions_collection_point
    FOREIGN KEY (collection_point_id) REFERENCES collection_points(id) ON DELETE SET NULL;
