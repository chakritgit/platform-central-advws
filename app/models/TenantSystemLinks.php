<?php

declare(strict_types=1);

use Phalcon\Mvc\Model;

class TenantSystemLinks extends Model
{
    public const TABLE_NAME = 'tenant_system_links';

    public const SYNC_PENDING = 'pending';
    public const SYNC_SYNCED = 'synced';
    public const SYNC_FAILED = 'failed';
    public const SYNC_UNLINKED = 'unlinked';
    public const SYNC_METADATA = 'metadata';

    /**
     * Satellite applications provisioned by TenantSyncService.
     */
    public const SATELLITE_SYSTEMS = [
        'adapter-crm',
        'adc',
        'crm',
        'executive',
        'finance',
        'hr',
        'operations',
    ];

    /**
     * Metadata-only links stored centrally but never provisioned as satellite databases.
     */
    public const METADATA_SYSTEMS = [
        'zitadel',
    ];

    /**
     * All systems that may be linked to a central tenant.
     */
    public const SYSTEMS = [
        'adapter-crm',
        'adc',
        'crm',
        'executive',
        'finance',
        'hr',
        'operations',
        'zitadel',
    ];

    public static function isSatelliteSystem(string $system): bool
    {
        return in_array($system, self::SATELLITE_SYSTEMS, true);
    }

    public static function isMetadataSystem(string $system): bool
    {
        return in_array($system, self::METADATA_SYSTEMS, true);
    }

    public ?int $id = null;
    public ?string $public_id = null;
    public int $tenant_id;
    public string $system;
    public string $remote_public_id;
    public ?string $remote_name = null;
    public string $sync_status = self::SYNC_PENDING;
    public ?string $remote_updated_at = null;
    public ?string $last_synced_at = null;
    public ?string $last_error = null;
    public ?string $created_at = null;
    public ?string $updated_at = null;

    public function initialize(): void
    {
        $this->setSource(self::TABLE_NAME);

        $this->belongsTo(
            'tenant_id',
            Tenants::class,
            'id',
            ['alias' => 'Tenant']
        );
    }
}
