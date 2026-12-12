<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Di\Injectable;

/**
 * Stage 3 tenant provisioning orchestration (plan 06). Shared by the CLI
 * (zitadel onboardTenant/addSsoUser/removeSsoUser) and the sysadmin UI.
 *
 * Every step is idempotent search-before-create; re-running any method
 * converges to the same end state. ZITADEL is the enforcement layer — the
 * satellite push is convergence, so push failures degrade to
 * sync_status='failed' on the mirror row and never block the flow.
 *
 * Result shape for all public methods:
 *   ['ok' => bool, 'steps' => string[], 'errors' => string[], 'warnings' => string[], ...]
 * `steps` records what happened (or would happen in dry-run) in execution
 * order; it never contains credentials or secrets.
 */
class ZitadelProvisioningService extends Injectable
{
    /** ZITADEL role → satellite tenant_user_map role (validated HR contract). */
    private const TENANT_ROLE_MAP = [
        'super-admin' => 'tenant_admin',
        'admin'       => 'tenant_admin',
        'member'      => 'tenant_member',
    ];

    /** @var array<string,ZitadelManagementService> keyed by dry-run flag */
    private array $zitadelInstances = [];

    /**
     * Management API client with the owner-org context applied — the same
     * resolution the CLI uses, shared so web and CLI behave identically.
     * Cached per dry-run mode so callers can inspect dryRunLog() afterwards.
     */
    public function zitadel(bool $dryRun = false): ZitadelManagementService
    {
        $cacheKey = $dryRun ? 'dry' : 'live';
        if (isset($this->zitadelInstances[$cacheKey])) {
            return $this->zitadelInstances[$cacheKey];
        }

        $this->loadEnvFallback();
        $service = ZitadelManagementService::fromConfig($this->config->zitadel, $dryRun);

        $ownerOrgId = getenv('ZITADEL_OWNER_ORG_ID') ?: (getenv('ZITADEL_ORG_ID') ?: '');
        if ($ownerOrgId !== '') {
            $service->setOrgContext($ownerOrgId);
        } else {
            $ownerOrgName = getenv('ZITADEL_OWNER_ORG') ?: 'advws';
            $org = $service->findOrgByName($ownerOrgName);
            if ($org === null) {
                throw new ZitadelApiException(
                    "owner org '{$ownerOrgName}' not found — set ZITADEL_OWNER_ORG or ZITADEL_OWNER_ORG_ID",
                    null,
                    'CONFIG_MISSING'
                );
            }
            $service->setOrgContext((string) $org['id']);
        }

        $this->zitadelInstances[$cacheKey] = $service;
        return $service;
    }

    // =========================================================
    // Tenant onboarding (plan 06 D7)
    // =========================================================

    /**
     * Ensure the tenant's ZITADEL org, central link, and project grants for
     * every satellite the tenant is linked into. Idempotent.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[],orgId:?string}
     */
    public function onboardTenant(int $tenantId, bool $dryRun = false): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => [], 'orgId' => null];

        $tenant = $this->fetchTenant($tenantId);
        if ($tenant === null) {
            $out['ok'] = false;
            $out['errors'][] = "tenant #{$tenantId} not found";
            return $out;
        }
        $slug = (string) $tenant['slug'];

        try {
            $zitadel = $this->zitadel($dryRun);
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = $e->getMessage();
            return $out;
        }

        // 1. Org named by tenant slug (doc 02 §4.2 step 1).
        try {
            $org = $zitadel->ensureOrg($slug);
            $orgId = (string) $org['id'];
            $out['orgId'] = $orgId;
            $out['steps'][] = "org '{$slug}' id={$orgId} created=" . ($org['created'] ? 'true' : 'false');
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = "ensureOrg '{$slug}': {$e->getMessage()}";
            return $out;
        }

        // 2. Central metadata link (written only once the org id is known — a
        //    failed org creation leaves nothing behind, so retry is clean).
        if (!$dryRun) {
            $error = $this->di->get('tenantLinkService')->upsertLink($tenantId, 'zitadel', $orgId, $slug);
            if ($error !== null) {
                $out['ok'] = false;
                $out['errors'][] = "zitadel link upsert failed ({$error})";
                return $out;
            }
        }
        $out['steps'][] = "link upserted: system=zitadel remote_public_id={$orgId}";

        // 3. Project grants for each satellite link of the tenant.
        foreach ($this->satelliteLinks($tenantId) as $system) {
            $projectName = $this->projectNameForSystem($system);
            try {
                $project = $zitadel->findProjectByName($projectName);
                if ($project === null) {
                    throw new \RuntimeException("project '{$projectName}' not found");
                }
                $projectId = ZitadelManagementService::projectId($project);
                $grant = $zitadel->ensureProjectGrant($projectId, $orgId, TenantSsoUsers::ROLES);
                $out['steps'][] = "project grant '{$projectName}' → '{$slug}': {$grant['grantId']} created="
                    . ($grant['created'] ? 'true' : 'false')
                    . (empty($grant['roleDrift']) ? '' : ' roles added: ' . implode(',', $grant['roleDrift']));
            } catch (\Throwable $e) {
                $out['ok' ] = false;
                $out['errors'][] = "project grant {$system}: {$e->getMessage()}";
            }
        }

        // 4. Refresh the satellite org directory replication, stamping the
        //    evidence onto the link row — same discipline as linkTenantOrg.
        if (!$dryRun) {
            $syncErrors = $this->di->get('tenantSyncService')->syncZitadelOrgDirectories();
            if ($syncErrors === []) {
                $this->db->execute(
                    "UPDATE tenant_system_links SET last_synced_at = NOW(), last_error = NULL, updated_at = NOW() WHERE tenant_id = :tenant_id AND system = 'zitadel'",
                    ['tenant_id' => $tenantId]
                );
                $out['steps'][] = 'zitadel org directories synced';
            } else {
                $this->db->execute(
                    "UPDATE tenant_system_links SET last_error = :error, updated_at = NOW() WHERE tenant_id = :tenant_id AND system = 'zitadel'",
                    ['error' => mb_substr(implode('; ', $syncErrors), 0, 500), 'tenant_id' => $tenantId]
                );
                foreach ($syncErrors as $err) {
                    $out['errors'][] = "zitadel org directory sync: {$err}";
                }
                $out['ok'] = false;
            }
        }

        return $out;
    }

    // =========================================================
    // Add-SSO-user flow (plan 06 §4.3 / D4/D5)
    // =========================================================

    /**
     * @param array<string,string> $assignments system => zitadel role key
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[],zitadelUserId:?string}
     */
    public function addSsoUser(int $tenantId, string $email, string $displayName, array $assignments, bool $dryRun = false): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => [], 'zitadelUserId' => null];

        $email = mb_strtolower(trim($email));
        $displayName = trim($displayName);
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            $out['ok'] = false;
            $out['errors'][] = "invalid email '{$email}'";
            return $out;
        }
        if ($displayName === '') {
            $displayName = $email;
        }

        $tenant = $this->fetchTenant($tenantId);
        if ($tenant === null) {
            $out['ok'] = false;
            $out['errors'][] = "tenant #{$tenantId} not found";
            return $out;
        }

        // Validate assignments before any write: systems must be satellites the
        // tenant is actually linked into; roles must be coarse zitadel roles.
        $linkedSystems = $this->satelliteLinks($tenantId);
        foreach ($assignments as $system => $role) {
            if (!in_array($system, $linkedSystems, true)) {
                $out['ok'] = false;
                $out['errors'][] = "system '{$system}' is not a linked satellite of tenant #{$tenantId}";
            }
            if (!TenantSsoUsers::isValidRole((string) $role)) {
                $out['ok'] = false;
                $out['errors'][] = "invalid role '{$role}' for '{$system}' — expected one of " . implode(',', TenantSsoUsers::ROLES);
            }
        }
        if ($assignments === []) {
            $out['ok'] = false;
            $out['errors'][] = 'no satellite assignments given';
        }
        if (!$out['ok']) {
            return $out;
        }

        try {
            $zitadel = $this->zitadel($dryRun);
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = $e->getMessage();
            return $out;
        }

        // Lazy onboarding safety net (D7): tenants created before this
        // automation have no zitadel link yet.
        $orgId = $this->zitadelOrgId($tenantId);
        if ($orgId === null) {
            $out['steps'][] = 'no zitadel link — running implicit onboarding first';
            $onboard = $this->onboardTenant($tenantId, $dryRun);
            array_push($out['steps'], ...$onboard['steps']);
            if (!$onboard['ok']) {
                array_push($out['errors'], ...$onboard['errors']);
                $out['ok'] = false;
                return $out;
            }
            $orgId = $onboard['orgId'];
        }
        if ($orgId === null) {
            $out['ok'] = false;
            $out['errors'][] = 'zitadel org could not be resolved for tenant';
            return $out;
        }

        // 1. Resolve/create the human user in the tenant org — passwordless,
        //    invite mail is the authentication bootstrap (D4).
        try {
            $user = $zitadel->ensureUser($email, $displayName, $orgId, null);
            $userId = (string) $user['userId'];
            $out['zitadelUserId'] = $userId;
            $out['steps'][] = "user {$email}: {$userId} created=" . ($user['created'] ? 'true' : 'false');
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = "ensureUser {$email}: {$e->getMessage()}";
            return $out;
        }

        // 2. Invite exactly once — on creation only (D4). Failure is a warning:
        //    the user exists and can still be invited manually from Console.
        $invitedAt = null;
        if ($user['created']) {
            try {
                $zitadel->sendUserInvite($userId);
                $invitedAt = gmdate('Y-m-d H:i:s');
                $out['steps'][] = 'invite mail triggered';
            } catch (\Throwable $e) {
                $out['warnings'][] = "invite mail failed — resend manually in ZITADEL Console: {$e->getMessage()}";
            }
        }

        // 3. Per satellite: grant + mirror + push.
        foreach ($assignments as $system => $role) {
            $result = $this->provisionAssignment($zitadel, $tenant, $system, (string) $role, $email, $displayName, $userId, $orgId, $invitedAt, $dryRun);
            array_push($out['steps'], ...$result['steps']);
            array_push($out['errors'], ...$result['errors']);
            array_push($out['warnings'], ...$result['warnings']);
            if (!$result['ok']) {
                $out['ok'] = false;
            }
        }

        // D11 — exactly-one-super-admin guidance is a warning, never a block.
        foreach ($this->superAdminWarnings($tenantId) as $warning) {
            $out['warnings'][] = $warning;
        }

        return $out;
    }

    /**
     * Bulk-provision existing CRM password-only users into ZITADEL.
     *
     * Design decisions (resource/ZitadelUserMigration/PLAN.md, 2026-12-12):
     *   * SILENT — no invite mails are sent; invited_at stays NULL as the
     *     tracking signal for later controlled invite waves;
     *   * duplicate emails within a tenant are SKIPPED and reported, never
     *     merged — one email is one identity, and distinguishing people is a
     *     human decision;
     *   * everyone gets the coarse role 'member' — zitadel roles authorize
     *     nothing in satellites, elevation is a deliberate per-user operation;
     *   * unlike the central-onboarding push, this flow DOES pre-link
     *     sso_subject + auth_provider='zitadel' into CRM admin_users (mirroring
     *     exactly what lazy-linking writes at first SSO login) because that is
     *     what makes central notification addressing work before first login.
     *     The UPDATE carries a guard clause so an existing non-empty link is
     *     never overwritten.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[],report:array}
     */
    public function bulkProvisionCrmUsers(?int $onlyTenantId, bool $dryRun, int $limit = 0): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => [], 'report' => []];

        $zitadel = $this->zitadel($dryRun);

        $where = "l.system = 'crm' AND l.sync_status != :unlinked";
        $bind = ['unlinked' => TenantSystemLinks::SYNC_UNLINKED];
        if ($onlyTenantId !== null) {
            $where .= ' AND t.id = :tid';
            $bind['tid'] = $onlyTenantId;
        }
        $tenants = $this->db->fetchAll(
            "SELECT t.* FROM tenants t
             JOIN tenant_system_links l ON l.tenant_id = t.id
             WHERE {$where} ORDER BY t.id",
            DbEnum::FETCH_ASSOC,
            $bind
        );
        if ($tenants === []) {
            $out['ok'] = false;
            $out['errors'][] = 'no tenants linked to system crm' . ($onlyTenantId !== null ? " (tenant {$onlyTenantId})" : '');
            return $out;
        }

        $db = $this->di->get('tenantSyncService')->satelliteDb('crm');
        if ($db === null) {
            $out['ok'] = false;
            $out['errors'][] = "no satellite database configured for system 'crm'";
            return $out;
        }

        $processed = 0;
        foreach ($tenants as $tenant) {
            $tenantId = (int) $tenant['id'];
            $report = [
                'tenant_id' => $tenantId,
                'tenant_name' => (string) ($tenant['name'] ?? ''),
                'candidates' => 0,
                'provisioned' => 0,
                'already_linked' => 0,
                'skipped_duplicates' => [],
                'failed' => [],
            ];

            $orgId = $this->zitadelOrgId($tenantId);
            if ($orgId === null) {
                $out['steps'][] = "tenant {$tenantId}: no zitadel link — running implicit onboarding first";
                $onboard = $this->onboardTenant($tenantId, $dryRun);
                array_push($out['steps'], ...$onboard['steps']);
                if (!$onboard['ok']) {
                    array_push($out['errors'], ...$onboard['errors']);
                    $report['failed'][] = 'onboarding failed — tenant skipped';
                    $out['report'][] = $report;
                    $out['ok'] = false;
                    continue;
                }
                $orgId = $onboard['orgId'];
            }

            $remoteTenant = $db->fetchOne(
                "SELECT id FROM tenants WHERE public_id = :pid LIMIT 1",
                DbEnum::FETCH_ASSOC,
                ['pid' => $this->satelliteTenantKey($tenant, 'crm')]
            );
            if (!$remoteTenant) {
                $report['failed'][] = 'tenant not replicated to crm yet — sync the tenant link first';
                $out['report'][] = $report;
                $out['ok'] = false;
                continue;
            }
            $remoteTenantId = (int) $remoteTenant['id'];

            $users = $db->fetchAll(
                "SELECT id, email, name FROM admin_users
                 WHERE tenant_id = :tid AND is_active = 1
                   AND (sso_subject IS NULL OR sso_subject = '')
                 ORDER BY id",
                DbEnum::FETCH_ASSOC,
                ['tid' => $remoteTenantId]
            );

            // Group by lowercase email — duplicates are skipped and reported,
            // never merged (one email is one zitadel identity).
            $byEmail = [];
            foreach ($users as $user) {
                $key = mb_strtolower(trim((string) $user['email']));
                if ($key === '' || !filter_var($key, FILTER_VALIDATE_EMAIL)) {
                    $report['failed'][] = "user #{$user['id']}: invalid email — skipped";
                    continue;
                }
                $byEmail[$key][] = $user;
            }
            $eligible = [];
            foreach ($byEmail as $key => $rows) {
                if (count($rows) > 1) {
                    $report['skipped_duplicates'][] = $key . ' (' . count($rows) . ' rows: ids '
                        . implode(',', array_column($rows, 'id')) . ')';
                    continue;
                }
                $eligible[] = $rows[0];
            }
            $report['candidates'] = count($eligible);

            foreach ($eligible as $user) {
                if ($limit > 0 && $processed >= $limit) {
                    break 2;
                }
                $processed++;

                $crmUserId = (int) $user['id'];
                $email = mb_strtolower(trim((string) $user['email']));
                $displayName = trim((string) ($user['name'] ?? '')) ?: $email;
                $invitedAt = null; // silent provision — controlled invite waves later

                try {
                    $zUser = $zitadel->ensureUser($email, $displayName, $orgId, null);
                    $zitadelUserId = (string) $zUser['userId'];
                } catch (\Throwable $e) {
                    $report['failed'][] = "{$email}: ensureUser failed — {$e->getMessage()}";
                    if (!$dryRun) {
                        $this->upsertMirrorRow($tenantId, $email, $displayName, '', 'crm', 'member', null, TenantSsoUsers::SYNC_FAILED, 'ensureUser: ' . mb_substr($e->getMessage(), 0, 450));
                    }
                    $out['ok'] = false;
                    continue;
                }

                try {
                    $projectId = $this->projectIdForSystem($zitadel, 'crm');
                    if ($projectId === null) {
                        throw new \RuntimeException("project 'crm' not found");
                    }
                    $projectGrant = $zitadel->ensureProjectGrant($projectId, $orgId, TenantSsoUsers::ROLES);
                    $zitadel->ensureUserGrant($zitadelUserId, $projectId, (string) $projectGrant['grantId'], ['member'], $orgId);
                } catch (\Throwable $e) {
                    $report['failed'][] = "{$email}: grant failed — {$e->getMessage()}";
                    if (!$dryRun) {
                        $this->upsertMirrorRow($tenantId, $email, $displayName, $zitadelUserId, 'crm', 'member', null, TenantSsoUsers::SYNC_FAILED, 'grant: ' . mb_substr($e->getMessage(), 0, 450));
                    }
                    $out['ok'] = false;
                    continue;
                }

                if (!$dryRun) {
                    $this->upsertMirrorRow($tenantId, $email, $displayName, $zitadelUserId, 'crm', 'member', null, TenantSsoUsers::SYNC_SYNCED, null);

                    // Pre-link the satellite row — exactly what lazy-linking
                    // writes at first SSO login, guarded so an existing link
                    // is never overwritten. auth_provider is write-only
                    // metadata in CRM (nothing reads it in the auth flow), so
                    // this cannot affect password login.
                    $db->execute(
                        "UPDATE admin_users SET sso_subject = :sub, auth_provider = 'zitadel'
                         WHERE id = :id AND (sso_subject IS NULL OR sso_subject = '')",
                        ['sub' => $zitadelUserId, 'id' => $crmUserId]
                    );
                }

                $report['provisioned']++;
            }

            $out['steps'][] = "tenant {$tenantId}: candidates={$report['candidates']} provisioned={$report['provisioned']}"
                . ' dupes=' . count($report['skipped_duplicates']) . ' failed=' . count($report['failed']);
            $out['report'][] = $report;
        }

        return $out;
    }

    /**
     * Send the ZITADEL invite (initialization) mail to mirrored SSO users who
     * were silently provisioned — every tenant_sso_users row with
     * invited_at IS NULL and sync_status = synced. Sets invited_at on success
     * so re-runs are naturally idempotent and the wave can be resumed after
     * partial failure. Companion step of bulkProvisionCrmUsers.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[],sent:int,failed:array}
     */
    public function invitePending(?int $onlyTenantId, ?string $onlySystem, bool $dryRun): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => [], 'sent' => 0, 'failed' => []];

        $where = "invited_at IS NULL AND sync_status = :synced AND zitadel_user_id IS NOT NULL AND zitadel_user_id != ''";
        $bind = ['synced' => TenantSsoUsers::SYNC_SYNCED];
        if ($onlyTenantId !== null) {
            $where .= ' AND tenant_id = :tid';
            $bind['tid'] = $onlyTenantId;
        }
        if ($onlySystem !== null) {
            $where .= ' AND system = :system';
            $bind['system'] = $onlySystem;
        }
        $rows = $this->db->fetchAll(
            "SELECT id, tenant_id, email, system, zitadel_user_id FROM tenant_sso_users WHERE {$where} ORDER BY tenant_id, id",
            DbEnum::FETCH_ASSOC,
            $bind
        );
        if ($rows === []) {
            $out['steps'][] = 'no pending invites — nothing to do';
            return $out;
        }

        $zitadel = $this->zitadel($dryRun);
        foreach ($rows as $row) {
            $email = (string) $row['email'];
            try {
                $zitadel->sendUserInvite((string) $row['zitadel_user_id']);
                if (!$dryRun) {
                    $this->db->execute(
                        'UPDATE tenant_sso_users SET invited_at = :ts WHERE id = :id',
                        ['ts' => gmdate('Y-m-d H:i:s'), 'id' => (int) $row['id']]
                    );
                }
                $out['sent']++;
                $out['steps'][] = "invited {$email} (tenant {$row['tenant_id']}, {$row['system']})";
            } catch (\Throwable $e) {
                $out['ok'] = false;
                $out['failed'][] = "{$email} (tenant {$row['tenant_id']}): {$e->getMessage()}";
            }
        }

        return $out;
    }

    /**
     * Send (or resend) the ZITADEL invite for one mirrored SSO user — the
     * per-row equivalent of invitePending, used by the tenant UI. Sends once
     * per distinct zitadel_user_id across the user's synced assignment rows
     * (an invite is per ZITADEL user, not per system assignment) and stamps
     * invited_at on all of them.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[]}
     */
    public function inviteMirrorUser(int $tenantId, string $email, bool $dryRun = false): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => []];

        $rows = $this->db->fetchAll(
            "SELECT id, zitadel_user_id, system FROM tenant_sso_users
             WHERE tenant_id = :tid AND email = :email AND sync_status = :synced
               AND zitadel_user_id IS NOT NULL AND zitadel_user_id != ''",
            DbEnum::FETCH_ASSOC,
            ['tid' => $tenantId, 'email' => $email, 'synced' => TenantSsoUsers::SYNC_SYNCED]
        );
        if ($rows === []) {
            $out['ok'] = false;
            $out['errors'][] = "no synced SSO assignment found for {$email} in tenant {$tenantId}";
            return $out;
        }

        $zitadel = $this->zitadel($dryRun);
        $sentUserIds = [];
        try {
            foreach ($rows as $row) {
                $userId = (string) $row['zitadel_user_id'];
                if (!isset($sentUserIds[$userId])) {
                    $zitadel->sendUserInvite($userId);
                    $sentUserIds[$userId] = true;
                }
            }
            if (!$dryRun) {
                $this->db->execute(
                    "UPDATE tenant_sso_users SET invited_at = :ts WHERE tenant_id = :tid AND email = :email",
                    ['ts' => gmdate('Y-m-d H:i:s'), 'tid' => $tenantId, 'email' => $email]
                );
            }
            $out['steps'][] = "invite sent for {$email} (" . count($sentUserIds) . ' zitadel user)';
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = "invite failed for {$email}: {$e->getMessage()}";
        }

        return $out;
    }

    /**
     * Retry convergence for one mirror row — re-runs the full per-system
     * ensure chain (grant + push), not just the satellite write, so rows that
     * failed at the ZITADEL step also converge.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[]}
     */
    public function retrySyncRow(int $rowId): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => []];
        $row = $this->db->fetchOne(
            "SELECT * FROM tenant_sso_users WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $rowId]
        );
        if (!$row) {
            $out['ok'] = false;
            $out['errors'][] = "mirror row #{$rowId} not found";
            return $out;
        }

        $orgId = $this->zitadelOrgId((int) $row['tenant_id']);
        if ($orgId === null) {
            $out['ok'] = false;
            $out['errors'][] = 'tenant has no zitadel link — run onboarding first';
            return $out;
        }

        try {
            $zitadel = $this->zitadel();
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = $e->getMessage();
            return $out;
        }

        $tenant = $this->fetchTenant((int) $row['tenant_id']);
        if ($tenant === null) {
            $out['ok'] = false;
            $out['errors'][] = 'tenant not found';
            return $out;
        }

        // Re-resolve the zitadel user idempotently — the mirror row may carry
        // a stale or empty id from a partially failed first run.
        $userId = (string) ($row['zitadel_user_id'] ?? '');
        try {
            $user = $zitadel->ensureUser((string) $row['email'], (string) $row['display_name'], $orgId, null);
            $userId = (string) $user['userId'];
        } catch (\Throwable $e) {
            if ($userId === '') {
                $out['ok'] = false;
                $out['errors'][] = "user resolution failed: {$e->getMessage()}";
                return $out;
            }
        }

        $result = $this->provisionAssignment(
            $zitadel,
            $tenant,
            (string) $row['system'],
            (string) $row['role'],
            (string) $row['email'],
            (string) $row['display_name'],
            $userId,
            $orgId,
            null,
            false
        );
        array_push($out['steps'], ...$result['steps']);
        array_push($out['errors'], ...$result['errors']);
        array_push($out['warnings'], ...$result['warnings']);
        $out['ok'] = $result['ok'];
        return $out;
    }

    // =========================================================
    // Deprovisioning (plan 06 D8)
    // =========================================================

    /**
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[]}
     */
    public function removeSsoUser(int $tenantId, string $email, ?string $system = null, bool $dryRun = false): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => []];

        $email = mb_strtolower(trim($email));
        $tenant = $this->fetchTenant($tenantId);
        if ($tenant === null) {
            $out['ok'] = false;
            $out['errors'][] = "tenant #{$tenantId} not found";
            return $out;
        }

        $bind = ['tenant_id' => $tenantId, 'email' => $email];
        $sql = "SELECT * FROM tenant_sso_users WHERE tenant_id = :tenant_id AND email = :email";
        if ($system !== null) {
            $sql .= " AND system = :system";
            $bind['system'] = $system;
        }
        $rows = $this->db->fetchAll($sql, DbEnum::FETCH_ASSOC, $bind);
        if ($rows === []) {
            $out['errors'][] = "no mirror rows for {$email}" . ($system !== null ? " in '{$system}'" : '');
            $out['ok'] = false;
            return $out;
        }

        try {
            $zitadel = $this->zitadel($dryRun);
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = $e->getMessage();
            return $out;
        }

        $orgId = $this->zitadelOrgId($tenantId);
        $zitadelUserId = (string) ($rows[0]['zitadel_user_id'] ?? '');

        // 1. Revoke the ZITADEL grants first — enforcement is immediate.
        //    Match on projectGrantId, not just projectId: the same user can
        //    hold grants in the SAME project through different tenants' orgs
        //    (validated stage2.multi shape), and revoking across tenants
        //    would be a cross-tenant destruction bug.
        if ($zitadelUserId !== '' && $orgId !== null) {
            try {
                $grants = $zitadel->listUserGrants($zitadelUserId, null, $orgId);
                foreach ($rows as $row) {
                    $projectId = $this->projectIdForSystem($zitadel, (string) $row['system']);
                    if ($projectId === null) {
                        $out['errors'][] = "project for '{$row['system']}' not found — grant NOT revoked";
                        $out['ok'] = false;
                        continue;
                    }
                    $projectGrant = $zitadel->findProjectGrant($projectId, $orgId);
                    $expectedGrantId = $projectGrant !== null ? ZitadelManagementService::projectGrantId($projectGrant) : '';
                    $revoked = 0;
                    foreach ($grants as $grant) {
                        if ((string) ($grant['projectId'] ?? '') !== $projectId) {
                            continue;
                        }
                        if ($expectedGrantId !== '' && (string) ($grant['projectGrantId'] ?? '') !== $expectedGrantId) {
                            continue;
                        }
                        $zitadel->deleteUserGrant($zitadelUserId, ZitadelManagementService::userGrantId($grant), $orgId);
                        $revoked++;
                    }
                    $out['steps'][] = "revoked {$revoked} grant(s) for '{$row['system']}'";
                }
            } catch (\Throwable $e) {
                $out['ok'] = false;
                $out['errors'][] = "grant revocation failed: {$e->getMessage()}";
                // Continue — the mirror/satellite rows still converge, and the
                // error tells the operator exactly what to redo.
            }
        } elseif (!$dryRun) {
            $out['warnings'][] = 'no zitadel user id or org link recorded — skipping grant revocation';
        }

        // 2. Satellite convergence: drop the tenant membership rows. The
        //    satellite admin_users row stays — other tenants may reference it.
        foreach ($rows as $row) {
            if ($dryRun) {
                $out['steps'][] = "dry-run: would delete {$row['system']} tenant membership for {$email}";
                continue;
            }
            try {
                $this->pullSatelliteMembership((string) $row['system'], $tenant, $email);
                $out['steps'][] = "satellite membership removed in '{$row['system']}'";
            } catch (\Throwable $e) {
                $out['ok'] = false;
                $out['errors'][] = "satellite pull {$row['system']}: {$e->getMessage()}";
            }
        }

        // 3. Mirror rows go last — they are the retry record for steps 1–2.
        if (!$dryRun) {
            $ids = implode(',', array_map(static fn ($r) => (int) $r['id'], $rows));
            $this->db->execute("DELETE FROM tenant_sso_users WHERE id IN ({$ids})");
            $out['steps'][] = 'mirror rows deleted: ' . count($rows);
        } else {
            $out['steps'][] = 'dry-run: would delete ' . count($rows) . ' mirror row(s)';
        }

        return $out;
    }

    /**
     * Mirror rows for one tenant, joined into the UI/CLI listing shape.
     *
     * @return array<int,array>
     */
    public function listSsoUsers(int $tenantId): array
    {
        return $this->db->fetchAll(
            "SELECT * FROM tenant_sso_users WHERE tenant_id = :tenant_id ORDER BY email ASC, system ASC",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $tenantId]
        );
    }

    /**
     * Read-only diagnosis for one mirror assignment. The checks mirror the
     * login-time dependency chain without changing ZITADEL or satellite state.
     * Each check carries whether the normal retry convergence can repair it.
     *
     * @return array{ok:bool,repairable:bool,row:?array,checks:array<int,array{key:string,status:string,message:string,repairable:bool}>}
     */
    public function diagnoseSyncRow(int $rowId): array
    {
        $out = ['ok' => true, 'repairable' => false, 'row' => null, 'checks' => []];
        $add = static function (string $key, string $status, string $message, bool $repairable = false) use (&$out): void {
            $out['checks'][] = compact('key', 'status', 'message', 'repairable');
            if ($status === 'fail') {
                $out['ok'] = false;
            }
            if ($repairable && $status !== 'pass') {
                $out['repairable'] = true;
            }
        };

        $row = $this->db->fetchOne(
            "SELECT * FROM tenant_sso_users WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $rowId]
        );
        if (!$row) {
            $add('mirror_row', 'fail', 'mirror row not found');
            return $out;
        }
        $out['row'] = $row;
        $add('mirror_row', 'pass', "central mirror row exists ({$row['system']}: {$row['role']})");

        $tenant = $this->fetchTenant((int) $row['tenant_id']);
        if ($tenant === null) {
            $add('tenant', 'fail', 'central tenant not found');
            return $out;
        }

        $orgId = $this->zitadelOrgId((int) $row['tenant_id']);
        if ($orgId === null) {
            $add('zitadel_org_link', 'fail', 'tenant has no zitadel organization link');
            return $out;
        }
        $add('zitadel_org_link', 'pass', "tenant is linked to zitadel org {$orgId}");

        try {
            $zitadel = $this->zitadel();
        } catch (\Throwable $e) {
            $add('zitadel_connection', 'fail', 'zitadel management access failed: ' . $e->getMessage());
            return $out;
        }

        $email = (string) $row['email'];
        $userId = '';
        try {
            $users = $zitadel->findUsersByEmail($email);
            if (count($users) !== 1) {
                $add('zitadel_user', 'fail', 'expected exactly one zitadel user for this email, found ' . count($users), count($users) === 0);
            } else {
                $user = $users[0];
                $userId = (string) ($user['userId'] ?? $user['id'] ?? '');
                $state = (string) ($user['state'] ?? '');
                $verified = (bool) ($user['human']['email']['isVerified'] ?? false);
                $add('zitadel_user', 'pass', "zitadel user {$userId} exists" . ($state !== '' ? " ({$state})" : ''));
                if ($state !== '' && $state !== 'USER_STATE_ACTIVE') {
                    $add('zitadel_user_state', 'fail', "zitadel user state is {$state}");
                }
                if (!$verified) {
                    $add('zitadel_user_email', 'fail', 'zitadel email is not verified');
                }
                $mirrorUserId = trim((string) ($row['zitadel_user_id'] ?? ''));
                if ($mirrorUserId !== '' && $mirrorUserId !== $userId) {
                    $add('mirror_user_id', 'warn', "mirror user id {$mirrorUserId} differs from resolved user {$userId}", true);
                }
            }
        } catch (\Throwable $e) {
            $add('zitadel_user', 'fail', 'user lookup failed: ' . $e->getMessage());
        }

        $projectName = $this->projectNameForSystem((string) $row['system']);
        $projectId = null;
        $projectGrantId = '';
        try {
            $project = $zitadel->findProjectByName($projectName);
            if ($project === null) {
                $add('project', 'fail', "zitadel project '{$projectName}' not found");
            } else {
                $projectId = ZitadelManagementService::projectId($project);
                $add('project', 'pass', "project '{$projectName}' exists ({$projectId})");
                $disabledFlags = ZitadelManagementService::satelliteProjectFlagDrift($project);
                if ($disabledFlags !== []) {
                    $add('project_flags', 'fail', 'project flags disabled: ' . implode(', ', $disabledFlags) . " — use the project-wide repair panel on this page or enable them in ZITADEL Console");
                } else {
                    $add('project_flags', 'pass', 'project enforcement flags are enabled');
                }

                $projectGrant = $zitadel->findProjectGrant($projectId, $orgId);
                if ($projectGrant === null) {
                    $add('project_grant', 'fail', "project is not granted to tenant org {$orgId}", true);
                } else {
                    $projectGrantId = ZitadelManagementService::projectGrantId($projectGrant);
                    $grantRoles = array_map('strval', $projectGrant['grantedRoleKeys'] ?? $projectGrant['roleKeys'] ?? []);
                    if (!in_array((string) $row['role'], $grantRoles, true)) {
                        $add('project_grant', 'fail', "project grant {$projectGrantId} does not include role {$row['role']}", true);
                    } else {
                        $add('project_grant', 'pass', "project grant {$projectGrantId} exists and includes {$row['role']}");
                    }
                }
            }
        } catch (\Throwable $e) {
            $add('project', 'fail', 'project lookup failed: ' . $e->getMessage());
        }

        if ($userId !== '' && $projectId !== null && $projectGrantId !== '') {
            try {
                $grants = $zitadel->listUserGrants($userId, $projectId, $orgId);
                $matching = null;
                foreach ($grants as $grant) {
                    if ((string) ($grant['projectGrantId'] ?? '') === $projectGrantId) {
                        $matching = $grant;
                        break;
                    }
                }
                if ($matching === null) {
                    $add('user_grant', 'fail', 'user has no grant for this project in the tenant org context', true);
                } elseif (!in_array((string) $row['role'], array_map('strval', $matching['roleKeys'] ?? []), true)) {
                    $add('user_grant', 'fail', "correctly scoped user grant exists but lacks role {$row['role']}", true);
                } else {
                    $add('user_grant', 'pass', "correctly scoped user grant exists with role {$row['role']}");
                }
            } catch (\Throwable $e) {
                $add('user_grant', 'fail', 'user grant lookup failed: ' . $e->getMessage());
            }
        }

        try {
            foreach ($this->diagnoseSatelliteRows((string) $row['system'], $tenant, $email, $userId) as $check) {
                $add($check['key'], $check['status'], $check['message'], $check['repairable']);
            }
        } catch (\Throwable $e) {
            $add('satellite_check', 'fail', "satellite '{$row['system']}' diagnosis failed: {$e->getMessage()}");
        }

        return $out;
    }

    /**
     * Project-wide satellite flag reconciliation for the sysadmin repair
     * surface. Unlike ensureSatelliteProject this never creates a missing
     * project: without roles/apps/grants, creation alone would not produce a
     * usable satellite and the correct repair is the full provisioning flow.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[],updated:bool,flagDrift:string[]}
     */
    public function repairProjectFlagsForSystem(string $system): array
    {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => [], 'updated' => false, 'flagDrift' => []];
        if (!TenantSystemLinks::isSatelliteSystem($system)) {
            $out['ok'] = false;
            $out['errors'][] = "system '{$system}' is not a satellite system";
            return $out;
        }

        try {
            $zitadel = $this->zitadel();
            $projectName = $this->projectNameForSystem($system);
            $project = $zitadel->findProjectByName($projectName);
            if ($project === null) {
                throw new \RuntimeException("zitadel project '{$projectName}' not found — run full satellite provisioning instead");
            }

            $flagDrift = ZitadelManagementService::satelliteProjectFlagDrift($project);
            $out['flagDrift'] = $flagDrift;
            if ($flagDrift === []) {
                $out['steps'][] = "project '{$projectName}' enforcement flags already enabled";
                return $out;
            }

            $zitadel->repairSatelliteProjectFlags(ZitadelManagementService::projectId($project), $project);
            $out['updated'] = true;
            $out['steps'][] = "project '{$projectName}' enforcement flags enabled: " . implode(', ', $flagDrift);
        } catch (\Throwable $e) {
            $out['ok'] = false;
            $out['errors'][] = 'project flag repair failed: ' . $e->getMessage();
        }

        return $out;
    }

    /**
     * D11 warning set: linked satellites with zero super-admin assignments.
     *
     * @return string[]
     */
    public function superAdminWarnings(int $tenantId): array
    {
        $warnings = [];
        $rows = $this->db->fetchAll(
            "SELECT system, SUM(role = 'super-admin') AS admins FROM tenant_sso_users WHERE tenant_id = :tenant_id GROUP BY system",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $tenantId]
        );
        $bySystem = [];
        foreach ($rows as $row) {
            $bySystem[(string) $row['system']] = (int) $row['admins'];
        }
        foreach ($this->satelliteLinks($tenantId) as $system) {
            if (($bySystem[$system] ?? 0) === 0) {
                $warnings[] = "tenant has no super-admin for '{$system}' — the satellite's role governor is missing (doc 02 §4.3)";
            }
        }
        return $warnings;
    }

    // =========================================================
    // Internals
    // =========================================================

    /**
     * Per-(system, user) convergence: zitadel grant → mirror row → satellite
     * push. Extracted so addSsoUser and retrySyncRow share exactly one path.
     *
     * @return array{ok:bool,steps:string[],errors:string[],warnings:string[]}
     */
    private function provisionAssignment(
        ZitadelManagementService $zitadel,
        array $tenant,
        string $system,
        string $role,
        string $email,
        string $displayName,
        string $userId,
        string $orgId,
        ?string $invitedAt,
        bool $dryRun
    ): array {
        $out = ['ok' => true, 'steps' => [], 'errors' => [], 'warnings' => []];
        $tenantId = (int) $tenant['id'];

        // ZITADEL side: project grant safety net, then the user grant in the
        // TENANT org context — cross-org grants require it (validated rule in
        // ZitadelManagementService::grantUserRoles).
        try {
            $projectId = $this->projectIdForSystem($zitadel, $system);
            if ($projectId === null) {
                throw new \RuntimeException("project '" . $this->projectNameForSystem($system) . "' not found");
            }
            $projectGrant = $zitadel->ensureProjectGrant($projectId, $orgId, TenantSsoUsers::ROLES);
            $grant = $zitadel->ensureUserGrant($userId, $projectId, (string) $projectGrant['grantId'], [$role], $orgId);
            $out['steps'][] = "grant {$role} @ {$system} for {$email}: created=" . ($grant['created'] ? 'true' : 'false');
        } catch (\Throwable $e) {
            if (!$dryRun) {
                $this->upsertMirrorRow($tenantId, $email, $displayName, $userId, $system, $role, $invitedAt, TenantSsoUsers::SYNC_FAILED, 'zitadel grant: ' . $e->getMessage());
            }
            $out['ok'] = false;
            $out['errors'][] = "{$system}: zitadel grant failed — {$e->getMessage()}";
            return $out;
        }

        if (!$dryRun) {
            $this->upsertMirrorRow($tenantId, $email, $displayName, $userId, $system, $role, $invitedAt, TenantSsoUsers::SYNC_PENDING, null);
            $out['steps'][] = "mirror row upserted for {$system}";
        } else {
            $out['steps'][] = "dry-run: would upsert mirror row for {$system}";
        }

        // Satellite push — convergence, never blocking enforcement.
        if ($dryRun) {
            $out['steps'][] = "dry-run: would push admin_users/tenant_user_map rows to '{$system}'";
            return $out;
        }
        try {
            $this->pushSatelliteRows($system, $tenant, $email, $displayName, $role);
            $this->upsertMirrorRow($tenantId, $email, $displayName, $userId, $system, $role, $invitedAt, TenantSsoUsers::SYNC_SYNCED, null);
            $out['steps'][] = "satellite rows synced in '{$system}'";
        } catch (\Throwable $e) {
            $this->upsertMirrorRow($tenantId, $email, $displayName, $userId, $system, $role, $invitedAt, TenantSsoUsers::SYNC_FAILED, mb_substr($e->getMessage(), 0, 500));
            $out['ok'] = false;
            $out['errors'][] = "{$system}: satellite push failed — {$e->getMessage()} (retry from the tenants page)";
        }

        return $out;
    }

    /**
     * Direct-write convergence into the satellite user tables — the validated
     * fixture shape (plan 06 D5). Never touches password_hash, auth_provider,
     * or sso_subject of an existing row.
     */
    private function pushSatelliteRows(string $system, array $tenant, string $email, string $displayName, string $role): void
    {
        if ($system === 'crm') {
            $this->pushCrmRows($system, $tenant, $email, $displayName, $role);
            return;
        }
        if ($system === 'executive') {
            $this->pushExecutiveRows($system, $tenant, $email, $displayName, $role);
            return;
        }
        $this->pushHrRows($system, $tenant, $email, $displayName, $role);
    }

    /**
     * HR-shaped push — the validated fixture contract: one global admin_users
     * row per email plus tenant_user_map membership rows.
     */
    private function pushHrRows(string $system, array $tenant, string $email, string $displayName, string $role): void
    {
        $db = $this->di->get('tenantSyncService')->satelliteDb($system);
        if ($db === null) {
            throw new \RuntimeException("no satellite database configured for system '{$system}'");
        }

        foreach (['admin_users', 'tenant_user_map', 'tenants'] as $table) {
            $exists = $db->fetchOne("SHOW TABLES LIKE '{$table}'", DbEnum::FETCH_NUM);
            if (!$exists) {
                throw new \RuntimeException("satellite '{$system}' has no {$table} table — contract incompatible, skipping");
            }
        }

        $remoteTenant = $db->fetchOne(
            "SELECT id FROM tenants WHERE public_id = :pid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['pid' => $this->satelliteTenantKey($tenant, $system)]
        );
        if (!$remoteTenant) {
            throw new \RuntimeException("tenant not replicated to '{$system}' yet — sync the tenant link first");
        }
        $remoteTenantId = (int) $remoteTenant['id'];

        $existing = $db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $email]
        );
        if ($existing) {
            // Name converges; credentials and SSO linkage never do.
            $db->execute("UPDATE admin_users SET name = :name WHERE id = :id", ['name' => $displayName, 'id' => (int) $existing['id']]);
            $adminUserId = (int) $existing['id'];
        } else {
            $garbageHash = hash('sha256', (string) random_bytes(32));
            $db->execute(
                "INSERT INTO admin_users (public_id, name, email, password_hash, role, must_change_password, auth_provider, created_at) " .
                "VALUES (UUID(), :name, :email, :hash, 'Member', 0, 'local', NOW())",
                ['name' => $displayName, 'email' => $email, 'hash' => $garbageHash]
            );
            $adminUserId = (int) $db->lastInsertId();
        }

        $tenantRole = self::TENANT_ROLE_MAP[$role] ?? 'tenant_member';
        $db->execute(
            "INSERT INTO tenant_user_map (admin_user_id, tenant_id, role, created_at) VALUES (:uid, :tid, :role, NOW()) " .
            "ON DUPLICATE KEY UPDATE role = VALUES(role)",
            ['uid' => $adminUserId, 'tid' => $remoteTenantId, 'role' => $tenantRole]
        );
    }

    /**
     * CRM-shaped push (plan 07 E4/E6): one admin_users row per (email, tenant)
     * — the row's existence in the tenant IS the membership, there is no map
     * table. Never touches password_hash, sso_subject, or role_id of an
     * existing row; re-provisioning reactivates a deactivated row because the
     * operator is explicitly granting access again.
     */
    private function pushCrmRows(string $system, array $tenant, string $email, string $displayName, string $role): void
    {
        $db = $this->di->get('tenantSyncService')->satelliteDb($system);
        if ($db === null) {
            throw new \RuntimeException("no satellite database configured for system '{$system}'");
        }

        foreach (['admin_users', 'roles', 'tenants'] as $table) {
            $exists = $db->fetchOne("SHOW TABLES LIKE '{$table}'", DbEnum::FETCH_NUM);
            if (!$exists) {
                throw new \RuntimeException("satellite '{$system}' has no {$table} table — contract incompatible, skipping");
            }
        }

        $remoteTenant = $db->fetchOne(
            "SELECT id FROM tenants WHERE public_id = :pid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['pid' => $this->satelliteTenantKey($tenant, $system)]
        );
        if (!$remoteTenant) {
            throw new \RuntimeException("tenant not replicated to '{$system}' yet — sync the tenant link first");
        }
        $remoteTenantId = (int) $remoteTenant['id'];

        $existing = $db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email AND tenant_id = :tid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $email, 'tid' => $remoteTenantId]
        );
        if ($existing) {
            // Name converges and access is explicitly (re)granted; credentials,
            // SSO linkage, and role assignment never do.
            $db->execute(
                "UPDATE admin_users SET name = :name, is_active = 1 WHERE id = :id",
                ['name' => $displayName, 'id' => (int) $existing['id']]
            );
            return;
        }

        $roleId = $this->ensureCrmSeedRole($db, $remoteTenantId, $role);
        // Garbage credential with a provenance prefix: CRM password hashes are
        // sha256 hex (shape-identical to a random hash), so the '!central!'
        // marker is the only reliable way to tell central-provisioned rows
        // apart at removal time. It can never collide with a real login.
        $garbageHash = '!central!' . hash('sha256', (string) random_bytes(32));
        $db->execute(
            "INSERT INTO admin_users (public_id, tenant_id, name, email, password_hash, auth_provider, role_id, is_active) " .
            "VALUES (UUID(), :tid, :name, :email, :hash, 'local', :role_id, 1)",
            [
                'tid' => $remoteTenantId,
                'name' => $displayName,
                'email' => $email,
                'hash' => $garbageHash,
                'role_id' => $roleId,
            ]
        );
    }

    /**
     * Find-or-create the tenant-scoped seed role for a zitadel coarse role
     * (plan 07 E4). Tenant admins may edit these roles freely afterwards —
     * they are normal CRM roles; central only bootstraps the assignment.
     * Note: roles has no (tenant_id, name) unique key, so a perfectly
     * concurrent first push could duplicate the row — cosmetically harmless,
     * and impossible in the operator-driven flow.
     */
    private function ensureCrmSeedRole($db, int $remoteTenantId, string $zitadelRole): int
    {
        $isAdmin = in_array($zitadelRole, ['super-admin', 'admin'], true);
        $roleName = $isAdmin ? 'SSO Admin' : 'SSO Member';

        $existing = $db->fetchOne(
            "SELECT id FROM roles WHERE tenant_id = :tid AND name = :name LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['tid' => $remoteTenantId, 'name' => $roleName]
        );
        if ($existing) {
            return (int) $existing['id'];
        }

        // Snapshot of CRM PermissionMap::MODULES read-side (2026-12) — admin
        // territory modules (security, settings, audit_logs, integrations,
        // automations, custom_objects, development_tracker) deliberately
        // excluded. SSO Member is a read-only bootstrap; the tenant admin
        // reassigns or edits as needed.
        $memberRead = [
            'leads.read', 'contacts.read', 'accounts.read', 'opportunities.read',
            'products.read', 'quotations.read', 'activities.read', 'inbox.read',
            'dashboard.read', 'sales_dashboard.read', 'reports.read', 'support.read',
        ];
        $permissions = $isAdmin ? ['*'] : $memberRead;

        $db->execute(
            "INSERT INTO roles (public_id, tenant_id, name, permissions, created_at) VALUES (UUID(), :tid, :name, :perms, NOW())",
            ['tid' => $remoteTenantId, 'name' => $roleName, 'perms' => json_encode($permissions)]
        );
        return (int) $db->lastInsertId();
    }

    /**
     * Executive-shaped push: like CRM, one admin_users row per (email,
     * tenant) — the row's existence in the tenant IS the membership. The
     * tenant_user_map table exists in Executive's schema as a legacy artifact
     * but is not part of its authentication or tenant-resolution path.
     *
     * Never touches password_hash, sso_subject, or role_id of an existing
     * row; re-provisioning reactivates a deactivated row because the operator
     * is explicitly granting access again.
     */
    private function pushExecutiveRows(string $system, array $tenant, string $email, string $displayName, string $role): void
    {
        $db = $this->di->get('tenantSyncService')->satelliteDb($system);
        if ($db === null) {
            throw new \RuntimeException("no satellite database configured for system '{$system}'");
        }

        foreach (['admin_users', 'roles', 'tenants'] as $table) {
            $exists = $db->fetchOne("SHOW TABLES LIKE '{$table}'", DbEnum::FETCH_NUM);
            if (!$exists) {
                throw new \RuntimeException("satellite '{$system}' has no {$table} table — contract incompatible, skipping");
            }
        }

        $remoteTenant = $db->fetchOne(
            "SELECT id FROM tenants WHERE public_id = :pid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['pid' => $this->satelliteTenantKey($tenant, $system)]
        );
        if (!$remoteTenant) {
            throw new \RuntimeException("tenant not replicated to '{$system}' yet — sync the tenant link first");
        }
        $remoteTenantId = (int) $remoteTenant['id'];

        $existing = $db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email AND tenant_id = :tid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $email, 'tid' => $remoteTenantId]
        );
        if ($existing) {
            // Name converges and access is explicitly (re)granted; credentials,
            // SSO linkage, and role assignment never do.
            $db->execute(
                "UPDATE admin_users SET name = :name, is_active = 1 WHERE id = :id",
                ['name' => $displayName, 'id' => (int) $existing['id']]
            );
            return;
        }

        $roleId = $this->ensureExecutiveSeedRole($db, $remoteTenantId, $role);
        // Same provenance marker as CRM: Executive password hashes are also
        // sha256 hex, so '!central!' is the only reliable central-provisioned
        // marker at removal time and can never collide with a real login.
        $garbageHash = '!central!' . hash('sha256', (string) random_bytes(32));
        $db->execute(
            "INSERT INTO admin_users (public_id, tenant_id, name, email, password_hash, auth_provider, role_id, is_active) " .
            "VALUES (UUID(), :tid, :name, :email, :hash, 'local', :role_id, 1)",
            [
                'tid' => $remoteTenantId,
                'name' => $displayName,
                'email' => $email,
                'hash' => $garbageHash,
                'role_id' => $roleId,
            ]
        );
    }

    /**
     * Find-or-create the Executive tenant-scoped bootstrap role. ZITADEL
     * super-admin intentionally maps to the native `Super Admin` role name:
     * Executive's SPA has exact-role-name affordances for that tenant
     * governor. The lower coarse roles use dedicated SSO seed roles so they
     * do not silently inherit a tenant's customized native Admin/Member rows.
     * As with CRM, central never manages permissions after creation.
     */
    private function ensureExecutiveSeedRole($db, int $remoteTenantId, string $zitadelRole): int
    {
        if ($zitadelRole === 'super-admin') {
            $roleName = 'Super Admin';
            $permissions = ['*'];
        } elseif ($zitadelRole === 'admin') {
            $roleName = 'SSO Admin';
            $permissions = ['read', 'write', 'update'];
        } else {
            $roleName = 'SSO Member';
            $permissions = ['read', 'write'];
        }

        $existing = $db->fetchOne(
            "SELECT id FROM roles WHERE tenant_id = :tid AND name = :name LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['tid' => $remoteTenantId, 'name' => $roleName]
        );
        if ($existing) {
            return (int) $existing['id'];
        }

        $db->execute(
            "INSERT INTO roles (public_id, tenant_id, name, permissions, created_at) VALUES (UUID(), :tid, :name, :perms, NOW())",
            ['tid' => $remoteTenantId, 'name' => $roleName, 'perms' => json_encode($permissions)]
        );
        return (int) $db->lastInsertId();
    }

    /**
     * Remove the tenant membership in the satellite. HR keeps the admin_users
     * row deliberately — other tenants may still reference it.
     */
    private function pullSatelliteMembership(string $system, array $tenant, string $email): void
    {
        $db = $this->di->get('tenantSyncService')->satelliteDb($system);
        if ($db === null) {
            throw new \RuntimeException("no satellite database configured for system '{$system}'");
        }

        if ($system === 'crm') {
            $this->pullCrmMembership($db, $tenant, $email);
            return;
        }
        if ($system === 'executive') {
            $this->pullExecutiveMembership($db, $tenant, $email);
            return;
        }

        $db->execute(
            "DELETE tum FROM tenant_user_map tum " .
            "JOIN admin_users au ON au.id = tum.admin_user_id " .
            "JOIN tenants t ON t.id = tum.tenant_id " .
            "WHERE au.email = :email AND t.public_id = :pid",
            ['email' => $email, 'pid' => $this->satelliteTenantKey($tenant, $system)]
        );
    }

    /**
     * CRM membership removal (plan 07 E6): in CRM the row IS the membership,
     * and it may own records — so removal deactivates rather than deletes,
     * which is reversible and referentially safe. Deactivation applies to
     * rows that are SSO-linked (sso_subject set) or central-provisioned
     * (the '!central!' password_hash provenance marker). Pre-existing
     * password users with neither marker are left untouched — their access
     * predates and is independent of central, and zitadel grant revocation
     * is the enforcement layer for their SSO path. Known gap: a
     * central-provisioned user who sets a real password through CRM's
     * set-password flow before ever SSO-linking loses the marker — removal
     * then leaves the row active (documented in plan 07).
     */
    private function pullCrmMembership($db, array $tenant, string $email): void
    {
        $db->execute(
            "UPDATE admin_users au JOIN tenants t ON t.id = au.tenant_id " .
            "SET au.is_active = 0 " .
            "WHERE au.email = :email AND t.public_id = :pid " .
            "AND (au.sso_subject IS NOT NULL OR au.password_hash LIKE '!central!%')",
            ['email' => $email, 'pid' => $this->satelliteTenantKey($tenant, 'crm')]
        );
    }

    /**
     * Executive membership removal follows the CRM shape: the per-tenant row
     * may own operational records, so removal deactivates rather than deletes.
     * The same SSO-linked/central-provisioned provenance guard applies;
     * pre-existing password users with neither marker are left untouched.
     */
    private function pullExecutiveMembership($db, array $tenant, string $email): void
    {
        $db->execute(
            "UPDATE admin_users au JOIN tenants t ON t.id = au.tenant_id " .
            "SET au.is_active = 0 " .
            "WHERE au.email = :email AND t.public_id = :pid " .
            "AND (au.sso_subject IS NOT NULL OR au.password_hash LIKE '!central!%')",
            ['email' => $email, 'pid' => $this->satelliteTenantKey($tenant, 'executive')]
        );
    }

    /**
     * Satellite-side read-only checks used by diagnoseSyncRow(). The shape
     * follows pushSatelliteRows(): HR-like systems use admin_users +
     * tenant_user_map; CRM/Executive use one per-tenant admin_users row.
     *
     * @return array<int,array{key:string,status:string,message:string,repairable:bool}>
     */
    private function diagnoseSatelliteRows(string $system, array $tenant, string $email, string $expectedUserId): array
    {
        $checks = [];
        $add = static function (string $key, string $status, string $message, bool $repairable = false) use (&$checks): void {
            $checks[] = compact('key', 'status', 'message', 'repairable');
        };

        try {
            $db = $this->di->get('tenantSyncService')->satelliteDb($system);
        } catch (\Throwable $e) {
            $add('satellite_connection', 'fail', "satellite '{$system}' database check failed: {$e->getMessage()}");
            return $checks;
        }
        if ($db === null) {
            $add('satellite_connection', 'fail', "no satellite database configured for system '{$system}'");
            return $checks;
        }

        $tableExists = static function (string $table) use ($db): bool {
            return (bool) $db->fetchOne("SHOW TABLES LIKE '{$table}'", DbEnum::FETCH_NUM);
        };
        $columnExists = static function (string $table, string $column) use ($db): bool {
            return (bool) $db->fetchOne("SHOW COLUMNS FROM `{$table}` LIKE '{$column}'", DbEnum::FETCH_NUM);
        };

        $isPerTenantRow = in_array($system, ['crm', 'executive'], true);
        $requiredTables = $isPerTenantRow ? ['admin_users', 'roles', 'tenants'] : ['admin_users', 'tenant_user_map', 'tenants'];
        foreach ($requiredTables as $table) {
            if (!$tableExists($table)) {
                $add('satellite_schema', 'fail', "satellite '{$system}' has no {$table} table");
                return $checks;
            }
        }

        $tenantKey = $this->satelliteTenantKey($tenant, $system);
        $remoteTenant = $db->fetchOne(
            "SELECT id FROM tenants WHERE public_id = :pid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['pid' => $tenantKey]
        );
        if (!$remoteTenant) {
            $add('satellite_tenant', 'fail', "tenant is not replicated to '{$system}' — sync the tenant link first");
            return $checks;
        }
        $remoteTenantId = (int) $remoteTenant['id'];
        $add('satellite_tenant', 'pass', "tenant exists in '{$system}'");

        $hasSsoSubject = $columnExists('admin_users', 'sso_subject');
        if (!$hasSsoSubject) {
            $add('satellite_schema', 'fail', "satellite '{$system}' admin_users has no sso_subject column");
            return $checks;
        }

        if ($isPerTenantRow) {
            $userRow = $db->fetchOne(
                "SELECT id, is_active, sso_subject FROM admin_users WHERE email = :email AND tenant_id = :tid LIMIT 1",
                DbEnum::FETCH_ASSOC,
                ['email' => $email, 'tid' => $remoteTenantId]
            );
            if (!$userRow) {
                $add('satellite_user', 'fail', "active user row is missing in '{$system}'", true);
            } else {
                if ((int) ($userRow['is_active'] ?? 0) !== 1) {
                    $add('satellite_user', 'fail', "user row exists in '{$system}' but is inactive", true);
                } else {
                    $add('satellite_user', 'pass', "active user row exists in '{$system}'");
                }
                $linkedSub = trim((string) ($userRow['sso_subject'] ?? ''));
                if ($linkedSub !== '' && $expectedUserId !== '' && $linkedSub !== $expectedUserId) {
                    $add('satellite_subject', 'fail', "satellite row is linked to a different zitadel subject ({$linkedSub})");
                } else {
                    $add('satellite_subject', 'pass', 'satellite sso subject is compatible');
                }
            }
            return $checks;
        }

        $userRow = $db->fetchOne(
            "SELECT id, sso_subject FROM admin_users WHERE email = :email LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $email]
        );
        if (!$userRow) {
            $add('satellite_user', 'fail', "user row is missing in '{$system}'", true);
            return $checks;
        }
        $add('satellite_user', 'pass', "user row exists in '{$system}'");

        $linkedSub = trim((string) ($userRow['sso_subject'] ?? ''));
        if ($linkedSub !== '' && $expectedUserId !== '' && $linkedSub !== $expectedUserId) {
            $add('satellite_subject', 'fail', "satellite row is linked to a different zitadel subject ({$linkedSub})");
        } else {
            $add('satellite_subject', 'pass', 'satellite sso subject is compatible');
        }

        $membership = $db->fetchOne(
            "SELECT admin_user_id FROM tenant_user_map WHERE admin_user_id = :uid AND tenant_id = :tid LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['uid' => (int) $userRow['id'], 'tid' => $remoteTenantId]
        );
        if (!$membership) {
            $add('satellite_membership', 'fail', "tenant membership is missing in '{$system}'", true);
        } else {
            $add('satellite_membership', 'pass', "tenant membership exists in '{$system}'");
        }

        return $checks;
    }

    private function upsertMirrorRow(
        int $tenantId,
        string $email,
        string $displayName,
        string $userId,
        string $system,
        string $role,
        ?string $invitedAt,
        string $syncStatus,
        ?string $lastError
    ): void {
        $existing = $this->db->fetchOne(
            "SELECT id, invited_at FROM tenant_sso_users WHERE tenant_id = :tenant_id AND email = :email AND system = :system LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $tenantId, 'email' => $email, 'system' => $system]
        );

        if ($existing) {
            $invitedSql = $invitedAt !== null ? ', invited_at = :invited_at' : '';
            $bind = [
                'id' => (int) $existing['id'],
                'display_name' => $displayName,
                'zitadel_user_id' => $userId !== '' ? $userId : null,
                'role' => $role,
                'sync_status' => $syncStatus,
                'last_error' => $lastError,
            ];
            if ($invitedAt !== null) {
                $bind['invited_at'] = $invitedAt;
            }
            $this->db->execute(
                "UPDATE tenant_sso_users SET display_name = :display_name, zitadel_user_id = :zitadel_user_id, " .
                "role = :role, sync_status = :sync_status, last_error = :last_error, updated_at = NOW(){$invitedSql} WHERE id = :id",
                $bind
            );
            return;
        }

        $this->db->execute(
            "INSERT INTO tenant_sso_users (public_id, tenant_id, email, display_name, zitadel_user_id, system, role, sync_status, last_error, invited_at, created_at, updated_at) " .
            "VALUES (UUID(), :tenant_id, :email, :display_name, :zitadel_user_id, :system, :role, :sync_status, :last_error, :invited_at, NOW(), NOW())",
            [
                'tenant_id' => $tenantId,
                'email' => $email,
                'display_name' => $displayName,
                'zitadel_user_id' => $userId !== '' ? $userId : null,
                'system' => $system,
                'role' => $role,
                'sync_status' => $syncStatus,
                'last_error' => $lastError,
                'invited_at' => $invitedAt,
            ]
        );
    }

    private function fetchTenant(int $tenantId): ?array
    {
        $tenant = $this->db->fetchOne(
            "SELECT * FROM tenants WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $tenantId]
        );
        return $tenant ?: null;
    }

    /**
     * Systems the tenant is linked into (live satellite links only).
     *
     * @return string[]
     */
    private function satelliteLinks(int $tenantId): array
    {
        $rows = $this->db->fetchAll(
            "SELECT system FROM tenant_system_links WHERE tenant_id = :tenant_id AND sync_status != :unlinked",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $tenantId, 'unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        $systems = [];
        foreach ($rows as $row) {
            $system = (string) $row['system'];
            if (TenantSystemLinks::isSatelliteSystem($system)) {
                $systems[] = $system;
            }
        }
        return $systems;
    }

    /**
     * The satellite-side identity key for a tenant (plan 07 fix): tenant rows
     * replicate into satellite databases keyed by the system link's
     * remote_public_id — which for pre-central tenants is the satellite's own
     * pre-existing UUID, NOT the central public_id. All satellite push/removal
     * lookups must key by this value. Falls back to the central public_id when
     * the link is missing/blank (fresh-provisioned tenants where both match).
     */
    private function satelliteTenantKey(array $tenant, string $system): string
    {
        $link = $this->db->fetchOne(
            "SELECT remote_public_id FROM tenant_system_links WHERE tenant_id = :tenant_id AND system = :system AND sync_status != :unlinked LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => (int) $tenant['id'], 'system' => $system, 'unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        $remote = $link ? trim((string) $link['remote_public_id']) : '';
        return $remote !== '' ? $remote : (string) $tenant['public_id'];
    }

    private function zitadelOrgId(int $tenantId): ?string
    {
        $link = $this->db->fetchOne(
            "SELECT remote_public_id FROM tenant_system_links WHERE tenant_id = :tenant_id AND system = 'zitadel' AND sync_status != :unlinked LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $tenantId, 'unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        return $link ? (string) $link['remote_public_id'] : null;
    }

    /**
     * System → zitadel project name (plan 06 D2): convention is the system
     * name itself, overridable per system via env.
     */
    private function projectNameForSystem(string $system): string
    {
        $envKey = 'ZITADEL_PROJECT_NAME_' . strtoupper(str_replace('-', '_', $system));
        return getenv($envKey) ?: $system;
    }

    private function projectIdForSystem(ZitadelManagementService $zitadel, string $system): ?string
    {
        static $cache = [];
        $cacheKey = spl_object_id($zitadel) . ':' . $system;
        if (!isset($cache[$cacheKey])) {
            $project = $zitadel->findProjectByName($this->projectNameForSystem($system));
            $cache[$cacheKey] = $project !== null ? ZitadelManagementService::projectId($project) : null;
        }
        return $cache[$cacheKey];
    }

    /**
     * Load missing ZITADEL_* values from the git-ignored provision .env —
     * same fallback the CLI uses, so web and CLI resolve identically when
     * the file exists (in pods it does not; env vars come from the secret).
     */
    private function loadEnvFallback(): void
    {
        if (getenv('ZITADEL_SERVICE_PAT') && (getenv('ZITADEL_BASE_URL') || getenv('ZITADEL_DOMAIN'))) {
            return;
        }
        $envFile = BASE_PATH . '/resource/ZitadelIntegration/provision/.env';
        if (!is_file($envFile)) {
            return;
        }
        foreach (file($envFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [] as $line) {
            $line = trim($line);
            if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
                continue;
            }
            [$key, $value] = explode('=', $line, 2);
            $key = trim($key);
            if (!str_starts_with($key, 'ZITADEL_') || getenv($key) !== false) {
                continue;
            }
            putenv($key . '=' . trim($value, " \t\"'"));
        }
    }
}
