<?php

declare(strict_types=1);

/**
 * Thin typed client over the Zitadel Management/Admin/User APIs.
 *
 * This is the Stage 3 provisioning core: it contains only generic Zitadel
 * operations and no fixture-specific logic. Writes are idempotent at the CLI
 * layer through search-before-create composites in this service.
 */
class ZitadelManagementService
{
    private const SATELLITE_PROJECT_FLAGS = ['projectRoleAssertion', 'projectRoleCheck', 'hasProjectCheck'];

    private string $domain;
    private string $servicePat;
    private string $projectOwnerOrgId;
    private CurlService $curl;
    private bool $dryRun = false;

    /** @var array<int,array{method:string,path:string,body:array,orgContext:bool}> */
    private array $plannedCalls = [];

    /**
     * @param object|array $zitadelConfig zitadel config fragment
     */
    public function __construct($zitadelConfig, ?CurlService $curl = null, ?string $servicePat = null)
    {
        $domain = (string) $this->configValue($zitadelConfig, 'domain');
        $baseUrl = (string) $this->configValue($zitadelConfig, 'base_url');
        if ($baseUrl === '') {
            $baseUrl = $domain;
        }
        if ($baseUrl !== '' && !preg_match('#^https?://#i', $baseUrl)) {
            $baseUrl = 'https://' . $baseUrl;
        }

        $this->domain = rtrim($baseUrl, '/');
        $this->projectOwnerOrgId = (string) $this->configValue($zitadelConfig, 'project_owner_org_id');
        if ($this->projectOwnerOrgId === '') {
            $this->projectOwnerOrgId = (string) $this->configValue($zitadelConfig, 'org_id');
        }
        if ($this->projectOwnerOrgId === '') {
            $this->projectOwnerOrgId = getenv('ZITADEL_OWNER_ORG_ID') ?: (getenv('ZITADEL_ORG_ID') ?: '');
        }
        $this->servicePat = $servicePat ?? (getenv('ZITADEL_SERVICE_PAT') ?: '');
        $this->curl = $curl ?? new CurlService();
    }

    /**
     * CLI-friendly constructor used by zitadel:* tasks.
     *
     * @param object|array $zitadelConfig zitadel config fragment
     */
    public static function fromConfig($zitadelConfig, bool $dryRun = false): self
    {
        // Environment overrides the application config so CLI operators can
        // target sandbox/production without editing committed config files.
        $envBaseUrl = getenv('ZITADEL_BASE_URL') ?: (getenv('ZITADEL_DOMAIN') ?: '');
        if ($envBaseUrl !== '') {
            if (is_array($zitadelConfig)) {
                $zitadelConfig['base_url'] = $envBaseUrl;
            } elseif (is_object($zitadelConfig)) {
                $zitadelConfig = clone $zitadelConfig;
                $zitadelConfig->base_url = $envBaseUrl;
            } else {
                $zitadelConfig = ['base_url' => $envBaseUrl];
            }
        }

        $service = new self($zitadelConfig);
        $service->setDryRun($dryRun);
        if ($service->baseUrl() === '') {
            throw new ZitadelApiException('ZITADEL_DOMAIN/ZITADEL_BASE_URL is not configured.', null, 'CONFIG_MISSING');
        }
        if (getenv('ZITADEL_SERVICE_PAT') === false || getenv('ZITADEL_SERVICE_PAT') === '') {
            throw new ZitadelApiException('ZITADEL_SERVICE_PAT is not configured.', null, 'CONFIG_MISSING');
        }
        return $service;
    }

    public function baseUrl(): string
    {
        return $this->domain;
    }

    /**
     * Management v1 APIs are org-scoped. Provisioning generally needs the
     * project-owner org context, not the newly created tenant org context.
     */
    public function setOrgContext(string $orgId): void
    {
        $this->projectOwnerOrgId = $orgId;
    }

    /**
     * Printable write calls suppressed by dry-run. Never includes credentials.
     */
    public function dryRunLog(): array
    {
        $lines = [];
        foreach ($this->plannedCalls as $call) {
            $body = $call['body'] === [] ? '' : ' ' . json_encode($call['body'], JSON_UNESCAPED_SLASHES);
            $org = $call['orgContextId'] !== '' ? ' [org: ' . $call['orgContextId'] . ']' : ' [org: instance]';
            $lines[] = $call['method'] . ' ' . $call['path'] . $body . $org;
        }
        return $lines;
    }

    public function setDryRun(bool $dryRun): void
    {
        $this->dryRun = $dryRun;
    }

    /**
     * Write calls suppressed by dry-run. Safe to print: no Authorization header.
     */
    public function plannedCalls(): array
    {
        return $this->plannedCalls;
    }

    /**
     * Instance-level probe for connectivity plus the two permissions Stage 2
     * depends on: instance org search and instance-wide v2 user search.
     * Permission failures are reported rather than thrown so operators get the
     * complete PAT diagnostic in one run.
     */
    public function probe(): array
    {
        $token = 'zitadel-probe-missing-' . bin2hex(random_bytes(4));
        $result = [
            'reachable' => false,
            'canSearchOrgs' => false,
            'canSearchUsers' => false,
            'errors' => [],
        ];

        try {
            $this->findOrgByName($token);
            $result['reachable'] = true;
            $result['canSearchOrgs'] = true;
        } catch (ZitadelApiException $e) {
            if ($e->getHttpStatus() !== null) {
                $result['reachable'] = true;
            }
            $result['errors'][] = 'org search: ' . $e->getMessage();
        }

        try {
            $this->findUsersByEmail($token . '@example.invalid');
            $result['reachable'] = true;
            $result['canSearchUsers'] = true;
        } catch (ZitadelApiException $e) {
            if ($e->getHttpStatus() !== null) {
                $result['reachable'] = true;
            }
            $result['errors'][] = 'user search: ' . $e->getMessage();
        }

        return $result;
    }

    public function findOrgByName(string $name): ?array
    {
        $rows = $this->pagedSearch('/admin/v1/orgs/_search', [
            'queries' => [[
                'nameQuery' => [
                    'name' => $name,
                    'method' => 'TEXT_QUERY_METHOD_EQUALS',
                ],
            ]],
        ]);

        foreach ($rows as $org) {
            if (($org['name'] ?? null) === $name) {
                return $org;
            }
        }
        return null;
    }

    public function findOrgById(string $id): ?array
    {
        $rows = $this->pagedSearch('/admin/v1/orgs/_search', [
            'queries' => [[
                'idQuery' => ['id' => $id],
            ]],
        ]);

        foreach ($rows as $org) {
            if ((string) ($org['id'] ?? '') === $id) {
                return $org;
            }
        }
        return null;
    }

    public function createOrg(string $name): array
    {
        $response = $this->request('POST', '/management/v1/orgs', [
            'name' => $name,
        ], true);

        if ($this->isDryRunResponse($response)) {
            return ['id' => 'dry-run-org', 'name' => $name, 'dryRun' => true];
        }
        return $response;
    }

    /**
     * @return array{id:string,created:bool,org:array}
     */
    public function ensureOrg(string $name): array
    {
        $existing = $this->findOrgByName($name);
        if ($existing !== null) {
            return [
                'id' => self::orgId($existing),
                'created' => false,
                'org' => $existing,
            ];
        }

        $created = $this->createOrg($name);
        return [
            'id' => self::orgId($created),
            'created' => true,
            'org' => $created,
        ];
    }

    public function findProjectByName(string $name): ?array
    {
        $rows = $this->pagedSearch('/management/v1/projects/_search', [
            'queries' => [[
                'nameQuery' => [
                    'name' => $name,
                    'method' => 'TEXT_QUERY_METHOD_EQUALS',
                ],
            ]],
        ], true);

        foreach ($rows as $project) {
            if (($project['name'] ?? null) === $name) {
                return $project;
            }
        }
        return null;
    }

    public function findProjectById(string $id): ?array
    {
        try {
            $response = $this->request('GET', '/management/v1/projects/' . rawurlencode($id), [], false, true);
        } catch (ZitadelApiException $e) {
            if ($e->getHttpStatus() === 404) {
                return null;
            }
            throw $e;
        }
        $project = isset($response['project']) && is_array($response['project']) ? $response['project'] : $response;
        if ((string) ($project['id'] ?? '') === $id) {
            return $project;
        }
        return null;
    }

    /**
     * Create a resource/internal project (e.g. notification-central). WARNING:
     * never use this for customer-facing satellite projects — satellites
     * require the enforcement flags enabled by createSatelliteProject().
     */
    public function createProject(string $name): array
    {
        $response = $this->request('POST', '/management/v1/projects', [
            'name' => $name,
            'projectRoleAssertion' => false,
            'projectRoleCheck' => false,
            'hasProjectCheck' => false,
        ], true, true);

        if ($this->isDryRunResponse($response)) {
            return ['id' => 'dry-run-project', 'name' => $name, 'dryRun' => true];
        }
        return $response;
    }

    /**
     * Create a customer-facing satellite project with the enforcement flags
     * required by the satellite contract (doc 02 §2.1): roles asserted in
     * tokens, only authorized users may authenticate, and only orgs holding a
     * project grant may use it — tenant subscription enforcement at the IdP
     * boundary. A project created without these flags silently breaks
     * multi-tenancy, which is why this is a separate method rather than a
     * parameter on the permissive default.
     */
    public function createSatelliteProject(string $name): array
    {
        $response = $this->request('POST', '/management/v1/projects', [
            'name' => $name,
            'projectRoleAssertion' => true,
            'projectRoleCheck' => true,
            'hasProjectCheck' => true,
        ], true, true);

        if ($this->isDryRunResponse($response)) {
            return ['id' => 'dry-run-project', 'name' => $name, 'dryRun' => true];
        }
        return $response;
    }

    public function renameProject(string $id, string $newName, array $project): array
    {
        return $this->updateProject($id, $newName, $project);
    }

    /**
     * Enable the satellite enforcement flags on an existing project. The v1
     * update endpoint rewrites the project, so the current name, private
     * labeling setting, and non-targeted flags are read back into the PUT body.
     */
    public function repairSatelliteProjectFlags(string $id, array $project): array
    {
        return $this->updateProject($id, (string) ($project['name'] ?? ''), $project, array_fill_keys(self::SATELLITE_PROJECT_FLAGS, true));
    }

    /**
     * Full-project update shared by rename and flag reconciliation. Boolean
     * response fields may arrive camelCase or snake_case depending on the
     * gateway version; normalized overrides win over the read-back values.
     */
    private function updateProject(string $id, string $newName, array $project, array $flagOverrides = []): array
    {
        if ($newName === '') {
            throw new ZitadelApiException('refusing to update a project without a name — response shape drift', null, 'PROJECT_SHAPE_DRIFT');
        }

        $boolField = static function (string $flag) use ($project, $flagOverrides): bool {
            if (array_key_exists($flag, $flagOverrides)) {
                return (bool) $flagOverrides[$flag];
            }
            return self::projectFlagEnabled($project, $flag);
        };
        $privateLabeling = $project['privateLabelingSetting'] ?? $project['private_labeling_setting'] ?? 'PRIVATE_LABELING_SETTING_UNSPECIFIED';
        $privateLabeling = $this->normalizedEnumValue($privateLabeling, [
            0 => 'PRIVATE_LABELING_SETTING_UNSPECIFIED',
            1 => 'PRIVATE_LABELING_SETTING_ENFORCE_PROJECT_RESOURCE_OWNER_POLICY',
            2 => 'PRIVATE_LABELING_SETTING_ALLOW_LOGIN_USER_RESOURCE_OWNER_POLICY',
        ]);

        return $this->request('PUT', '/management/v1/projects/' . rawurlencode($id), [
            'name' => $newName,
            'projectRoleAssertion' => $boolField('projectRoleAssertion'),
            'projectRoleCheck' => $boolField('projectRoleCheck'),
            'hasProjectCheck' => $boolField('hasProjectCheck'),
            'privateLabelingSetting' => $privateLabeling !== '' ? $privateLabeling : 'PRIVATE_LABELING_SETTING_UNSPECIFIED',
        ], true, true);
    }

    /**
     * Find-or-create a resource/internal project. For customer-facing
     * satellite projects use ensureSatelliteProject() — see createProject().
     */
    public function ensureProject(string $name): array
    {
        $existing = $this->findProjectByName($name);
        if ($existing !== null) {
            return [
                'id' => self::projectId($existing),
                'created' => false,
                'project' => $existing,
            ];
        }

        $created = $this->createProject($name);
        return [
            'id' => self::projectId($created),
            'created' => true,
            'project' => $created,
        ];
    }

    /**
     * Find-or-create a customer-facing satellite project with the doc 02
     * §2.1 enforcement flags. Existing projects are reconciled upward only:
     * missing enforcement flags are enabled, never disabled.
     */
    public function ensureSatelliteProject(string $name): array
    {
        $existing = $this->findProjectByName($name);
        if ($existing !== null) {
            $projectId = self::projectId($existing);
            $flagDrift = self::satelliteProjectFlagDrift($existing);
            $updated = false;
            if ($flagDrift !== []) {
                $this->repairSatelliteProjectFlags($projectId, $existing);
                foreach ($flagDrift as $flag) {
                    $existing[$flag] = true;
                }
                $updated = true;
            }
            return [
                'id' => $projectId,
                'created' => false,
                'updated' => $updated,
                'flagDrift' => $flagDrift,
                'project' => $existing,
            ];
        }

        $created = $this->createSatelliteProject($name);
        return [
            'id' => self::projectId($created),
            'created' => true,
            'updated' => false,
            'flagDrift' => [],
            'project' => $created,
        ];
    }

    public function listApps(string $projectId, ?string $name = null): array
    {
        $body = [
            'query' => ['offset' => '0', 'limit' => 100, 'asc' => true],
        ];
        if ($name !== null && $name !== '') {
            $body['queries'] = [[
                'nameQuery' => [
                    'name' => $name,
                    'method' => 'TEXT_QUERY_METHOD_EQUALS',
                ],
            ]];
        }

        return $this->pagedSearch(
            '/management/v1/projects/' . rawurlencode($projectId) . '/apps/_search',
            $body,
            true
        );
    }

    public function findAppByName(string $projectId, string $name): ?array
    {
        foreach ($this->listApps($projectId, $name) as $app) {
            if (($app['name'] ?? null) === $name) {
                return $app;
            }
        }
        return null;
    }

    public function createNotificationPkceApp(string $projectId, string $name, array $redirectUris, array $postLogoutRedirectUris, array $additionalOrigins = []): array
    {
        $body = ['name' => $name]
            + $this->notificationPkceConfigBody($redirectUris, $postLogoutRedirectUris, $additionalOrigins);

        $response = $this->request(
            'POST',
            '/management/v1/projects/' . rawurlencode($projectId) . '/apps/oidc',
            $body,
            true,
            true
        );

        if ($this->isDryRunResponse($response)) {
            return ['appId' => 'dry-run-app', 'clientId' => 'dry-run-client', 'dryRun' => true];
        }
        return $response;
    }

    public function updateNotificationPkceAppConfig(string $projectId, string $appId, array $redirectUris, array $postLogoutRedirectUris, array $additionalOrigins = []): array
    {
        return $this->request(
            'PUT',
            '/management/v1/projects/' . rawurlencode($projectId) . '/apps/' . rawurlencode($appId) . '/oidc_config',
            $this->notificationPkceConfigBody($redirectUris, $postLogoutRedirectUris, $additionalOrigins),
            true,
            true
        );
    }

    // =====================================================================
    // Project roles and satellite web SSO apps
    // =====================================================================

    public function listProjectRoles(string $projectId): array
    {
        return $this->pagedSearch(
            '/management/v1/projects/' . rawurlencode($projectId) . '/roles/_search',
            ['query' => ['offset' => '0', 'limit' => 100, 'asc' => true]],
            true
        );
    }

    public function addProjectRole(string $projectId, string $roleKey, string $displayName): array
    {
        return $this->request(
            'POST',
            '/management/v1/projects/' . rawurlencode($projectId) . '/roles',
            ['roleKey' => $roleKey, 'displayName' => $displayName],
            true,
            true
        );
    }

    /**
     * Idempotent per-key role ensure. Roles are keyed inside a project and
     * never updated — an existing key is left exactly as-is.
     *
     * @return array<string, array{created: bool}>
     */
    public function ensureProjectRoles(string $projectId, array $roleKeys): array
    {
        $existing = [];
        foreach ($this->listProjectRoles($projectId) as $role) {
            $key = (string) ($role['key'] ?? $role['roleKey'] ?? '');
            if ($key !== '') {
                $existing[$key] = true;
            }
        }

        $result = [];
        foreach ($roleKeys as $roleKey) {
            $roleKey = (string) $roleKey;
            if ($roleKey === '') {
                continue;
            }
            if (isset($existing[$roleKey])) {
                $result[$roleKey] = ['created' => false];
                continue;
            }
            $displayName = trim(ucwords(str_replace(['-', '_'], ' ', $roleKey)));
            $this->addProjectRole($projectId, $roleKey, $displayName !== '' ? $displayName : $roleKey);
            $result[$roleKey] = ['created' => true];
        }
        return $result;
    }

    /**
     * OIDC config for a server-side satellite web app (client-secret BASIC,
     * auth-code flow, role assertions on). When a template config is given
     * (e.g. the validated hr app's live oidcConfig), its non-URI settings are
     * copied verbatim — URIs always come from the arguments.
     */
    public function webSsoConfigBody(array $redirectUris, array $postLogoutRedirectUris, array $additionalOrigins = [], ?array $templateConfig = null): array
    {
        $defaults = [
            'responseTypes' => ['OIDC_RESPONSE_TYPE_CODE'],
            'grantTypes' => ['OIDC_GRANT_TYPE_AUTHORIZATION_CODE'],
            'appType' => 'OIDC_APP_TYPE_WEB',
            'authMethodType' => 'OIDC_AUTH_METHOD_TYPE_BASIC',
            'version' => 'OIDC_VERSION_1_0',
            'devMode' => false,
            'accessTokenType' => 'OIDC_TOKEN_TYPE_BEARER',
            'accessTokenRoleAssertion' => false,
            'idTokenRoleAssertion' => true,
            'idTokenUserinfoAssertion' => true,
            'clockSkew' => '0s',
            'skipNativeAppSuccessPage' => false,
        ];

        $copiable = [
            'responseTypes', 'grantTypes', 'appType', 'authMethodType', 'version',
            'devMode', 'accessTokenType', 'accessTokenRoleAssertion',
            'idTokenRoleAssertion', 'idTokenUserinfoAssertion', 'clockSkew',
        ];
        $body = $defaults;
        if (is_array($templateConfig) && $templateConfig !== []) {
            foreach ($copiable as $key) {
                if (array_key_exists($key, $templateConfig)) {
                    $value = $templateConfig[$key];
                    if (is_string($value) && ctype_digit($value)) {
                        continue; // never copy raw enum ints — keep the named default
                    }
                    $body[$key] = $value;
                }
            }
        }

        $body['redirectUris'] = array_values($redirectUris);
        $body['postLogoutRedirectUris'] = array_values($postLogoutRedirectUris);
        $body['additionalOrigins'] = array_values($additionalOrigins);
        return $body;
    }

    /**
     * Create a server-side satellite web SSO app. The response carries the
     * client secret exactly once — callers must surface it immediately.
     */
    public function createWebSsoApp(string $projectId, string $name, array $redirectUris, array $postLogoutRedirectUris, array $additionalOrigins = [], ?array $templateConfig = null): array
    {
        $body = ['name' => $name]
            + $this->webSsoConfigBody($redirectUris, $postLogoutRedirectUris, $additionalOrigins, $templateConfig);

        $response = $this->request(
            'POST',
            '/management/v1/projects/' . rawurlencode($projectId) . '/apps/oidc',
            $body,
            true,
            true
        );

        if ($this->isDryRunResponse($response)) {
            return ['appId' => 'dry-run-app', 'clientId' => 'dry-run-client', 'dryRun' => true];
        }
        return $response;
    }

    public function isOidcApp(array $app): bool
    {
        return $this->oidcConfig($app) !== [];
    }

    public function notificationPkceConfigDrift(array $app, array $redirectUris, array $postLogoutRedirectUris, array $additionalOrigins = []): array
    {
        $config = $this->oidcConfig($app);
        $expected = $this->notificationPkceConfigBody($redirectUris, $postLogoutRedirectUris, $additionalOrigins);
        $drift = [];

        foreach (['redirectUris', 'responseTypes', 'grantTypes', 'postLogoutRedirectUris', 'additionalOrigins'] as $key) {
            $actualValues = $this->normalizedStringList($config[$key] ?? []);
            $expectedValues = $this->normalizedStringList($expected[$key] ?? []);
            if ($actualValues !== $expectedValues) {
                $drift[$key] = ['expected' => $expectedValues, 'actual' => $actualValues];
            }
        }

        $enumMaps = [
            'appType' => [
                0 => 'OIDC_APP_TYPE_WEB',
                1 => 'OIDC_APP_TYPE_USER_AGENT',
                2 => 'OIDC_APP_TYPE_NATIVE',
            ],
            'authMethodType' => [
                0 => 'OIDC_AUTH_METHOD_TYPE_BASIC',
                1 => 'OIDC_AUTH_METHOD_TYPE_POST',
                2 => 'OIDC_AUTH_METHOD_TYPE_NONE',
                3 => 'OIDC_AUTH_METHOD_TYPE_PRIVATE_KEY_JWT',
            ],
            'accessTokenType' => [
                0 => 'OIDC_TOKEN_TYPE_BEARER',
                1 => 'OIDC_TOKEN_TYPE_JWT',
            ],
        ];
        foreach (['appType', 'authMethodType', 'accessTokenType'] as $key) {
            $actual = $this->normalizedEnumValue($config[$key] ?? null, $enumMaps[$key]);
            $wanted = (string) $expected[$key];
            if ($actual !== $wanted) {
                $drift[$key] = ['expected' => $wanted, 'actual' => $actual];
            }
        }

        foreach (['devMode', 'accessTokenRoleAssertion', 'idTokenRoleAssertion', 'idTokenUserinfoAssertion'] as $key) {
            $actual = (bool) ($config[$key] ?? false);
            $wanted = (bool) $expected[$key];
            if ($actual !== $wanted) {
                $drift[$key] = ['expected' => $wanted, 'actual' => $actual];
            }
        }

        return $drift;
    }

    public function grantProjectToOrg(string $projectId, string $orgId, array $roleKeys): array
    {
        $response = $this->request('POST', '/management/v1/projects/' . rawurlencode($projectId) . '/grants', [
            'grantedOrgId' => $orgId,
            'roleKeys' => array_values($roleKeys),
        ], true, true);

        if ($this->isDryRunResponse($response)) {
            return ['grantId' => 'dry-run-project-grant', 'dryRun' => true];
        }
        return $response;
    }

    public function listProjectGrants(string $projectId): array
    {
        return $this->pagedSearch('/management/v1/projects/' . rawurlencode($projectId) . '/grants/_search', [], true);
    }

    public function findProjectGrant(string $projectId, string $orgId): ?array
    {
        foreach ($this->listProjectGrants($projectId) as $grant) {
            if ((string) ($grant['grantedOrgId'] ?? '') === $orgId) {
                return $grant;
            }
        }
        return null;
    }

    /**
     * Idempotently ensure a project grant. Missing role keys are added as a
     * union; existing extra roles are never removed automatically.
     */
    public function ensureProjectGrant(string $projectId, string $orgId, array $roleKeys): array
    {
        $roleKeys = array_values(array_unique(array_map('strval', $roleKeys)));
        $existing = $this->findProjectGrant($projectId, $orgId);

        if ($existing !== null) {
            $existingRoles = array_values(array_map('strval', $existing['grantedRoleKeys'] ?? $existing['roleKeys'] ?? []));
            $missing = array_values(array_diff($roleKeys, $existingRoles));
            $updated = false;

            if ($missing !== []) {
                $newRoles = array_values(array_unique(array_merge($existingRoles, $roleKeys)));
                $this->updateProjectGrantRoles($projectId, self::projectGrantId($existing), $newRoles);
                $existing['grantedRoleKeys'] = $newRoles;
                $updated = true;
            }

            return $existing + [
                'grantId' => self::projectGrantId($existing),
                'created' => false,
                'updated' => $updated,
                'missingRolesAdded' => $missing,
                'roleDrift' => $missing,
            ];
        }

        $created = $this->grantProjectToOrg($projectId, $orgId, $roleKeys);
        return $created + [
            'grantId' => self::projectGrantId($created),
            'created' => true,
            'updated' => false,
            'grantedOrgId' => $orgId,
            'grantedRoleKeys' => $roleKeys,
            'roleDrift' => [],
        ];
    }

    /**
     * Instance-wide exact email search. This intentionally does not send
     * x-zitadel-orgid: users belong to one home org, and provisioning must be
     * able to find users homed in other tenant orgs to avoid duplicates.
     *
     * @return array<int,array>
     */
    public function findUsersByEmail(string $email): array
    {
        $rows = $this->pagedSearch('/v2/users', [
            'sortingColumn' => 'USER_FIELD_NAME_EMAIL',
            'queries' => [[
                'emailQuery' => [
                    'emailAddress' => $email,
                    'method' => 'TEXT_QUERY_METHOD_EQUALS',
                ],
            ]],
        ]);

        $emailLower = strtolower($email);
        $matches = [];
        foreach ($rows as $row) {
            $rowEmail = $row['human']['email']['email'] ?? $row['email']['email'] ?? $row['email'] ?? null;
            // Rows with a parseable non-matching email are excluded (defense in
            // depth). Rows whose email cannot be parsed are deliberately kept:
            // the server-side exact-match query is authoritative, and dropping
            // them on a response-shape drift would silently break provisioning
            // by making existing users invisible (the worse failure mode).
            if (!is_string($rowEmail) || strtolower($rowEmail) === $emailLower) {
                $matches[] = $row;
            }
        }
        return $matches;
    }

    public function findUserByEmail(string $email): ?array
    {
        $matches = $this->findUsersByEmail($email);
        if (count($matches) > 1) {
            throw new ZitadelApiException(
                "More than one Zitadel user found for email '{$email}'.",
                null,
                'DUPLICATE_USER'
            );
        }
        return $matches[0] ?? null;
    }

    public function createHumanUser(string $username, string $email, string $homeOrgId, ?string $password, ?string $displayName = null): array
    {
        [$givenName, $familyName] = $this->splitDisplayName($displayName ?: $username);
        $body = [
            'username' => $username,
            'organization' => ['orgId' => $homeOrgId],
            'profile' => [
                'givenName' => $givenName,
                'familyName' => $familyName,
            ],
            'email' => [
                'email' => $email,
                'isVerified' => true,
            ],
        ];
        if ($password !== null && $password !== '') {
            $body['password'] = [
                'password' => $password,
                'changeRequired' => false,
            ];
        }

        $response = $this->request('POST', '/v2/users/human', $body, true);
        if ($this->isDryRunResponse($response)) {
            return ['userId' => 'dry-run-user', 'dryRun' => true];
        }
        return $response;
    }

    /**
     * Search-before-create composite. Existing users are never modified in v1;
     * in particular, a password argument is only used at creation time.
     *
     * @return array{userId:string,created:bool,user:array}
     */
    public function ensureUser(string $email, string $displayName, string $homeOrgId, ?string $password): array
    {
        $existing = $this->findUserByEmail($email);
        if ($existing !== null) {
            return [
                'userId' => self::userId($existing),
                'created' => false,
                'user' => $existing,
            ];
        }

        $username = $this->usernameFromEmail($email);
        $created = $this->createHumanUser($username, $email, $homeOrgId, $password, $displayName);
        return [
            'userId' => self::userId($created),
            'created' => true,
            'user' => $created,
        ];
    }

    /**
     * Create a user grant. CRITICAL org-context rule (validated live 2026-12-08):
     * the grant object belongs to the org context it is created in, and the
     * token roles claim keys roles by THAT org — not by the project grant's org.
     * Cross-org tenant access therefore REQUIRES creating the grant in the
     * granting org's context ($grantingOrgId), or every role flattens under the
     * project-owner org and tenant resolution fails.
     */
    public function grantUserRoles(string $userId, string $projectId, ?string $projectGrantId, array $roleKeys, ?string $grantingOrgId = null): array
    {
        $body = [
            'projectId' => $projectId,
            'roleKeys' => array_values($roleKeys),
        ];
        if ($projectGrantId !== null && $projectGrantId !== '') {
            $body['projectGrantId'] = $projectGrantId;
        }

        $response = $this->request('POST', '/management/v1/users/' . rawurlencode($userId) . '/grants', $body, true, true, $grantingOrgId);
        if ($this->isDryRunResponse($response)) {
            return ['userGrantId' => 'dry-run-user-grant', 'dryRun' => true];
        }
        return $response;
    }

    /**
     * List all grants for a user. Filtering beyond the user id is done client
     * side so projectGrantId semantics stay explicit and verifiable.
     */
    public function listUserGrants(string $userId, ?string $projectId = null, ?string $orgContextId = null): array
    {
        $queries = [[
            'userIdQuery' => ['userId' => $userId],
        ]];
        if ($projectId !== null && $projectId !== '') {
            $queries[] = ['projectIdQuery' => ['projectId' => $projectId]];
        }

        return $this->pagedSearch('/management/v1/users/grants/_search', [
            'queries' => $queries,
        ], true, $orgContextId);
    }

    /**
     * Idempotently ensure a user grant. Missing roles are added as a union;
     * existing extra roles are never removed automatically.
     */
    public function ensureUserGrant(string $userId, string $projectId, ?string $projectGrantId, array $roleKeys, ?string $grantingOrgId = null): array
    {
        $roleKeys = array_values(array_unique(array_map('strval', $roleKeys)));
        $expectedGrantId = (string) ($projectGrantId ?? '');
        $existing = null;

        foreach ($this->listUserGrants($userId, null, $grantingOrgId) as $grant) {
            if ((string) ($grant['projectId'] ?? '') !== $projectId) {
                continue;
            }
            $grantProjectGrantId = (string) ($grant['projectGrantId'] ?? '');
            if ($grantProjectGrantId !== $expectedGrantId) {
                continue;
            }
            $existing = $grant;
            break;
        }

        if ($existing !== null) {
            $existingRoles = array_values(array_map('strval', $existing['roleKeys'] ?? []));
            $missing = array_values(array_diff($roleKeys, $existingRoles));
            $updated = false;

            if ($missing !== []) {
                $newRoles = array_values(array_unique(array_merge($existingRoles, $roleKeys)));
                $this->updateUserGrantRoles($userId, self::userGrantId($existing), $newRoles, $grantingOrgId);
                $existing['roleKeys'] = $newRoles;
                $updated = true;
            }

            return $existing + [
                'userGrantId' => self::userGrantId($existing),
                'grantId' => self::userGrantId($existing),
                'created' => false,
                'updated' => $updated,
                'missingRolesAdded' => $missing,
                'roleDrift' => $missing,
            ];
        }

        $created = $this->grantUserRoles($userId, $projectId, $projectGrantId, $roleKeys, $grantingOrgId);
        return $created + [
            'userGrantId' => self::userGrantId($created),
            'grantId' => self::userGrantId($created),
            'created' => true,
            'updated' => false,
            'projectId' => $projectId,
            'projectGrantId' => $projectGrantId,
            'roleKeys' => $roleKeys,
            'roleDrift' => [],
        ];
    }

    /**
     * IDP template read. Without $orgContextId the instance-level admin API
     * is used (templates owned by the instance); with it the org-scoped
     * management API is used (templates owned by that org). Org-owned
     * providers are invisible to the admin endpoint and vice versa, so the
     * caller decides which scope to probe.
     */
    public function getIdpTemplate(string $id, ?string $orgContextId = null): ?array
    {
        $base = ($orgContextId !== null && $orgContextId !== '') ? '/management/v1' : '/admin/v1';
        try {
            $response = $this->request('GET', $base . '/idps/templates/' . rawurlencode($id), [], false, false, $orgContextId);
        } catch (ZitadelApiException $e) {
            if ($e->getHttpStatus() === 404) {
                return null;
            }
            throw $e;
        }
        $idp = $response['idp'] ?? null;
        return is_array($idp) ? $idp : null;
    }

    /**
     * Instance-wide v2 IDP lookup. Requires only an authenticated caller and
     * works for org-owned providers regardless of org context, so it is the
     * owner-discovery mechanism: details.resource_owner names the owning org
     * (or the instance id for instance-level templates). The v2 response is
     * NOT used for updates — the v1 org-scoped read carries the full
     * provider config needed for the read-modify-write cycle.
     */
    public function getIdpV2(string $id): ?array
    {
        try {
            $response = $this->request('GET', '/v2/idps/' . rawurlencode($id));
        } catch (ZitadelApiException $e) {
            if ($e->getHttpStatus() === 404) {
                return null;
            }
            throw $e;
        }
        $idp = $response['idp'] ?? null;
        return is_array($idp) ? $idp : null;
    }

    /**
     * Replace the provider options of a Google IDP template. The PUT
     * rewrites the whole provider config, so name/client id/scopes must be
     * re-sent from the template as read. The client secret is never sent:
     * the API only replaces it when one is provided.
     *
     * Scope follows getIdpTemplate(): instance-level admin API by default,
     * org-scoped management API when $orgContextId is given.
     */
    public function updateGoogleIdpOptions(string $id, string $name, string $clientId, array $scopes, array $providerOptions, ?string $orgContextId = null): array
    {
        $base = ($orgContextId !== null && $orgContextId !== '') ? '/management/v1' : '/admin/v1';
        return $this->request('PUT', $base . '/idps/google/' . rawurlencode($id), [
            'name' => $name,
            'clientId' => $clientId,
            'scopes' => array_values($scopes),
            'providerOptions' => $providerOptions,
        ], true, false, $orgContextId);
    }

    /**
     * Provider options may come back with camelCase or snake_case keys and
     * with enum names or numbers depending on gateway version; normalize into
     * the canonical v1 write shape used by updateGoogleIdpOptions().
     */
    public static function normalizedIdpOptions(array $options): array
    {
        $bool = static function (string $camel, string $snake) use ($options): bool {
            return (bool) ($options[$camel] ?? $options[$snake] ?? false);
        };
        $autoLinking = $options['autoLinking'] ?? $options['auto_linking'] ?? 'AUTO_LINKING_OPTION_UNSPECIFIED';
        $enumMap = [
            0 => 'AUTO_LINKING_OPTION_UNSPECIFIED',
            1 => 'AUTO_LINKING_OPTION_USERNAME',
            2 => 'AUTO_LINKING_OPTION_EMAIL',
        ];
        if (is_int($autoLinking) || (is_string($autoLinking) && ctype_digit($autoLinking))) {
            $autoLinking = $enumMap[(int) $autoLinking] ?? 'AUTO_LINKING_OPTION_UNSPECIFIED';
        }
        $validLinkingOptions = ['AUTO_LINKING_OPTION_UNSPECIFIED', 'AUTO_LINKING_OPTION_USERNAME', 'AUTO_LINKING_OPTION_EMAIL'];
        if (!in_array((string) $autoLinking, $validLinkingOptions, true)) {
            throw new ZitadelApiException(
                "unrecognized autoLinking value '" . var_export($autoLinking, true) . "' from the API — response shape drift; refusing to pass it into a PUT body.",
                null,
                'IDP_OPTIONS_DRIFT'
            );
        }

        return [
            'isLinkingAllowed' => $bool('isLinkingAllowed', 'is_linking_allowed'),
            'isCreationAllowed' => $bool('isCreationAllowed', 'is_creation_allowed'),
            'isAutoCreation' => $bool('isAutoCreation', 'is_auto_creation'),
            'isAutoUpdate' => $bool('isAutoUpdate', 'is_auto_update'),
            'autoLinking' => (string) $autoLinking,
        ];
    }

    /**
     * Read the login policy at instance level (admin API) or — with
     * $orgContextId — the org's custom policy (management API in org
     * context). Returns null when the org has no custom policy and therefore
     * inherits the instance default.
     */
    public function getLoginPolicy(?string $orgContextId = null): ?array
    {
        $base = ($orgContextId !== null && $orgContextId !== '') ? '/management/v1' : '/admin/v1';
        try {
            $response = $this->request('GET', $base . '/policies/login', [], false, false, $orgContextId);
        } catch (ZitadelApiException $e) {
            if ($e->getHttpStatus() === 404) {
                return null;
            }
            throw $e;
        }
        $policy = $response['policy'] ?? null;
        return is_array($policy) ? $policy : $response;
    }

    /**
     * IDP links of the login policy in the given scope. At org level these
     * are the org custom policy's own links; the instance-level links are a
     * separate query (scope inheritance is resolved server-side at runtime,
     * not in these projections).
     *
     * @return array<int,array> rows with idpId/idpName/idpType keys
     */
    public function listLoginPolicyIdpLinks(?string $orgContextId = null): array
    {
        $base = ($orgContextId !== null && $orgContextId !== '') ? '/management/v1' : '/admin/v1';
        return $this->pagedSearch($base . '/policies/login/idps/_search', [], false, $orgContextId);
    }

    /**
     * Link an IDP to the login policy in the given scope. The management
     * (org-level) API additionally requires ownerType declaring whether the
     * IDP is instance-level (IDP_OWNER_TYPE_SYSTEM) or org-owned
     * (IDP_OWNER_TYPE_ORG); the instance-level API has no such field.
     */
    public function addLoginPolicyIdpLink(string $idpId, ?string $orgContextId = null, ?string $ownerType = null): array
    {
        $base = ($orgContextId !== null && $orgContextId !== '') ? '/management/v1' : '/admin/v1';
        $body = ['idpId' => $idpId];
        if ($orgContextId !== null && $orgContextId !== '' && $ownerType !== null) {
            $body['ownerType'] = $ownerType;
        }
        return $this->request('POST', $base . '/policies/login/idps', $body, true, false, $orgContextId);
    }

    /**
     * Remove an IDP link from the login policy in the given scope. Does not
     * touch the IDP template itself nor existing user links.
     */
    public function removeLoginPolicyIdpLink(string $idpId, ?string $orgContextId = null): array
    {
        $base = ($orgContextId !== null && $orgContextId !== '') ? '/management/v1' : '/admin/v1';
        return $this->request('DELETE', $base . '/policies/login/idps/' . rawurlencode($idpId), [], true, false, $orgContextId);
    }

    public static function orgId(array $org): string
    {
        return self::firstString($org, ['id', 'orgId']);
    }

    public static function projectId(array $project): string
    {
        return self::firstString($project, ['id', 'projectId']);
    }

    public static function projectFlagEnabled(array $project, string $flag): bool
    {
        $snake = strtolower((string) preg_replace('/([a-z])([A-Z])/', '$1_$2', $flag));
        $value = $project[$flag] ?? $project[$snake] ?? false;
        if (is_bool($value)) {
            return $value;
        }
        if (is_int($value)) {
            return $value !== 0;
        }
        return filter_var($value, FILTER_VALIDATE_BOOLEAN);
    }

    /**
     * @return string[] camelCase flag names missing from the satellite contract
     */
    public static function satelliteProjectFlagDrift(array $project): array
    {
        $drift = [];
        foreach (self::SATELLITE_PROJECT_FLAGS as $flag) {
            if (!self::projectFlagEnabled($project, $flag)) {
                $drift[] = $flag;
            }
        }
        return $drift;
    }

    public static function projectGrantId(array $grant): string
    {
        return self::firstString($grant, ['grantId', 'projectGrantId', 'id']);
    }

    public static function userId(array $user): string
    {
        return self::firstString($user, ['userId', 'id']);
    }

    public static function userGrantId(array $grant): string
    {
        return self::firstString($grant, ['userGrantId', 'id', 'grantId']);
    }

    private function notificationPkceConfigBody(array $redirectUris, array $postLogoutRedirectUris, array $additionalOrigins): array
    {
        return [
            'redirectUris' => array_values($redirectUris),
            'responseTypes' => ['OIDC_RESPONSE_TYPE_CODE'],
            'grantTypes' => ['OIDC_GRANT_TYPE_AUTHORIZATION_CODE'],
            'appType' => 'OIDC_APP_TYPE_USER_AGENT',
            'authMethodType' => 'OIDC_AUTH_METHOD_TYPE_NONE',
            'postLogoutRedirectUris' => array_values($postLogoutRedirectUris),
            'version' => 'OIDC_VERSION_1_0',
            'devMode' => false,
            'accessTokenType' => 'OIDC_TOKEN_TYPE_JWT',
            'accessTokenRoleAssertion' => true,
            'idTokenRoleAssertion' => false,
            'idTokenUserinfoAssertion' => false,
            'clockSkew' => '0s',
            'additionalOrigins' => array_values($additionalOrigins),
            'skipNativeAppSuccessPage' => false,
        ];
    }

    private function oidcConfig(array $app): array
    {
        $config = $app['oidcConfig'] ?? $app['oidc_config'] ?? null;
        return is_array($config) ? $config : [];
    }

    private function normalizedStringList($values): array
    {
        if (!is_array($values)) {
            $values = $values === null || $values === '' ? [] : [$values];
        }
        $values = array_values(array_unique(array_map('strval', $values)));
        sort($values, SORT_STRING);
        return $values;
    }

    private function normalizedEnumValue($value, array $enumMap): string
    {
        if (is_string($value) && !ctype_digit($value)) {
            return $value;
        }
        if ((is_int($value) || (is_string($value) && ctype_digit($value))) && isset($enumMap[(int) $value])) {
            return $enumMap[(int) $value];
        }
        return $value === null ? '' : (string) $value;
    }

    private function usernameFromEmail(string $email): string
    {
        $local = strtolower((string) strstr($email, '@', true));
        $local = preg_replace('/[^a-z0-9._-]+/', '-', $local) ?: '';
        $local = trim($local, '.-_');
        return $local !== '' ? $local : 'user-' . substr(sha1(strtolower($email)), 0, 10);
    }

    /**
     * @return array{0:string,1:string}
     */
    private function splitDisplayName(string $displayName): array
    {
        $displayName = trim(preg_replace('/\s+/', ' ', $displayName) ?: '');
        if ($displayName === '') {
            return ['Fixture', 'User'];
        }
        $parts = explode(' ', $displayName, 2);
        return [$parts[0], $parts[1] ?? 'User'];
    }

    private function updateProjectGrantRoles(string $projectId, string $projectGrantId, array $roleKeys): array
    {
        return $this->request(
            'PUT',
            '/management/v1/projects/' . rawurlencode($projectId) . '/grants/' . rawurlencode($projectGrantId),
            ['roleKeys' => array_values($roleKeys)],
            true,
            true
        );
    }

    private function updateUserGrantRoles(string $userId, string $userGrantId, array $roleKeys, ?string $grantingOrgId = null): array
    {
        return $this->request(
            'PUT',
            '/management/v1/users/' . rawurlencode($userId) . '/grants/' . rawurlencode($userGrantId),
            ['roleKeys' => array_values($roleKeys)],
            true,
            true,
            $grantingOrgId
        );
    }

    /**
     * Revoke a user grant. The grant belongs to the org context it was created
     * in, so callers must pass the granting org — same rule as grantUserRoles.
     * Deprovisioning enforcement: once the grant is gone the user loses the
     * roles claim for that org and satellites reject them.
     */
    public function deleteUserGrant(string $userId, string $userGrantId, ?string $grantingOrgId = null): void
    {
        $this->request(
            'DELETE',
            '/management/v1/users/' . rawurlencode($userId) . '/grants/' . rawurlencode($userGrantId),
            [],
            true,
            true,
            $grantingOrgId
        );
    }

    /**
     * Trigger the invite mail for a passwordless user — ZITADEL sends the
     * initialization link for the first authentication method (password or
     * IdP, depending on org methods). Creates a fresh invite code every time,
     * invalidating previous ones, so callers must NOT use this as an
     * idempotent no-op: send exactly once per provisioning intent.
     */
    public function sendUserInvite(string $userId, string $applicationName = 'ADVWS'): void
    {
        $this->request(
            'POST',
            '/v2/users/' . rawurlencode($userId) . '/invite_code',
            ['sendCode' => ['applicationName' => $applicationName]],
            true
        );
    }

    /**
     * Execute one API call. Search endpoints are POST but are reads; $write
     * must be true only for mutating calls so --dry-run can suppress them.
     */
    private function request(string $method, string $path, array $body = [], bool $write = false, bool $useProjectOrgContext = false, ?string $orgContextId = null): array
    {
        if ($this->dryRun && $write) {
            $effectiveOrgId = '';
            if ($orgContextId !== null && $orgContextId !== '') {
                $effectiveOrgId = $orgContextId;
            } elseif ($useProjectOrgContext && $this->projectOwnerOrgId !== '') {
                $effectiveOrgId = $this->projectOwnerOrgId;
            }
            $this->plannedCalls[] = [
                'method' => $method,
                'path' => $path,
                'body' => $this->redactSensitive($body),
                'orgContext' => $useProjectOrgContext,
                'orgContextId' => $effectiveOrgId,
            ];
            return ['dryRun' => true];
        }

        if ($this->domain === '') {
            throw new RuntimeException('ZITADEL_DOMAIN is not configured.');
        }
        if ($this->servicePat === '') {
            throw new RuntimeException('ZITADEL_SERVICE_PAT is not configured.');
        }

        $headers = [
            'Authorization' => 'Bearer ' . $this->servicePat,
            'Content-Type' => 'application/json',
            'Accept' => 'application/json',
        ];
        if ($orgContextId !== null && $orgContextId !== '') {
            $headers['x-zitadel-orgid'] = $orgContextId;
        } elseif ($useProjectOrgContext && $this->projectOwnerOrgId !== '') {
            $headers['x-zitadel-orgid'] = $this->projectOwnerOrgId;
        }

        try {
            $result = $this->curl->execute(
                $this->domain . $path,
                $method,
                $headers,
                $body,
                true
            );
        } catch (Throwable $e) {
            throw new ZitadelApiException('Zitadel transport error: ' . $e->getMessage(), null, null, [], $e);
        }

        $status = (int) ($result['http-status'] ?? 0);
        $rawBody = $this->extractBody((string) ($result['response'] ?? ''));
        $decoded = [];
        if (trim($rawBody) !== '') {
            $decoded = json_decode($rawBody, true);
            if (!is_array($decoded)) {
                throw new ZitadelApiException(
                    'Zitadel returned non-JSON response (HTTP ' . $status . ').',
                    $status,
                    null,
                    ['raw' => mb_substr($rawBody, 0, 1000)]
                );
            }
        }

        if ($status >= 400 || (isset($decoded['code'], $decoded['message']) && !isset($decoded['result']))) {
            $zitadelCode = isset($decoded['code']) ? (string) $decoded['code'] : null;
            $message = isset($decoded['message']) ? (string) $decoded['message'] : 'Zitadel API error.';
            throw new ZitadelApiException(
                'Zitadel API error' . ($zitadelCode !== null ? ' ' . $zitadelCode : '') . ': ' . $message,
                $status,
                $zitadelCode,
                $decoded
            );
        }

        return $decoded;
    }

    /**
     * CurlService returns headers and body in one string because it enables
     * CURLOPT_HEADER. The final header/body separator is the one before the
     * JSON response body; redirects, if any, produce earlier separators.
     */
    private function extractBody(string $raw): string
    {
        $pos = strrpos($raw, "\r\n\r\n");
        if ($pos === false) {
            return $raw;
        }
        return substr($raw, $pos + 4);
    }

    private function resultRows(array $response): array
    {
        return isset($response['result']) && is_array($response['result']) ? $response['result'] : [];
    }

    /**
     * Shared paginated search executor. Zitadel search endpoints are POST
     * reads with offset/limit pagination; concatenates all pages so callers
     * never silently truncate at the page size. A hard ceiling guards against
     * runaway loops — hitting it means pathological data or a broken stop
     * condition, both of which warrant operator attention rather than
     * silently incomplete results.
     */
    private function pagedSearch(string $path, array $baseBody, bool $useProjectOrgContext = false, ?string $orgContextId = null, int $limit = 100, int $maxPages = 10): array
    {
        $rows = [];
        $offset = 0;
        for ($page = 0; $page < $maxPages; $page++) {
            $body = $baseBody;
            $body['query'] = array_merge(
                isset($body['query']) && is_array($body['query']) ? $body['query'] : [],
                ['offset' => (string) $offset, 'limit' => $limit, 'asc' => true]
            );
            $response = $this->request('POST', $path, $body, false, $useProjectOrgContext, $orgContextId);
            $pageRows = $this->resultRows($response);
            foreach ($pageRows as $row) {
                $rows[] = $row;
            }
            if (count($pageRows) < $limit) {
                return $rows;
            }
            $offset += $limit;
        }
        throw new ZitadelApiException(
            "Zitadel search pagination exceeded the safety ceiling ({$maxPages} pages x {$limit} rows) for {$path} — refusing to silently truncate results.",
            null,
            'PAGINATION_CEILING'
        );
    }

    private function isDryRunResponse(array $response): bool
    {
        return ($response['dryRun'] ?? false) === true;
    }

    /**
     * Dry-run output is evidence-safe: credentials and one-time passwords are
     * redacted recursively while leaving request shape visible.
     */
    private function redactSensitive(array $body): array
    {
        foreach ($body as $key => $value) {
            if (is_array($value)) {
                $body[$key] = $this->redactSensitive($value);
                continue;
            }
            if (in_array(strtolower((string) $key), ['password', 'clientsecret', 'client_secret', 'token', 'pat'], true)) {
                $body[$key] = '<redacted>';
            }
        }
        return $body;
    }

    private function configValue($config, string $key): string
    {
        if (is_array($config)) {
            return isset($config[$key]) ? (string) $config[$key] : '';
        }
        if (is_object($config)) {
            return isset($config->{$key}) ? (string) $config->{$key} : '';
        }
        return '';
    }

    private static function firstString(array $row, array $keys): string
    {
        foreach ($keys as $key) {
            if (isset($row[$key]) && (string) $row[$key] !== '') {
                return (string) $row[$key];
            }
        }
        return '';
    }
}
