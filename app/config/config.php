<?php

/*
 * Modified: prepend directory path of current file, because of this file own different ENV under between Apache and command line.
 * NOTE: please remove this comment.
 */
defined('BASE_PATH') || define('BASE_PATH', getenv('BASE_PATH') ?: realpath(dirname(__FILE__) . '/../..'));
defined('APP_PATH') || define('APP_PATH', BASE_PATH . '/app');

return new \Phalcon\Config\Config([
    'database' => [
        'adapter'     => 'Mysql',
        'host'        => getenv('DB_HOST') ?: 'localhost',
        'username'    => getenv('DB_USERNAME') ?: 'platform-central',
        'password'    => getenv('DB_PASSWORD') ?: '',
        'dbname'      => getenv('DB_NAME') ?: 'platform-central',
        'charset'     => 'utf8',
    ],
    'application' => [
        'apiControllersDir' => APP_PATH . '/controllers/api',
        'controllersDir'    => APP_PATH . '/controllers/',
        'modelsDir'         => APP_PATH . '/models/',
        'helpersDir'        => APP_PATH . '/helpers/',
        'traitsDir'         => APP_PATH . '/traits/',
        'servicesDir'       => APP_PATH . '/services/',
        'viewsDir'          => APP_PATH . '/views/',
        'cacheDir'          => BASE_PATH . '/cache/',
        'baseUri'           => '/',
    ],
    
    // App Name
    'appName' => 'PCentral',
    'appPublicName' => 'Platform Central',
    'appDescription' => 'Platform Central',
    
    // Login Path
    'loginPath' => '/login',
    

    // Site Cookie
    'cookie' => [
        'signKey' => getenv('PLATFORM_COOKIE_SIGN_KEY') ?: '',
    ],

    // SMTP2GO Email Service
    'smtp2go' => [
        'api_key' => getenv('SMTP2GO_API_KEY') ?: '',
        'sender' => getenv('SMTP2GO_SENDER') ?: 'HR ADVWS <hr@advws.com>',
    ],

    // Satellite databases for direct-write tenant sync (Phase 1).
    // Defaults to the same server/credentials as the central database —
    // override SATELLITE_DB_* when satellites live elsewhere. Per-system
    // database names map `tenant_system_links.system` to a remote schema;
    // an empty name means that system is not provisioned yet.
    'satellite_db' => [
        'host'      => getenv('SATELLITE_DB_HOST') ?: (getenv('DB_HOST') ?: 'localhost'),
        'username'  => getenv('SATELLITE_DB_USERNAME') ?: (getenv('DB_USERNAME') ?: 'platform-central'),
        'password'  => getenv('SATELLITE_DB_PASSWORD') !== false ? getenv('SATELLITE_DB_PASSWORD') : (getenv('DB_PASSWORD') ?: ''),
        'charset'   => 'utf8',
        'databases' => [
            'adc'         => getenv('SATELLITE_ADC_DB') ?: 'adc',
            'adapter-crm' => getenv('SATELLITE_ADAPTER_CRM_DB') ?: '',
            'crm'         => getenv('SATELLITE_CRM_DB') ?: 'crm',
            'executive'   => getenv('SATELLITE_EXECUTIVE_DB') ?: 'executive',
            'finance'     => getenv('SATELLITE_FINANCE_DB') ?: '',
            'hr'          => getenv('SATELLITE_HR_DB') ?: 'hr',
            'operations'  => getenv('SATELLITE_OPERATIONS_DB') ?: 'operations',
        ],
        // Public base URL of each satellite, published into tenant_peers so
        // satellites can deep-link into each other's UI. Empty = unknown.
        'urls' => [
            'adc'         => getenv('SATELLITE_ADC_URL') ?: '',
            'adapter-crm' => getenv('SATELLITE_ADAPTER_CRM_URL') ?: '',
            'crm'         => getenv('SATELLITE_CRM_URL') ?: '',
            'executive'   => getenv('SATELLITE_EXECUTIVE_URL') ?: '',
            'finance'     => getenv('SATELLITE_FINANCE_URL') ?: '',
            'hr'          => getenv('SATELLITE_HR_URL') ?: '',
            'operations'  => getenv('SATELLITE_OPERATIONS_URL') ?: '',
        ],
    ],

    'rabbitmq' => [
        'host'     => getenv('RABBITMQ_HOST') ?: 'localhost',
        'port'     => (int) (getenv('RABBITMQ_PORT') ?: 5672),
        'username' => getenv('RABBITMQ_USERNAME') ?: (getenv('RABBITMQ_USER') ?: 'guest'),
        'password' => getenv('RABBITMQ_PASSWORD') ?: 'guest',
        'vhost'    => getenv('RABBITMQ_VHOST') ?: '/',
    ],

    // Keycloak SSO (Phase 2/3 — OIDC login via realm `advws`)
    'keycloak' => [
        'enabled'       => filter_var(getenv('KEYCLOAK_ENABLED') ?: 'false', FILTER_VALIDATE_BOOLEAN),
        'base_url'      => getenv('KEYCLOAK_BASE_URL') ?: 'http://localhost:8080',
        'realm'         => getenv('KEYCLOAK_REALM') ?: 'advws',
        'client_id'     => getenv('KEYCLOAK_CLIENT_ID') ?: 'platform-central',
        'client_secret' => getenv('KEYCLOAK_CLIENT_SECRET') ?: '',
        'redirect_uri'  => getenv('KEYCLOAK_REDIRECT_URI') ?: '',
    ],

    // Zitadel SSO — parallel OIDC provider. When enabled AND fully configured
    // it wins over Keycloak (see OidcProviderFactory); Keycloak stays as the
    // rollback path. `domain` is the full external URL incl. scheme, no path —
    // e.g. https://my-dev-instance-abuont.au1.zitadel.cloud
    'zitadel' => [
        'enabled'       => filter_var(getenv('ZITADEL_ENABLED') ?: 'false', FILTER_VALIDATE_BOOLEAN),
        'domain'        => getenv('ZITADEL_DOMAIN') ?: '',
        'project_id'    => getenv('ZITADEL_PROJECT_ID') ?: '',
        'client_id'     => getenv('ZITADEL_CLIENT_ID') ?: '',
        'client_secret' => getenv('ZITADEL_CLIENT_SECRET') ?: '',
        'redirect_uri'  => getenv('ZITADEL_REDIRECT_URI') ?: '',
    ],

]);
