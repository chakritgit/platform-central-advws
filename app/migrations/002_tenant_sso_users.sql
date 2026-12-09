-- 002_tenant_sso_users.sql
--
-- Platform Central mirror of SSO user assignments provisioned into ZITADEL
-- (Stage 3 — doc 02 §4.3 / plan 06 D1). One row per (tenant, email, satellite
-- system): role and sync state are per-satellite, the ZITADEL user id is a
-- cached identity-layer fact repeated across a user's rows.
--
-- Apply while connected to the Platform Central database. Requires MariaDB
-- 10.5+ for IF NOT EXISTS handling (local development uses MariaDB 11.8).

CREATE TABLE IF NOT EXISTS `tenant_sso_users` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `public_id` VARCHAR(36) NOT NULL,
    `tenant_id` INT UNSIGNED NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `display_name` VARCHAR(255) NOT NULL DEFAULT '',
    `zitadel_user_id` VARCHAR(64) NULL DEFAULT NULL,
    `system` VARCHAR(50) NOT NULL,
    `role` VARCHAR(50) NOT NULL,
    `sync_status` ENUM('pending','synced','failed') NOT NULL DEFAULT 'pending',
    `last_error` VARCHAR(500) NULL DEFAULT NULL,
    `invited_at` DATETIME NULL DEFAULT NULL,
    `created_at` DATETIME NULL DEFAULT NULL,
    `updated_at` DATETIME NULL DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_tssu_tenant_email_system` (`tenant_id`, `email`, `system`),
    UNIQUE KEY `uq_tssu_public_id` (`public_id`),
    KEY `idx_tssu_tenant` (`tenant_id`),
    KEY `idx_tssu_email` (`email`),
    KEY `idx_tssu_zitadel_user` (`zitadel_user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
