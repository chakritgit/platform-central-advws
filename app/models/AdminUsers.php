<?php

declare(strict_types=1);

use Phalcon\Mvc\Model;

class AdminUsers extends Model
{
    public const TABLE_NAME = 'admin_users';

    public const ROLE_SUPER_ADMIN = 'Super Admin';
    public const ROLE_ADMIN = 'Admin';
    public const ROLE_MEMBER = 'Member';

    public const PROVIDER_LOCAL = 'local';
    public const PROVIDER_KEYCLOAK = 'keycloak';
    public const PROVIDER_ZITADEL = 'zitadel';

    public ?int $id = null;
    public string $name;
    public string $email;
    public ?string $password_hash = null;
    public string $auth_provider = self::PROVIDER_LOCAL;
    public ?string $sso_subject = null;
    public string $role = self::ROLE_ADMIN;
    public bool $must_change_password = false;
    public ?string $created_at = null;

    public function initialize(): void
    {
        $this->setSource(self::TABLE_NAME);
    }
}
