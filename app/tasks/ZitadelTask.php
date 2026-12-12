<?php

declare(strict_types=1);

use Phalcon\Cli\Task;

/**
 * Zitadel Management API automation — thin CLI wrapper over
 * ZitadelManagementService (the Stage 3 core service). See
 * resource/ZitadelIntegration/Plan/04-Stage2-Validation-Automation-Plan.md.
 *
 * Usage:
 *   php app/console.php zitadel probe
 *   php app/console.php zitadel ensureOrg <name> [--dry-run] [--yes]
 *   php app/console.php zitadel grantProject <projectName> <orgId> <role1,role2>
 *   php app/console.php zitadel ensureUser <email> <homeOrgId> [--password=…] [--name=…]
 *   php app/console.php zitadel grantUser <email> <projectName> <orgId> <role>
 *   php app/console.php zitadel userGrants <email>
 *
 * Credentials: ZITADEL_SERVICE_PAT + ZITADEL_BASE_URL (or ZITADEL_DOMAIN) from
 * the environment. As a convenience for local runs, missing values are loaded
 * from the git-ignored resource/ZitadelIntegration/provision/.env — never from
 * anywhere committed.
 *
 * Safety rails (plan §3): write commands against non-local instances require
 * --yes; --dry-run executes reads for real but records writes without sending
 * them. There are no destructive operations in v1.
 */
class ZitadelTask extends Task
{
    private const LOCAL_HOSTS = ['localhost', '127.0.0.1', 'host.docker.internal'];

    /**
     * Per-process memoization for resolveIdpOwnership(): a login policy can
     * link the same IDP in several scopes, and ownership does not change
     * within one command run. Avoids N+1 template/v2 probes per link.
     *
     * @var array<string, array{scope:string,ownerOrgId:string,label:string,warnings:string[]}>
     */
    private array $idpOwnershipCache = [];

    public function initialize(): void
    {
        // CLI boundary for typed Zitadel API failures: render the transported
        // Zitadel message as an operator error instead of a PHP stack trace.
        set_exception_handler(static function (\Throwable $e): void {
            if ($e instanceof ZitadelApiException) {
                fwrite(STDERR, 'ERROR ' . $e->getMessage() . "\n");
            } else {
                fwrite(STDERR, 'ERROR unexpected ' . get_class($e) . ': ' . $e->getMessage() . "\n");
            }
            exit(1);
        });
    }

    public function mainAction(): void
    {
        echo "Zitadel provisioning automation. Commands:\n";
        echo "  probe                                        connectivity + PAT scope check\n";
        echo "  ensureOrg <name>                             find-or-create org\n";
        echo "  grantProject <project> <orgId> <roles,csv>   grant project to org\n";
        echo "  ensureProject <name>                          find-or-create resource/internal project\n";
        echo "  ensureSatelliteProject <name>                 find-or-create/reconcile satellite project (enforcement flags ON)\n";
        echo "  projectInfo <project>                         inspect a project by id or exact name\n";
        echo "  renameProject <project> <newName>             rename a project, preserving its id/settings\n";
        echo "  ensureNotificationApp <project> <name> <redirectUri> <postLogoutUri>\n";
        echo "                                                find-or-create public PKCE notification app\n";
        echo "  ensureUser <email> <homeOrgId>               find-or-create human user\n";
        echo "  grantUser <email> <project> <orgId> <role>   assign role via org's project grant\n";
        echo "  userGrants <email>                           list a user's grants as JSON\n";
        echo "  configureGoogleIdp <idpId>                   enable IDP lazy linking (autoLinking=email)\n";
        echo "  loginPolicy [--org=<orgId>]                  inspect login policy IDP links (read-only)\n";
        echo "  loginPolicyLink <idpId> [--org=<orgId>]      link IDP into a login policy\n";
        echo "  loginPolicyUnlink <idpId> [--org=<orgId>]    remove IDP link from a login policy\n";
        echo "  linkTenantOrg <tenantId> <orgId> [orgName]   central zitadel link + replication\n";
        echo "  onboardTenant <tenantId>                     Stage 3: org + link + project grants\n";
        echo "  addSsoUser <tenantId> <email> --role=sys:role [--name=…]  provision SSO user\n";
        echo "  removeSsoUser <tenantId> <email> [--system=…]  revoke grants + converge removal\n";
        echo "  ssoUsers <tenantId>                          list mirrored SSO assignments\n";
        echo "  retrySsoUser <rowId>                         re-run convergence for one mirror row\n";
        echo "  bulkProvisionCrmUsers [--tenant=N] [--limit=N]  silent bulk migration of CRM password users\n";
        echo "  invitePending [--tenant=N] [--system=crm]    send ZITADEL invites to silently-provisioned users\n";
        echo "  provisionFixture <file.json>                 composite Stage 2 fixture setup\n";
        echo "  verifyFixture <file.json>                    automated matrix checks (PASS/FAIL)\n";
        echo "Flags: --dry-run  --yes  --password=…  --name=…\n";
    }

    // =====================================================================
    // probe — read-only, no --yes needed
    // =====================================================================

    public function probeAction(): void
    {
        $service = $this->makeService(false);
        echo "probing {$service->baseUrl()} ...\n";

        $result = $service->probe();

        echo 'RESULT reachable=' . $this->bool($result['reachable']) . "\n";
        echo 'RESULT can_search_orgs_instance_level=' . $this->bool($result['canSearchOrgs']) . "\n";
        echo 'RESULT can_search_users_instance_wide=' . $this->bool($result['canSearchUsers']) . "\n";
        foreach ($result['errors'] as $error) {
            echo "ERROR {$error}\n";
        }

        if (!$result['canSearchOrgs']) {
            echo "\nThe PAT cannot search orgs at instance level. Cross-org provisioning\n";
            echo "requires instance scope (IAM_OWNER or equivalent) — see plan §5 open questions.\n";
        }
        if ($result['canSearchOrgs'] && !$result['canSearchUsers']) {
            echo "\nOrg search works but instance-wide user search (/v2/users) does not.\n";
            echo "The home-org model (plan §1.1a) depends on it — do not proceed to user operations.\n";
        }
    }

    // =====================================================================
    // Org + project grant commands
    // =====================================================================

    public function ensureOrgAction(): void
    {
        [$name] = $this->requireArgs(['org-name']);
        $service = $this->makeService(true);

        $result = $service->ensureOrg($name);
        $this->printDryRunLog($service);

        echo 'RESULT org_id=' . $result['id'] . ' created=' . $this->bool($result['created']) . "\n";
    }

    public function grantProjectAction(): void
    {
        [$projectName, $orgId, $rolesCsv] = $this->requireArgs(['project-name', 'org-id', 'roles-csv']);
        $roles = array_values(array_filter(array_map('trim', explode(',', $rolesCsv))));
        if ($roles === []) {
            $this->fail('roles-csv must contain at least one role');
        }
        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $project = $service->findProjectByName($projectName);
        if ($project === null) {
            $this->fail("project '{$projectName}' not found");
        }
        $projectId = (string) $project['id'];
        echo "project '{$projectName}' id: {$projectId}\n";

        $result = $service->ensureProjectGrant($projectId, $orgId, $roles);
        $this->printDryRunLog($service);

        echo 'RESULT project_grant_id=' . $result['grantId'] . ' created=' . $this->bool($result['created']) . "\n";
        $this->printRoleDrift($result);
    }

    public function ensureProjectAction(): void
    {
        [$name] = $this->requireArgs(['project-name']);
        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $result = $service->ensureProject($name);
        $this->printDryRunLog($service);

        echo 'RESULT project_id=' . $result['id'] . ' created=' . $this->bool($result['created']) . "\n";
    }

    /**
     * Find-or-create a customer-facing satellite project with the doc 02 §2.1
     * enforcement flags (role assertion, authorized-users-only, granted-orgs-
     * only). Existing projects are reconciled upward to the same contract.
     * Use this — never ensureProject — for satellite projects.
     */
    public function ensureSatelliteProjectAction(): void
    {
        [$name] = $this->requireArgs(['project-name']);
        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $result = $service->ensureSatelliteProject($name);
        $this->printDryRunLog($service);

        echo 'RESULT project_id=' . $result['id'] . ' created=' . $this->bool($result['created']) . ' updated=' . $this->bool((bool) ($result['updated'] ?? false)) . "\n";
        if (($result['flagDrift'] ?? []) !== []) {
            echo 'RESULT project_flags_reconciled=' . implode(',', $result['flagDrift']) . "\n";
        }
        if ($result['created'] && !isset($this->flags()['dry-run'])) {
            echo "NOTE verify in Console that role assertion, authorized-users-only, and granted-orgs-only checks are ON.\n";
        }
    }

    public function projectInfoAction(): void
    {
        [$projectRef] = $this->requireArgs(['project-id-or-name']);
        $service = $this->makeService(false);
        $this->applyOwnerOrgContext($service);

        $project = $this->findProjectByRef($service, $projectRef);
        if ($project === null) {
            $this->fail("project '{$projectRef}' not found in the owner org context");
        }

        echo json_encode($project, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
        echo 'RESULT project_id=' . ZitadelManagementService::projectId($project) . ' name=' . (string) ($project['name'] ?? '') . "\n";
    }

    public function renameProjectAction(): void
    {
        [$projectRef, $newName] = $this->requireArgs(['project-id-or-name', 'new-name']);
        $newName = trim($newName);
        if ($newName === '') {
            $this->fail('new-name must not be empty');
        }

        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $project = $this->findProjectByRef($service, $projectRef);
        if ($project === null) {
            $this->fail("project '{$projectRef}' not found in the owner org context");
        }
        $projectId = ZitadelManagementService::projectId($project);
        $currentName = (string) ($project['name'] ?? '');

        if ($currentName === $newName) {
            echo 'RESULT project_id=' . $projectId . " renamed=false reason=already-named new_name=" . json_encode($newName) . "\n";
            return;
        }

        $existingTarget = $service->findProjectByName($newName);
        if ($existingTarget !== null && ZitadelManagementService::projectId($existingTarget) !== $projectId) {
            $this->fail("cannot rename project {$projectId} to '{$newName}': a different project with that name already exists (id " . ZitadelManagementService::projectId($existingTarget) . ')');
        }

        $service->renameProject($projectId, $newName, $project);
        $this->printDryRunLog($service);

        echo 'RESULT project_id=' . $projectId . ' renamed=true old_name=' . json_encode($currentName) . ' new_name=' . json_encode($newName) . "\n";
    }

    public function ensureNotificationAppAction(): void
    {
        [$projectRef, $name, $redirectUri, $postLogoutUri] = $this->requireArgs([
            'project-id-or-name',
            'app-name',
            'redirect-uri',
            'post-logout-uri',
        ]);
        foreach ([$redirectUri, $postLogoutUri] as $uri) {
            if (!preg_match('#^https?://#i', $uri)) {
                $this->fail("notification app URIs must be absolute http(s) URIs; got '{$uri}'");
            }
        }

        $flags = $this->flags();
        $additionalOrigins = [];
        if (isset($flags['additional-origins']) && is_string($flags['additional-origins'])) {
            $additionalOrigins = array_values(array_filter(array_map('trim', explode(',', $flags['additional-origins']))));
        }
        foreach ($additionalOrigins as $origin) {
            if (!preg_match('#^https?://[^/]+$#i', $origin)) {
                $this->fail("additional origins must be scheme://host[:port] without a path; got '{$origin}'");
            }
        }

        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $project = $this->findProjectByRef($service, $projectRef);
        if ($project === null) {
            $this->fail("project '{$projectRef}' not found in the owner org context");
        }
        $projectId = ZitadelManagementService::projectId($project);
        echo "project '{$projectRef}' id: {$projectId}\n";

        $redirectUris = [$redirectUri];
        $postLogoutRedirectUris = [$postLogoutUri];
        $app = $service->findAppByName($projectId, $name);
        $updated = false;

        if ($app === null) {
            $created = $service->createNotificationPkceApp($projectId, $name, $redirectUris, $postLogoutRedirectUris, $additionalOrigins);
            $this->printDryRunLog($service);
            $appId = (string) ($created['appId'] ?? $created['app_id'] ?? '');
            $clientId = (string) ($created['clientId'] ?? $created['client_id'] ?? '');
            echo 'RESULT app_id=' . $appId . ' client_id=' . $clientId . " created=true updated=false\n";
            return;
        }

        if (!$service->isOidcApp($app)) {
            $this->fail("application '{$name}' already exists in project {$projectId} but is not an OIDC application");
        }

        $appId = (string) ($app['id'] ?? $app['appId'] ?? $app['app_id'] ?? '');
        $config = $app['oidcConfig'] ?? $app['oidc_config'] ?? [];
        $clientId = (string) ($config['clientId'] ?? $config['client_id'] ?? '');
        $drift = $service->notificationPkceConfigDrift($app, $redirectUris, $postLogoutRedirectUris, $additionalOrigins);

        if ($drift !== []) {
            echo "WARN existing OIDC app configuration differs from the Notification Hub PKCE contract:\n";
            foreach ($drift as $field => $change) {
                echo '  ' . $field . ': expected=' . json_encode($change['expected'], JSON_UNESCAPED_SLASHES)
                    . ' actual=' . json_encode($change['actual'], JSON_UNESCAPED_SLASHES) . "\n";
            }
            if (!isset($flags['reconcile'])) {
                $this->fail("existing application '{$name}' has configuration drift; inspect it manually or re-run with --reconcile --yes to replace the non-secret OIDC config");
            }
            $service->updateNotificationPkceAppConfig($projectId, $appId, $redirectUris, $postLogoutRedirectUris, $additionalOrigins);
            $updated = true;
        }

        $this->printDryRunLog($service);
        echo 'RESULT app_id=' . $appId . ' client_id=' . $clientId . ' created=false updated=' . $this->bool($updated) . "\n";
    }

    /**
     * Provision a new satellite's ZITADEL-side production objects end-to-end:
     * project (with the doc 02 §2.1 enforcement flags), the coarse role set,
     * and a server-side web SSO app whose non-URI OIDC settings are mirrored
     * from the validated template satellite's live app.
     *
     * Usage: php app/console.php zitadel provisionSatellite <system> <domain> [--template=hr] [--callback-path=/api/sso/callback] [--dry-run|--yes]
     * Example: php app/console.php zitadel provisionSatellite crm crm.advws.com --dry-run
     */
    public function provisionSatelliteAction(): void
    {
        [$system, $domain] = $this->requireArgs(['system', 'satellite-domain']);
        if (!preg_match('/^[a-z0-9-]+$/', $system)) {
            $this->fail("system must be a lowercase slug; got '{$system}'");
        }
        if (!preg_match('/^[a-z0-9.-]+\.[a-z]{2,}$/', $domain)) {
            $this->fail("domain must be a bare host like crm.advws.com; got '{$domain}'");
        }

        $flags = $this->flags();
        $templateSystem = isset($flags['template']) && is_string($flags['template']) ? $flags['template'] : 'hr';

        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        // 1. project with the satellite enforcement flags
        $project = $service->ensureSatelliteProject($system);
        $projectId = (string) $project['id'];
        echo "project '{$system}' id: {$projectId} created=" . $this->bool((bool) $project['created']) . "\n";
        if (($project['flagDrift'] ?? []) !== []) {
            echo '  enforcement flags reconciled: ' . implode(',', $project['flagDrift']) . "\n";
        }

        // 2. coarse role set (doc 02 §2.2)
        $roles = $service->ensureProjectRoles($projectId, ['super-admin', 'admin', 'member']);
        foreach ($roles as $roleKey => $info) {
            echo "  role {$roleKey} created=" . $this->bool((bool) $info['created']) . "\n";
        }

        // 3. template OIDC config from the validated template satellite's app
        $templateConfig = null;
        $templateProject = $service->findProjectByName($templateSystem);
        if ($templateProject !== null) {
            $templateProjectId = ZitadelManagementService::projectId($templateProject);
            foreach ($service->listApps($templateProjectId) as $tplApp) {
                if (!$service->isOidcApp($tplApp)) {
                    continue;
                }
                $cfg = $tplApp['oidcConfig'] ?? $tplApp['oidc_config'] ?? [];
                if (is_array($cfg) && $cfg !== []) {
                    $templateConfig = $cfg;
                    echo "template config: app '" . ($tplApp['name'] ?? '?') . "' in project '{$templateSystem}'\n";
                    break;
                }
            }
        }
        if ($templateConfig === null) {
            echo "WARN no readable OIDC app in template project '{$templateSystem}' — falling back to built-in web SSO defaults\n";
        }

        // 4. find-or-create the satellite web app — the client secret prints
        //    exactly once, at creation. CRM/Executive ingress proxies only
        //    /api/* to PHP, so their callbacks cannot use the contract's
        //    top-level /sso/callback path (CRM production defect 2026-12-09).
        $callbackPath = isset($flags['callback-path']) && is_string($flags['callback-path'])
            ? trim($flags['callback-path'])
            : $this->defaultSatelliteCallbackPath($system);
        if (!preg_match('#^/[A-Za-z0-9/_-]+$#', $callbackPath)) {
            $this->fail("callback path must be an absolute URL path without query/fragment; got '{$callbackPath}'");
        }
        $redirectUris = ["https://{$domain}{$callbackPath}"];
        $postLogoutRedirectUris = ["https://{$domain}/"];
        $app = $service->findAppByName($projectId, $domain);

        if ($app !== null) {
            $appId = (string) ($app['id'] ?? $app['appId'] ?? $app['app_id'] ?? '');
            $config = $app['oidcConfig'] ?? $app['oidc_config'] ?? [];
            $clientId = (string) ($config['clientId'] ?? $config['client_id'] ?? '');
            echo "app '{$domain}' id: {$appId} client_id={$clientId} created=false\n";
            echo "NOTE app already exists — no secret reprint; rotate in Console if lost. Verify its config matches the template manually.\n";
        } else {
            $created = $service->createWebSsoApp($projectId, $domain, $redirectUris, $postLogoutRedirectUris, [], $templateConfig);
            $appId = (string) ($created['appId'] ?? $created['app_id'] ?? '');
            $clientId = (string) ($created['clientId'] ?? $created['client_id'] ?? '');
            $clientSecret = (string) ($created['clientSecret'] ?? $created['client_secret'] ?? '');
            echo "app '{$domain}' id: {$appId} created=true\n";
            if ($clientSecret !== '') {
                echo "CLIENT_ID={$clientId}\n";
                echo "CLIENT_SECRET={$clientSecret}\n";
                echo "NOTE the client secret prints exactly once — store it in the satellite's secret manager now.\n";
            }
        }

        $this->printDryRunLog($service);
        echo 'RESULT project_id=' . $projectId . "\n";
        echo 'RESULT satellite=' . $system . ' domain=' . $domain . "\n";
    }

    /**
     * Satellites whose production ingress forwards only /api/* to PHP must
     * register the OIDC callback below /api; otherwise the SPA fallback serves
     * the callback and the authorization response never reaches Phalcon.
     */
    private function defaultSatelliteCallbackPath(string $system): string
    {
        return in_array($system, ['crm', 'executive'], true) ? '/api/sso/callback' : '/sso/callback';
    }

    // =====================================================================
    // User commands
    // =====================================================================

    public function ensureUserAction(): void
    {
        [$email, $homeOrgId] = $this->requireArgs(['email', 'home-org-id']);
        $flags = $this->flags();
        $password = $flags['password'] ?? null;
        $name = $flags['name'] ?? $email;
        $service = $this->makeService(true);

        $result = $service->ensureUser($email, $name, $homeOrgId, $password);
        $this->printDryRunLog($service);

        echo 'RESULT user_id=' . $result['userId'] . ' created=' . $this->bool($result['created']) . "\n";
        if ($result['created'] && !isset($flags['dry-run']) && $password === null) {
            echo "NOTE no password set — the user must complete the invite/initialization flow\n";
        }
    }

    public function grantUserAction(): void
    {
        [$email, $projectName, $orgId, $role] = $this->requireArgs(['email', 'project-name', 'org-id', 'role']);
        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $user = $service->findUserByEmail($email);
        if ($user === null) {
            $this->fail("user '{$email}' not found instance-wide — create with ensureUser first");
        }
        $userId = (string) ($user['userId'] ?? $user['id']);

        $project = $service->findProjectByName($projectName);
        if ($project === null) {
            $this->fail("project '{$projectName}' not found");
        }
        $projectId = (string) $project['id'];

        // Resolve the org's project grant — the user grant MUST reference it,
        // otherwise the role lands on the owning org's scope instead of the
        // tenant org's (the documented Option B caveat).
        $projectGrantId = null;
        foreach ($service->listProjectGrants($projectId) as $grant) {
            if ((string) ($grant['grantedOrgId'] ?? $grant['orgId'] ?? '') === $orgId) {
                $projectGrantId = (string) ($grant['grantId'] ?? $grant['id'] ?? '');
                break;
            }
        }
        if ($projectGrantId === null || $projectGrantId === '') {
            $this->fail("org {$orgId} holds no grant of project '{$projectName}' — run grantProject first");
        }
        echo "project grant for org {$orgId}: {$projectGrantId}\n";

        // The grant MUST be created in the granting org's context — the token
        // roles claim keys roles by the user grant's owning org, so creating in
        // the project-owner org flattens all roles under advws (root cause of
        // the 2026-12-08 no_tenant_access failure).
        $result = $service->ensureUserGrant($userId, $projectId, $projectGrantId, [$role], $orgId);
        $this->printDryRunLog($service);

        echo 'RESULT user_grant_id=' . $result['grantId'] . ' created=' . $this->bool($result['created']) . "\n";
        $this->printRoleDrift($result);
    }

    public function userGrantsAction(): void
    {
        [$email] = $this->requireArgs(['email']);
        $service = $this->makeService(false);
        // The user-grants search is org-scoped: grants relating advws-owned
        // projects are only visible inside the owner org's context. Without it
        // the search silently returns empty (verified live 2026-12-08).
        $this->applyOwnerOrgContext($service);

        $user = $service->findUserByEmail($email);
        if ($user === null) {
            $this->fail("user '{$email}' not found instance-wide");
        }
        $userId = (string) ($user['userId'] ?? $user['id']);
        echo "user id: {$userId}\n";

        $grants = $service->listUserGrants($userId);
        echo json_encode($grants, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
        echo 'RESULT grant_count=' . count($grants) . "\n";
    }

    // =====================================================================
    // configureGoogleIdp — instance-level Google IDP template options
    // =====================================================================

    /**
     * Read-modify-write the provider options of the instance-level Google IDP
     * template. The default action is exactly one change: autoLinking=EMAIL
     * (lazy account linking by verified email). Every other option is
     * preserved as-is unless an explicit override flag is passed — creation
     * policy is a separate operator decision.
     *
     * Usage:
     *   php app/console.php zitadel configureGoogleIdp <idpId> [--org=<owningOrgId>] [--auto-linking=email|username|off]
     *       [--manual-linking|--no-manual-linking] [--manual-creation|--no-manual-creation]
     *       [--auto-creation|--no-auto-creation] [--auto-update|--no-auto-update]
     *       [--client-id=…] [--scopes=a,b,c] [--dry-run] [--yes]
     *
     * Invite-only hardening (only pre-provisioned users can ever enter):
     *   php app/console.php zitadel configureGoogleIdp <idpId> --no-manual-creation --no-auto-creation --yes
     *
     * Scope resolution: the instance-level admin API is probed first. If the
     * template is not found there it is org-owned (org-owned providers are
     * invisible to the instance endpoint); pass --org=<owningOrgId> to use the
     * org-scoped management API — typically the org in whose login flow the
     * provider appears.
     */
    public function configureGoogleIdpAction(): void
    {
        [$idpId] = $this->requireArgs(['idp-id']);
        $flags = $this->flags();
        $service = $this->makeService(true);
        // No applyOwnerOrgContext: instance-level IDP endpoints must not carry
        // the x-zitadel-orgid header; org-level calls pass the owning org
        // explicitly per request instead.

        $orgContextId = isset($flags['org']) && is_string($flags['org']) ? trim($flags['org']) : '';
        $scope = 'instance';
        $idp = $service->getIdpTemplate($idpId);
        if ($idp === null && $orgContextId === '') {
            // Org-owned providers are invisible to the instance endpoint.
            // The v2 API is instance-wide and reveals the owning org in
            // details.resource_owner, so the operator does not have to guess it.
            $v2 = $service->getIdpV2($idpId);
            $owner = '';
            if ($v2 !== null) {
                $details = isset($v2['details']) && is_array($v2['details']) ? $v2['details'] : [];
                $owner = (string) ($details['resourceOwner'] ?? $details['resource_owner'] ?? '');
            }
            if ($owner !== '') {
                echo "template is not instance-level; v2 owner discovery: resource_owner={$owner}\n";
                $orgContextId = $owner;
            }
        }
        if ($idp === null && $orgContextId !== '') {
            $idp = $service->getIdpTemplate($idpId, $orgContextId);
            if ($idp !== null) {
                $scope = 'org';
            }
        }
        if ($idp === null) {
            $hint = $orgContextId === ''
                ? ' — check the id in Console; org-owned providers need owner discovery to succeed'
                : " in either instance scope or org {$orgContextId} — pass --org=<owningOrgId> to override discovery";
            $this->fail("IDP template {$idpId} not found{$hint}");
        }
        if ($scope === 'instance' && $orgContextId !== '') {
            echo "note: template found at instance level — ignoring --org (instance config wins)\n";
            $orgContextId = '';
        }
        echo "scope: {$scope}" . ($scope === 'org' ? " (org {$orgContextId})" : '') . "\n";
        $type = (string) ($idp['type'] ?? '');
        if ($type !== 'PROVIDER_TYPE_GOOGLE' && $type !== '10') {
            $this->fail("IDP template {$idpId} is type '{$type}', not PROVIDER_TYPE_GOOGLE — refusing to update it as a Google provider");
        }

        $config = isset($idp['config']) && is_array($idp['config']) ? $idp['config'] : [];
        $google = isset($config['google']) && is_array($config['google']) ? $config['google'] : [];
        $name = (string) ($idp['name'] ?? '') !== '' ? (string) $idp['name'] : 'Google';

        $clientId = (string) ($google['clientId'] ?? $google['client_id'] ?? '');
        if (isset($flags['client-id']) && is_string($flags['client-id'])) {
            $clientId = $flags['client-id'];
        }
        if ($clientId === '') {
            $this->fail('could not read the existing Google client id from the template — pass it explicitly with --client-id=… (the PUT replaces the whole provider config, so it must be re-sent)');
        }

        $scopes = $google['scopes'] ?? [];
        if (!is_array($scopes)) {
            $scopes = [];
        }
        if (isset($flags['scopes']) && is_string($flags['scopes'])) {
            $scopes = array_values(array_filter(array_map('trim', explode(',', $flags['scopes']))));
        }
        if ($scopes === []) {
            $this->fail('could not read the existing Google scopes from the template — pass them explicitly with --scopes=openid,profile,email');
        }

        $current = ZitadelManagementService::normalizedIdpOptions(
            isset($config['options']) && is_array($config['options']) ? $config['options'] : []
        );

        $autoLinkingInput = strtolower(trim((string) ($flags['auto-linking'] ?? 'email')));
        $autoLinkingMap = [
            'off' => 'AUTO_LINKING_OPTION_UNSPECIFIED',
            'disabled' => 'AUTO_LINKING_OPTION_UNSPECIFIED',
            'unspecified' => 'AUTO_LINKING_OPTION_UNSPECIFIED',
            'auto_linking_option_unspecified' => 'AUTO_LINKING_OPTION_UNSPECIFIED',
            'email' => 'AUTO_LINKING_OPTION_EMAIL',
            'auto_linking_option_email' => 'AUTO_LINKING_OPTION_EMAIL',
            'username' => 'AUTO_LINKING_OPTION_USERNAME',
            'auto_linking_option_username' => 'AUTO_LINKING_OPTION_USERNAME',
        ];
        if (!isset($autoLinkingMap[$autoLinkingInput])) {
            $this->fail("--auto-linking must be one of email|username|off; got '{$autoLinkingInput}'");
        }

        $target = [
            'isLinkingAllowed' => $this->boolOverride($flags, 'manual-linking', $current['isLinkingAllowed']),
            'isCreationAllowed' => $this->boolOverride($flags, 'manual-creation', $current['isCreationAllowed']),
            'isAutoCreation' => $this->boolOverride($flags, 'auto-creation', $current['isAutoCreation']),
            'isAutoUpdate' => $this->boolOverride($flags, 'auto-update', $current['isAutoUpdate']),
            'autoLinking' => $autoLinkingMap[$autoLinkingInput],
        ];

        echo "IDP template {$idpId} '{$name}' owner=" . (string) ($idp['owner'] ?? '?') . "\n";
        $drift = [];
        foreach ($target as $key => $wanted) {
            $before = $current[$key];
            $marker = $before === $wanted ? '  ' : '* ';
            echo $marker . $key . ': ' . json_encode($before) . ' -> ' . json_encode($wanted) . "\n";
            if ($before !== $wanted) {
                $drift[$key] = ['from' => $before, 'to' => $wanted];
            }
        }

        if ($drift === []) {
            echo "RESULT updated=false — already in the desired state, no write needed\n";
            return;
        }

        $service->updateGoogleIdpOptions($idpId, $name, $clientId, $scopes, $target, $orgContextId !== '' ? $orgContextId : null);
        $this->printDryRunLog($service);

        echo 'RESULT updated=true changed=' . implode(',', array_keys($drift)) . "\n";
        if (!isset($flags['dry-run'])) {
            echo "NEXT: verify with a fresh incognito SSO login — the first Google login of a provisioned user should link silently now.\n";
        }
    }

    // =====================================================================
    // loginPolicy — inspect/repair login policy IDP links
    // =====================================================================

    /**
     * Inspect login policies and their IDP links at instance level and,
     * with --org, in one org's context. Read-only. Each linked IDP is
     * enriched with ownership resolution because the structural failure mode
     * of a multi-tenant setup is a policy linking an org-owned provider that
     * can never be active for the org's users (the 2026-12-08
     * validation_failed root cause).
     *
     * Usage: php app/console.php zitadel loginPolicy [--org=<orgId>]
     */
    public function loginPolicyAction(): void
    {
        $service = $this->makeService(false);
        $orgContextId = isset($this->flags()['org']) && is_string($this->flags()['org']) ? trim($this->flags()['org']) : '';

        echo "== instance default login policy ==\n";
        $this->printLoginPolicyScope($service, null);

        if ($orgContextId !== '') {
            $org = $service->findOrgById($orgContextId);
            $orgLabel = $org !== null ? (string) ($org['name'] ?? $orgContextId) : $orgContextId;
            echo "\n== org {$orgContextId} ({$orgLabel}) ==\n";
            $this->printLoginPolicyScope($service, $orgContextId);
        }
    }

    /**
     * Link an IDP into a login policy. Idempotent. Refuses the structurally
     * broken configurations: org-owned providers can only ever be active in
     * their owning org, so linking one into a different org — or into the
     * instance default policy serving org-less logins of a multi-tenant
     * instance — can never pass the login-time validation for most users.
     *
     * Usage: php app/console.php zitadel loginPolicyLink <idpId> [--org=<orgId>] [--dry-run] [--yes]
     */
    public function loginPolicyLinkAction(): void
    {
        [$idpId] = $this->requireArgs(['idp-id']);
        $service = $this->makeService(true);
        $orgContextId = isset($this->flags()['org']) && is_string($this->flags()['org']) ? trim($this->flags()['org']) : '';

        $ownerInfo = $this->resolveIdpOwnership($service, $idpId);
        echo "idp {$idpId}: {$ownerInfo['label']}\n";

        if ($orgContextId !== '') {
            if ($ownerInfo['scope'] === 'org' && $ownerInfo['ownerOrgId'] !== $orgContextId) {
                $this->fail(
                    "refusing to link org-owned IDP {$idpId} (owned by org {$ownerInfo['ownerOrgId']}) into the policy of org {$orgContextId}: " .
                    'org-owned providers can never be active outside their owning org — the login-time linking validation would always fail'
                );
            }
        } else {
            if ($ownerInfo['scope'] === 'org') {
                $this->fail(
                    "refusing to link org-owned IDP {$idpId} into the INSTANCE default login policy: " .
                    'org-less logins evaluate the default org context, but users homed in other orgs fail validation — ' .
                    'link an instance-level template instead (this is the structural misconfiguration behind the 2026-12-08 validation_failed incident)'
                );
            }
        }

        $existingLinks = $service->listLoginPolicyIdpLinks($orgContextId !== '' ? $orgContextId : null);
        foreach ($existingLinks as $link) {
            if ((string) ($link['idpId'] ?? $link['idp_id'] ?? '') === $idpId) {
                echo "RESULT linked=false — already linked in this scope, no write needed\n";
                return;
            }
        }

        $ownerType = null;
        if ($orgContextId !== '') {
            if ($ownerInfo['scope'] === 'unknown') {
                $this->fail("cannot determine whether IDP {$idpId} is instance-level or org-owned — the org-level API requires an explicit ownerType; refusing to guess");
            }
            $ownerType = $ownerInfo['scope'] === 'org' ? 'IDP_OWNER_TYPE_ORG' : 'IDP_OWNER_TYPE_SYSTEM';
        }
        $service->addLoginPolicyIdpLink($idpId, $orgContextId !== '' ? $orgContextId : null, $ownerType);
        $this->printDryRunLog($service);

        echo 'RESULT linked=true scope=' . ($orgContextId !== '' ? "org:{$orgContextId}" : 'instance') . "\n";
    }

    /**
     * Remove an IDP link from a login policy. Idempotent. Removes only the
     * policy link — neither the IDP template nor existing user links, though
     * users linked through this template can no longer authenticate with it
     * in this scope (check user IDP links in Console first).
     *
     * Usage: php app/console.php zitadel loginPolicyUnlink <idpId> [--org=<orgId>] [--dry-run] [--yes]
     */
    public function loginPolicyUnlinkAction(): void
    {
        [$idpId] = $this->requireArgs(['idp-id']);
        $service = $this->makeService(true);
        $orgContextId = isset($this->flags()['org']) && is_string($this->flags()['org']) ? trim($this->flags()['org']) : '';

        $existingLinks = $service->listLoginPolicyIdpLinks($orgContextId !== '' ? $orgContextId : null);
        $found = false;
        foreach ($existingLinks as $link) {
            if ((string) ($link['idpId'] ?? $link['idp_id'] ?? '') === $idpId) {
                $found = true;
                break;
            }
        }
        if (!$found) {
            echo "RESULT unlinked=false — not linked in this scope, no write needed\n";
            return;
        }

        $service->removeLoginPolicyIdpLink($idpId, $orgContextId !== '' ? $orgContextId : null);
        $this->printDryRunLog($service);

        echo 'RESULT unlinked=true scope=' . ($orgContextId !== '' ? "org:{$orgContextId}" : 'instance') . "\n";
        if (!isset($this->flags()['dry-run'])) {
            echo "NOTE existing user IDP links referencing {$idpId} still exist but can no longer authenticate in this scope.\n";
        }
    }

    /**
     * Print the policy + enriched link table for one scope (null = instance).
     */
    private function printLoginPolicyScope(ZitadelManagementService $service, ?string $orgContextId): void
    {
        $scopeLabel = $orgContextId === null ? 'instance' : "org {$orgContextId}";

        $policy = $service->getLoginPolicy($orgContextId);
        if ($policy === null) {
            echo "no custom login policy — this org inherits the instance default\n";
        } else {
            $allowExternalIdp = $policy['allowExternalIdp'] ?? $policy['allow_external_idp'] ?? null;
            echo 'allowExternalIdp: ' . json_encode($allowExternalIdp) . "\n";
        }

        $links = $service->listLoginPolicyIdpLinks($orgContextId);
        echo 'idp links in ' . $scopeLabel . ' scope (' . count($links) . "):\n";
        if ($links === []) {
            echo "  (none)\n";
        }
        foreach ($links as $link) {
            $idpId = (string) ($link['idpId'] ?? $link['idp_id'] ?? '');
            $idpName = (string) ($link['idpName'] ?? $link['idp_name'] ?? '?');
            $ownerInfo = $this->resolveIdpOwnership($service, $idpId);
            echo "  {$idpId} '{$idpName}' — {$ownerInfo['label']}\n";
            foreach ($ownerInfo['warnings'] as $warning) {
                echo "    WARNING {$warning}\n";
            }
        }
    }

    /**
     * Resolve an IDP's ownership: instance-level template probe first, then
     * v2 owner discovery. Returns scope ('instance'|'org'|'unknown'), the
     * owning org id when org-owned, a printable label, and structural
     * warnings relevant to login policy linking.
     *
     * @return array{scope:string,ownerOrgId:string,label:string,warnings:string[]}
     */
    private function resolveIdpOwnership(ZitadelManagementService $service, string $idpId): array
    {
        if (!isset($this->idpOwnershipCache[$idpId])) {
            $this->idpOwnershipCache[$idpId] = $this->probeIdpOwnership($service, $idpId);
        }
        return $this->idpOwnershipCache[$idpId];
    }

    /**
     * Uncached ownership probe backing resolveIdpOwnership().
     *
     * @return array{scope:string,ownerOrgId:string,label:string,warnings:string[]}
     */
    private function probeIdpOwnership(ZitadelManagementService $service, string $idpId): array
    {
        $warnings = [];
        $instanceTemplate = null;
        try {
            $instanceTemplate = $service->getIdpTemplate($idpId);
        } catch (ZitadelApiException $e) {
            $warnings[] = 'instance-level probe error: ' . $e->getMessage();
        }
        if ($instanceTemplate !== null) {
            $type = (string) ($instanceTemplate['type'] ?? '?');
            return [
                'scope' => 'instance',
                'ownerOrgId' => '',
                'label' => "instance-level template ({$type}) — active in any org whose policy links it",
                'warnings' => $warnings,
            ];
        }

        $v2 = null;
        try {
            $v2 = $service->getIdpV2($idpId);
        } catch (ZitadelApiException $e) {
            $warnings[] = 'v2 owner discovery error: ' . $e->getMessage();
        }
        $owner = '';
        if ($v2 !== null) {
            $details = isset($v2['details']) && is_array($v2['details']) ? $v2['details'] : [];
            $owner = (string) ($details['resourceOwner'] ?? $details['resource_owner'] ?? '');
        }
        if ($owner !== '') {
            $orgName = '';
            $org = $service->findOrgById($owner);
            if ($org !== null) {
                $orgName = (string) ($org['name'] ?? '');
            }
            $warnings[] = 'org-owned providers are active only inside their owning org — users homed in other orgs can never link or log in through this template in their own org context';
            return [
                'scope' => 'org',
                'ownerOrgId' => $owner,
                'label' => 'org-owned by ' . ($orgName !== '' ? "'{$orgName}' " : '') . "({$owner})",
                'warnings' => $warnings,
            ];
        }

        $warnings[] = 'could not resolve this IDP at instance level or via v2 owner discovery — dangling link or insufficient permissions';
        return [
            'scope' => 'unknown',
            'ownerOrgId' => '',
            'label' => 'unresolvable',
            'warnings' => $warnings,
        ];
    }

    // =====================================================================
    // linkTenantOrg — central-side zitadel metadata link + replication
    // =====================================================================

    /**
     * Upsert the central `zitadel` metadata link for a tenant and trigger
     * org-mapping replication into the satellites. Writes the central database
     * only — no Zitadel API calls. Requires --yes when the central DB is
     * non-local.
     *
     * Usage: php app/console.php zitadel linkTenantOrg <centralTenantId> <orgId> [orgName]
     */
    public function linkTenantOrgAction(): void
    {
        [$tenantId, $orgId] = $this->requireArgs(['central-tenant-id', 'zitadel-org-id']);
        $positional = $this->positionalArgs();
        $orgName = (string) ($positional[2] ?? '');
        $this->guardDbWrite();

        $tenant = $this->db->fetchOne(
            "SELECT id, public_id, name, slug FROM tenants WHERE id = :id LIMIT 1",
            \Phalcon\Db\Enum::FETCH_ASSOC,
            ['id' => (int) $tenantId]
        );
        if (!$tenant) {
            $this->fail("central tenant {$tenantId} not found");
        }
        echo "tenant: {$tenant['name']} ({$tenant['slug']}, public_id {$tenant['public_id']})\n";

        if (isset($this->flags()['dry-run'])) {
            echo "DRY-RUN would upsert: system=zitadel tenant_id={$tenantId} remote_public_id={$orgId} remote_name={$orgName}\n";
            echo "DRY-RUN would run: TenantSyncService::syncZitadelOrgDirectories()\n";
            echo "RESULT link_synced=false (dry-run — nothing written)\n";
            return;
        }

        $linkService = $this->di->get('tenantLinkService');
        $errorKey = $linkService->upsertLink((int) $tenantId, 'zitadel', $orgId, $orgName);
        if ($errorKey !== null) {
            $this->fail("link upsert rejected: {$errorKey}");
        }
        echo "link upserted: system=zitadel remote_public_id={$orgId}\n";

        $errors = $this->di->get('tenantSyncService')->syncZitadelOrgDirectories();
        foreach ($errors as $error) {
            echo "ERROR replication: {$error}\n";
        }
        if ($errors === []) {
            // Metadata links do not have a remote tenant row to stamp; use
            // last_synced_at here as central evidence that org-directory
            // replication completed after this upsert.
            $this->db->execute(
                "UPDATE tenant_system_links SET last_synced_at = NOW(), last_error = NULL, updated_at = NOW() WHERE tenant_id = :tenant_id AND system = 'zitadel'",
                ['tenant_id' => (int) $tenantId]
            );
        } else {
            $this->db->execute(
                "UPDATE tenant_system_links SET last_error = :error, updated_at = NOW() WHERE tenant_id = :tenant_id AND system = 'zitadel'",
                ['error' => mb_substr(implode('; ', $errors), 0, 500), 'tenant_id' => (int) $tenantId]
            );
        }

        echo 'RESULT link_synced=' . $this->bool($errors === []) . "\n";
        if ($errors !== []) {
            exit(1);
        }
    }

    // =====================================================================
    // Stage 3 — tenant onboarding + SSO user provisioning (plan 06)
    // =====================================================================

    /**
     * Usage: php app/console.php zitadel onboardTenant <tenantId> [--dry-run] [--yes]
     */
    public function onboardTenantAction(): void
    {
        [$tenantId] = $this->requireArgs(['central-tenant-id']);
        $this->guardProvisioningWrites();

        $dryRun = isset($this->flags()['dry-run']);
        $provisioning = $this->di->get('zitadelProvisioningService');
        $result = $provisioning->onboardTenant((int) $tenantId, $dryRun);
        $this->printProvisioningResult($result);
        $this->printDryRunLog($provisioning->zitadel($dryRun));

        echo 'RESULT onboard_ok=' . $this->bool($result['ok']) . "\n";
        echo 'RESULT org_id=' . ($result['orgId'] ?? '') . "\n";
        if (!$result['ok']) {
            exit(1);
        }
    }

    /**
     * Usage: php app/console.php zitadel addSsoUser <tenantId> <email> --name="Display Name" --role=hr:admin [--role=crm:member] [--dry-run] [--yes]
     */
    public function addSsoUserAction(): void
    {
        [$tenantId, $email] = $this->requireArgs(['central-tenant-id', 'email']);
        $this->guardProvisioningWrites();

        $flags = $this->flags();
        $assignments = $this->parseRoleAssignments();
        $name = (string) ($flags['name'] ?? '');
        $dryRun = isset($flags['dry-run']);

        $provisioning = $this->di->get('zitadelProvisioningService');
        $result = $provisioning->addSsoUser((int) $tenantId, $email, $name, $assignments, $dryRun);
        $this->printProvisioningResult($result);
        $this->printDryRunLog($provisioning->zitadel($dryRun));

        echo 'RESULT provision_ok=' . $this->bool($result['ok']) . "\n";
        echo 'RESULT zitadel_user_id=' . ($result['zitadelUserId'] ?? '') . "\n";
        if (!$result['ok']) {
            exit(1);
        }
    }

    /**
     * Usage: php app/console.php zitadel removeSsoUser <tenantId> <email> [--system=hr] [--dry-run] [--yes]
     */
    public function removeSsoUserAction(): void
    {
        [$tenantId, $email] = $this->requireArgs(['central-tenant-id', 'email']);
        $this->guardProvisioningWrites();

        $flags = $this->flags();
        $system = isset($flags['system']) ? (string) $flags['system'] : null;
        $dryRun = isset($flags['dry-run']);

        $provisioning = $this->di->get('zitadelProvisioningService');
        $result = $provisioning->removeSsoUser((int) $tenantId, $email, $system, $dryRun);
        $this->printProvisioningResult($result);
        $this->printDryRunLog($provisioning->zitadel($dryRun));

        echo 'RESULT remove_ok=' . $this->bool($result['ok']) . "\n";
        if (!$result['ok']) {
            exit(1);
        }
    }

    /**
     * Usage: php app/console.php zitadel ssoUsers <tenantId>
     */
    public function ssoUsersAction(): void
    {
        [$tenantId] = $this->requireArgs(['central-tenant-id']);

        $provisioning = $this->di->get('zitadelProvisioningService');
        $rows = $provisioning->listSsoUsers((int) $tenantId);
        if ($rows === []) {
            echo "no SSO users mirrored for tenant {$tenantId}\n";
        }
        foreach ($rows as $row) {
            echo "{$row['email']} [{$row['system']}] role={$row['role']} sync={$row['sync_status']}"
                . " zitadel_user=" . ($row['zitadel_user_id'] ?? '-')
                . " invited=" . ($row['invited_at'] ?? '-')
                . ($row['last_error'] ? " error='{$row['last_error']}'" : '')
                . "\n";
        }
        foreach ($provisioning->superAdminWarnings((int) $tenantId) as $warning) {
            echo "WARN {$warning}\n";
        }
        echo 'RESULT rows=' . count($rows) . "\n";
    }

    /**
     * Bulk-provision existing CRM password-only users into ZITADEL.
     * SILENT: no invite mails are sent. Duplicate emails within a tenant are
     * skipped and reported. Everyone is granted the coarse 'member' role.
     * See resource/ZitadelUserMigration/PLAN.md for the recorded decisions.
     *
     * Usage: php app/console.php zitadel bulkProvisionCrmUsers [--tenant=N] [--limit=N] [--dry-run] [--yes]
     */
    public function bulkProvisionCrmUsersAction(): void
    {
        $this->guardProvisioningWrites();

        $flags = $this->flags();
        $tenantFilter = isset($flags['tenant']) && ctype_digit((string) $flags['tenant']) ? (int) $flags['tenant'] : null;
        $limit = isset($flags['limit']) && ctype_digit((string) $flags['limit']) ? (int) $flags['limit'] : 0;
        $dryRun = isset($flags['dry-run']);

        $provisioning = $this->di->get('zitadelProvisioningService');
        $result = $provisioning->bulkProvisionCrmUsers($tenantFilter, $dryRun, $limit);
        $this->printProvisioningResult($result);
        $this->printDryRunLog($provisioning->zitadel($dryRun));

        $totals = ['candidates' => 0, 'provisioned' => 0, 'dupe_emails' => 0, 'failed' => 0];
        foreach ($result['report'] as $report) {
            echo "tenant {$report['tenant_id']} ({$report['tenant_name']}): candidates={$report['candidates']}"
                . " provisioned={$report['provisioned']}"
                . ' dupes=' . count($report['skipped_duplicates'])
                . ' failed=' . count($report['failed']) . "\n";
            foreach ($report['skipped_duplicates'] as $dupe) {
                echo "  DUPE {$dupe}\n";
            }
            foreach ($report['failed'] as $failure) {
                echo "  FAIL {$failure}\n";
            }
            $totals['candidates'] += $report['candidates'];
            $totals['provisioned'] += $report['provisioned'];
            $totals['dupe_emails'] += count($report['skipped_duplicates']);
            $totals['failed'] += count($report['failed']);
        }

        echo 'RESULT bulk_ok=' . $this->bool($result['ok']) . "\n";
        echo "RESULT totals candidates={$totals['candidates']} provisioned={$totals['provisioned']}"
            . " dupe_emails={$totals['dupe_emails']} failed={$totals['failed']}\n";
        if (!$result['ok']) {
            exit(1);
        }
    }

    /**
     * Send ZITADEL invite mails to silently-provisioned mirror rows
     * (invited_at IS NULL, sync_status=synced). Idempotent — invited_at is
     * stamped on success so re-runs only hit the still-pending rows.
     *
     * Usage: php app/console.php zitadel invitePending [--tenant=N] [--system=crm] [--dry-run] [--yes]
     */
    public function invitePendingAction(): void
    {
        $this->guardProvisioningWrites();

        $flags = $this->flags();
        $tenantFilter = isset($flags['tenant']) && ctype_digit((string) $flags['tenant']) ? (int) $flags['tenant'] : null;
        $systemFilter = isset($flags['system']) ? (string) $flags['system'] : null;
        $dryRun = isset($flags['dry-run']);

        $provisioning = $this->di->get('zitadelProvisioningService');
        $result = $provisioning->invitePending($tenantFilter, $systemFilter, $dryRun);
        $this->printProvisioningResult($result);
        $this->printDryRunLog($provisioning->zitadel($dryRun));

        echo 'RESULT sent=' . $result['sent'] . ' failed=' . count($result['failed']) . "\n";
        if (!$result['ok']) {
            exit(1);
        }
    }

    /**
     * Retry convergence for one mirror row (the CLI equivalent of the UI
     * retry button). Usage: zitadel retrySsoUser <rowId> [--yes]
     */
    public function retrySsoUserAction(): void
    {
        [$rowId] = $this->requireArgs(['mirror-row-id']);
        $this->guardProvisioningWrites();

        $provisioning = $this->di->get('zitadelProvisioningService');
        $result = $provisioning->retrySyncRow((int) $rowId);
        $this->printProvisioningResult($result);

        echo 'RESULT retry_ok=' . $this->bool($result['ok']) . "\n";
        if (!$result['ok']) {
            exit(1);
        }
    }

    /**
     * Combined write gate for provisioning commands: central DB writes AND
     * zitadel API writes. Non-local targets need --yes; --dry-run bypasses
     * both by construction.
     */
    private function guardProvisioningWrites(): void
    {
        $flags = $this->flags();
        if (isset($flags['yes']) || isset($flags['dry-run'])) {
            return;
        }

        $dbHost = (string) ($this->di->get('config')->database->host ?? '');
        if (!in_array($dbHost, self::LOCAL_HOSTS, true)) {
            $this->fail("refusing to WRITE against non-local database '{$dbHost}' without --yes (or use --dry-run)");
        }

        $this->loadEnvFallback();
        $host = parse_url((string) (getenv('ZITADEL_BASE_URL') ?: getenv('ZITADEL_DOMAIN') ?: ''), PHP_URL_HOST) ?: '';
        if ($host !== '' && !in_array($host, self::LOCAL_HOSTS, true)) {
            $this->fail("refusing to WRITE against non-local zitadel instance '{$host}' without --yes (or use --dry-run)");
        }
    }

    /**
     * Parse repeatable --role=<system>:<role> flags into an assignment map.
     *
     * @return array<string,string>
     */
    private function parseRoleAssignments(): array
    {
        $assignments = [];
        foreach ($this->dispatcher->getParams() as $param) {
            if (!is_string($param) || !str_starts_with($param, '--role=')) {
                continue;
            }
            $spec = substr($param, 7);
            if (!str_contains($spec, ':')) {
                $this->fail("invalid --role='{$spec}' — expected <system>:<role>, e.g. --role=hr:admin");
            }
            [$system, $role] = explode(':', $spec, 2);
            $assignments[trim($system)] = trim($role);
        }
        if ($assignments === []) {
            $this->fail('no --role=<system>:<role> assignment given');
        }
        return $assignments;
    }

    private function printProvisioningResult(array $result): void
    {
        foreach ($result['steps'] ?? [] as $step) {
            echo "  {$step}\n";
        }
        foreach ($result['warnings'] ?? [] as $warning) {
            echo "WARN {$warning}\n";
        }
        foreach ($result['errors'] ?? [] as $error) {
            echo "ERROR {$error}\n";
        }
    }

    // =====================================================================
    // provisionFixture / verifyFixture — composite Stage 2 test fixture
    // =====================================================================

    /**
     * Run the whole second-tenant fixture from a definition file:
     * orgs, project grants, users, user grants, HR SQL emission, manifest.
     *
     * Usage: php app/console.php zitadel provisionFixture <file.json> [--password=…] [--dry-run] [--yes]
     */
    public function provisionFixtureAction(): void
    {
        [$file] = $this->requireArgs(['fixture-file']);
        $fixture = $this->loadFixture($file);
        $flags = $this->flags();
        $service = $this->makeService(true);
        $this->applyOwnerOrgContext($service);

        $project = $service->findProjectByName($fixture['project']);
        if ($project === null) {
            $this->fail("project '{$fixture['project']}' not found");
        }
        $projectId = (string) $project['id'];
        echo "project '{$fixture['project']}' id: {$projectId}\n";

        $manifest = ['project_id' => $projectId, 'orgs' => [], 'project_grants' => [], 'users' => []];

        // --- orgs ---
        $orgIds = [];
        foreach ($this->fixtureOrgs($fixture) as $key => $orgDef) {
            if ($orgDef['create']) {
                $result = $service->ensureOrg($orgDef['name']);
                echo "org '{$orgDef['name']}' id: {$result['id']} created=" . $this->bool($result['created']) . "\n";
                $orgIds[$orgDef['name']] = $result['id'];
                $manifest['orgs'][$key] = ['name' => $orgDef['name'], 'id' => $result['id'], 'created' => $result['created']];
            } else {
                $org = $this->findOrgByRef($service, $orgDef['name']);
                if ($org === null) {
                    $this->fail("pre-existing org '{$orgDef['name']}' ({$key}) not found — it must already exist; refusing to create the real tenant org");
                }
                echo "org '{$orgDef['name']}' id: {$org['id']} (pre-existing)\n";
                $orgIds[$orgDef['name']] = (string) $org['id'];
                $manifest['orgs'][$key] = ['name' => $orgDef['name'], 'id' => (string) $org['id'], 'created' => false];
            }
        }

        // --- project grants ---
        $projectGrantIds = []; // orgName => projectGrantId
        $otherOrgRef = (string) ($fixture['otherTenantOrg'] ?? '');
        foreach ($orgIds as $orgName => $orgId) {
            if ($this->isPlaceholderId($orgId)) {
                continue; // dry-run placeholder — never hit the API with synthetic ids
            }
            $result = $service->ensureProjectGrant($projectId, $orgId, $fixture['roles']);
            echo "project grant for '{$orgName}': {$result['grantId']} created=" . $this->bool($result['created']) . "\n";
            $this->printRoleDrift($result);
            // D1 pre-flight visibility: widening roles on the REAL first tenant's
            // project grant is a production configuration mutation, not test
            // setup. Surface it loudly whenever auto-correction fires there.
            if ($orgName === $otherOrgRef && ($result['updated'] ?? false)) {
                echo "WARNING production mutation: roles were WIDENED on the real first-tenant project grant "
                    . "(org '{$orgName}', missing added: " . implode(',', $result['missingRolesAdded'] ?? []) . ").\n";
                echo "       This is required for the picker fixture but changes what the production tenant org may assign.\n";
            }
            $projectGrantIds[$orgName] = $result['grantId'];
            $manifest['project_grants'][$orgName] = $result['grantId'];
        }

        // --- users + user grants ---
        $passwords = [];
        foreach ($fixture['users'] as $userDef) {
            $email = $userDef['email'];
            $password = $flags['password'] ?? $this->generatePassword();
            $homeOrgId = $orgIds[$userDef['homeOrg']] ?? null;
            if ($homeOrgId === null) {
                $this->fail("user {$email}: unknown homeOrg '{$userDef['homeOrg']}' — must reference a fixture org name");
            }

            $result = $service->ensureUser($email, $userDef['name'], $homeOrgId, $password);
            echo "user {$email}: {$result['userId']} created=" . $this->bool($result['created']) . "\n";
            if ($result['created'] && !isset($flags['dry-run'])) {
                $passwords[$email] = $password; // printed once, never written to files
            }
            $manifest['users'][$email] = ['user_id' => $result['userId'], 'created' => $result['created'], 'grants' => []];

            foreach ($userDef['grants'] as $grantDef) {
                $grantOrgName = $this->resolveOrgRef($grantDef['org'], $fixture);
                $grantOrgId = $orgIds[$grantOrgName] ?? null;
                $projectGrantId = $projectGrantIds[$grantOrgName] ?? null;
                if ($grantOrgId === null || $projectGrantId === null) {
                    $this->fail("user {$email}: cannot resolve grant org '{$grantDef['org']}'");
                }
                if ($this->isPlaceholderId((string) $result['userId']) || $this->isPlaceholderId($projectGrantId)) {
                    echo "  dry-run: would grant {$grantDef['role']} via {$grantOrgName}\n";
                    continue;
                }
                $grant = $service->ensureUserGrant($result['userId'], $projectId, $projectGrantId, [$grantDef['role']], (string) $grantOrgId);
                echo "  grant {$grantDef['role']} @ {$grantOrgName}: {$grant['grantId']} created=" . $this->bool($grant['created']) . "\n";
                $this->printRoleDrift($grant);
                $manifest['users'][$email]['grants'][] = ['org' => $grantOrgName, 'role' => $grantDef['role'], 'grant_id' => $grant['grantId']];
            }
        }

        $this->printDryRunLog($service);

        // --- HR SQL emission ---
        $sqlFile = $this->emitHrSql($fixture);
        echo "HR SQL written: {$sqlFile}\n";

        // --- manifest ---
        echo "\n--- manifest ---\n";
        echo 'RESULT org_id=' . ($manifest['orgs']['tenant']['id'] ?? '?') . "\n";
        echo 'RESULT project_grant_id=' . ($manifest['project_grants'][$fixture['tenant']['orgName']] ?? '?') . "\n";
        foreach ($manifest['users'] as $email => $userRow) {
            echo "RESULT user {$email} id={$userRow['user_id']}\n";
        }
        if ($passwords !== []) {
            echo "\n--- passwords for NEWLY created users (shown once, never stored) ---\n";
            foreach ($passwords as $email => $password) {
                echo "  {$email}: {$password}\n";
            }
        }
        echo "\nNEXT: create/link the central tenant manually if needed, then run:\n";
        echo "  php app/console.php zitadel linkTenantOrg <centralTenantId> " . ($manifest['orgs']['tenant']['id'] ?? '<orgId>') . " {$fixture['tenant']['orgName']} --yes\n";
        echo "then apply {$sqlFile} inside the HR database pod.\n";
    }

    /**
     * Automated verification half of the validation matrix. PASS/FAIL per check.
     *
     * Usage: php app/console.php zitadel verifyFixture <file.json>
     */
    public function verifyFixtureAction(): void
    {
        [$file] = $this->requireArgs(['fixture-file']);
        $fixture = $this->loadFixture($file);
        $service = $this->makeService(false);
        $this->applyOwnerOrgContext($service);

        $pass = 0;
        $failCount = 0;
        $check = function (bool $ok, string $label) use (&$pass, &$failCount): void {
            echo ($ok ? 'PASS ' : 'FAIL ') . $label . "\n";
            $ok ? $pass++ : $failCount++;
        };

        $project = $service->findProjectByName($fixture['project']);
        $check($project !== null, "project '{$fixture['project']}' exists");
        if ($project === null) {
            echo "SUMMARY pass={$pass} fail={$failCount} — aborting, project missing\n";
            exit(1);
        }
        $projectId = (string) $project['id'];
        $projectGrants = $service->listProjectGrants($projectId);

        // --- orgs + project grants ---
        $orgIds = [];
        $projectGrantIds = [];
        foreach ($this->fixtureOrgs($fixture) as $key => $orgDef) {
            $org = $this->findOrgByRef($service, $orgDef['name']);
            $check($org !== null, "org '{$orgDef['name']}' exists ({$key})");
            if ($org === null) {
                continue;
            }
            $orgIds[$orgDef['name']] = (string) $org['id'];
            $orgId = (string) $org['id'];
            $check((string) ($org['state'] ?? '') === 'ORG_STATE_ACTIVE', "org '{$orgDef['name']}' is active");
            $grantRow = null;
            foreach ($projectGrants as $row) {
                if ((string) ($row['grantedOrgId'] ?? '') === $orgId) {
                    $grantRow = $row;
                    break;
                }
            }
            $check($grantRow !== null, "project grant exists for '{$orgDef['name']}'");
            if ($grantRow !== null) {
                $projectGrantIds[$orgDef['name']] = (string) ($grantRow['grantId'] ?? $grantRow['id'] ?? '');
                $existingRoles = $grantRow['grantedRoleKeys'] ?? [];
                $missing = array_diff($fixture['roles'], $existingRoles);
                $check($missing === [], "project grant roles for '{$orgDef['name']}' cover fixture roles"
                    . ($missing !== [] ? ' — missing: ' . implode(',', $missing) : ''));
            }
        }

        // --- users ---
        foreach ($fixture['users'] as $userDef) {
            $email = $userDef['email'];
            $matches = $service->findUsersByEmail($email);
            $check(count($matches) === 1, "user {$email} exists exactly once instance-wide (found " . count($matches) . ')');
            if (count($matches) !== 1) {
                continue;
            }
            $userRow = $matches[0];
            $userId = (string) ($userRow['userId'] ?? $userRow['id'] ?? '');
            $homeOrgName = (string) $userDef['homeOrg'];
            $expectedHomeOrgId = $orgIds[$homeOrgName] ?? null;
            if ($expectedHomeOrgId !== null) {
                $check((string) ($userRow['details']['resourceOwner'] ?? '') === (string) $expectedHomeOrgId,
                    "user {$email} is homed in '{$homeOrgName}'");
            }
            $check((string) ($userRow['state'] ?? '') === 'USER_STATE_ACTIVE', "user {$email} is active");
            $check(($userRow['human']['email']['isVerified'] ?? false) === true, "user {$email} email is verified");
            foreach ($userDef['grants'] as $grantDef) {
                $grantOrgName = $this->resolveOrgRef($grantDef['org'], $fixture);
                $grantOrgId = $orgIds[$grantOrgName] ?? null;
                // Grants live in their granting org's context — the search must
                // be scoped per-org or cross-org grants are invisible.
                $grants = $service->listUserGrants($userId, $projectId, $grantOrgId !== null ? (string) $grantOrgId : null);
                $found = null;
                $expectedProjectGrantId = $projectGrantIds[$grantOrgName] ?? '';
                foreach ($grants as $row) {
                    // projectGrantId is the authoritative tenant-org scope. In
                    // the user-grant projection, grantedOrgId describes the
                    // user's home org and therefore cannot be used to identify
                    // the tenant org (verified live against a multi-org user).
                    if ($expectedProjectGrantId !== '' && (string) ($row['projectGrantId'] ?? '') === $expectedProjectGrantId) {
                        $found = $row;
                        break;
                    }
                }
                $check($found !== null, "user {$email} has grant in org '{$grantOrgName}'");
                if ($found !== null) {
                    $check(in_array($grantDef['role'], $found['roleKeys'] ?? [], true), "user {$email} grant @ {$grantOrgName} carries role '{$grantDef['role']}'");
                    if ($expectedProjectGrantId !== '') {
                        $check((string) ($found['projectGrantId'] ?? '') === $expectedProjectGrantId,
                            "user {$email} grant @ {$grantOrgName} references projectGrantId {$expectedProjectGrantId}");
                    }
                }
            }
            if (($userDef['grants'] ?? []) === []) {
                // Negative persona: grants are distributed across org contexts,
                // so confirm absence in every org the fixture knows about.
                $totalFound = 0;
                foreach ($orgIds as $scanOrgId) {
                    if ($this->isPlaceholderId((string) $scanOrgId)) {
                        continue;
                    }
                    $totalFound += count($service->listUserGrants($userId, $projectId, (string) $scanOrgId));
                }
                $check($totalFound === 0, "user {$email} has NO grants in any fixture org (negative persona)");
            }
        }

        // --- central-side checks (need central DB) ---
        try {
            $tenant = $this->db->fetchOne(
                "SELECT id, public_id, slug FROM tenants WHERE slug = :slug LIMIT 1",
                \Phalcon\Db\Enum::FETCH_ASSOC,
                ['slug' => $fixture['tenant']['slug']]
            );
            $check((bool) $tenant, "central tenant '{$fixture['tenant']['slug']}' exists");
            if ($tenant) {
                $link = $this->di->get('tenantLinkService')->findLink((int) $tenant['id'], 'zitadel');
                $tenantOrgId = $orgIds[$fixture['tenant']['orgName']] ?? '';
                $check($link !== null && (string) ($link['remote_public_id'] ?? '') === (string) $tenantOrgId,
                    "central zitadel link points at org {$tenantOrgId}");
                if ($link !== null) {
                    $check(in_array((string) ($link['sync_status'] ?? ''), [TenantSystemLinks::SYNC_METADATA, TenantSystemLinks::SYNC_SYNCED], true),
                        'central zitadel link sync_status is metadata/synced — got ' . (string) ($link['sync_status'] ?? '?'));
                    $check(empty($link['last_error']), 'central zitadel link has empty last_error'
                        . (!empty($link['last_error']) ? ' — got: ' . $link['last_error'] : ''));
                    $check(!empty($link['last_synced_at']), 'central zitadel link has replication evidence (last_synced_at)');
                }
                // The unlinked org must never be linked anywhere in central.
                $unlinkedId = $orgIds[$fixture['unlinkedOrg']['orgName'] ?? ''] ?? null;
                if ($unlinkedId !== null) {
                    $stray = $this->db->fetchOne(
                        "SELECT id FROM tenant_system_links WHERE system = 'zitadel' AND remote_public_id = :rid LIMIT 1",
                        \Phalcon\Db\Enum::FETCH_ASSOC,
                        ['rid' => $unlinkedId]
                    );
                    $check(!$stray, "unlinked org {$unlinkedId} has NO central link anywhere");
                }
            }
        } catch (\Throwable $e) {
            echo 'FAIL central-db checks — database unreachable: ' . $e->getMessage() . "\n";
            $failCount++;
        }

        // --- HR-side checklist emission ---
        $sqlFile = $this->emitHrSqlVerify($fixture);
        echo "HR verification SQL written: {$sqlFile} (apply inside the HR database pod)\n";

        echo "SUMMARY pass={$pass} fail={$failCount}\n";
        if ($failCount > 0) {
            exit(1);
        }
    }

    // =====================================================================
    // Internals
    // =====================================================================

    /**
     * Central-DB write gate: writes against a non-local database require --yes
     * (or use --dry-run). Mirrors the Zitadel write gate in makeService().
     */
    private function guardDbWrite(): void
    {
        $flags = $this->flags();
        if (isset($flags['yes']) || isset($flags['dry-run'])) {
            return;
        }
        $host = (string) ($this->di->get('config')->database->host ?? '');
        if (!in_array($host, self::LOCAL_HOSTS, true)) {
            $this->fail("refusing to WRITE against non-local database '{$host}' without --yes (or use --dry-run)");
        }
    }

    /**
     * Load + minimally validate a fixture definition file.
     */
    private function loadFixture(string $file): array
    {
        if (!is_file($file)) {
            // Convenience: bare names resolve inside the fixtures directory.
            $candidate = BASE_PATH . '/resource/ZitadelIntegration/fixtures/' . $file;
            if (is_file($candidate)) {
                $file = $candidate;
            } else {
                $this->fail("fixture file not found: {$file}");
            }
        }
        $fixture = json_decode((string) file_get_contents($file), true);
        if (!is_array($fixture)) {
            $this->fail("fixture file is not valid JSON: {$file}");
        }
        foreach (['tenant', 'project', 'roles', 'users'] as $key) {
            if (!isset($fixture[$key])) {
                $this->fail("fixture missing required key '{$key}'");
            }
        }
        foreach (['slug', 'name', 'orgName'] as $key) {
            if (empty($fixture['tenant'][$key])) {
                $this->fail("fixture tenant missing '{$key}'");
            }
        }
        if (!is_array($fixture['roles']) || $fixture['roles'] === []) {
            $this->fail("fixture 'roles' must be a non-empty array");
        }
        if (!is_array($fixture['users']) || $fixture['users'] === []) {
            $this->fail("fixture 'users' must be a non-empty array");
        }
        foreach ($fixture['users'] as &$userDef) {
            $userDef['hrMembership'] ??= [];
            $userDef['grants'] ??= [];
            foreach (['email', 'name', 'homeOrg'] as $key) {
                if (empty($userDef[$key])) {
                    $this->fail("fixture user missing '{$key}': " . json_encode($userDef));
                }
            }
            if (isset($userDef['hrMembership']) && !is_array($userDef['hrMembership'])) {
                $this->fail("fixture user {$userDef['email']} hrMembership must be an array");
            }
            if (isset($userDef['grants']) && !is_array($userDef['grants'])) {
                $this->fail("fixture user {$userDef['email']} grants must be an array");
            }
            foreach (($userDef['grants'] ?? []) as $grantDef) {
                if (empty($grantDef['org']) || empty($grantDef['role'])) {
                    $this->fail("fixture user {$userDef['email']} has a grant missing org/role");
                }
            }
        }
        unset($userDef);
        $fixture['__file'] = $file;
        return $fixture;
    }

    /**
     * The orgs a fixture cares about, keyed by role:
     *  - tenant: auto-created test org for the second tenant
     *  - unlinked: auto-created org never linked in central (negative test)
     *  - other: the pre-existing real first tenant org (never created here)
     *
     * @return array<string, array{name: string, create: bool}>
     */
    private function fixtureOrgs(array $fixture): array
    {
        $orgs = [
            'tenant' => ['name' => $fixture['tenant']['orgName'], 'create' => true],
        ];
        if (!empty($fixture['unlinkedOrg']['orgName'])) {
            $orgs['unlinked'] = ['name' => $fixture['unlinkedOrg']['orgName'], 'create' => true];
        }
        if (!empty($fixture['otherTenantOrg'])) {
            $orgs['other'] = ['name' => $fixture['otherTenantOrg'], 'create' => false];
        }
        return $orgs;
    }

    /**
     * Project references may be numeric IDs or exact names. ID lookup uses the
     * single-project endpoint; name lookup uses the management search API.
     */
    private function findProjectByRef(ZitadelManagementService $service, string $ref): ?array
    {
        if (preg_match('/^\d+$/', $ref)) {
            return $service->findProjectById($ref);
        }
        return $service->findProjectByName($ref);
    }

    /**
     * Fixture org references may be names or numeric ids (plan §1.3). New
     * fixture orgs are always names; the pre-existing first-tenant org may be
     * either because it is environment-specific.
     */
    private function findOrgByRef(ZitadelManagementService $service, string $ref): ?array
    {
        if (preg_match('/^\d+$/', $ref)) {
            return $service->findOrgById($ref);
        }
        return $service->findOrgByName($ref);
    }

    /**
     * Grant entries reference orgs by the fixture's own vocabulary. Bare names
     * that match a fixture org are used directly; the literal strings
     * "<first-tenant-org>" / "other" map to otherTenantOrg.
     */
    private function resolveOrgRef(string $ref, array $fixture): string
    {
        if ($ref === '<first-tenant-org>' || $ref === 'other') {
            return (string) ($fixture['otherTenantOrg'] ?? '');
        }
        return $ref;
    }

    private function generatePassword(): string
    {
        // Meets typical complexity policies: upper, lower, digit, symbol.
        return 'Zf' . bin2hex(random_bytes(5)) . '!A1';
    }

    /**
     * Emit the idempotent HR seeding SQL for fixture users. Test-fixture path
     * only — production user provisioning is Stage 3 replication (plan D3).
     *
     * Key decisions:
     *  - password_hash is a random sha256-shaped garbage string: HR's
     *    encryptPass is sha256(base64(password)), so a random 64-char hex
     *    value is a well-formed hash that no known password produces —
     *    password login is effectively disabled for these rows.
     *  - auth_provider stays 'local': the sso_subject link completes on first
     *    SSO login by verified-email match (by design, plan §1.4).
     *  - role_id is left NULL (nullable per roles_and_permissions.sql) and the
     *    legacy global role varchar stays 'Member': Zitadel roles are visible in
     *    SSO entitlements, but HR's global legacy role must not widen access in
     *    the real first tenant (plan D7). Per-tenant tenant_user_map roles still
     *    reflect admin grants in the disposable fixture tenant.
     */
    private function emitHrSql(array $fixture): string
    {
        $lines = [];
        $lines[] = '-- Generated by zitadel provisionFixture from ' . basename((string) $fixture['__file']) . ' on ' . gmdate('Y-m-d\TH:i:s\Z');
        $lines[] = '-- Apply inside the HR database pod. Idempotent: safe to re-run.';
        $lines[] = '-- sso_subject is intentionally unset — it links on first SSO login.';
        $lines[] = '';

        foreach ($fixture['users'] as $userDef) {
            $email = $userDef['email'];
            $memberships = $userDef['hrMembership'] ?? [];

            // Skip admin_users creation entirely when the persona must not exist
            // in HR at all is NOT a case — nomember personas still get a row,
            // just without tenant membership.
            $legacyRole = 'Member';
            $garbageHash = hash('sha256', (string) random_bytes(32));

            $lines[] = "-- user: {$email}";
            $lines[] = "INSERT INTO admin_users (public_id, name, email, password_hash, role, must_change_password, auth_provider, created_at)";
            $lines[] = "VALUES (UUID(), " . $this->sqlStr($userDef['name']) . ", " . $this->sqlStr($email) . ", '{$garbageHash}', '{$legacyRole}', 0, 'local', NOW())";
            $lines[] = "ON DUPLICATE KEY UPDATE name = VALUES(name);";

            // Convergent fixture semantics: HR membership state must mirror the
            // fixture exactly. Rows for this user pointing at tenants NOT in the
            // expected list are stale (e.g. the nomember persona previously had
            // one) and must be removed, or re-runs silently drift.
            $lines[] = "DELETE tum FROM tenant_user_map tum";
            $lines[] = "JOIN admin_users au ON au.id = tum.admin_user_id";
            $deleteWhere = "WHERE au.email = " . $this->sqlStr($email);
            if ($memberships !== []) {
                $lines[] = "JOIN tenants t ON t.id = tum.tenant_id";
                $quotedSlugs = implode(', ', array_map(fn($slug) => $this->sqlStr((string) $slug), $memberships));
                $deleteWhere .= " AND t.slug NOT IN ({$quotedSlugs})";
            }
            $lines[] = $deleteWhere . ";";

            foreach ($memberships as $slug) {
                $tenantRole = 'tenant_member';
                if ((string) $slug === (string) $fixture['tenant']['slug']) {
                    foreach ($userDef['grants'] ?? [] as $grantDef) {
                        $grantOrg = $this->resolveOrgRef((string) ($grantDef['org'] ?? ''), $fixture);
                        if ($grantOrg === (string) $fixture['tenant']['orgName']
                            && in_array((string) ($grantDef['role'] ?? ''), ['admin', 'super-admin'], true)) {
                            $tenantRole = 'tenant_admin';
                            break;
                        }
                    }
                }
                $lines[] = "INSERT INTO tenant_user_map (admin_user_id, tenant_id, role, created_at)";
                $lines[] = "SELECT au.id, t.id, '{$tenantRole}', NOW()";
                $lines[] = "FROM admin_users au JOIN tenants t ON t.slug = " . $this->sqlStr($slug);
                $lines[] = "WHERE au.email = " . $this->sqlStr($email);
                $lines[] = "ON DUPLICATE KEY UPDATE role = VALUES(role);";
            }
            $lines[] = '';
        }

        // In dry-run the artifact is suffixed so it can never be mistaken for
        // the reviewed production seed file — the SQL is still emitted because
        // reviewing it is a normal part of dry-run inspection.
        $kind = isset($this->flags()['dry-run']) ? 'hr-seed-dry-run' : 'hr-seed';
        $outFile = $this->fixtureOutputPath($fixture, $kind);
        file_put_contents($outFile, implode("\n", $lines));
        return $outFile;
    }

    /**
     * Emit the HR-side verification checklist as executable SELECTs.
     */
    private function emitHrSqlVerify(array $fixture): string
    {
        $lines = [];
        $lines[] = '-- HR verification checklist generated by zitadel verifyFixture on ' . gmdate('Y-m-d\TH:i:s\Z');
        $lines[] = '-- Run inside the HR database pod and compare against the fixture expectations.';
        $lines[] = '';
        $lines[] = '-- 1. org mapping: expect exactly the tenant org mapping, and NO row for the unlinked org';
        $lines[] = "SELECT * FROM tenant_zitadel_orgs;";
        $lines[] = '';
        $lines[] = '-- 2. per-user expectations:';

        foreach ($fixture['users'] as $userDef) {
            $email = $userDef['email'];
            $memberships = $userDef['hrMembership'] ?? [];
            $expect = $memberships === [] ? 'NO tenant_user_map rows' : 'tenant_user_map rows for: ' . implode(', ', $memberships);
            $expectedCount = count($memberships);
            $lines[] = "-- {$email}: expect admin_users row present, {$expect}";
            $lines[] = "-- cardinality check: membership_count must be exactly {$expectedCount} (catches stale rows the row listing alone can miss)";
            $lines[] = "SELECT COUNT(*) AS membership_count, {$expectedCount} AS expected_count";
            $lines[] = "FROM tenant_user_map tum JOIN admin_users au ON au.id = tum.admin_user_id";
            $lines[] = "WHERE au.email = " . $this->sqlStr($email) . ";";
            $lines[] = "SELECT au.id, au.email, au.auth_provider, au.sso_subject, tum.tenant_id, t.slug AS tenant_slug, tum.role";
            $lines[] = "FROM admin_users au";
            $lines[] = "LEFT JOIN tenant_user_map tum ON tum.admin_user_id = au.id";
            $lines[] = "LEFT JOIN tenants t ON t.id = tum.tenant_id";
            $lines[] = "WHERE au.email = " . $this->sqlStr($email) . ";";
            $lines[] = '';
        }

        $kind = isset($this->flags()['dry-run']) ? 'hr-verify-dry-run' : 'hr-verify';
        $outFile = $this->fixtureOutputPath($fixture, $kind);
        file_put_contents($outFile, implode("\n", $lines));
        return $outFile;
    }

    private function fixtureOutputPath(array $fixture, string $kind): string
    {
        $dir = BASE_PATH . '/resource/ZitadelIntegration/fixtures/output';
        if (!is_dir($dir)) {
            mkdir($dir, 0775, true);
        }
        $base = pathinfo((string) $fixture['__file'], PATHINFO_FILENAME);
        return $dir . '/' . $base . '-' . $kind . '.sql';
    }

    private function sqlStr(string $value): string
    {
        return "'" . str_replace("'", "''", $value) . "'";
    }

    /**
     * True for dry-run placeholder ids (both the current 'dry-run-*' shape and
     * the legacy '<…>' shape). Real Zitadel ids are numeric, so neither prefix
     * ever collides with a genuine id. Placeholders must never reach the API —
     * not even in reads (C2).
     */
    private function isPlaceholderId(string $id): bool
    {
        return str_starts_with($id, '<') || str_starts_with($id, 'dry-run');
    }

    /**
     * Build the service, applying the env-file fallback, dry-run flag, and the
     * production write gate.
     */
    private function makeService(bool $writeIntent): ZitadelManagementService
    {
        $this->loadEnvFallback();
        $flags = $this->flags();
        $dryRun = isset($flags['dry-run']);

        $config = $this->di->get('config');
        try {
            $service = ZitadelManagementService::fromConfig($config->zitadel, $dryRun);
        } catch (ZitadelApiException $e) {
            $this->fail($e->getMessage());
        }

        // Production write gate: writes against non-local instances need --yes.
        // Reads are always allowed — they change nothing. --dry-run never writes,
        // so it bypasses the gate by construction.
        if ($writeIntent && !$dryRun && !isset($flags['yes'])) {
            $host = parse_url($service->baseUrl(), PHP_URL_HOST) ?: '';
            if (!in_array($host, self::LOCAL_HOSTS, true)) {
                $this->fail(
                    "refusing to WRITE against non-local instance '{$host}' without --yes " .
                    '(or re-run with --dry-run to preview)'
                );
            }
        }
        return $service;
    }

    /**
     * Projects live in their OWNING org, and org-scoped management endpoints
     * resolve them only within that org's context. Prefer an explicit
     * ZITADEL_OWNER_ORG_ID; otherwise resolve ZITADEL_OWNER_ORG (default
     * `advws`) and set it as the context — the same header provision.sh sends
     * on every management call.
     */
    private function applyOwnerOrgContext(ZitadelManagementService $service): void
    {
        $ownerOrgId = getenv('ZITADEL_OWNER_ORG_ID') ?: (getenv('ZITADEL_ORG_ID') ?: '');
        if ($ownerOrgId !== '') {
            $service->setOrgContext($ownerOrgId);
            echo "owner org id: {$ownerOrgId}\n";
            return;
        }

        $ownerOrgName = getenv('ZITADEL_OWNER_ORG') ?: 'advws';
        $org = $service->findOrgByName($ownerOrgName);
        if ($org === null) {
            $this->fail("owner org '{$ownerOrgName}' not found — set ZITADEL_OWNER_ORG or ZITADEL_OWNER_ORG_ID if it differs");
        }
        $service->setOrgContext((string) $org['id']);
        echo "owner org '{$ownerOrgName}' id: {$org['id']}\n";
    }

    /**
     * Load missing ZITADEL_* values from the git-ignored provision .env.
     * Existing environment variables always win; nothing is printed.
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

    /** @return string[] positional arguments (everything not starting with --) */
    private function positionalArgs(): array
    {
        $args = [];
        foreach ($this->dispatcher->getParams() as $param) {
            if (!is_string($param) || !str_starts_with($param, '--')) {
                $args[] = (string) $param;
            }
        }
        return $args;
    }

    /** @return array<string, string|true> */
    private function flags(): array
    {
        $flags = [];
        foreach ($this->dispatcher->getParams() as $param) {
            if (!is_string($param) || !str_starts_with($param, '--')) {
                continue;
            }
            $param = substr($param, 2);
            if (str_contains($param, '=')) {
                [$key, $value] = explode('=', $param, 2);
                $flags[$key] = $value;
            } else {
                $flags[$param] = true;
            }
        }
        return $flags;
    }

    /**
     * @param string[] $names
     * @return string[]
     */
    private function requireArgs(array $names): array
    {
        $args = $this->positionalArgs();
        if (count($args) < count($names)) {
            $missing = implode(', ', array_slice($names, count($args)));
            $this->fail('missing argument(s): ' . $missing . ' — run `php app/console.php zitadel` for usage');
        }
        return array_slice($args, 0, count($names));
    }

    private function printDryRunLog(ZitadelManagementService $service): void
    {
        foreach ($service->dryRunLog() as $line) {
            echo "{$line}\n";
        }
    }

    private function printRoleDrift(array $result): void
    {
        $drift = $result['roleDrift'] ?? null;
        if ($drift === null || $drift === []) {
            return;
        }
        if (isset($drift['existing'], $drift['wanted']) && is_array($drift['existing'])) {
            echo 'WARN role drift — existing=[' . implode(',', $drift['existing']) . '] wanted=['
                . implode(',', $drift['wanted']) . "]\n";
            return;
        }
        if (is_array($drift)) {
            echo 'WARN role drift — missing=[' . implode(',', $drift) . "] — union reconciliation planned/applied automatically; existing extra roles preserved\n";
        }
    }

    /**
     * Boolean option override: --<name> forces true, --no-<name> forces false,
     * neither preserves the current value. Passing both is an operator error.
     * Explicit values are parsed strictly: true/1/yes/on enable, false/0/no/off
     * disable — anything else is a usage error rather than a silent truthy.
     */
    private function boolOverride(array $flags, string $name, bool $current): bool
    {
        $on = isset($flags[$name]);
        $off = isset($flags['no-' . $name]);
        if ($on && $off) {
            $this->fail("conflicting flags --{$name} and --no-{$name}");
        }
        if ($on) {
            return $this->strictBoolFlag($flags[$name], "--{$name}");
        }
        if ($off) {
            return !$this->strictBoolFlag($flags['no-' . $name], "--no-{$name}");
        }
        return $current;
    }

    /**
     * Strict boolean flag value: bare presence (true) means enable; string
     * values must be a recognized boolean token.
     */
    private function strictBoolFlag($value, string $flagName): bool
    {
        if ($value === true) {
            return true;
        }
        $normalized = strtolower(trim((string) $value));
        if (in_array($normalized, ['true', '1', 'yes', 'on'], true)) {
            return true;
        }
        if (in_array($normalized, ['false', '0', 'no', 'off'], true)) {
            return false;
        }
        $this->fail("{$flagName} expects a boolean value (true/false); got '{$value}'");
    }

    private function bool(bool $value): string
    {
        return $value ? 'true' : 'false';
    }

    private function fail(string $message): void
    {
        fwrite(STDERR, "ERROR {$message}\n");
        exit(1);
    }
}
