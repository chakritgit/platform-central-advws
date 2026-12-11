<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Di\Injectable;

/**
 * Direct-write tenant provisioning to satellite databases (Phase 1).
 *
 * Each linked satellite keeps its own `tenants` table and the columns drift
 * per system (e.g. `crm`/`operations` have no slug/status). COLUMN_MAP
 * declares, per system, which central tenant columns the remote table
 * accepts and which remote column `remote_public_id` identifies.
 *
 * Sync never throws: failures are recorded on the link row
 * (sync_status='failed', last_error) and reported back to the caller.
 *
 * syncPeerDirectory() additionally publishes a `tenant_peers` table into
 * every satellite so same-tenant systems can discover one another: each
 * row lists one of the tenant's links (system, remote_public_id,
 * remote_name, base_url). The table is self-provisioned on first push and
 * rebuilt per tenant — a deleted link stops advertising everywhere.
 */
class TenantSyncService extends Injectable
{
    private const PEER_TABLE_DDL =
        "CREATE TABLE IF NOT EXISTS `tenant_peers` (
            `tenant_public_id` varchar(36) NOT NULL,
            `system` varchar(50) NOT NULL,
            `remote_public_id` varchar(64) NOT NULL,
            `remote_name` varchar(255) DEFAULT NULL,
            `base_url` varchar(255) DEFAULT NULL,
            `synced_at` datetime DEFAULT NULL,
            PRIMARY KEY (`tenant_public_id`, `system`),
            KEY `idx_system_remote` (`system`, `remote_public_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4";

    private const ZITADEL_ORG_TABLE_DDL =
        "CREATE TABLE IF NOT EXISTS `tenant_zitadel_orgs` (
            `tenant_public_id` varchar(64) NOT NULL,
            `zitadel_org_id` varchar(64) NOT NULL,
            `org_name` varchar(255) DEFAULT NULL,
            `synced_at` datetime DEFAULT NULL,
            PRIMARY KEY (`tenant_public_id`, `zitadel_org_id`),
            KEY `idx_zitadel_org` (`zitadel_org_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci";

    private const CENTRAL_TENANT_MAP_TABLE_DDL =
        "CREATE TABLE IF NOT EXISTS `tenant_central_map` (
            `satellite_tenant_public_id` varchar(64) NOT NULL,
            `central_tenant_id` int(11) NOT NULL,
            `central_tenant_public_id` varchar(64) DEFAULT NULL,
            `synced_at` datetime DEFAULT NULL,
            PRIMARY KEY (`satellite_tenant_public_id`),
            KEY `idx_central_tenant_id` (`central_tenant_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci";

    private const COLUMN_MAP = [
        'adc'         => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'adapter-crm' => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'crm'         => ['key' => 'public_id', 'cols' => ['public_id', 'name']],
        'executive'   => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'finance'     => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'hr'          => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'operations'  => ['key' => 'public_id', 'cols' => ['public_id', 'name']],
    ];

    /** @var array<string,\Phalcon\Db\Adapter\Pdo\Mysql> */
    private array $remoteDbs = [];

    /** @var array<string,bool> satellite systems whose tenant_peers table was ensured this run */
    private array $peerTableEnsured = [];

    private array $zitadelOrgTableEnsured = [];

    private array $centralTenantMapTableEnsured = [];

    /**
     * Upsert the tenant row in the satellite database for one link and
     * record the outcome on the link row.
     *
     * @return array{ok: bool, error: ?string}
     */
    public function syncLink(array $link, array $tenant): array
    {
        $system = (string) $link['system'];
        $map = self::COLUMN_MAP[$system] ?? null;
        $dbName = $this->remoteDbName($system);

        try {
            if (TenantSystemLinks::isMetadataSystem($system)) {
                $this->db->execute(
                    "UPDATE tenant_system_links SET sync_status = :status, last_error = NULL, updated_at = NOW() WHERE id = :id",
                    ['status' => TenantSystemLinks::SYNC_METADATA, 'id' => (int) $link['id']]
                );

                return ['ok' => true, 'error' => null];
            }

            if ($map === null || $dbName === '') {
                throw new \RuntimeException("No satellite database configured for system '{$system}'.");
            }

            $remoteId = (string) $link['remote_public_id'];
            $keyCol = $map['key'];
            $db = $this->remoteDb($system, $dbName);

            $data = [];
            foreach ($map['cols'] as $col) {
                $data[$col] = $tenant[$col] ?? null;
            }
            // The key column is the link's remote identity, not the central value.
            $data[$keyCol] = $remoteId;

            $exists = $db->fetchOne(
                "SELECT `{$keyCol}` FROM `tenants` WHERE `{$keyCol}` = :v LIMIT 1",
                DbEnum::FETCH_ASSOC,
                ['v' => $remoteId]
            );

            if ($exists) {
                $set = implode(', ', array_map(static fn ($c) => "`{$c}` = :{$c}", array_keys($data)));
                $db->execute("UPDATE `tenants` SET {$set} WHERE `{$keyCol}` = :__key", $data + ['__key' => $remoteId]);
            } else {
                $cols = '`' . implode('`, `', array_keys($data)) . '`';
                $phs = ':' . implode(', :', array_keys($data));
                $db->execute("INSERT INTO `tenants` ({$cols}) VALUES ({$phs})", $data);
            }

            $this->upsertCentralTenantMapRow($system, $tenant, $remoteId);

            $this->db->execute(
                "UPDATE tenant_system_links SET sync_status = :status, remote_updated_at = NOW(), " .
                "last_synced_at = NOW(), last_error = NULL, updated_at = NOW() WHERE id = :id",
                ['status' => TenantSystemLinks::SYNC_SYNCED, 'id' => (int) $link['id']]
            );

            return ['ok' => true, 'error' => null];
        } catch (\Throwable $e) {
            $this->db->execute(
                "UPDATE tenant_system_links SET sync_status = :status, last_error = :err, updated_at = NOW() WHERE id = :id",
                [
                    'status' => TenantSystemLinks::SYNC_FAILED,
                    'err'    => mb_substr($e->getMessage(), 0, 500),
                    'id'     => (int) $link['id'],
                ]
            );

            return ['ok' => false, 'error' => $e->getMessage()];
        }
    }

    /**
     * @return array{ok: bool, error: ?string}
     */
    public function syncLinkById(int $linkId): array
    {
        $link = $this->db->fetchOne(
            "SELECT * FROM tenant_system_links WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $linkId]
        );
        if (!$link) {
            return ['ok' => false, 'error' => 'Link not found.'];
        }

        $tenant = $this->db->fetchOne(
            "SELECT * FROM tenants WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => (int) $link['tenant_id']]
        );
        if (!$tenant) {
            return ['ok' => false, 'error' => 'Tenant not found.'];
        }

        return $this->syncLink($link, $tenant);
    }

    /**
     * Re-push every live link of a tenant (after a tenant update).
     *
     * @return array<int,array{ok: bool, error: ?string}> keyed by link id
     */
    public function syncTenantLinks(int $tenantId): array
    {
        $links = $this->db->fetchAll(
            "SELECT * FROM tenant_system_links WHERE tenant_id = :id AND sync_status != :unlinked ORDER BY id",
            DbEnum::FETCH_ASSOC,
            ['id' => $tenantId, 'unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );

        $tenant = $this->db->fetchOne(
            "SELECT * FROM tenants WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $tenantId]
        );
        if (!$tenant) {
            return [];
        }

        $results = [];
        foreach ($links as $link) {
            if (TenantSystemLinks::isMetadataSystem((string) $link['system'])) {
                continue;
            }
            $results[(int) $link['id']] = $this->syncLink($link, $tenant);
        }

        return $results;
    }

    /**
     * Rebuild the `tenant_peers` directory for one tenant in every satellite.
     *
     * First wipes the tenant's rows in all configured systems (so a deleted
     * link stops advertising the tenant in that satellite too), then
     * re-publishes the current link set into every satellite the tenant is
     * linked into — including each satellite's own entry, so peers can be
     * told apart by the `system` column.
     *
     * Best-effort: unreachable satellites collect errors, never throw.
     *
     * @return string[] error messages, empty on full success
     */
    public function syncPeerDirectory(int $tenantId): array
    {
        $tenant = $this->db->fetchOne(
            "SELECT public_id FROM tenants WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $tenantId]
        );
        if (!$tenant) {
            return [];
        }
        $tenantPublicId = (string) $tenant['public_id'];

        $links = $this->db->fetchAll(
            "SELECT system, remote_public_id, remote_name FROM tenant_system_links " .
            "WHERE tenant_id = :id AND sync_status != :unlinked",
            DbEnum::FETCH_ASSOC,
            ['id' => $tenantId, 'unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        $links = array_values(array_filter(
            $links,
            static fn ($link) => TenantSystemLinks::isSatelliteSystem((string) $link['system'])
        ));

        $errors = [];
        $linkedSystems = array_values(array_unique(array_column($links, 'system')));

        // Pass 1 — drop this tenant's rows everywhere.
        foreach (self::COLUMN_MAP as $system => $_map) {
            try {
                $db = $this->peerDb($system);
                if ($db === null) {
                    continue;
                }
                $db->execute(
                    "DELETE FROM `tenant_peers` WHERE `tenant_public_id` = :t",
                    ['t' => $tenantPublicId]
                );
            } catch (\Throwable $e) {
                $errors[] = "{$system}: {$e->getMessage()}";
            }
        }

        // Pass 2 — publish the link set into each linked satellite.
        foreach ($linkedSystems as $system) {
            try {
                $db = $this->peerDb($system);
                if ($db === null) {
                    continue;
                }
                foreach ($links as $link) {
                    $db->execute(
                        "INSERT INTO `tenant_peers` " .
                        "(`tenant_public_id`, `system`, `remote_public_id`, `remote_name`, `base_url`, `synced_at`) " .
                        "VALUES (:t, :s, :r, :n, :u, NOW())",
                        [
                            't' => $tenantPublicId,
                            's' => (string) $link['system'],
                            'r' => (string) $link['remote_public_id'],
                            'n' => $link['remote_name'],
                            'u' => $this->remoteBaseUrl((string) $link['system']),
                        ]
                    );
                }
            } catch (\Throwable $e) {
                $errors[] = "{$system}: {$e->getMessage()}";
            }
        }

        return $errors;
    }

    public function syncZitadelOrgDirectories(): array
    {
        $satelliteSystems = TenantSystemLinks::SATELLITE_SYSTEMS;
        $systemPlaceholders = [];
        $bind = [
            'unlinked_z' => TenantSystemLinks::SYNC_UNLINKED,
            'unlinked_s' => TenantSystemLinks::SYNC_UNLINKED,
        ];
        foreach (array_values($satelliteSystems) as $index => $system) {
            $systemPlaceholders[] = ':system_' . $index;
            $bind['system_' . $index] = $system;
        }
        $placeholders = implode(',', $systemPlaceholders);

        $rows = $this->db->fetchAll(
            "SELECT z.remote_public_id AS zitadel_org_id, z.remote_name AS org_name, " .
            "s.system AS satellite_system, s.remote_public_id AS satellite_tenant_public_id " .
            "FROM tenant_system_links z " .
            "JOIN tenant_system_links s ON s.tenant_id = z.tenant_id " .
            "WHERE z.system = 'zitadel' " .
            "AND z.sync_status != :unlinked_z " .
            "AND s.sync_status != :unlinked_s " .
            "AND s.system IN ({$placeholders}) " .
            "ORDER BY s.system, z.remote_public_id",
            DbEnum::FETCH_ASSOC,
            $bind
        );

        $rowsBySystem = [];
        foreach ($rows as $row) {
            $rowsBySystem[(string) $row['satellite_system']][] = $row;
        }

        $errors = [];
        foreach (self::COLUMN_MAP as $system => $_map) {
            try {
                $db = $this->zitadelOrgDb($system);
                if ($db === null) {
                    continue;
                }

                $db->execute("DELETE FROM `tenant_zitadel_orgs`");
                foreach ($rowsBySystem[$system] ?? [] as $row) {
                    $db->execute(
                        "INSERT INTO `tenant_zitadel_orgs` " .
                        "(`tenant_public_id`, `zitadel_org_id`, `org_name`, `synced_at`) " .
                        "VALUES (:t, :z, :n, NOW()) " .
                        "ON DUPLICATE KEY UPDATE `org_name` = VALUES(`org_name`), `synced_at` = NOW()",
                        [
                            't' => (string) $row['satellite_tenant_public_id'],
                            'z' => (string) $row['zitadel_org_id'],
                            'n' => $row['org_name'],
                        ]
                    );
                }
            } catch (\Throwable $e) {
                $errors[] = "{$system}: {$e->getMessage()}";
            }
        }

        return $errors;
    }

    /**
     * Rebuild the satellite-local map from each satellite tenant public ID to
     * the central integer tenant ID required by Central Notification Hub
     * publishing envelopes.
     *
     * @return string[] error messages, empty on full success
     */
    public function syncCentralTenantMapDirectories(): array
    {
        $satelliteSystems = TenantSystemLinks::SATELLITE_SYSTEMS;
        $systemPlaceholders = [];
        $bind = ['unlinked' => TenantSystemLinks::SYNC_UNLINKED];
        foreach (array_values($satelliteSystems) as $index => $system) {
            $systemPlaceholders[] = ':system_' . $index;
            $bind['system_' . $index] = $system;
        }
        $placeholders = implode(',', $systemPlaceholders);

        $rows = $this->db->fetchAll(
            "SELECT s.system AS satellite_system, s.remote_public_id AS satellite_tenant_public_id, " .
            "t.id AS central_tenant_id, t.public_id AS central_tenant_public_id " .
            "FROM tenant_system_links s " .
            "JOIN tenants t ON t.id = s.tenant_id " .
            "WHERE s.sync_status != :unlinked " .
            "AND s.system IN ({$placeholders}) " .
            "ORDER BY s.system, s.remote_public_id",
            DbEnum::FETCH_ASSOC,
            $bind
        );

        $rowsBySystem = [];
        foreach ($rows as $row) {
            $rowsBySystem[(string) $row['satellite_system']][] = $row;
        }

        $errors = [];
        foreach (self::COLUMN_MAP as $system => $_map) {
            try {
                $db = $this->centralTenantMapDb($system);
                if ($db === null) {
                    continue;
                }

                $db->begin();
                try {
                    $db->execute("DELETE FROM `tenant_central_map`");
                    foreach ($rowsBySystem[$system] ?? [] as $row) {
                        $db->execute(
                            "INSERT INTO `tenant_central_map` " .
                            "(`satellite_tenant_public_id`, `central_tenant_id`, `central_tenant_public_id`, `synced_at`) " .
                            "VALUES (:satellite_id, :central_id, :central_public_id, NOW())",
                            [
                                'satellite_id' => (string) $row['satellite_tenant_public_id'],
                                'central_id' => (int) $row['central_tenant_id'],
                                'central_public_id' => (string) $row['central_tenant_public_id'],
                            ]
                        );
                    }
                    $db->commit();
                } catch (\Throwable $e) {
                    $db->rollback();
                    throw $e;
                }
            } catch (\Throwable $e) {
                $errors[] = "{$system}: {$e->getMessage()}";
            }
        }

        return $errors;
    }

    /**
     * Keep the central tenant map current for the single link being synced;
     * full reconciliation handles removals and drift repair.
     */
    private function upsertCentralTenantMapRow(string $system, array $tenant, string $remoteId): void
    {
        $db = $this->centralTenantMapDb($system);
        if ($db === null) {
            return;
        }

        $db->execute(
            "INSERT INTO `tenant_central_map` " .
            "(`satellite_tenant_public_id`, `central_tenant_id`, `central_tenant_public_id`, `synced_at`) " .
            "VALUES (:satellite_id, :central_id, :central_public_id, NOW()) " .
            "ON DUPLICATE KEY UPDATE " .
            "`central_tenant_id` = VALUES(`central_tenant_id`), " .
            "`central_tenant_public_id` = VALUES(`central_tenant_public_id`), " .
            "`synced_at` = NOW()",
            [
                'satellite_id' => $remoteId,
                'central_id' => (int) $tenant['id'],
                'central_public_id' => (string) $tenant['public_id'],
            ]
        );
    }

    /**
     * Remove a tenant's rows from every satellite's peer directory — used
     * when the tenant itself is deleted (no link set remains to rebuild).
     *
     * @return string[] error messages, empty on full success
     */
    public function purgePeerDirectory(string $tenantPublicId): array
    {
        $errors = [];
        foreach (self::COLUMN_MAP as $system => $_map) {
            try {
                $db = $this->peerDb($system);
                if ($db === null) {
                    continue;
                }
                $db->execute(
                    "DELETE FROM `tenant_peers` WHERE `tenant_public_id` = :t",
                    ['t' => $tenantPublicId]
                );
            } catch (\Throwable $e) {
                $errors[] = "{$system}: {$e->getMessage()}";
            }
        }
        return $errors;
    }

    /**
     * Nightly reconciliation: re-attempt every live link, then report remote
     * tenant rows that no link claims (orphans — reported, not removed).
     *
     * @return array{synced: int, failed: int, metadata: int, errors: string[], orphans: array<string,string[]>}
     */
    public function reconcileAll(): array
    {
        $out = ['synced' => 0, 'failed' => 0, 'metadata' => 0, 'errors' => [], 'orphans' => []];

        $links = $this->db->fetchAll(
            "SELECT id, system FROM tenant_system_links WHERE sync_status != :unlinked ORDER BY id",
            DbEnum::FETCH_ASSOC,
            ['unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        foreach ($links as $link) {
            if (TenantSystemLinks::isMetadataSystem((string) $link['system'])) {
                $out['metadata']++;
                continue;
            }

            $r = $this->syncLinkById((int) $link['id']);
            if ($r['ok']) {
                $out['synced']++;
            } else {
                $out['failed']++;
                $out['errors'][] = "link #{$link['id']}: {$r['error']}";
            }
        }

        // Refresh the peer directory for every tenant that has live links.
        $tenantIds = $this->db->fetchAll(
            "SELECT DISTINCT tenant_id FROM tenant_system_links WHERE sync_status != :unlinked",
            DbEnum::FETCH_ASSOC,
            ['unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        foreach ($tenantIds as $row) {
            foreach ($this->syncPeerDirectory((int) $row['tenant_id']) as $err) {
                $out['errors'][] = "peers tenant #{$row['tenant_id']}: {$err}";
            }
        }

        foreach ($this->syncZitadelOrgDirectories() as $err) {
            $out['errors'][] = "zitadel orgs: {$err}";
        }

        foreach ($this->syncCentralTenantMapDirectories() as $err) {
            $out['errors'][] = "central tenant map: {$err}";
        }

        foreach (self::COLUMN_MAP as $system => $map) {
            $dbName = $this->remoteDbName($system);
            if ($dbName === '') {
                continue;
            }
            try {
                $remote = $this->remoteDb($system, $dbName)
                    ->fetchAll("SELECT `{$map['key']}` AS k FROM `tenants`", DbEnum::FETCH_ASSOC);
                $linked = array_flip(array_column(
                    $this->db->fetchAll(
                        "SELECT remote_public_id FROM tenant_system_links WHERE system = :s",
                        DbEnum::FETCH_ASSOC,
                        ['s' => $system]
                    ),
                    'remote_public_id'
                ));
                foreach ($remote as $row) {
                    if (!isset($linked[(string) $row['k']])) {
                        $out['orphans'][$system][] = (string) $row['k'];
                    }
                }
            } catch (\Throwable $e) {
                $out['errors'][] = "{$system}: {$e->getMessage()}";
            }
        }

        return $out;
    }

    private function remoteDbName(string $system): string
    {
        return (string) ($this->config->satellite_db->databases->{$system} ?? '');
    }

    private function remoteBaseUrl(string $system): ?string
    {
        $url = (string) ($this->config->satellite_db->urls->{$system} ?? '');
        return $url !== '' ? $url : null;
    }

    /**
     * Remote connection for the peer directory: null when the system has no
     * configured database; lazily creates `tenant_peers` once per run.
     */
    private function peerDb(string $system): ?\Phalcon\Db\Adapter\Pdo\Mysql
    {
        $dbName = $this->remoteDbName($system);
        if ($dbName === '') {
            return null;
        }
        $db = $this->remoteDb($system, $dbName);
        if (!isset($this->peerTableEnsured[$system])) {
            // Only CREATE when the table is genuinely missing — the sync
            // user may not hold the CREATE privilege, and MySQL would deny
            // CREATE ... IF NOT EXISTS even when the table already exists.
            $exists = $db->fetchOne(
                "SHOW TABLES LIKE 'tenant_peers'",
                DbEnum::FETCH_NUM
            );
            if (!$exists) {
                $db->execute(self::PEER_TABLE_DDL);
            }
            $this->peerTableEnsured[$system] = true;
        }
        return $db;
    }

    private function zitadelOrgDb(string $system): ?\Phalcon\Db\Adapter\Pdo\Mysql
    {
        $dbName = $this->remoteDbName($system);
        if ($dbName === '') {
            return null;
        }
        $db = $this->remoteDb($system, $dbName);
        if (!isset($this->zitadelOrgTableEnsured[$system])) {
            $exists = $db->fetchOne(
                "SHOW TABLES LIKE 'tenant_zitadel_orgs'",
                DbEnum::FETCH_NUM
            );
            if (!$exists) {
                $db->execute(self::ZITADEL_ORG_TABLE_DDL);
            }
            $this->zitadelOrgTableEnsured[$system] = true;
        }
        return $db;
    }

    private function centralTenantMapDb(string $system): ?\Phalcon\Db\Adapter\Pdo\Mysql
    {
        $dbName = $this->remoteDbName($system);
        if ($dbName === '') {
            return null;
        }
        $db = $this->remoteDb($system, $dbName);
        if (!isset($this->centralTenantMapTableEnsured[$system])) {
            $exists = $db->fetchOne(
                "SHOW TABLES LIKE 'tenant_central_map'",
                DbEnum::FETCH_NUM
            );
            if (!$exists) {
                $db->execute(self::CENTRAL_TENANT_MAP_TABLE_DDL);
            }
            $this->centralTenantMapTableEnsured[$system] = true;
        }
        return $db;
    }

    /**
     * Public satellite connection for sibling services (SSO user provisioning)
     * that write convergent rows into satellite databases. Returns null when
     * the system has no configured database.
     */
    public function satelliteDb(string $system): ?\Phalcon\Db\Adapter\Pdo\Mysql
    {
        $dbName = $this->remoteDbName($system);
        if ($dbName === '') {
            return null;
        }
        return $this->remoteDb($system, $dbName);
    }

    private function remoteDb(string $system, string $dbName): \Phalcon\Db\Adapter\Pdo\Mysql
    {
        if (!isset($this->remoteDbs[$system])) {
            $c = $this->config->satellite_db;
            $this->remoteDbs[$system] = new \Phalcon\Db\Adapter\Pdo\Mysql([
                'host'     => (string) $c->host,
                'username' => (string) $c->username,
                'password' => (string) $c->password,
                'dbname'   => $dbName,
                'charset'  => (string) $c->charset,
            ]);
        }

        return $this->remoteDbs[$system];
    }
}
