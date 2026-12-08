-- 000003_users_aktif.up.sql
ALTER TABLE users ADD COLUMN aktif TINYINT(1) NOT NULL DEFAULT 1 AFTER role;
