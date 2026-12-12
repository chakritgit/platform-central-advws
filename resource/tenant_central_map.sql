-- tenant_central_map — satellite-local central tenant ID mapping.
--
-- Run once in EACH satellite database (adc, crm, executive, finance, hr,
-- operations, adapter-crm) when the satellite needs the integer central
-- tenant ID, for example Central Notification Hub publishing. Written
-- exclusively by platform-central's TenantSyncService; satellites treat it
-- as read-only.
--
-- satellite_tenant_public_id is the satellite-local tenant public ID stored
-- in tenant_system_links.remote_public_id for that satellite system.

CREATE TABLE IF NOT EXISTS `tenant_central_map` (
    `satellite_tenant_public_id` varchar(64) NOT NULL,
    `central_tenant_id` int(11) NOT NULL,
    `central_tenant_public_id` varchar(64) DEFAULT NULL,
    `synced_at` datetime DEFAULT NULL,
    PRIMARY KEY (`satellite_tenant_public_id`),
    KEY `idx_central_tenant_id` (`central_tenant_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
