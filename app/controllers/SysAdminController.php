<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Http\Response;
use Phalcon\Mvc\Controller;

/**
 * System Admin portal — platform-wide administration for Super Admins.
 *
 * Hosts the central tenant registry (Phase 1 of the Keycloak/central-tenant
 * plan): tenant CRUD screens, tenant_system_links management, and a
 * session-authenticated JSON API under /api/tenants.
 *
 * All actions require an authenticated session with role 'Super Admin'.
 */
class SysAdminController extends Controller
{
    use HasLocale;

    public function initialize(): void
    {
        $this->db = $this->getDI()->get('db');
        $isApi = str_starts_with($this->dispatcher->getActionName(), 'api');

        // The sysadmin portal has its own login and session (sys_auth),
        // separate from the regular app login (auth).
        $user = $this->session->get('sys_auth');
        if (!$user) {
            if ($isApi) {
                $this->sendJsonError(401, 'Authentication required.');
            }
            $returnUrl = $_SERVER['REQUEST_URI'] ?? '/sysadmin';
            $this->response->redirect('/sysadmin/login?returnUrl=' . urlencode($returnUrl))->send();
            exit;
        }

        // Re-load the admin user and re-verify the Super Admin role on every
        // request — this catches the case where a Super Admin is demoted
        // while their sys_auth session is still alive.
        $row = $this->db->fetchOne(
            "SELECT role, must_change_password FROM admin_users WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => (int) $user['id']]
        );

        if (!$row || $row['role'] !== 'Super Admin') {
            $this->session->remove('sys_auth');
            if ($isApi) {
                $this->sendJsonError(403, 'Super Admin access required.');
            }
            $this->response->redirect('/sysadmin/login')->send();
            exit;
        }

        // Force password change before allowing admin work.
        if ((int) $row['must_change_password'] === 1) {
            if ($isApi) {
                $this->sendJsonError(403, 'Password change required.');
            }
            $this->response->redirect('/change-password')->send();
            exit;
        }

        $this->view->setVar('user', (object) $user);
        $this->shareLocaleToView();
    }

    /**
     * Language switching for sysadmin portal pages. Mirrors
     * IndexController::setLanguageAction but authenticates via sys_auth.
     */
    public function setLanguageAction()
    {
        $code = trim($this->request->getPost('language_code', 'string', ''));
        $default = LocaleService::DEFAULT_LANGUAGE;

        if ($this->locale->isSupported($code)) {
            if ($code === $default) {
                $this->session->remove('active_language');
            } else {
                $this->session->set('active_language', $code);
            }
        } elseif ($code !== '') {
            $this->session->set('active_language', $code);
        }

        $auth = $this->session->get('sys_auth') ?: $this->session->get('auth');
        if ($auth && !empty($auth['id'])) {
            $storeCode = ($code === '' || $code === $default) ? null : $code;
            $this->db->execute(
                "UPDATE admin_users SET preferred_language = :lang WHERE id = :id",
                ['lang' => $storeCode, 'id' => (int) $auth['id']]
            );
        }

        $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/sysadmin');
    }

    // =========================================================
    // Dashboard
    // =========================================================

    public function indexAction()
    {
        $this->view->setVar('title', $this->locale->t('sysadmin.dashboard.title'));

        $counts = [
            'tenants'        => (int) $this->db->fetchOne("SELECT COUNT(*) AS c FROM tenants", DbEnum::FETCH_ASSOC)['c'],
            'companies'      => (int) $this->db->fetchOne("SELECT COUNT(*) AS c FROM companies", DbEnum::FETCH_ASSOC)['c'],
            'admin_users'    => (int) $this->db->fetchOne("SELECT COUNT(*) AS c FROM admin_users", DbEnum::FETCH_ASSOC)['c'],
            'super_admins'   => (int) $this->db->fetchOne("SELECT COUNT(*) AS c FROM admin_users WHERE role = 'Super Admin'", DbEnum::FETCH_ASSOC)['c'],
            'tenant_admins'  => (int) $this->db->fetchOne("SELECT COUNT(DISTINCT admin_user_id) AS c FROM tenant_user_map WHERE role = 'tenant_admin'", DbEnum::FETCH_ASSOC)['c'],
        ];

        $recentActivity = $this->db->fetchAll(
            "SELECT al.id, al.action, al.target_table, al.target_id, al.created_at, au.name AS admin_user_name " .
            "FROM activity_logs al LEFT JOIN admin_users au ON au.id = al.admin_user_id " .
            "ORDER BY al.id DESC LIMIT 10",
            DbEnum::FETCH_ASSOC
        );

        $this->view->setVar('counts', $counts);
        $this->view->setVar('recentActivity', $recentActivity);
        $this->view->pick('sysadmin/dashboard');
    }

    /**
     * Module diagram page — renders the Mermaid architecture docs
     * (resource/mdArchitect/12-SysAdmin-Module.md) in the portal.
     */
    public function diagramAction()
    {
        $this->view->setVar('title', $this->locale->t('sysadmin.diagram.title'));
        $this->view->pick('sysadmin/diagram');
    }

    public function notificationTestAction()
    {
        $this->renderNotificationTest($this->notificationTestDefaults());
    }

    public function notificationTestPublishAction()
    {
        $input = [
            'central_tenant_id' => (int) $this->request->getPost('central_tenant_id', 'int', 0),
            'target_system' => trim((string) $this->request->getPost('target_system', null, 'hr')),
            'target_tenant_id' => trim((string) $this->request->getPost('target_tenant_id', null, '')),
            'zitadel_sub' => trim((string) $this->request->getPost('zitadel_sub', null, '')),
            'remote_user_id' => trim((string) $this->request->getPost('remote_user_id', null, '')),
            'template_code' => trim((string) $this->request->getPost('template_code', null, 'test.simple')),
            'category' => trim((string) $this->request->getPost('category', null, 'test')),
            'external_ref_id' => trim((string) $this->request->getPost('external_ref_id', null, '')),
            'vars_json' => trim((string) $this->request->getPost('vars_json', null, '')),
            'idempotency_key' => trim((string) $this->request->getPost('idempotency_key', null, '')),
        ];

        [$envelope, $error] = $this->buildNotificationTestEnvelope($input);
        if ($error !== null) {
            $this->flashSession->error($error);
            return $this->renderNotificationTest($input);
        }

        try {
            $result = $this->di->get('notificationTestService')->publish($envelope, $this->config->rabbitmq);
            $result['published_at'] = gmdate('c');
            $result['idempotency_key'] = $envelope['idempotency_key'];
            $result['recipient_sub'] = $envelope['recipients'][0]['zitadel_sub'];
            $safeKey = str_replace("'", "''", (string) $envelope['idempotency_key']);
            $safeSub = str_replace("'", "''", (string) $envelope['recipients'][0]['zitadel_sub']);
            $result['verification_sql'] = "SELECT * FROM notification_tasks WHERE idempotency_key = '" . $safeKey . "';\n"
                . "SELECT * FROM user_notifications WHERE zitadel_sub = '" . $safeSub . "' ORDER BY created_at DESC LIMIT 5;";
            $this->flashSession->success($this->locale->t('sysadmin.notification_test.published'));
            $input['idempotency_key'] = 'manual-test:' . gmdate('Ymd-His') . ':' . bin2hex(random_bytes(4));
            return $this->renderNotificationTest($input, $result);
        } catch (Throwable $e) {
            $this->flashSession->error($this->locale->t('sysadmin.notification_test.publish_failed') . ' ' . $e->getMessage());
            return $this->renderNotificationTest($input, null, json_encode($envelope, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT), $e->getMessage());
        }
    }

    private function renderNotificationTest(array $input, ?array $result = null, ?string $envelopeJson = null, ?string $publishError = null): void
    {
        $tenants = $this->db->fetchAll(
            "SELECT id, public_id, name, slug FROM tenants ORDER BY name ASC",
            DbEnum::FETCH_ASSOC
        );
        $links = $this->db->fetchAll(
            "SELECT tenant_id, system, remote_public_id, remote_name FROM tenant_system_links ORDER BY tenant_id ASC, system ASC",
            DbEnum::FETCH_ASSOC
        );
        $linkMap = [];
        foreach ($links as $link) {
            $linkMap[$link['tenant_id'] . ':' . $link['system']] = [
                'tenant_id' => (int) $link['tenant_id'],
                'system' => (string) $link['system'],
                'remote_public_id' => (string) $link['remote_public_id'],
                'remote_name' => (string) ($link['remote_name'] ?? ''),
            ];
        }

        $this->view->setVar('title', $this->locale->t('sysadmin.notification_test.title'));
        $this->view->setVar('tenants', $tenants);
        $this->view->setVar('links', $links);
        $this->view->setVar('linkMapJson', json_encode($linkMap, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT));
        $jsI18n = [];
        foreach ([
            'defaultVars' => 'defaultvars', 'jsonObjectRequired' => 'jsonobjectrequired',
            'validJson' => 'validjson', 'checkTenant' => 'checktenant', 'checkLink' => 'checklink',
            'checkTargetTenant' => 'checktargettenant', 'checkSub' => 'checksub',
            'checkRemoteUser' => 'checkremoteuser', 'checkTemplate' => 'checktemplate',
            'checkVars' => 'checkvars', 'checkKey' => 'checkkey', 'contextEmpty' => 'contextempty',
            'linkResolved' => 'linkresolved', 'linkMissing' => 'linkmissing',
            'linkMissingHelp' => 'linkmissinghelp', 'contextTenant' => 'contexttenant',
            'contextSystem' => 'contextsystem', 'autoResolved' => 'autoresolved',
            'manualRequired' => 'manualrequired', 'manualOverride' => 'manualoverride',
            'ready' => 'ready', 'notReady' => 'notready',
            'copied' => 'copied', 'copyFailed' => 'copyfailed', 'validationErrors' => 'validationerrors',
        ] as $jsKey => $translationKey) {
            $jsI18n[$jsKey] = $this->locale->t('sysadmin.notification_test.js.' . $translationKey);
        }
        $this->view->setVar('jsI18nJson', json_encode($jsI18n, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT));
        $this->view->setVar('input', $input);
        $this->view->setVar('result', $result);
        $this->view->setVar('envelopeJson', $envelopeJson);
        $this->view->setVar('publishError', $publishError);
        $this->view->setVar('systems', TenantSystemLinks::SATELLITE_SYSTEMS);
        $this->view->pick('sysadmin/notification-test');
    }

    private function notificationTestDefaults(): array
    {
        return [
            'central_tenant_id' => 0,
            'target_system' => 'hr',
            'target_tenant_id' => '',
            'zitadel_sub' => '',
            'remote_user_id' => '',
            'template_code' => 'test.simple',
            'category' => 'test',
            'external_ref_id' => 'MANUAL-TEST',
            'vars_json' => json_encode(['name' => 'Platform Central'], JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT),
            'idempotency_key' => 'manual-test:' . gmdate('Ymd-His') . ':' . bin2hex(random_bytes(4)),
        ];
    }

    private function normalizeJsonInput(string $raw): string
    {
        $raw = preg_replace('/^\xEF\xBB\xBF/', '', trim($raw)) ?? trim($raw);
        if (!str_contains($raw, '"') && str_contains($raw, '&quot;')) {
            $raw = html_entity_decode($raw, ENT_QUOTES | ENT_HTML5, 'UTF-8');
        }
        return $raw;
    }

    private function buildNotificationTestEnvelope(array $input): array
    {
        if ($input['central_tenant_id'] <= 0) {
            return [null, $this->locale->t('sysadmin.notification_test.err_tenant')];
        }
        $tenant = $this->db->fetchOne(
            "SELECT id FROM tenants WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $input['central_tenant_id']]
        );
        if (!$tenant) {
            return [null, $this->locale->t('sysadmin.notification_test.err_tenant')];
        }

        if (!in_array($input['target_system'], TenantSystemLinks::SATELLITE_SYSTEMS, true)) {
            return [null, $this->locale->t('sysadmin.notification_test.err_system')];
        }

        if ($input['target_tenant_id'] === '') {
            $link = $this->db->fetchOne(
                "SELECT remote_public_id FROM tenant_system_links WHERE tenant_id = :tid AND system = :system LIMIT 1",
                DbEnum::FETCH_ASSOC,
                ['tid' => $input['central_tenant_id'], 'system' => $input['target_system']]
            );
            if ($link) {
                $input['target_tenant_id'] = (string) $link['remote_public_id'];
            }
        }

        foreach (['target_tenant_id', 'zitadel_sub', 'remote_user_id', 'template_code', 'idempotency_key'] as $field) {
            if ((string) $input[$field] === '') {
                return [null, $this->locale->t('sysadmin.notification_test.err_required') . ' ' . $field];
            }
        }

        if (!preg_match('/^[A-Za-z0-9_.-]+$/', $input['template_code'])
            || !preg_match('/^[A-Za-z0-9_.-]+$/', $input['category'])) {
            return [null, $this->locale->t('sysadmin.notification_test.err_format')];
        }

        $vars = ['name' => 'Platform Central'];
        if ($input['vars_json'] !== '') {
            $rawVars = $this->normalizeJsonInput($input['vars_json']);
            $decodedObject = json_decode($rawVars);
            if (json_last_error() !== JSON_ERROR_NONE) {
                return [null, $this->locale->t('sysadmin.notification_test.err_vars_detail', ['error' => json_last_error_msg()])];
            }
            if (!$decodedObject instanceof stdClass) {
                return [null, $this->locale->t('sysadmin.notification_test.err_vars_object')];
            }
            $decoded = json_decode($rawVars, true);
            if (!is_array($decoded)) {
                return [null, $this->locale->t('sysadmin.notification_test.err_vars_detail', ['error' => json_last_error_msg()])];
            }
            $vars = $decoded;
        }

        $envelope = [
            'idempotency_key' => $input['idempotency_key'],
            'central_tenant_id' => $input['central_tenant_id'],
            'source_system' => 'platform-central',
            'target_system' => $input['target_system'],
            'target_tenant_id' => (string) $input['target_tenant_id'],
            'external_ref_id' => $input['external_ref_id'] !== '' ? $input['external_ref_id'] : 'MANUAL-TEST',
            'category' => $input['category'],
            'task_type' => 'ORDINARY',
            'template_code' => $input['template_code'],
            'vars' => $vars,
            'ttl_seconds' => null,
            'allow_reply' => false,
            'recipients' => [[
                'zitadel_sub' => $input['zitadel_sub'],
                'remote_user_id' => $input['remote_user_id'],
            ]],
        ];

        return [$envelope, null];
    }

    // =========================================================
    // Tenant registry — screens
    // =========================================================

    public function tenantsAction()
    {
        $this->view->setVar('title', $this->locale->t('sysadmin.tenants.title'));

        $tenants = $this->db->fetchAll(
            "SELECT t.id, t.public_id, t.name, t.slug, t.status, t.plan, t.billing_email, t.created_at, " .
            "(SELECT COUNT(*) FROM companies c WHERE c.tenant_id = t.id) AS companies_count, " .
            "(SELECT COUNT(*) FROM tenant_user_map tum WHERE tum.tenant_id = t.id) AS users_count, " .
            "(SELECT COUNT(*) FROM tenant_system_links tsl WHERE tsl.tenant_id = t.id) AS links_count " .
            "FROM tenants t ORDER BY t.name ASC",
            DbEnum::FETCH_ASSOC
        );

        $this->view->setVar('tenants', $tenants);
        $this->view->pick('sysadmin/tenants');
    }

    public function tenantsCreateAction()
    {
        $this->view->setVar('title', $this->locale->t('sysadmin.tenants.new'));
        $this->view->setVar('mode', 'create');
        $this->view->setVar('systems', TenantSystemLinks::SATELLITE_SYSTEMS);
        $this->view->setVar('systemTypes', $this->systemTypeMap());
        $this->view->pick('sysadmin/tenants-action');
    }

    public function tenantsStoreAction()
    {
        $input = $this->tenantInput();
        $error = $this->validateTenantInput($input);
        if ($error !== null) {
            $this->flashSession->error($error);
            return $this->response->redirect('/sysadmin/tenants/create');
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM tenants WHERE slug = :slug LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['slug' => $input['slug']]
        );
        if ($existing) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_slug_duplicate'));
            return $this->response->redirect('/sysadmin/tenants/create');
        }

        $this->db->execute(
            "INSERT INTO tenants (public_id, name, slug, status, plan, billing_email, created_at) " .
            "VALUES (UUID(), :name, :slug, :status, :plan, :billing_email, NOW())",
            [
                'name'          => $input['name'],
                'slug'          => $input['slug'],
                'status'        => $input['status'],
                'plan'          => $input['plan'],
                'billing_email' => $input['billing_email'],
            ]
        );

        // Map the creator to the new tenant so they can enter its workspace.
        $newTenantId = (int) $this->db->lastInsertId();
        $auth = $this->session->get('sys_auth');
        $this->db->execute(
            "INSERT IGNORE INTO tenant_user_map (admin_user_id, tenant_id, role, created_at) " .
            "VALUES (:admin_user_id, :tenant_id, 'tenant_admin', NOW())",
            ['admin_user_id' => (int) $auth['id'], 'tenant_id' => $newTenantId]
        );

        // Provision satellite links for the systems ticked on the form.
        $linkErrors = $this->provisionTenantLinks($newTenantId);
        if ($linkErrors !== []) {
            $this->flashSession->error(
                $this->locale->t('sysadmin.flash.tenant_created_links_failed', ['n' => count($linkErrors)])
                . ' ' . implode('; ', $linkErrors)
            );
            return $this->response->redirect('/sysadmin/tenants/edit/' . $newTenantId);
        }

        // Eager ZITADEL onboarding (plan 06 D7): org + metadata link + project
        // grants. Failure never fails tenant creation — central state is
        // primary; the tenants page offers the explicit retry button.
        $onboardWarning = $this->runOnboardReconcile($newTenantId);

        $this->flashSession->success($this->locale->t('sysadmin.flash.tenant_created'));
        if ($onboardWarning !== null) {
            $this->flashSession->warning($onboardWarning);
        }
        return $this->response->redirect('/sysadmin/tenants');
    }

    public function tenantsEditAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $tenant = $this->fetchTenant($id);

        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $links = $this->db->fetchAll(
            "SELECT id, system, remote_public_id, remote_name, sync_status, remote_updated_at, last_synced_at, last_error " .
            "FROM tenant_system_links WHERE tenant_id = :tenant_id ORDER BY system ASC",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $id]
        );

        $linkedSystems = array_column($links, 'system');
        $availableSystems = array_values(array_diff(TenantSystemLinks::SYSTEMS, $linkedSystems));

        $syncSummary = [
            'total'    => count($links),
            'synced'   => 0,
            'pending'  => 0,
            'failed'   => 0,
            'metadata' => 0,
            'unlinked' => 0,
        ];
        foreach ($links as $link) {
            $status = (string) ($link['sync_status'] ?? '');
            if (in_array($status, ['synced', 'pending', 'failed', 'metadata', 'unlinked'], true)) {
                $syncSummary[$status]++;
            } else {
                $syncSummary['pending']++;
            }
        }

        $tenantStats = $this->db->fetchOne(
            "SELECT " .
            "(SELECT COUNT(*) FROM companies c WHERE c.tenant_id = :tenant_id_companies) AS companies_count, " .
            "(SELECT COUNT(*) FROM tenant_user_map tum WHERE tum.tenant_id = :tenant_id_users) AS users_count",
            DbEnum::FETCH_ASSOC,
            ['tenant_id_companies' => $id, 'tenant_id_users' => $id]
        ) ?: ['companies_count' => 0, 'users_count' => 0];

        // SSO provisioning state (Stage 3 — plan 06 D10): mirror rows grouped
        // per user, the zitadel link state driving the card's inert/active
        // mode, and the linked satellites offered in the add form.
        $provisioning = $this->di->get('zitadelProvisioningService');
        $ssoRows = [];
        try {
            $ssoRows = $provisioning->listSsoUsers($id);
        } catch (\Throwable $e) {
            // Table may not exist yet (migration 002 pending) — the card
            // renders inert rather than breaking the tenants page.
        }
        $ssoUsers = [];
        foreach ($ssoRows as $row) {
            $email = (string) $row['email'];
            if (!isset($ssoUsers[$email])) {
                $ssoUsers[$email] = [
                    'email' => $email,
                    'display_name' => (string) $row['display_name'],
                    'zitadel_user_id' => $row['zitadel_user_id'],
                    'invited_at' => $row['invited_at'],
                    'assignments' => [],
                    'has_failed' => false,
                    'has_synced' => false,
                ];
            }
            $ssoUsers[$email]['assignments'][] = $row;
            if ($row['sync_status'] === 'failed') {
                $ssoUsers[$email]['has_failed'] = true;
            }
            if ($row['sync_status'] === 'synced') {
                $ssoUsers[$email]['has_synced'] = true;
            }
            if (empty($ssoUsers[$email]['zitadel_user_id']) && !empty($row['zitadel_user_id'])) {
                $ssoUsers[$email]['zitadel_user_id'] = $row['zitadel_user_id'];
            }
            if (empty($ssoUsers[$email]['invited_at']) && !empty($row['invited_at'])) {
                $ssoUsers[$email]['invited_at'] = $row['invited_at'];
            }
        }

        $ssoZitadelLinked = false;
        foreach ($links as $link) {
            if ($link['system'] === 'zitadel' && $link['sync_status'] !== 'unlinked') {
                $ssoZitadelLinked = true;
                break;
            }
        }
        $ssoLinkedSatellites = array_values(array_filter(
            $linkedSystems,
            static fn ($system) => TenantSystemLinks::isSatelliteSystem((string) $system)
        ));

        $ssoWarnings = [];
        try {
            $ssoWarnings = $provisioning->superAdminWarnings($id);
        } catch (\Throwable $e) {
            // Same migration-pending tolerance as the listing above.
        }

        $ssoPendingInvites = 0;
        try {
            $pending = $this->db->fetchOne(
                "SELECT COUNT(*) AS c FROM tenant_sso_users
                 WHERE tenant_id = :tid AND invited_at IS NULL AND sync_status = :synced
                   AND zitadel_user_id IS NOT NULL AND zitadel_user_id != ''",
                DbEnum::FETCH_ASSOC,
                ['tid' => $id, 'synced' => TenantSsoUsers::SYNC_SYNCED]
            );
            $ssoPendingInvites = (int) ($pending['c'] ?? 0);
        } catch (\Throwable $e) {
            // Same migration-pending tolerance.
        }

        $this->view->setVar('title', $this->locale->t('sysadmin.tenants.edit.title'));
        $this->view->setVar('mode', 'edit');
        $this->view->setVar('tenant', $tenant);
        $this->view->setVar('links', $links);
        $this->view->setVar('availableSystems', $availableSystems);
        $this->view->setVar('systemTypes', $this->systemTypeMap());
        $this->view->setVar('syncSummary', $syncSummary);
        $this->view->setVar('tenantStats', $tenantStats);
        $this->view->setVar('ssoUsers', $ssoUsers);
        $this->view->setVar('ssoZitadelLinked', $ssoZitadelLinked);
        $this->view->setVar('ssoLinkedSatellites', $ssoLinkedSatellites);
        $this->view->setVar('ssoWarnings', $ssoWarnings);
        $this->view->setVar('ssoPendingInvites', $ssoPendingInvites);
        $this->view->setVar('ssoRoles', TenantSsoUsers::ROLES);
        $this->view->pick('sysadmin/tenants-action');
    }

    public function tenantsUpdateAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $tenant = $this->fetchTenant($id);

        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $input = $this->tenantInput();
        $error = $this->validateTenantInput($input);
        if ($error !== null) {
            $this->flashSession->error($error);
            return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM tenants WHERE slug = :slug AND id != :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['slug' => $input['slug'], 'id' => $id]
        );
        if ($existing) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_slug_duplicate'));
            return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
        }

        $this->db->execute(
            "UPDATE tenants SET name = :name, slug = :slug, status = :status, plan = :plan, billing_email = :billing_email WHERE id = :id",
            [
                'id'            => $id,
                'name'          => $input['name'],
                'slug'          => $input['slug'],
                'status'        => $input['status'],
                'plan'          => $input['plan'],
                'billing_email' => $input['billing_email'],
            ]
        );

        // Push the updated tenant row out to every linked satellite.
        $results = $this->di->get('tenantSyncService')->syncTenantLinks($id);
        $failures = count(array_filter($results, static fn ($r) => !$r['ok']));
        if ($failures > 0) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.links_resync_failed', ['n' => $failures]));
            return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
        }

        // Refresh the peer directory — remote_name defaults may embed the
        // tenant name, which can change here.
        $this->di->get('tenantSyncService')->syncPeerDirectory($id);

        $this->flashSession->success($this->locale->t('sysadmin.flash.tenant_updated'));
        return $this->response->redirect('/sysadmin/tenants');
    }

    /**
     * Full link + peer-directory reconciliation, triggered from the
     * Tenants page modal. Returns the same report the CLI task prints.
     */
    public function tenantsReconcileAction()
    {
        $result = $this->di->get('tenantSyncService')->reconcileAll();
        return $this->jsonResponse(true, 'Reconcile completed.', $result);
    }

    /**
     * Delete a tenant and everything under it: company-scoped rows,
     * companies, links, tenant memberships, and notification rows keyed by
     * central_tenant_id.
     */
    public function tenantsDeleteAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $tenant = $this->fetchTenant($id);

        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $this->db->begin();
        try {
            $this->deleteTenantCascade($id);
            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollback();
            $this->flashSession->error($this->locale->t('flash.error'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        // Wipe the tenant from every satellite's peer directory.
        $this->di->get('tenantSyncService')->purgePeerDirectory((string) $tenant['public_id']);
        $zitadelOrgErrors = $this->di->get('tenantSyncService')->syncZitadelOrgDirectories();
        if ($zitadelOrgErrors !== []) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.zitadel_org_sync_failed', ['error' => implode('; ', $zitadelOrgErrors)]));
        }
        $centralTenantMapErrors = $this->di->get('tenantSyncService')->syncCentralTenantMapDirectories();
        if ($centralTenantMapErrors !== []) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.central_tenant_map_sync_failed', ['error' => implode('; ', $centralTenantMapErrors)]));
        }

        $this->flashSession->success($this->locale->t('sysadmin.flash.tenant_deleted'));
        return $this->response->redirect('/sysadmin/tenants');
    }

    // =========================================================
    // Tenant system links (Phase 1 — link management)
    // =========================================================

    public function linksStoreAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $tenant = $this->fetchTenant($id);

        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $redirect = '/sysadmin/tenants/edit/' . $id;
        $system = trim($this->request->getPost('system', 'string', ''));
        $remotePublicId = trim($this->request->getPost('remote_public_id', 'string', ''));
        $remoteName = trim($this->request->getPost('remote_name', 'string', ''));

        // Blank remote id on a satellite system means provision a new remote
        // tenant keyed by the central tenant's public_id. Metadata systems such
        // as ZITADEL cannot be auto-provisioned here and require an explicit ID.
        if ($remotePublicId === '' && TenantSystemLinks::isSatelliteSystem($system)) {
            $remotePublicId = (string) $tenant['public_id'];
        }

        $error = $this->createLinkAndSync($id, $system, $remotePublicId, $remoteName);
        if ($error !== null) {
            $this->flashSession->error($error);
            return $this->response->redirect($redirect);
        }

        // Re-publish the peer directory only when satellite membership changed.
        if (TenantSystemLinks::isSatelliteSystem($system)) {
            $this->di->get('tenantSyncService')->syncPeerDirectory($id);
        }
        $zitadelOrgErrors = $this->di->get('tenantSyncService')->syncZitadelOrgDirectories();
        if ($zitadelOrgErrors !== []) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.zitadel_org_sync_failed', ['error' => implode('; ', $zitadelOrgErrors)]));
        }
        if (TenantSystemLinks::isSatelliteSystem($system)) {
            $centralTenantMapErrors = $this->di->get('tenantSyncService')->syncCentralTenantMapDirectories();
            if ($centralTenantMapErrors !== []) {
                $this->flashSession->error($this->locale->t('sysadmin.flash.central_tenant_map_sync_failed', ['error' => implode('; ', $centralTenantMapErrors)]));
            }
        }

        // Satellite membership changed — reconcile zitadel project grants so
        // the new satellite becomes grantable for this tenant (plan 06 D7).
        if (TenantSystemLinks::isSatelliteSystem($system)) {
            $onboardWarning = $this->runOnboardReconcile($id);
            if ($onboardWarning !== null) {
                $this->flashSession->warning($onboardWarning);
            }
        }

        $this->flashSession->success($this->locale->t('sysadmin.flash.link_saved'));
        return $this->response->redirect($redirect);
    }

    // =========================================================
    // SSO user provisioning (Stage 3 — plan 06 D10)
    // =========================================================

    /**
     * Explicit onboarding trigger — the "Provision ZITADEL org" button on
     * tenants whose link is missing, and the retry surface after a failed
     * creation-time onboarding.
     */
    public function ssoOnboardAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $tenant = $this->fetchTenant($id);
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $result = $this->di->get('zitadelProvisioningService')->onboardTenant($id);
        $this->flashProvisioningResult($result, 'sysadmin.flash.sso_onboarded');
        return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
    }

    public function ssoUsersStoreAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $tenant = $this->fetchTenant($id);
        $redirect = '/sysadmin/tenants/edit/' . $id;
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $email = trim((string) $this->request->getPost('email', 'string', ''));
        $displayName = trim((string) $this->request->getPost('display_name', 'string', ''));
        $roles = $this->request->getPost('roles');

        $assignments = [];
        if (is_array($roles)) {
            foreach ($roles as $system => $role) {
                $system = trim((string) $system);
                $role = trim((string) $role);
                if ($system === '' || $role === '') {
                    continue;
                }
                $assignments[$system] = $role;
            }
        }

        if ($email === '' || $assignments === []) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_invalid'));
            return $this->response->redirect($redirect);
        }

        $result = $this->di->get('zitadelProvisioningService')->addSsoUser($id, $email, $displayName, $assignments);
        $this->flashProvisioningResult($result, 'sysadmin.flash.sso_user_added');
        return $this->response->redirect($redirect);
    }

    /**
     * Read-only diagnosis for one assignment. Unlike retry-by-email, this is
     * available for synced rows too because mirror state is not live truth.
     */
    public function ssoUsersDiagnoseAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $rowId = (int) $this->dispatcher->getParam('row_id');
        $tenant = $this->fetchTenant($id);
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $row = $this->db->fetchOne(
            "SELECT * FROM tenant_sso_users WHERE id = :row_id AND tenant_id = :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['row_id' => $rowId, 'tenant_id' => $id]
        );
        if (!$row) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_not_found'));
            return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
        }

        $diagnosis = $this->di->get('zitadelProvisioningService')->diagnoseSyncRow($rowId);
        $projectFlagsFailed = false;
        foreach ($diagnosis['checks'] as $check) {
            if (($check['key'] ?? '') === 'project_flags' && ($check['status'] ?? '') === 'fail') {
                $projectFlagsFailed = true;
                break;
            }
        }
        $this->view->setVar('title', $this->locale->t('sysadmin.sso_users.diagnosis_title'));
        $this->view->setVar('tenant', $tenant);
        $this->view->setVar('ssoRow', $row);
        $this->view->setVar('diagnosis', $diagnosis);
        $this->view->setVar('projectFlagsFailed', $projectFlagsFailed);
        $this->view->setVar('projectRepairConfirmJs', json_encode(
            $this->locale->t('sysadmin.sso_users.project_repair_confirm', ['system' => (string) $row['system']]),
            JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT
        ));
        $this->view->pick('sysadmin/sso-user-diagnose');
    }

    /**
     * Idempotently repair one assignment through the same convergence path as
     * the CLI retry. Safe because it ensures intended grants/rows; it does not
     * revoke extra access, delete users, or overwrite satellite-local roles.
     */
    public function ssoUsersRepairAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $rowId = (int) $this->dispatcher->getParam('row_id');
        $diagnoseUrl = '/sysadmin/tenants/' . $id . '/sso-users/' . $rowId . '/diagnose';
        $tenant = $this->fetchTenant($id);
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $row = $this->db->fetchOne(
            "SELECT id FROM tenant_sso_users WHERE id = :row_id AND tenant_id = :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['row_id' => $rowId, 'tenant_id' => $id]
        );
        if (!$row) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_not_found'));
            return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
        }

        $result = $this->di->get('zitadelProvisioningService')->retrySyncRow($rowId);
        $this->flashProvisioningResult($result, 'sysadmin.flash.sso_user_synced');
        return $this->response->redirect($diagnoseUrl);
    }

    /**
     * Repair satellite project enforcement flags from the diagnosis page.
     * This is deliberately separate from per-assignment repair because the
     * project object is shared by every tenant org.
     */
    public function ssoUsersProjectRepairAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $rowId = (int) $this->dispatcher->getParam('row_id');
        $diagnoseUrl = '/sysadmin/tenants/' . $id . '/sso-users/' . $rowId . '/diagnose';
        $tenant = $this->fetchTenant($id);
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $row = $this->db->fetchOne(
            "SELECT id, system FROM tenant_sso_users WHERE id = :row_id AND tenant_id = :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['row_id' => $rowId, 'tenant_id' => $id]
        );
        if (!$row) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_not_found'));
            return $this->response->redirect('/sysadmin/tenants/edit/' . $id);
        }

        $result = $this->di->get('zitadelProvisioningService')->repairProjectFlagsForSystem((string) $row['system']);
        if (($result['ok'] ?? false) && !($result['updated'] ?? false)) {
            $this->flashSession->success($this->locale->t('sysadmin.flash.sso_project_flags_already_ok'));
        } else {
            $this->flashProvisioningResult($result, 'sysadmin.flash.sso_project_flags_repaired');
        }
        return $this->response->redirect($diagnoseUrl);
    }

    /**
     * Retry convergence for every failed mirror row of one user.
     */
    public function ssoUsersRetryAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $redirect = '/sysadmin/tenants/edit/' . $id;
        $email = trim((string) $this->request->getPost('email', 'string', ''));

        $rows = $this->db->fetchAll(
            "SELECT id FROM tenant_sso_users WHERE tenant_id = :tenant_id AND email = :email AND sync_status = :failed",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => $id, 'email' => $email, 'failed' => TenantSsoUsers::SYNC_FAILED]
        );
        if ($rows === []) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_not_found'));
            return $this->response->redirect($redirect);
        }

        $provisioning = $this->di->get('zitadelProvisioningService');
        $errors = [];
        foreach ($rows as $row) {
            $result = $provisioning->retrySyncRow((int) $row['id']);
            foreach ($result['errors'] as $error) {
                $errors[] = $error;
            }
        }

        if ($errors === []) {
            $this->flashSession->success($this->locale->t('sysadmin.flash.sso_user_synced'));
        } else {
            $this->flashSession->error(implode(' — ', array_slice($errors, 0, 3)));
        }
        return $this->response->redirect($redirect);
    }

    /**
     * Deprovision one user from this tenant across all satellites (plan 06 D8).
     */
    public function ssoUsersDeleteAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $redirect = '/sysadmin/tenants/edit/' . $id;
        $email = trim((string) $this->request->getPost('email', 'string', ''));

        if ($email === '') {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_not_found'));
            return $this->response->redirect($redirect);
        }

        $result = $this->di->get('zitadelProvisioningService')->removeSsoUser($id, $email);
        $this->flashProvisioningResult($result, 'sysadmin.flash.sso_user_removed');
        return $this->response->redirect($redirect);
    }

    /**
     * Send (or resend) the ZITADEL invite mail for one mirrored SSO user.
     */
    public function ssoUsersInviteAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $redirect = '/sysadmin/tenants/edit/' . $id;
        $email = trim((string) $this->request->getPost('email', 'string', ''));

        if ($email === '') {
            $this->flashSession->error($this->locale->t('sysadmin.flash.sso_user_not_found'));
            return $this->response->redirect($redirect);
        }

        $result = $this->di->get('zitadelProvisioningService')->inviteMirrorUser($id, $email);
        $this->flashProvisioningResult($result, 'sysadmin.flash.sso_invite_sent');
        return $this->response->redirect($redirect);
    }

    /**
     * Send invites to every silently-provisioned (invited_at IS NULL) synced
     * mirror row in this tenant — the UI entry of the invitePending wave.
     */
    public function ssoUsersInvitePendingAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $redirect = '/sysadmin/tenants/edit/' . $id;

        $result = $this->di->get('zitadelProvisioningService')->invitePending($id, null, false);
        $this->flashProvisioningResult($result, 'sysadmin.flash.sso_invites_sent');
        return $this->response->redirect($redirect);
    }

    /**
     * Best-effort onboarding reconcile shared by the creation hook, link
     * store, and the explicit button. Returns a warning string on failure,
     * null when onboarding converged (or has nothing to say).
     */
    private function runOnboardReconcile(int $tenantId): ?string
    {
        try {
            $result = $this->di->get('zitadelProvisioningService')->onboardTenant($tenantId);
        } catch (\Throwable $e) {
            return $this->locale->t('sysadmin.flash.sso_onboard_failed') . ' ' . $e->getMessage();
        }
        if (!$result['ok']) {
            return $this->locale->t('sysadmin.flash.sso_onboard_failed') . ' ' . implode('; ', array_slice($result['errors'], 0, 3));
        }
        return null;
    }

    /**
     * Translate a provisioning-service result into flash messages: one
     * success/warning/error summary, with technical detail appended for the
     * operator audience (sysadmin is internal staff tooling).
     */
    private function flashProvisioningResult(array $result, string $successKey): void
    {
        $warnings = $result['warnings'] ?? [];
        $errors = $result['errors'] ?? [];

        if ($result['ok']) {
            $this->flashSession->success($this->locale->t($successKey));
        } else {
            $this->flashSession->error(implode(' — ', array_slice($errors, 0, 3)));
        }
        foreach (array_slice($warnings, 0, 3) as $warning) {
            $this->flashSession->warning($warning);
        }
    }

    /**
     * Manual retry for a pending/failed link.
     */
    public function linksSyncAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $linkId = (int) $this->dispatcher->getParam('link_id');
        $redirect = '/sysadmin/tenants/edit/' . $id;

        $link = $this->db->fetchOne(
            "SELECT id, system FROM tenant_system_links WHERE id = :link_id AND tenant_id = :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['link_id' => $linkId, 'tenant_id' => $id]
        );
        if (!$link) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.link_not_found'));
            return $this->response->redirect($redirect);
        }

        $result = $this->di->get('tenantSyncService')->syncLinkById($linkId);
        if (!$result['ok']) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.link_sync_failed', ['error' => $result['error']]));
            return $this->response->redirect($redirect);
        }

        $this->flashSession->success($this->locale->t('sysadmin.flash.link_synced', ['system' => $link['system']]));
        return $this->response->redirect($redirect);
    }

    public function linksDeleteAction()
    {
        $id = (int) $this->dispatcher->getParam('id');
        $linkId = (int) $this->dispatcher->getParam('link_id');
        $redirect = '/sysadmin/tenants/edit/' . $id;

        $link = $this->db->fetchOne(
            "SELECT system FROM tenant_system_links WHERE id = :link_id AND tenant_id = :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['link_id' => $linkId, 'tenant_id' => $id]
        );

        $this->db->execute(
            "DELETE FROM tenant_system_links WHERE id = :link_id AND tenant_id = :tenant_id",
            ['link_id' => $linkId, 'tenant_id' => $id]
        );

        // Re-publish only when the removed link affected satellite membership.
        if ($link && TenantSystemLinks::isSatelliteSystem((string) $link['system'])) {
            $this->di->get('tenantSyncService')->syncPeerDirectory($id);
        }
        $zitadelOrgErrors = $this->di->get('tenantSyncService')->syncZitadelOrgDirectories();
        if ($zitadelOrgErrors !== []) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.zitadel_org_sync_failed', ['error' => implode('; ', $zitadelOrgErrors)]));
        }
        if ($link && TenantSystemLinks::isSatelliteSystem((string) $link['system'])) {
            $centralTenantMapErrors = $this->di->get('tenantSyncService')->syncCentralTenantMapDirectories();
            if ($centralTenantMapErrors !== []) {
                $this->flashSession->error($this->locale->t('sysadmin.flash.central_tenant_map_sync_failed', ['error' => implode('; ', $centralTenantMapErrors)]));
            }
        }

        $this->flashSession->success($this->locale->t('sysadmin.flash.link_deleted'));
        return $this->response->redirect($redirect);
    }

    // =========================================================
    // Tenant admin users
    // =========================================================

    public function tenantUsersAction()
    {
        $tenant = $this->fetchTenant((int) $this->dispatcher->getParam('id'));
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $users = $this->db->fetchAll(
            "SELECT au.id, au.name, au.email, au.role, au.last_login_at, au.auth_provider, tum.role AS tenant_role " .
            "FROM tenant_user_map tum JOIN admin_users au ON au.id = tum.admin_user_id " .
            "WHERE tum.tenant_id = :tenant_id ORDER BY au.name ASC, au.email ASC",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => (int) $tenant['id']]
        );

        foreach ($users as &$u) {
            $u['last_login_display'] = !empty($u['last_login_at'])
                ? date('M j, Y H:i', strtotime($u['last_login_at']))
                : '-';
        }
        unset($u);

        $this->view->setVar('title', $this->locale->t('sysadmin.tenant_admin_users.title'));
        $this->view->setVar('tenant', $tenant);
        $this->view->setVar('users', $users);
        $this->view->pick('sysadmin/tenant-users');
    }

    public function tenantUsersCreateAction()
    {
        $tenant = $this->fetchTenant((int) $this->dispatcher->getParam('id'));
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }

        $companies = $this->db->fetchAll(
            "SELECT id, name FROM companies WHERE tenant_id = :tenant_id AND status = 'active' ORDER BY name ASC",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => (int) $tenant['id']]
        );

        $this->view->setVar('title', $this->locale->t('sysadmin.tenant_admin_users.new'));
        $this->view->setVar('mode', 'create');
        $this->view->setVar('tenant', $tenant);
        $this->view->setVar('companies', $companies);
        $this->view->setVar('selectedCompanyIds', []);
        $this->view->pick('sysadmin/tenant-users-action');
    }

    public function tenantUsersStoreAction()
    {
        $tenant = $this->fetchTenant((int) $this->dispatcher->getParam('id'));
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return $this->response->redirect('/sysadmin/tenants');
        }
        $tenantId = (int) $tenant['id'];
        $redirect = '/sysadmin/tenants/' . $tenantId . '/users';

        $input = $this->tenantUserInput();
        $error = $this->validateTenantUserInput($input);
        if ($error !== null) {
            $this->flashSession->error($error);
            return $this->response->redirect($redirect . '/create');
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $input['email']]
        );
        if ($existing) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_duplicate'));
            return $this->response->redirect($redirect . '/create');
        }

        $token = bin2hex(random_bytes(32));

        $this->db->begin();
        try {
            // Password stays NULL until the invitee sets one via the emailed link.
            $this->db->execute(
                "INSERT INTO admin_users (name, email, password_hash, role, set_password_token, must_change_password, created_at) " .
                "VALUES (:name, :email, NULL, :role, :token, 0, NOW())",
                [
                    'name'  => $input['name'],
                    'email' => $input['email'],
                    'role'  => $input['global_role'],
                    'token' => $token,
                ]
            );
            $newUserId = (int) $this->db->lastInsertId();

            $this->db->execute(
                "INSERT INTO tenant_user_map (admin_user_id, tenant_id, role, created_at) VALUES (:admin_user_id, :tenant_id, :role, NOW())",
                ['admin_user_id' => $newUserId, 'tenant_id' => $tenantId, 'role' => $input['tenant_role']]
            );

            $this->syncCompanyAccess($newUserId, $tenantId, $input['company_ids'], $input['global_role']);
            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollback();
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_create_failed'));
            return $this->response->redirect($redirect . '/create');
        }

        if ($this->queueInviteEmail($tenant, $input['email'], $input['name'], $token)) {
            $this->flashSession->success($this->locale->t('sysadmin.flash.admin_user_created'));
        } else {
            $this->flashSession->warning($this->locale->t('sysadmin.flash.admin_user_email_failed'));
        }

        return $this->response->redirect($redirect);
    }

    public function tenantUsersEditAction()
    {
        [$tenant, $user, $tenantRole, $redirect] = $this->resolveTenantUser();
        if (!$tenant) {
            return $this->response->redirect('/sysadmin/tenants');
        }
        if (!$user) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_not_found'));
            return $this->response->redirect($redirect);
        }

        $companies = $this->db->fetchAll(
            "SELECT id, name FROM companies WHERE tenant_id = :tenant_id AND status = 'active' ORDER BY name ASC",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => (int) $tenant['id']]
        );

        $selectedCompanyIds = array_map('intval', array_column(
            $this->db->fetchAll(
                "SELECT cum.company_id FROM company_user_map cum JOIN companies c ON c.id = cum.company_id " .
                "WHERE cum.admin_user_id = :admin_user_id AND c.tenant_id = :tenant_id",
                DbEnum::FETCH_ASSOC,
                ['admin_user_id' => (int) $user['id'], 'tenant_id' => (int) $tenant['id']]
            ),
            'company_id'
        ));

        $this->view->setVar('title', $this->locale->t('sysadmin.tenant_admin_users.edit.title'));
        $this->view->setVar('mode', 'edit');
        $this->view->setVar('tenant', $tenant);
        $this->view->setVar('adminUser', $user);
        $this->view->setVar('tenantRole', $tenantRole);
        $this->view->setVar('companies', $companies);
        $this->view->setVar('selectedCompanyIds', $selectedCompanyIds);
        $this->view->pick('sysadmin/tenant-users-action');
    }

    public function tenantUsersUpdateAction()
    {
        [$tenant, $user, $tenantRole, $redirect] = $this->resolveTenantUser();
        if (!$tenant) {
            return $this->response->redirect('/sysadmin/tenants');
        }
        if (!$user) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_not_found'));
            return $this->response->redirect($redirect);
        }
        $userId = (int) $user['id'];

        $input = $this->tenantUserInput();
        $error = $this->validateTenantUserInput($input);
        if ($error !== null) {
            $this->flashSession->error($error);
            return $this->response->redirect($redirect . '/edit/' . $userId);
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email AND id != :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $input['email'], 'id' => $userId]
        );
        if ($existing) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_duplicate'));
            return $this->response->redirect($redirect . '/edit/' . $userId);
        }

        $this->db->begin();
        try {
            $this->db->execute(
                "UPDATE admin_users SET name = :name, email = :email, role = :role WHERE id = :id",
                [
                    'id'    => $userId,
                    'name'  => $input['name'],
                    'email' => $input['email'],
                    'role'  => $input['global_role'],
                ]
            );
            $this->db->execute(
                "UPDATE tenant_user_map SET role = :role WHERE admin_user_id = :admin_user_id AND tenant_id = :tenant_id",
                ['role' => $input['tenant_role'], 'admin_user_id' => $userId, 'tenant_id' => (int) $tenant['id']]
            );
            $this->syncCompanyAccess($userId, (int) $tenant['id'], $input['company_ids'], $input['global_role']);
            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollback();
            $this->flashSession->error($this->locale->t('flash.error'));
            return $this->response->redirect($redirect . '/edit/' . $userId);
        }

        $this->flashSession->success($this->locale->t('sysadmin.flash.admin_user_updated'));
        return $this->response->redirect($redirect);
    }

    public function tenantUsersDeleteAction()
    {
        [$tenant, $user, $tenantRole, $redirect] = $this->resolveTenantUser();
        if (!$tenant) {
            return $this->response->redirect('/sysadmin/tenants');
        }
        if (!$user) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_not_found'));
            return $this->response->redirect($redirect);
        }

        $auth = $this->session->get('sys_auth');
        if ((int) $user['id'] === (int) $auth['id']) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.admin_user_self_delete'));
            return $this->response->redirect($redirect);
        }

        $this->db->begin();
        try {
            // Remove tenant membership plus this tenant's company grants;
            // the admin_users row itself is kept (may belong to other tenants).
            $this->db->execute(
                "DELETE FROM tenant_user_map WHERE admin_user_id = :admin_user_id AND tenant_id = :tenant_id",
                ['admin_user_id' => (int) $user['id'], 'tenant_id' => (int) $tenant['id']]
            );
            $this->db->execute(
                "DELETE cum FROM company_user_map cum JOIN companies c ON c.id = cum.company_id " .
                "WHERE cum.admin_user_id = :admin_user_id AND c.tenant_id = :tenant_id",
                ['admin_user_id' => (int) $user['id'], 'tenant_id' => (int) $tenant['id']]
            );
            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollback();
            $this->flashSession->error($this->locale->t('flash.error'));
            return $this->response->redirect($redirect);
        }

        $this->flashSession->success($this->locale->t('sysadmin.flash.admin_user_deleted'));
        return $this->response->redirect($redirect);
    }

    // =========================================================
    // Tenant registry — JSON API (session auth, Super Admin only)
    // =========================================================

    public function apiTenantsAction()
    {
        $tenants = $this->db->fetchAll(
            "SELECT public_id, name, slug, status, plan, billing_email, created_at FROM tenants ORDER BY name ASC",
            DbEnum::FETCH_ASSOC
        );

        return $this->jsonResponse(true, '', ['tenants' => $tenants]);
    }

    public function apiTenantShowAction()
    {
        $tenant = $this->fetchTenantByPublicId($this->dispatcher->getParam('public_id'));
        if (!$tenant) {
            return $this->sendJsonError(404, 'Tenant not found.');
        }

        $links = $this->db->fetchAll(
            "SELECT system, remote_public_id, remote_name, sync_status, remote_updated_at, last_synced_at, last_error " .
            "FROM tenant_system_links WHERE tenant_id = :tenant_id ORDER BY system ASC",
            DbEnum::FETCH_ASSOC,
            ['tenant_id' => (int) $tenant['id']]
        );

        unset($tenant['id']);
        $tenant['system_links'] = $links;

        return $this->jsonResponse(true, '', ['tenant' => $tenant]);
    }

    public function apiTenantCreateAction()
    {
        $input = $this->tenantInput(true);
        $error = $this->validateTenantInput($input);
        if ($error !== null) {
            return $this->jsonResponse(false, $error);
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM tenants WHERE slug = :slug LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['slug' => $input['slug']]
        );
        if ($existing) {
            return $this->jsonResponse(false, $this->locale->t('sysadmin.flash.tenant_slug_duplicate'));
        }

        $this->db->execute(
            "INSERT INTO tenants (public_id, name, slug, status, plan, billing_email, created_at) " .
            "VALUES (UUID(), :name, :slug, :status, :plan, :billing_email, NOW())",
            [
                'name'          => $input['name'],
                'slug'          => $input['slug'],
                'status'        => $input['status'],
                'plan'          => $input['plan'],
                'billing_email' => $input['billing_email'],
            ]
        );

        $newId = (int) $this->db->lastInsertId();
        $tenant = $this->db->fetchOne(
            "SELECT public_id, name, slug, status, plan, billing_email, created_at FROM tenants WHERE id = :id",
            DbEnum::FETCH_ASSOC,
            ['id' => $newId]
        );

        $this->response->setStatusCode(201);
        return $this->jsonResponse(true, $this->locale->t('sysadmin.flash.tenant_created'), ['tenant' => $tenant]);
    }

    public function apiTenantUpdateAction()
    {
        $tenant = $this->fetchTenantByPublicId($this->dispatcher->getParam('public_id'));
        if (!$tenant) {
            return $this->sendJsonError(404, 'Tenant not found.');
        }
        $id = (int) $tenant['id'];

        $input = $this->tenantInput(true, $tenant);
        $error = $this->validateTenantInput($input);
        if ($error !== null) {
            return $this->jsonResponse(false, $error);
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM tenants WHERE slug = :slug AND id != :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['slug' => $input['slug'], 'id' => $id]
        );
        if ($existing) {
            return $this->jsonResponse(false, $this->locale->t('sysadmin.flash.tenant_slug_duplicate'));
        }

        $this->db->execute(
            "UPDATE tenants SET name = :name, slug = :slug, status = :status, plan = :plan, billing_email = :billing_email WHERE id = :id",
            [
                'id'            => $id,
                'name'          => $input['name'],
                'slug'          => $input['slug'],
                'status'        => $input['status'],
                'plan'          => $input['plan'],
                'billing_email' => $input['billing_email'],
            ]
        );

        $updated = $this->db->fetchOne(
            "SELECT public_id, name, slug, status, plan, billing_email, created_at FROM tenants WHERE id = :id",
            DbEnum::FETCH_ASSOC,
            ['id' => $id]
        );

        return $this->jsonResponse(true, $this->locale->t('sysadmin.flash.tenant_updated'), ['tenant' => $updated]);
    }

    public function apiTenantDeleteAction()
    {
        $tenant = $this->fetchTenantByPublicId($this->dispatcher->getParam('public_id'));
        if (!$tenant) {
            return $this->sendJsonError(404, 'Tenant not found.');
        }
        $id = (int) $tenant['id'];

        $this->db->begin();
        try {
            $this->deleteTenantCascade($id);
            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollback();
            return $this->jsonResponse(false, $this->locale->t('flash.error'));
        }

        $this->di->get('tenantSyncService')->purgePeerDirectory((string) $tenant['public_id']);
        $this->di->get('tenantSyncService')->syncZitadelOrgDirectories();
        $this->di->get('tenantSyncService')->syncCentralTenantMapDirectories();

        return $this->jsonResponse(true, $this->locale->t('sysadmin.flash.tenant_deleted'));
    }

    // =========================================================
    // Internals
    // =========================================================

    /**
     * Resolve the tenant (route `id`), the mapped admin user (route
     * `user_id`), and the user's tenant role. Returns
     * [tenant, user, tenantRole, usersRedirect].
     */
    private function resolveTenantUser(): array
    {
        $tenant = $this->fetchTenant((int) $this->dispatcher->getParam('id'));
        if (!$tenant) {
            $this->flashSession->error($this->locale->t('sysadmin.flash.tenant_not_found'));
            return [null, null, null, '/sysadmin/tenants'];
        }
        $tenantId = (int) $tenant['id'];
        $userId = (int) $this->dispatcher->getParam('user_id');

        $user = $this->db->fetchOne(
            "SELECT au.id, au.name, au.email, au.role, au.last_login_at, tum.role AS tenant_role " .
            "FROM admin_users au JOIN tenant_user_map tum ON tum.admin_user_id = au.id " .
            "WHERE au.id = :user_id AND tum.tenant_id = :tenant_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['user_id' => $userId, 'tenant_id' => $tenantId]
        ) ?: null;

        return [$tenant, $user, $user['tenant_role'] ?? null, '/sysadmin/tenants/' . $tenantId . '/users'];
    }

    private function tenantUserInput(): array
    {
        $companyIds = $this->request->getPost('company_ids', null, []);
        if (!is_array($companyIds)) {
            $companyIds = [];
        }

        return [
            'name'        => trim($this->request->getPost('name', 'string', '') ?? ''),
            'email'       => trim($this->request->getPost('email', 'string', '') ?? ''),
            'global_role' => $this->request->getPost('global_role', 'string', ''),
            'tenant_role' => $this->request->getPost('tenant_role', 'string', ''),
            'company_ids' => array_filter(array_map('intval', $companyIds)),
        ];
    }

    private function validateTenantUserInput(array $input): ?string
    {
        if ($input['name'] === '' || $input['email'] === '') {
            return $this->locale->t('sysadmin.flash.admin_user_required');
        }
        if (!in_array($input['global_role'], [AdminUsers::ROLE_SUPER_ADMIN, AdminUsers::ROLE_ADMIN, AdminUsers::ROLE_MEMBER], true)) {
            return $this->locale->t('flash.admin_user_invalid_role');
        }
        if (!in_array($input['tenant_role'], [TenantUserMap::ROLE_TENANT_ADMIN, TenantUserMap::ROLE_TENANT_MEMBER], true)) {
            return $this->locale->t('flash.admin_user_invalid_role');
        }
        return null;
    }

    /**
     * Replace the user's company_user_map rows within this tenant with the
     * given company ids (validated to actually belong to the tenant).
     */
    private function syncCompanyAccess(int $userId, int $tenantId, array $companyIds, string $role): void
    {
        $this->db->execute(
            "DELETE cum FROM company_user_map cum JOIN companies c ON c.id = cum.company_id " .
            "WHERE cum.admin_user_id = :admin_user_id AND c.tenant_id = :tenant_id",
            ['admin_user_id' => $userId, 'tenant_id' => $tenantId]
        );

        foreach ($companyIds as $companyId) {
            $this->db->execute(
                "INSERT INTO company_user_map (admin_user_id, company_id, role) " .
                "SELECT :admin_user_id, c.id, :role FROM companies c WHERE c.id = :company_id AND c.tenant_id = :tenant_id",
                [
                    'admin_user_id' => $userId,
                    'company_id'    => $companyId,
                    'role'          => $role,
                    'tenant_id'     => $tenantId,
                ]
            );
        }
    }

    /**
     * Queue the invitation email with a set-password link. Uses the
     * 'admin_user_invite' notification template when present, otherwise a
     * built-in fallback body.
     */
    private function queueInviteEmail(array $tenant, string $email, string $name, string $token): bool
    {
        $base = $this->request->getScheme() . '://' . $this->request->getHttpHost();
        $url = $base . '/set-password/' . $token;

        $tpl = $this->db->fetchOne(
            "SELECT subject, body FROM notification_templates WHERE template_code = 'admin_user_invite' ORDER BY id ASC LIMIT 1",
            DbEnum::FETCH_ASSOC
        );

        if ($tpl) {
            $subject = strtr($tpl['subject'], ['{name}' => $name, '{tenant}' => $tenant['name'], '{url}' => $url]);
            $body = strtr($tpl['body'], ['{name}' => $name, '{tenant}' => $tenant['name'], '{url}' => $url]);
        } else {
            $subject = $this->config['appName'] . ' — You have been invited';
            $body = '<p>Hi ' . htmlspecialchars($name, ENT_QUOTES, 'UTF-8') . ',</p>'
                . '<p>You have been invited to administer <strong>' . htmlspecialchars($tenant['name'], ENT_QUOTES, 'UTF-8') . '</strong> on ' . htmlspecialchars($this->config['appName'], ENT_QUOTES, 'UTF-8') . '.</p>'
                . '<p>Set your password here: <a href="' . htmlspecialchars($url, ENT_QUOTES, 'UTF-8') . '">' . htmlspecialchars($url, ENT_QUOTES, 'UTF-8') . '</a></p>';
        }

        $result = $this->emailService->queueEmail($email, $subject, $body);
        return !empty($result['success']);
    }

    /**
     * Remove a tenant and everything under it: company-scoped rows,
     * companies, system links, tenant memberships, notification rows keyed
     * by central_tenant_id, then the tenant itself. Caller wraps this in a
     * transaction.
     */
    private function deleteTenantCascade(int $id): void
    {
        $companyIds = array_column(
            $this->db->fetchAll(
                "SELECT id FROM companies WHERE tenant_id = :tenant_id",
                DbEnum::FETCH_ASSOC,
                ['tenant_id' => $id]
            ),
            'id'
        );

        if (!empty($companyIds)) {
            $in = implode(',', array_map('intval', $companyIds));
            foreach (['company_attribute_values', 'custom_attributes', 'tenant_languages', 'company_user_map', 'activity_logs'] as $table) {
                $this->db->execute("DELETE FROM {$table} WHERE company_id IN ({$in})");
            }
            $this->db->execute("UPDATE admin_users SET default_company_id = NULL WHERE default_company_id IN ({$in})");
        }

        $this->db->execute("DELETE FROM companies WHERE tenant_id = :tenant_id", ['tenant_id' => $id]);
        $this->db->execute("DELETE FROM tenant_system_links WHERE tenant_id = :tenant_id", ['tenant_id' => $id]);
        $this->db->execute("DELETE FROM tenant_user_map WHERE tenant_id = :tenant_id", ['tenant_id' => $id]);
        // SSO mirror rows are central state. The ZITADEL org/grants themselves
        // are deliberately left in place — tenant deletion does not deprovision
        // the identity layer (documented gap in plan 06).
        $this->db->execute("DELETE FROM tenant_sso_users WHERE tenant_id = :tenant_id", ['tenant_id' => $id]);

        // Notification rows keyed by the central tenant id.
        foreach (['user_channel_endpoints', 'user_notifications', 'user_notification_preferences', 'notification_tasks', 'notification_replies'] as $table) {
            $this->db->execute("DELETE FROM {$table} WHERE central_tenant_id = :tenant_id", ['tenant_id' => $id]);
        }

        $this->db->execute("DELETE FROM tenants WHERE id = :id", ['id' => $id]);
    }

    /**
     * Collect tenant fields from the request. For the JSON API, fields not
     * present in the body fall back to the existing row ($existing) so
     * PATCH-style partial updates work.
     */
    /**
     * Create + immediately sync links for the systems ticked on the tenant
     * create form. A blank remote id defaults to the new tenant's public_id
     * (i.e. provision a fresh remote row rather than link an existing one).
     *
     * @return string[] human-readable failure messages, empty on success
     */
    private function provisionTenantLinks(int $tenantId): array
    {
        $systems = $this->request->getPost('systems');
        if (!is_array($systems) || $systems === []) {
            return [];
        }

        $tenant = $this->fetchTenant($tenantId);
        if (!$tenant) {
            return [];
        }

        $remoteIds   = (array) $this->request->getPost('link_remote_ids');
        $remoteNames = (array) $this->request->getPost('link_remote_names');

        $errors = [];
        foreach ($systems as $system) {
            $system = trim((string) $system);
            if (!in_array($system, TenantSystemLinks::SYSTEMS, true)) {
                continue;
            }
            $remoteId = trim((string) ($remoteIds[$system] ?? ''));
            if ($remoteId === '' && TenantSystemLinks::isSatelliteSystem($system)) {
                $remoteId = (string) $tenant['public_id'];
            }
            $remoteName = trim((string) ($remoteNames[$system] ?? ''));
            if ($remoteName === '') {
                $remoteName = (string) $tenant['name'];
            }
            $error = $this->createLinkAndSync($tenantId, $system, $remoteId, $remoteName);
            if ($error !== null) {
                $errors[] = "{$system}: {$error}";
            }
        }

        foreach ($this->di->get('tenantSyncService')->syncPeerDirectory($tenantId) as $err) {
            $errors[] = "peers: {$err}";
        }
        foreach ($this->di->get('tenantSyncService')->syncZitadelOrgDirectories() as $err) {
            $errors[] = "zitadel orgs: {$err}";
        }
        return $errors;
    }

    /**
     * Validate + persist one tenant_system_links row, then push the tenant
     * to the satellite. Returns a translated error message, null on success.
     *
     * Validation/upsert lives in TenantLinkService (shared with CLI automation);
     * this method owns only the web-layer concerns: translation and the
     * satellite sync invocation.
     */
    private function createLinkAndSync(int $tenantId, string $system, string $remotePublicId, string $remoteName): ?string
    {
        $linkService = $this->di->get('tenantLinkService');
        $errorKey = $linkService->upsertLink($tenantId, $system, $remotePublicId, $remoteName);
        if ($errorKey !== null) {
            return $this->locale->t($errorKey);
        }

        if (TenantSystemLinks::isMetadataSystem($system)) {
            return null;
        }

        $link = $linkService->findLink($tenantId, $system);
        if (!$link) {
            return $this->locale->t('sysadmin.flash.link_sync_failed', ['error' => 'link row missing after upsert']);
        }

        $result = $this->di->get('tenantSyncService')->syncLinkById((int) $link['id']);
        if (!$result['ok']) {
            return $this->locale->t('sysadmin.flash.link_sync_failed', ['error' => $result['error']]);
        }

        return null;
    }

    private function tenantInput(bool $isApi = false, ?array $existing = null): array
    {
        if ($isApi) {
            $body = $this->request->getJsonRawBody(true);
            if (!is_array($body)) {
                $body = $this->request->getPut();
                if (!is_array($body) || empty($body)) {
                    $body = $this->request->getPost();
                }
            }
            $get = function (string $key, ?string $default) use ($body) {
                return isset($body[$key]) && $body[$key] !== '' ? trim((string) $body[$key]) : $default;
            };
        } else {
            $get = function (string $key, ?string $default) {
                $v = trim($this->request->getPost($key, 'string', '') ?? '');
                return $v !== '' ? $v : $default;
            };
        }

        $name = $get('name', $existing['name'] ?? '');
        $slug = trim((string) $get('slug', $existing['slug'] ?? ''));
        if ($slug === '' && $name !== '') {
            $slug = $this->slugify($name);
        }

        $status = $get('status', $existing['status'] ?? 'active');
        if (!in_array($status, ['active', 'suspended'], true)) {
            $status = 'active';
        }

        return [
            'name'          => trim((string) $name),
            'slug'          => $slug,
            'status'        => $status,
            'plan'          => $get('plan', $existing['plan'] ?? null),
            'billing_email' => $get('billing_email', $existing['billing_email'] ?? null),
        ];
    }

    private function validateTenantInput(array $input): ?string
    {
        if ($input['name'] === '') {
            return $this->locale->t('sysadmin.flash.tenant_name_required');
        }
        if ($input['slug'] === '' || !preg_match('/^[a-zA-Z0-9_-]+$/', $input['slug'])) {
            return $this->locale->t('sysadmin.flash.tenant_slug_invalid');
        }
        return null;
    }

    private function fetchTenant(int $id): ?array
    {
        return $this->db->fetchOne(
            "SELECT id, public_id, name, slug, status, plan, billing_email, created_at FROM tenants WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $id]
        ) ?: null;
    }

    private function systemTypeMap(): array
    {
        $types = [];
        foreach (TenantSystemLinks::SYSTEMS as $system) {
            $types[$system] = TenantSystemLinks::isMetadataSystem($system) ? 'metadata' : 'satellite';
        }
        return $types;
    }

    private function fetchTenantByPublicId(?string $publicId): ?array
    {
        if (empty($publicId)) {
            return null;
        }
        return $this->db->fetchOne(
            "SELECT id, public_id, name, slug, status, plan, billing_email, created_at FROM tenants WHERE public_id = :public_id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['public_id' => $publicId]
        ) ?: null;
    }

    private function slugify(string $text): string
    {
        $text = preg_replace('/[^\pL\d]+/u', '-', $text);
        $text = iconv('UTF-8', 'ASCII//TRANSLIT', $text);
        $text = preg_replace('/[^a-zA-Z0-9]+/', '-', $text);
        $text = strtolower(trim($text, '-'));
        $text = preg_replace('/-+/', '-', $text);
        return $text;
    }

    protected function sendFatalError(int $statusCode, string $message): void
    {
        $this->response->setStatusCode($statusCode);
        $this->response->setContent($message);
        $this->response->send();
        exit;
    }

    protected function jsonResponse(bool $success, string $message, array $data = []): Response
    {
        $this->view->disable();
        $this->response->setContentType('application/json', 'UTF-8');
        $this->response->setJsonContent([
            'success' => $success,
            'message' => $message,
            'data'    => $data,
        ]);
        return $this->response;
    }

    protected function sendJsonError(int $statusCode, string $message): Response
    {
        $this->response->setStatusCode($statusCode);
        $this->jsonResponse(false, $message)->send();
        exit;
    }
}
