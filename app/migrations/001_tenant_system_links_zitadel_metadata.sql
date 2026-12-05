-- 001_tenant_system_links_zitadel_metadata.sql
--
-- Platform Central tenant-system link hardening for ZITADEL integration.
--
-- Apply while connected to the Platform Central database; do not run it
-- against a satellite schema that happens to contain a same-named table.
-- Requires MariaDB 10.5+ for per-clause IF EXISTS / IF NOT EXISTS handling
-- (local development uses MariaDB 11.8).
--
-- Changes:
--   1. remote_public_id becomes VARCHAR(64) because tenant/org identifiers are
--      opaque strings: UUIDs, legacy integer strings, and ZITADEL numeric IDs.
--   2. sync_status gains `metadata` for links that Platform Central stores but
--      does not provision into a satellite database (currently `zitadel`).
--   3. Legacy duplicate unique indexes are normalized to the canonical
--      uq_tsl_* names. The canonical keys are added before legacy keys are
--      dropped, so uniqueness enforcement is never removed.

ALTER TABLE `tenant_system_links`
    MODIFY COLUMN `remote_public_id` VARCHAR(64) NOT NULL,
    MODIFY COLUMN `sync_status` ENUM('pending','synced','failed','unlinked','metadata') NOT NULL DEFAULT 'pending',
    ADD UNIQUE KEY IF NOT EXISTS `uq_tsl_tenant_system` (`tenant_id`, `system`),
    ADD UNIQUE KEY IF NOT EXISTS `uq_tsl_system_remote` (`system`, `remote_public_id`),
    DROP INDEX IF EXISTS `uq_tenant_system`,
    DROP INDEX IF EXISTS `uq_system_remote`;

-- A ZITADEL organization link is environment-specific. Do not uncomment this
-- template with the blueprint fixture ID in production; use the real org ID
-- shown by the target ZITADEL instance.
--
-- INSERT INTO `tenant_system_links`
--     (`public_id`, `tenant_id`, `system`, `remote_public_id`, `remote_name`, `sync_status`, `created_at`, `updated_at`)
-- VALUES
--     (UUID(), 1, 'zitadel', '<real-zitadel-organization-id>', 'ADVWS Holdings', 'metadata', NOW(), NOW())
-- ON DUPLICATE KEY UPDATE
--     `remote_public_id` = VALUES(`remote_public_id`),
--     `remote_name` = VALUES(`remote_name`),
--     `sync_status` = 'metadata',
--     `last_error` = NULL,
--     `updated_at` = NOW();
