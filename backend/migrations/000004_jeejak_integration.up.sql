-- 000004_jeejak_integration.up.sql

CREATE TABLE IF NOT EXISTS integration_settings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    provider VARCHAR(50) NOT NULL UNIQUE,
    base_url VARCHAR(255) NOT NULL,
    api_key VARCHAR(255) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    last_synced_at DATETIME NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO integration_settings (provider, base_url, api_key, is_active)
VALUES ('jeejak', 'http://localhost:8080/api/v1/mock/jeejak/resi', 'demo-jeejak-key-2026', FALSE);

ALTER TABLE orders
    ADD COLUMN resi VARCHAR(100) NULL AFTER jumlah,
    ADD COLUMN courier VARCHAR(100) NULL AFTER resi;
