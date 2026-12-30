-- 000004_jeejak_integration.down.sql

ALTER TABLE orders
    DROP COLUMN courier,
    DROP COLUMN resi;

DROP TABLE IF EXISTS integration_settings;
