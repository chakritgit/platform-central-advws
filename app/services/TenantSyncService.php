<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Di\Injectable;

/**
 * Direct-write tenant provisioning to satellite databases (Phase 1).
 *
 * Each linked satellite keeps its own `tenants` table and the columns drift
 * per system (e.g. `crm`/`operations` have no slug/status, `hr` has no
 * public_id). COLUMN_MAP declares, per system, which central tenant columns
 * the remote table accepts and which remote column `remote_public_id`
 * identifies (public_id where present, the numeric id elsewhere).
 *
 * Sync never throws: failures are recorded on the link row
 * (sync_status='failed', last_error) and reported back to the caller.
 */
class TenantSyncService extends Injectable
{
    private const COLUMN_MAP = [
        'adc'         => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'adapter-crm' => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'crm'         => ['key' => 'public_id', 'cols' => ['public_id', 'name']],
        'executive'   => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'finance'     => ['key' => 'public_id', 'cols' => ['public_id', 'name', 'slug', 'status', 'plan', 'billing_email']],
        'hr'          => ['key' => 'id',        'cols' => ['name', 'slug', 'status', 'plan', 'billing_email']],
        'operations'  => ['key' => 'public_id', 'cols' => ['public_id', 'name']],
    ];

    /** @var array<string,\Phalcon\Db\Adapter\Pdo\Mysql> */
    private array $remoteDbs = [];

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
            $results[(int) $link['id']] = $this->syncLink($link, $tenant);
        }

        return $results;
    }

    /**
     * Nightly reconciliation: re-attempt every live link, then report remote
     * tenant rows that no link claims (orphans — reported, not removed).
     *
     * @return array{synced: int, failed: int, errors: string[], orphans: array<string,string[]>}
     */
    public function reconcileAll(): array
    {
        $out = ['synced' => 0, 'failed' => 0, 'errors' => [], 'orphans' => []];

        $links = $this->db->fetchAll(
            "SELECT id FROM tenant_system_links WHERE sync_status != :unlinked ORDER BY id",
            DbEnum::FETCH_ASSOC,
            ['unlinked' => TenantSystemLinks::SYNC_UNLINKED]
        );
        foreach ($links as $link) {
            $r = $this->syncLinkById((int) $link['id']);
            if ($r['ok']) {
                $out['synced']++;
            } else {
                $out['failed']++;
                $out['errors'][] = "link #{$link['id']}: {$r['error']}";
            }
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
