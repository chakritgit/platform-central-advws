-- ============================================================================
-- Phase 0 migration — platform-central
-- Central tenant registry + Keycloak SSO groundwork
-- Topology: Keycloak Organizations (default) / realm-per-tenant (exceptional)
-- Target: MariaDB 11.8  |  Database: platform-central
-- ============================================================================

USE `platform-central`;

-- ----------------------------------------------------------------------------
-- 1. tenants.public_id — stable cross-system UUID.
--    Remote systems (adc, crm, executive, operations) already expose public_id;
--    tenant_system_links.remote_public_id expects it.
--    Two-step so existing rows get backfilled before the constraint.
-- ----------------------------------------------------------------------------
ALTER TABLE `tenants`
  ADD COLUMN `public_id` char(36) NULL AFTER `id`;

UPDATE `tenants` SET `public_id` = UUID() WHERE `public_id` IS NULL;

ALTER TABLE `tenants`
  MODIFY COLUMN `public_id` char(36) NOT NULL,
  ADD UNIQUE KEY `uk_tenants_public_id` (`public_id`);

-- ----------------------------------------------------------------------------
-- 2. tenants — which Keycloak construct owns this tenant's users.
--    Exactly one of the two is set per tenant:
--      keycloak_org_id   -> Organization inside the base realm (default)
--      keycloak_realm    -> dedicated realm (exceptional tenants only)
-- ----------------------------------------------------------------------------
ALTER TABLE `tenants`
  ADD COLUMN `keycloak_org_id` char(36) DEFAULT NULL AFTER `public_id`,
  ADD COLUMN `keycloak_realm` varchar(255) DEFAULT NULL AFTER `keycloak_org_id`,
  ADD UNIQUE KEY `uk_tenants_kc_org` (`keycloak_org_id`),
  ADD UNIQUE KEY `uk_tenants_kc_realm` (`keycloak_realm`);

-- ----------------------------------------------------------------------------
-- 3. tenant_system_links — provisioning / reconciliation state.
--    uq_tenant_system (tenant_id, system) already enforces 1:1 per system.
-- ----------------------------------------------------------------------------
ALTER TABLE `tenant_system_links`
  ADD COLUMN `sync_status` enum('pending','synced','failed','unlinked') NOT NULL DEFAULT 'pending' AFTER `remote_name`,
  ADD COLUMN `remote_updated_at` datetime DEFAULT NULL AFTER `sync_status`,
  ADD COLUMN `last_synced_at` datetime DEFAULT NULL AFTER `remote_updated_at`,
  ADD COLUMN `last_error` varchar(500) DEFAULT NULL AFTER `last_synced_at`,
  ADD KEY `idx_tsl_sync` (`sync_status`,`system`);

-- ----------------------------------------------------------------------------
-- 4. admin_users — dual auth (local password + Keycloak SSO).
--    sso_subject stores the Keycloak `sub` claim — unique per REALM only,
--    so the unique key is (sso_realm, sso_subject). A user belonging to two
--    realm-per-tenant tenants legitimately holds two different subs.
--    password_hash becomes nullable: SSO-only users have no local password.
-- ----------------------------------------------------------------------------
ALTER TABLE `admin_users`
  ADD COLUMN `auth_provider` varchar(20) NOT NULL DEFAULT 'local' AFTER `password_hash`,
  ADD COLUMN `sso_realm` varchar(255) DEFAULT NULL AFTER `auth_provider`,
  ADD COLUMN `sso_subject` varchar(64) DEFAULT NULL AFTER `sso_realm`,
  MODIFY COLUMN `password_hash` varchar(255) NULL,
  ADD UNIQUE KEY `uk_admin_users_sso` (`sso_realm`,`sso_subject`);

-- ----------------------------------------------------------------------------
-- Rollback
-- ----------------------------------------------------------------------------
-- ALTER TABLE `admin_users`
--   DROP KEY `uk_admin_users_sso`,
--   DROP COLUMN `sso_subject`, DROP COLUMN `sso_realm`, DROP COLUMN `auth_provider`,
--   MODIFY COLUMN `password_hash` varchar(255) NOT NULL;
-- ALTER TABLE `tenant_system_links`
--   DROP KEY `idx_tsl_sync`,
--   DROP COLUMN `last_error`, DROP COLUMN `last_synced_at`,
--   DROP COLUMN `remote_updated_at`, DROP COLUMN `sync_status`;
-- ALTER TABLE `tenants`
--   DROP KEY `uk_tenants_kc_realm`, DROP KEY `uk_tenants_kc_org`,
--   DROP COLUMN `keycloak_realm`, DROP COLUMN `keycloak_org_id`,
--   DROP KEY `uk_tenants_public_id`, DROP COLUMN `public_id`;
