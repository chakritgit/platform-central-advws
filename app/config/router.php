<?php

use Phalcon\Mvc\Router\Group as RouterGroup;

$router = $di->getRouter();
$config = $di->get('config');

// Remove trailing slashes automatically
$router->removeExtraSlashes(true);

// Set default controller/action
$router->setDefaults([
    'controller' => 'index',
    'action' => 'index',
]);

$tenantSlugPattern = '([a-zA-Z0-9_-]+)';

// =========================================================
// Public / legacy / auth routes (no tenant slug required)
// NOTE: These are registered AFTER the tenant groups near the
// bottom of this file. Phalcon matches routes in reverse order
// (last added wins), so registering them here would let the
// generic /{tenant_slug} pattern swallow /dashboard, /api,
// /reporting, /loginhrm, etc. They must be added last to take
// precedence.
// =========================================================

// $router->addGet('/select-tenant', [
//     'controller' => 'login',
//     'action' => 'selectTenant'
// ]);

// $router->addPost('/select-tenant/choose', [
//     'controller' => 'login',
//     'action' => 'chooseTenant'
// ]);

// =========================================================
// Tenant-level routes (only tenant_slug, no company_slug)
// NOTE: This group is DEFINED here but MOUNTED after the
// company-scoped group below. Phalcon matches routes in
// reverse order (last added wins), so mounting the
// tenant-level group AFTER the company group ensures that
// specific paths like /{tenant_slug}/companies/set-default
// take precedence over the generic
// /{tenant_slug}/{company_slug} pattern.
// =========================================================
$tenantLevelGroup = new RouterGroup([
    'controller' => 'tenant',
]);
$tenantLevelGroup->setPrefix('/{tenant_slug:' . $tenantSlugPattern . '}');

// Tenant root -> shut down (the tenant/company section is retired).
$tenantLevelGroup->addGet('', [
    'action' => 'notFound'
]);

$tenantLevelGroup->addPost('/companies/set-default', [
    'action' => 'setDefaultCompany'
]);

// Legacy tenant-level paths (/dashboard, /api) accessed without a
// company_slug — the whole section is retired, so they 404.
$tenantLevelGroup->add('/dashboard{params:.*}', [
    'action' => 'notFound'
]);
$tenantLevelGroup->add('/api{params:.*}', [
    'action' => 'notFound'
]);

// NOTE: $tenantLevelGroup is mounted AFTER $tenantGroup below.
// See the comment at the top of the tenant-level section for why.

// =========================================================
// Company-scoped catch-all (tenant_slug + company_slug)
// The entire dashboard section is retired — every URL under
// /{tenant_slug}/{company_slug} returns the nginx-style 404.
// Mounted FIRST so it has LOWER relevance than the
// tenant-level group (which is mounted after).
// =========================================================
$tenantGroup = new RouterGroup([
    'controller' => 'tenant',
]);
$tenantGroup->setPrefix('/{tenant_slug:' . $tenantSlugPattern . '}/{company_slug:' . $tenantSlugPattern . '}');

$tenantGroup->add('', [
    'action' => 'notFound'
]);
$tenantGroup->add('/{params:.*}', [
    'action' => 'notFound'
]);

$router->mount($tenantGroup);

// Mount the tenant-level group AFTER the company-scoped group.
// Phalcon matches routes in reverse order (last added wins),
// so the tenant-level group's specific routes (e.g.
// /{tenant_slug}/companies/set-default) take precedence over
// the generic /{tenant_slug}/{company_slug} pattern from the
// company-scoped group above.
$router->mount($tenantLevelGroup);

// =========================================================
// Public / legacy routes (no tenant slug required)
// These MUST be registered AFTER the tenant groups above,
// because Phalcon matches routes in reverse order (last
// added wins). If registered earlier, the generic
// /{tenant_slug} pattern would swallow /dashboard, /api,
// /reporting, /loginhrm, etc. and route them to
// TenantController/DashboardController with null context.
// =========================================================

// Root
$router->addGet('/', [
    'controller' => 'index',
    'action' => 'index'
]);

// Forced password change — relocated off the retired /dashboard namespace.
// Required by the must_change_password flow (Login, SysLogin, SysAdmin,
// TenantBase and Index controllers all redirect here).
$router->addGet('/change-password', [
    'controller' => 'index',
    'action' => 'changePassword'
]);
$router->addPost('/change-password/store', [
    'controller' => 'index',
    'action' => 'changePasswordSave'
]);

// Global language switcher (works on every page, no tenant/company context)
$router->addPost('/set-language', [
    'controller' => 'index',
    'action' => 'setLanguage'
]);

// The dashboard is retired — every legacy /dashboard and /api URL 404s.
// The /api/tenants* sysadmin JSON routes below are registered later and
// therefore take precedence over this catch-all.
$router->add('/dashboard{params:.*}', [
    'controller' => 'index',
    'action' => 'notFound'
]);
$router->add('/api{params:.*}', [
    'controller' => 'index',
    'action' => 'notFound'
]);

// System Admin portal (Super Admin only) — must be registered after the
// catch-all legacy routes above so these specific paths win.

// Dedicated System Admin login (separate from the app login at $loginPath)
$router->addGet('/sysadmin/login', [
    'controller' => 'sys-login',
    'action' => 'index'
]);
$router->addPost('/sysadmin/login/authenticate', [
    'controller' => 'sys-login',
    'action' => 'authenticate'
]);
$router->addGet('/sysadmin/login/logout', [
    'controller' => 'sys-login',
    'action' => 'logout'
]);
// Language switching for the sysadmin login page (public)
$router->addPost('/sysadmin/set-language', [
    'controller' => 'sys-login',
    'action' => 'setLanguage'
]);
// Language switching inside the sysadmin portal (requires sys_auth)
$router->addPost('/sysadmin/portal/set-language', [
    'controller' => 'sys-admin',
    'action' => 'setLanguage'
]);

$router->addGet('/sysadmin', [
    'controller' => 'sys-admin',
    'action' => 'index'
]);
$router->addGet('/sysadmin/tenants', [
    'controller' => 'sys-admin',
    'action' => 'tenants'
]);
$router->addGet('/sysadmin/tenants/create', [
    'controller' => 'sys-admin',
    'action' => 'tenantsCreate'
]);
$router->addPost('/sysadmin/tenants/store', [
    'controller' => 'sys-admin',
    'action' => 'tenantsStore'
]);
$router->addGet('/sysadmin/tenants/edit/{id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'tenantsEdit'
]);
$router->addPost('/sysadmin/tenants/update/{id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'tenantsUpdate'
]);
$router->addPost('/sysadmin/tenants/delete/{id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'tenantsDelete'
]);
$router->addPost('/sysadmin/tenants/reconcile', [
    'controller' => 'sys-admin',
    'action' => 'tenantsReconcile'
]);
$router->addGet('/sysadmin/diagram', [
    'controller' => 'sys-admin',
    'action' => 'diagram'
]);
$router->addGet('/sysadmin/notification-test', [
    'controller' => 'sys-admin',
    'action' => 'notificationTest'
]);
$router->addPost('/sysadmin/notification-test/publish', [
    'controller' => 'sys-admin',
    'action' => 'notificationTestPublish'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/links/store', [
    'controller' => 'sys-admin',
    'action' => 'linksStore'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/links/sync/{link_id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'linksSync'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/links/delete/{link_id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'linksDelete'
]);

// SSO user provisioning (Stage 3)
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-onboard', [
    'controller' => 'sys-admin',
    'action' => 'ssoOnboard'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/store', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersStore'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/retry', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersRetry'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/invite', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersInvite'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/invite-pending', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersInvitePending'
]);
$router->addGet('/sysadmin/tenants/{id:[0-9]+}/sso-users/{row_id:[0-9]+}/diagnose', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersDiagnose'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/{row_id:[0-9]+}/repair', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersRepair'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/{row_id:[0-9]+}/repair-project-flags', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersProjectRepair'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/sso-users/delete', [
    'controller' => 'sys-admin',
    'action' => 'ssoUsersDelete'
]);

// Tenant admin users
$router->addGet('/sysadmin/tenants/{id:[0-9]+}/users', [
    'controller' => 'sys-admin',
    'action' => 'tenantUsers'
]);
$router->addGet('/sysadmin/tenants/{id:[0-9]+}/users/create', [
    'controller' => 'sys-admin',
    'action' => 'tenantUsersCreate'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/users/store', [
    'controller' => 'sys-admin',
    'action' => 'tenantUsersStore'
]);
$router->addGet('/sysadmin/tenants/{id:[0-9]+}/users/edit/{user_id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'tenantUsersEdit'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/users/update/{user_id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'tenantUsersUpdate'
]);
$router->addPost('/sysadmin/tenants/{id:[0-9]+}/users/delete/{user_id:[0-9]+}', [
    'controller' => 'sys-admin',
    'action' => 'tenantUsersDelete'
]);

// Tenant registry JSON API (session auth, Super Admin only)
$router->addGet('/api/tenants', [
    'controller' => 'sys-admin',
    'action' => 'apiTenants'
]);
$router->addGet('/api/tenants/{public_id:[a-zA-Z0-9\-]+}', [
    'controller' => 'sys-admin',
    'action' => 'apiTenantShow'
]);
$router->addPost('/api/tenants', [
    'controller' => 'sys-admin',
    'action' => 'apiTenantCreate'
]);
$router->addPut('/api/tenants/{public_id:[a-zA-Z0-9\-]+}', [
    'controller' => 'sys-admin',
    'action' => 'apiTenantUpdate'
]);
$router->addPatch('/api/tenants/{public_id:[a-zA-Z0-9\-]+}', [
    'controller' => 'sys-admin',
    'action' => 'apiTenantUpdate'
]);
$router->addDelete('/api/tenants/{public_id:[a-zA-Z0-9\-]+}', [
    'controller' => 'sys-admin',
    'action' => 'apiTenantDelete'
]);

// SSO routes (Phase 3 — Keycloak OIDC login)
$router->addGet('/sso/login', [
    'controller' => 'sso',
    'action' => 'login'
]);
$router->addGet('/sso/callback', [
    'controller' => 'sso',
    'action' => 'callback'
]);

// Auth routes (login / set-password / logout)
$router->add($config['loginPath'], [
    'controller' => 'login',
    'action' => 'index'
]);

$router->addPost($config['loginPath'] . '/authenticate', [
    'controller' => 'login',
    'action' => 'authenticate'
]);

$router->add($config['loginPath'].'/logout', [
    'controller' => 'login',
    'action' => 'logout'
]);

$router->add('/set-password/{token:[a-zA-Z0-9\-]+}', [
    'controller' => 'login',
    'action' => 'setPassword'
]);

$router->addPost('/set-password/{token:[a-zA-Z0-9\-]+}/save', [
    'controller' => 'login',
    'action' => 'setPasswordSave'
]);

// Handle the request
$router->handle($_SERVER['REQUEST_URI']);



// Return router
return $router;
