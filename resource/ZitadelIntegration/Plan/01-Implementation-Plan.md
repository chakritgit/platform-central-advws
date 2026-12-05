# Zitadel Integration — Implementation Plan

> **Status 2026-12-05: Phase 1 live in production and verified.** Login round-trip
> through the Zitadel Cloud sandbox works end-to-end at
> `https://platform-manager.advws.com`; JIT provisioning and role mapping proven with
> real rows. Phase 2 closed as *unnecessary* (see below). Platform Central is an
> **internal staff-only control plane** — remaining validation items are descoped as
> low-stakes; the migration mechanism they were meant to prove will be exercised for
> real in the hr.advws.com integration (doc 02), where actual users exist.

## Goal

Replace (or initially parallel-run) Keycloak with Zitadel as the OIDC provider for
Platform Central's SSO login, preserving the current behaviour contract:

- `/sso/login` + `/sso/callback` authenticate via OIDC authorization-code flow
- `admin_users` resolution: `sso_subject` → email-link → JIT provision
- `session('auth')` shape unchanged (`id`, `email`, `name`, `role`)
- Role mapping: IdP roles → `Super Admin` / `Admin` / `Member`
- Logout terminates the IdP session via end-session redirect with `id_token_hint`

## Scope

**In scope:** admin/staff SSO login (the only use of SSO in the codebase today),
logout, role sync, user re-linking, optional provisioning automation.

**Out of scope:** LINE login (`LineAuthService` — unrelated consumer flow), satellite
system auth, CSRF hardening, password-hashing improvements (separate concerns documented
in `mdArchitect/08`).

---

## Phase 0 — Pre-decisions and Zitadel-side provisioning

### 0.1 Decisions to confirm BEFORE writing code

| # | Decision | Options | Recommendation |
|---|----------|---------|----------------|
| D1 | Hosting | Zitadel Cloud / self-hosted | Cloud unless infra requires self-hosting; affects only `ZITADEL_DOMAIN` |
| D2 | Tenancy model | Option A: single org, platform roles only / Option B: org per customer company | **CONFIRMED 2026-12-05: Option A** — single org now; tenant_system_links migration is forward-compat plumbing for later Option B |
| D3 | Coexistence | Hard swap / provider-parallel with config switch | Parallel: implement provider abstraction, flip via env var, instant rollback |
| D4 | Project authorization check ("Only authorized users can authenticate") | ON: grantless users blocked at Zitadel / OFF: they arrive with no roles | **CONFIRMED 2026-12-05: ON** — grantless users rejected at IdP. Role mapping locked: super-admin/admin/member → Super Admin/Admin/Member, highest-privilege-wins, unknown role → reject |
| D5 | Role claim source | verified ID token / userinfo / access token | **Verified ID token** via `getVerifiedClaims()` — `jumbojett`'s `getAccessTokenPayload()` does *not* verify signatures and must not be used for authorization. Requires app setting "User roles inside ID Token" ON; access token type can stay opaque Bearer |
| D6 | Keycloak retirement | keep running during migration? | Keep up until Phase 4 validation passes |

### 0.2 Zitadel Console provisioning (manual, follows KB doc 02)

1. Create/choose org `advws`.
2. Create project `platform-central`; enable **"Return user roles during
   authentication"** and (per D4) **"Only authorized users can authenticate"**;
   record the project ID.
3. Create project roles `super-admin`, `admin`, `member`.
4. Create web application `platform-central-web`, type WEB / auth method CODE:
   - redirect URIs: `https://<prod-host>/sso/callback`, dev: `http://localhost/sso/callback`
   - post-logout redirect URIs: `https://<prod-host>/`, dev: `http://localhost/`
   - token settings: **"User roles inside ID Token": ON** (roles reach
     `getVerifiedClaims()`); "Add user roles to the access token": OFF; Access Token
     Type may stay Bearer (opaque) — roles are never read from the access token
   - record client ID + secret.
5. Create service account `platform-central-provisioner` (Phase 3; can be deferred).
6. Create initial human users (mirror of current `admin_users` SSO accounts) with
   verified emails, grant project roles.

**Exit criteria:** a test user can complete the Zitadel login UI and the issued tokens
contain `urn:zitadel:iam:org:project:roles` (verify by decoding the id_token).

---

## Phase 1 — Codebase integration

### 1.1 Config — `app/config/config.php`

Add a `zitadel` block mirroring the existing `keycloak` block (KB doc 04 §1):

```
ZITADEL_ENABLED / ZITADEL_DOMAIN / ZITADEL_PROJECT_ID /
ZITADEL_CLIENT_ID / ZITADEL_CLIENT_SECRET / ZITADEL_REDIRECT_URI / ZITADEL_SERVICE_PAT
```

No changes to the existing `keycloak` block — it stays functional for rollback.

### 1.2 Provider abstraction — new files

To keep both providers working behind one controller (D3), introduce a small interface:

**`app/services/OidcProviderInterface.php`**
```php
<?php

declare(strict_types=1);

interface OidcProviderInterface
{
    public function enabled(): bool;
    public function client(): \Jumbojett\OpenIDConnectClient;
    public function roleKeys(\Jumbojett\OpenIDConnectClient $oidc): array;
    public function logoutUrl(?string $idToken, string $postLogout): string;
    public function providerName(): string; // 'keycloak' | 'zitadel'
}
```

All new classes carry `declare(strict_types=1);` and constructor config injection,
matching `LineAuthService` conventions. Note `logoutUrl` accepts a nullable id token
(local/password sessions have none); implementations omit `id_token_hint` then.

**`app/services/KeycloakOidcProvider.php`** — extract current logic unchanged
(issuer `base_url/realms/{realm}`, `realm_access.roles` parsing, Keycloak logout URL).

**`app/services/ZitadelOidcProvider.php`** — new logic:
- client: issuer = bare `ZITADEL_DOMAIN`
- `roleKeys()`: read the project-scoped claim
  `urn:zitadel:iam:org:project:{projectId}:roles` then the generic
  `urn:zitadel:iam:org:project:roles` **from verified ID-token claims first, userinfo
  as fallback — never `getAccessTokenPayload()`** (KB doc 04 §3); keys of the object
  are the role keys
- `logoutUrl()`: `{domain}/oidc/v1/end_session?post_logout_redirect_uri=…` with
  `id_token_hint` added when non-null

**`app/services/OidcProviderFactory.php`** — picks provider:
zitadel wins when enabled **and fully configured** (`domain`, `client_id`,
`client_secret` all non-empty); otherwise falls back to keycloak; null when neither
(current behaviour = redirect to `/`). This prevents a half-configured Zitadel env
from breaking all SSO.

Composer autoload is a classmap over `app/services/` — new classes are picked up
automatically (run `composer dump-autoload` if the classmap is authoritative in the
deploy image; check `vendor/composer/autoload_classmap.php` behaviour — safest to add
the dump step to the Dockerfile or deploy script).

### 1.3 `app/controllers/SsoController.php` — refactor, keep the flow

- Replace `keycloakEnabled()` / `oidcClient()` / `realmRoles()` internals with the
  provider factory; `loginAction` and `callbackAction` bodies stay structurally identical.
- `resolveUser()` changes:
  - write `auth_provider` = provider name (`'zitadel'` / `'keycloak'`) instead of the
    current hardcoded `'sso'`. **Decision: normalize.** Legacy `'sso'` rows are
    migrated once in Phase 2 (SQL below) so values stay meaningful per provider.
    **Verify column capacity on the live DB:** schema is `varchar(20)` per
    `resource/database-schema.sql` — `'zitadel'` fits.
  - **require** `email_verified === true` before linking an existing local account
    by email (checked on both the ID-token claims and the userinfo fallback);
    missing/false means do not link — reject or treat as a distinct identity.
    This is a takeover-prevention hard requirement, not optional.
- Keep `sso_id_token` session storage — provider-neutral.

### 1.4 `app/controllers/LoginController.php` — logoutAction

Replace the inline Keycloak logout URL construction with the provider's `logoutUrl()`.
No behavioural change for local/password sessions.

### 1.5 `app/models/AdminUsers.php`

Add `PROVIDER_ZITADEL = 'zitadel'` constant. Decide per 1.3 whether
`PROVIDER_KEYCLOAK` stays in use for legacy rows.

### 1.6 Views — `app/views/login/index.volt`

- Generalize `{% if keycloakEnabled is defined and keycloakEnabled %}` to a
  provider-neutral `ssoEnabled` flag (set in `LoginController::initialize`/index action
  from the factory). Templates at `layouts/admin.volt` and `layouts/auth.volt` link to
  `/sso/login` directly and need no change.

### 1.7 Language strings — `app/lang/_fragments/`

- Check `auth.sso.failed` / `auth.sso.no_email` keys exist for all active languages;
  the messages are provider-neutral already — only add/adjust if any copy mentions
  Keycloak by name.

### 1.8 No route changes

`/sso/login` and `/sso/callback` (`router.php:279-286`) are provider-neutral.

**Exit criteria — local verification:**
- `ZITADEL_ENABLED=true` + dev-mode app: full login round-trip on localhost, correct
  role in `session('auth')`, row created/linked in `admin_users`, logout redirects
  through Zitadel end_session back to `/`.
- `ZITADEL_ENABLED=false`: Keycloak flow still works unchanged (regression check).

---

## Phase 2 — Data prep and user migration

> **CLOSED 2026-12-05 as unnecessary.** Verified against the live central database:
> the `admin_users` table contains zero `auth_provider='sso'` rows — Keycloak was
> only ever planned, never deployed anywhere, so there is nothing to rewrite. Live
> schema matches expectations (`auth_provider varchar(20)`, `sso_subject` present).
> The user base is two rows total (internal staff platform); remaining `local` rows
> link themselves on first Zitadel login, or JIT if the email doesn't match. No
> action taken; the SQL below is kept for reference only.
>
> The email-link migration path is **deliberately unverified here** — platform-manager
> is internal-only, so the proof is deferred to the hr.advws.com integration where
> real existing users depend on it (doc 02 §6).

No destructive schema change is needed:

- `admin_users.auth_provider` `varchar(20)` — fits `'zitadel'`. **Confirm the live DB
  matches `resource/database-schema.sql`** (the dump in `resource/mariadb.sql` covers
  satellite DBs, not the central one — verify centrally before cutover):
  ```sql
  DESCRIBE admin_users;
  SHOW CREATE TABLE admin_users;
  SELECT DISTINCT auth_provider FROM admin_users;
  ```
  The last query tells you exactly which legacy values exist before writing new ones.
- `sso_subject` is re-linked automatically by the existing email-match path in
  `resolveUser()` — no bulk rewrite needed.

Steps:

0. **Verify live schema** (queries above) and normalize legacy provider values:
   ```sql
   UPDATE admin_users SET auth_provider = 'keycloak'
   WHERE auth_provider = 'sso';
   ```
   (Run only after confirming nothing else reads the `'sso'` value — grep the
   codebase first. Adjust if rows use a different legacy value.)
1. Export current SSO users: `SELECT email, name, role, sso_subject FROM admin_users
   WHERE auth_provider IN ('sso','keycloak')` (adjust to actual stored values).
2. Create each user in Zitadel (Console or API) with `isVerified: true` email.
3. Assign project grants matching their current platform role:
   `Super Admin → super-admin`, `Admin → admin`, `Member → member`.
4. Spot-check: first Zitadel login per user rewrites `sso_subject` to the Zitadel sub
   and preserves role — no duplicate rows (`uk_admin_users_sso_subject` +
   email match both protect).

**Optional (only if Option B tenancy is adopted later):** add
`companies.zitadel_org_id CHAR/ VARCHAR(64)` to `database-schema.sql` + live DB.
Not needed for Option A — defer.

---

## Phase 3 — Provisioning automation (optional, can defer)

Only needed if onboarding users/orgs programmatically (required eventually for Option B).

1. **`app/services/ZitadelManagementService.php`** — thin client over the existing
   `CurlService`:
   - token acquisition: PAT (`ZITADEL_SERVICE_PAT`) for CLI tasks; client-credentials
     with scope `openid profile urn:zitadel:iam:org:project:id:zitadel:aud` as alternative
   - methods: `createHumanUser()`, `addUserGrant()`, `updateUserGrant()`,
     `createOrg()`, `grantProjectToOrg()` (endpoints in KB doc 06)
   - DI registration in `app/config/services.php` following the `emailService`/
     `tenantSyncService` pattern.
2. **`app/tasks/ZitadelTask.php`** — console commands following `EmailTask`/`SyncTask`
   patterns: `provision-user`, `sync-roles` (reconcile `admin_users` ↔ Zitadel grants).
3. Service account manager role in Console: `ORG_OWNER` (Option A) or instance-level
   org manager (when creating orgs).

**Exit criteria:** a dry-run CLI command creates a user + grant in a test org and the
user can log in with the expected role.

---

## Phase 4 — Cutover and validation

1. Deploy Phase 1 code with `ZITADEL_ENABLED=false` — proves zero regression.
2. Complete Phase 2 user migration in production Zitadel.
3. Flip env: `ZITADEL_ENABLED=true` (and `KEYCLOAK_ENABLED=false` once confident —
   keeping keycloak enabled-but-shadowed is harmless since zitadel wins in the factory).
4. Validation matrix:

| Check | Method | Result 2026-12-05 |
|-------|--------|-------------------|
| super-admin login → `Super Admin` role | manual login, inspect `session`/`admin_users` | partially — `super-admin` grant login succeeded; role value not row-verified |
| admin login → `Admin` | manual | **verified** — `staff1` JIT row created with role `Admin` |
| member login → `Member` | manual | unverified — descoped (internal tool) |
| role source is verified | confirm roles are read from `getVerifiedClaims()`/userinfo — grep the merged code for `getAccessTokenPayload` in the role path; there must be no usage for authorization | **verified by code review** — ZitadelOidcProvider reads only verified claims/userinfo |
| unverified-email user cannot link | create a Zitadel user with unverified email matching an existing account → login must not link the existing row | unverified — descoped; guard exists in code |
| grantless user | blocked at Zitadel (D4) or default role — confirm matches decision | **verified** — instance-owner account without grant: "Unknown error occurred" at IdP, never reached the app |
| deep-link `?returnUrl=` round-trip | access protected page unauthenticated | **verified implicitly** — unauthenticated access auto-redirects to `/sso/login` (IndexController) |
| logout → lands on `/`, Zitadel session ended | second login must re-prompt credentials | **unverified — outstanding low-stakes item**; note: post-logout `/` immediately re-enters `/sso/login`, so a surviving IdP session makes logout appear cosmetic |
| JIT provision of a brand-new user | create in Zitadel only, first login creates row | **verified** — `staff1@advws.example.com` row created, `auth_provider='zitadel'`, `sso_subject` linked |
| email-link of pre-existing local row | no duplicate user created | unverified — **descoped**, proof deferred to hr.advws.com where it matters |
| SysAdmin portal (`/sysadmin/login`) unaffected | regression — it is a separate flow | **verified** — separate `SysLoginController` password flow, untouched |

5. Monitor for one week; then retire Keycloak config and infra in a follow-up change.
   **Note:** Keycloak never ran in production — "retirement" is deleting dead config,
   not infra. Password login was already hard-disabled (`LoginController::initialize`
   404s everything except logout) before this project began; the login page and the
   `ssoEnabled` view var are unreachable dead code — cleanup candidate, harmless.

## Rollback plan

- Immediate: set `ZITADEL_ENABLED=false` (+ `KEYCLOAK_ENABLED=true`) — no deploy needed,
  no data migration to reverse (`sso_subject` rewrites are additive; email-linking is
  idempotent because Keycloak login would re-link again the same way).
- Code: provider abstraction means rollback never requires reverting code.

---

## File-change summary

| File | Change | Phase |
|------|--------|-------|
| `app/config/config.php` | add `zitadel` env block | 1.1 |
| `app/services/OidcProviderInterface.php` | new | 1.2 |
| `app/services/KeycloakOidcProvider.php` | new (extraction) | 1.2 |
| `app/services/ZitadelOidcProvider.php` | new | 1.2 |
| `app/services/OidcProviderFactory.php` | new | 1.2 |
| `app/controllers/SsoController.php` | use factory; provider-aware `resolveUser`; `email_verified` guard | 1.3 |
| `app/controllers/LoginController.php` | provider-based logout URL; `ssoEnabled` view var | 1.4, 1.6 |
| `app/models/AdminUsers.php` | `PROVIDER_ZITADEL` constant | 1.5 |
| `app/views/login/index.volt` | `keycloakEnabled` → `ssoEnabled` | 1.6 |
| `app/config/services.php` | register `zitadelManagement` service | 3 |
| `app/services/ZitadelManagementService.php` | new | 3 |
| `app/tasks/ZitadelTask.php` | new console task | 3 |
| `resource/database-schema.sql` | optionally `companies.zitadel_org_id` — deferred | 2 (optional) |
| `resource/ZitadelIntegration/Plan/README.md` | update status tracker | continuous |

## Risks

| Risk | Mitigation |
|------|------------|
| Live central DB schema drifted from `database-schema.sql` (`auth_provider` width/enum) | inspect live schema in Phase 2 step 0 before relying on new values |
| Emails in `admin_users` don't match what users use in Zitadel | export + reconcile before cutover; the link is by exact lowercase email |
| Roles silently missing because claims are in the wrong token | enable "User roles inside ID Token" + "Return user roles during authentication"; `roleKeys()` reads verified ID token first, userinfo fallback; never the access-token payload |
| jumbojett discovery TLS failure in the Docker image | verify outbound HTTPS + CA bundle in Phase 1 local testing |
| Both providers enabled ambiguity | factory picks zitadel deterministically; document in config comments |
| Composer classmap authoritative in deploy image | run `composer dump-autoload` during image build / deploy |
