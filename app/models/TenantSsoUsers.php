<?php

declare(strict_types=1);

use Phalcon\Mvc\Model;

/**
 * Mirror of SSO user assignments provisioned into ZITADEL — one row per
 * (tenant, email, satellite system). See plan 06 D1.
 */
class TenantSsoUsers extends Model
{
    public const TABLE_NAME = 'tenant_sso_users';

    public const SYNC_PENDING = 'pending';
    public const SYNC_SYNCED = 'synced';
    public const SYNC_FAILED = 'failed';

    /** Coarse ZITADEL role keys a tenant assignment may carry. */
    public const ROLES = [
        'super-admin',
        'admin',
        'member',
    ];

    public ?int $id = null;
    public ?string $public_id = null;
    public int $tenant_id;
    public string $email;
    public string $display_name = '';
    public ?string $zitadel_user_id = null;
    public string $system;
    public string $role;
    public string $sync_status = self::SYNC_PENDING;
    public ?string $last_error = null;
    public ?string $invited_at = null;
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

    public static function isValidRole(string $role): bool
    {
        return in_array($role, self::ROLES, true);
    }
}
