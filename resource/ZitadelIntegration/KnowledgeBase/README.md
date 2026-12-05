# Zitadel Knowledge Base

Reference documentation for integrating **Zitadel** as the identity provider (IdP) for
Platform Central. This knowledge base is written against the current codebase:

- Phalcon 5.9.2 / PHP 8.4 / MariaDB
- OIDC client: `jumbojett/openid-connect-php` (already in `composer.json`)
- Current SSO: Keycloak via `SsoController` (`/sso/login`, `/sso/callback`)
- Session shape: `session('auth')` = `id`, `email`, `name`, `role`
- Local identity table: `admin_users` (`sso_subject`, `auth_provider`, `role`)
- Config pattern: `getenv()`-driven blocks in `app/config/config.php`

## Documents

| # | File | Purpose |
|---|------|---------|
| 1 | `01-Zitadel-Concepts.md` | Core Zitadel model: instances, orgs, projects, apps, users, grants, managers |
| 2 | `02-Console-Setup-Guide.md` | Step-by-step Console setup for this application |
| 3 | `03-OIDC-Endpoints-and-Claims.md` | Endpoints, discovery, scopes, reserved claims, token formats |
| 4 | `04-PHP-Phalcon-Integration.md` | Concrete code changes: config, `SsoController`, logout |
| 5 | `05-Roles-and-Multi-Tenancy.md` | Role mapping (`admin_users.role`) and org ↔ tenant/company mapping |
| 6 | `06-Service-Accounts-and-APIs.md` | Machine auth (PAT, client credentials, JWT profile) + Management/v2 APIs |
| 7 | `07-Migration-from-Keycloak.md` | Concept/endpoint/config diff between Keycloak and Zitadel |
| 8 | `08-Troubleshooting.md` | Common errors, debugging checklist, env var reference |

## Verified facts

All endpoint paths, reserved scopes, and claim names in these docs were checked against
the official Zitadel docs (zitadel.com/docs). Where an API surface is versioned or marked
deprecated upstream, that is noted inline.

## Integration status

| Item | State |
|------|-------|
| `jumbojett/openid-connect-php` dependency | Installed |
| OIDC login/callback flow | Exists (Keycloak flavour) — see `SsoController` |
| `admin_users.sso_subject` / `auth_provider` | Columns exist; `auth_provider` accepts `'keycloak'` today, needs `'zitadel'` |
| Zitadel config block | Not yet added to `config.php` |
| Zitadel Console project/app | To be created (doc 02) |
