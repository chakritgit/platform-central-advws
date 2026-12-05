-- tenant_peers — cross-satellite tenant discovery directory.
--
-- Run once in EACH satellite database (adc, crm, executive, finance, hr,
-- operations, adapter-crm). Written exclusively by platform-central's
-- TenantSyncService; satellites treat it as read-only.
--
-- Rows list every satellite the owning tenant is linked into, so a
-- satellite can discover sibling systems for its current tenant:
--   SELECT * FROM tenant_peers WHERE tenant_public_id = '<tenant uuid>';

CREATE TABLE IF NOT EXISTS `tenant_peers` (
    `tenant_public_id` varchar(36) NOT NULL,
    `system` varchar(50) NOT NULL,
    `remote_public_id` varchar(64) NOT NULL,
    `remote_name` varchar(255) DEFAULT NULL,
    `base_url` varchar(255) DEFAULT NULL,
    `synced_at` datetime DEFAULT NULL,
    PRIMARY KEY (`tenant_public_id`, `system`),
    KEY `idx_system_remote` (`system`, `remote_public_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
