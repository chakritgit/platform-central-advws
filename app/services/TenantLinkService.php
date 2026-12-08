<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Di\Injectable;

/**
 * Shared tenant_system_links validation/upsert used by both the sysadmin UI
 * and CLI automation. Satellite sync remains orchestrated by the caller.
 */
class TenantLinkService extends Injectable
{
    /**
     * Web-facing shape: return the translation key for a validation failure,
     * null after a successful upsert.
     */
    public function upsertLink(int $tenantId, string $system, string $remotePublicId, string $remoteName): ?string
    {
        $result = $this->upsertLinkInternal($tenantId, $system, $remotePublicId, $remoteName);
        if ($result['ok']) {
            return null;
        }

        return match ($result['errorCode']) {
            'invalid_system' => 'sysadmin.flash.link_invalid_system',
            'remote_id_required' => 'sysadmin.flash.link_remote_id_required',
            'remote_in_use' => 'sysadmin.flash.link_remote_in_use',
            default => 'flash.error',
        };
    }

    public function findLink(int $tenantId, string $system): ?array
    {
        return $this->db->fetchOne(
            "SELECT * FROM tenant_system_links WHERE tenant_id = :tenant_id AND system = :system LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $tenantId, 'system' => $system]
        ) ?: null;
    }

    /**
     * @return array{ok:bool,errorCode:?string,error:?string,linkId:?int,metadata:bool}
     */
    private function upsertLinkInternal(int $tenantId, string $system, string $remotePublicId, string $remoteName): array
    {
        $result = [
            'ok' => false,
            'errorCode' => null,
            'error' => null,
            'linkId' => null,
            'metadata' => TenantSystemLinks::isMetadataSystem($system),
        ];

        if (!in_array($system, TenantSystemLinks::SYSTEMS, true)) {
            $result['errorCode'] = 'invalid_system';
            return $result;
        }

        if ($remotePublicId === '' || mb_strlen($remotePublicId) > 64) {
            $result['errorCode'] = 'remote_id_required';
            return $result;
        }

        $initialSyncStatus = TenantSystemLinks::isMetadataSystem($system)
            ? TenantSystemLinks::SYNC_METADATA
            : TenantSystemLinks::SYNC_PENDING;

        // uq_tsl_system_remote (system, remote_public_id) is global — refuse to
        // re-point a remote row that already belongs to another tenant.
        $conflict = $this->db->fetchOne(
            "SELECT tenant_id FROM tenant_system_links WHERE system = :system AND remote_public_id = :remote_public_id AND tenant_id != :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['system' => $system, 'remote_public_id' => $remotePublicId, 'tenant_id' => $tenantId]
        );
        if ($conflict) {
            $result['errorCode'] = 'remote_in_use';
            return $result;
        }

        // uq_tsl_tenant_system (tenant_id, system) keeps 1:1 per system — an
        // existing link for this system is updated rather than duplicated.
        $this->db->execute(
            "INSERT INTO tenant_system_links (public_id, tenant_id, system, remote_public_id, remote_name, sync_status, created_at, updated_at) " .
            "VALUES (UUID(), :tenant_id, :system, :remote_public_id, :remote_name, :sync_status, NOW(), NOW()) " .
            "ON DUPLICATE KEY UPDATE remote_public_id = VALUES(remote_public_id), remote_name = VALUES(remote_name), " .
            "sync_status = VALUES(sync_status), last_error = NULL, updated_at = NOW()",
            [
                'tenant_id'        => $tenantId,
                'system'           => $system,
                'remote_public_id' => $remotePublicId,
                'remote_name'      => $remoteName !== '' ? $remoteName : null,
                'sync_status'      => $initialSyncStatus,
            ]
        );

        $link = $this->findLink($tenantId, $system);
        $result['linkId'] = isset($link['id']) ? (int) $link['id'] : null;
        $result['ok'] = $result['linkId'] !== null;
        if (!$result['ok']) {
            $result['errorCode'] = 'link_missing';
        }
        return $result;
    }
}
