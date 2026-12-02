# Platform Central — Central Tenant Registry + Keycloak SSO Plan

## Goals

1. `platform-central` becomes the **source of truth** for tenant lifecycle (create / update / view / link) across all satellite systems: `adapter-crm`, `adc`, `crm`, `executive`, `finance`, `hr`, `operations`.
2. **Keycloak SSO** with per-tenant isolation: **realm-per-tenant / Keycloak Organizations**.

## Decisions (Dec 2026)

- **Tenant management:** Central registry + provisioning. `platform-central` owns the canonical tenant record; satellites keep local `tenants` replicas keyed by `public_id`. Provisioning via a per-system provision API (push model). Direct DB write only as a temporary bootstrap for systems that can't expose an API yet.
- **SSO topology:** Per-tenant isolation — Keycloak **Organizations** as the default mechanism, **realm-per-tenant** for tenants that need dedicated user federation or hard IdP-level isolation.

## Current state (as of Dec 2026)

- `platform-central` DB already has `tenants`, `tenant_system_links` (`tenant_id` + `system` + `remote_public_id`), `companies`, `admin_users`, `tenant_user_map`, and notification tables keyed by `(central_tenant_id, target_system, target_user_id)`.
- Every satellite DB has its **own** `tenants` / `companies` / `admin_users` — siloed tenancy per app.
- `executive` also has a `tenant_system_links` copy.
- Auth is local form login per app. `admin_users.password_hash` = `sha256(base64(password))` — unsalted, weak.
- Schema drift to fix:
  - `public_id` (UUID) exists on tenants in `adc`, `crm`, `executive`, `operations` — **missing** in `adapter-crm`, `hr`, and `platform-central`.
  - `crm` / `operations` tenants carry `sso_provider_url`, `sso_entity_id`, `sso_x509_cert` (abandoned per-tenant SAML intent — superseded by Keycloak).
  - `crm` / `operations` tenants lack `name`, `slug`, `status` — different column set; per-system column mapper required.

---

## Phase 0 — Schema groundwork (this repo)

Migration draft: [`001-central-tenant-sso-schema.sql`](./001-central-tenant-sso-schema.sql)

- `tenants.public_id char(36)` — stable cross-system UUID (remote systems already key on `public_id`).
- `tenants.keycloak_org_id` + `tenants.keycloak_realm` — which Keycloak construct owns this tenant's users.
- `tenant_system_links` + `sync_status`, `remote_updated_at`, `last_synced_at`, `last_error` — provisioning/reconciliation state.
- `admin_users` + `auth_provider` (`local`/`keycloak`), `sso_realm`, `sso_subject` — `sub` is **unique per realm only**, so the unique key is `(sso_realm, sso_subject)`. `password_hash` → nullable.
- Switch local hashing to `password_hash()`/`password_verify()` (bcrypt) for accounts that stay local.

## Phase 1 — Tenant registry + linking (this repo)

- Tenant CRUD screens + JSON API in platform-central (admin-only).
- Link management UI: for each tenant, one link row per `system` (unique key already enforces 1:1).
- **Provisioning pipeline (chosen: push API):** each satellite exposes `/provision/tenant` (create / update / suspend), secured by OAuth2 client credentials against the base Keycloak realm. Central calls out on every change; failures land in `sync_status='failed'` + `last_error` with retry.
- Tenant creation now also triggers **Keycloak provisioning** (see Phase 2) — a tenant is not "created" until Keycloak + all enabled systems acknowledge.
- Nightly reconciliation job: diff central tenants vs remote `public_id`s, report orphans/mismatches.

## Phase 2 — Keycloak infrastructure (per-tenant topology)

- Deploy `quay.io/keycloak/keycloak` as a container next to MariaDB; dedicated schema `keycloak` on the same instance.
- **Base realm `advws`:** platform staff/super-admins, service accounts (provision API clients, sync workers), and every OIDC client registration.
- **Default mechanism — Organizations (KC 26+):** one Keycloak **Organization** per central tenant inside `advws`, mapped via `tenants.keycloak_org_id`. Org members = tenant users; per-org IdP brokering for customer SSO (covers the `crm`/`operations` `sso_*` columns' intent); apps read tenant from the token's `organization` claim. Single client set, lowest operational cost.
- **Escape hatch — realm-per-tenant:** for tenants needing dedicated user federation, own login theme, or hard isolation. Convention: realm name = tenant slug; `tenants.keycloak_realm` records it. Cost to be aware of: N realms × M app clients, separate keys/users per realm, practical limits on realm count — keep this for exceptional tenants, not the default.
- **Keycloak provisioning from central:** platform-central calls the Keycloak Admin REST API (service account with `realm-management` roles) to create/update/disable an Organization — or a realm — as part of the Phase 1 pipeline. Failed org/realm creation blocks tenant activation and is surfaced in the tenant record.
- Realm roles in `advws`: `super-admin`, `admin`, `member` (mirrors `admin_users.role`). Tenant membership stays in `tenant_user_map`; org membership in Keycloak is synced from it (sync direction: DB → Keycloak).

## Phase 3 — OIDC login in platform-central (Phalcon)

Library options (pick one):
- `jumbojett/openid-connect-php` — simplest, purpose-built OIDC client.
- `league/oauth2-client` + `stevenmaguire/oauth2-keycloak` — more code, more control.

Config additions (`app/config/config.php` + `.env.example`):

```
KEYCLOAK_ENABLED=true
KEYCLOAK_BASE_URL=https://sso.example.com
KEYCLOAK_REALM=advws                    # base realm
KEYCLOAK_CLIENT_ID=platform-central
KEYCLOAK_CLIENT_SECRET=...
KEYCLOAK_REDIRECT_URI=https://central.example.com/sso/callback
KEYCLOAK_ADMIN_CLIENT_ID=platform-central-provisioner
KEYCLOAK_ADMIN_CLIENT_SECRET=...
```

Flow:
1. `/login` gains "Sign in with SSO" → `GET /sso/login` → store `state`+`nonce` (+ optional `kc_idp_hint` / org hint) in session → 302 to base-realm `/protocol/openid-connect/auth`.
2. `GET /sso/callback?code&state` → verify state → exchange code → validate ID token against realm JWKS → extract `sub`, `email`, `name`, `organization` claims.
3. User resolution: match `(sso_realm, sso_subject)` → else match `email` and stamp both (account linking) → else JIT-provision a Member. Token `organization` claim → resolve `tenants.keycloak_org_id` → enforce `tenant_user_map` membership.
4. Realm-per-tenant logins use the same flow against the tenant's realm (`tenants.keycloak_realm`), with realm discovery via tenant slug or email-domain mapping on the login screen.
5. Logout: destroy local session → redirect to the *same realm's* `/protocol/openid-connect/logout` with `post_logout_redirect_uri` + `id_token_hint`.
6. Keep `/login` password form as fallback during transition; config flag to disable later.

## Phase 4 — Satellite rollout

Per app: `sso_realm`/`sso_subject` columns, OIDC client registration (in base realm for org-mode tenants; in each dedicated realm where used), link-by-email migration.
Hub-model fallback (signed launch tokens from central) only for satellites that can't be modified — per-tenant realms complicate it, prefer Organizations there.

## Phase 5 — Customer SSO per tenant

With Organizations this is mostly free: attach the customer's IdP to their org (IdP brokering); org members get redirected automatically. For realm-per-tenant cases, add the customer IdP as an identity provider inside that tenant's realm. Retire the `sso_*` columns in `crm`/`operations` in favor of this.

## Open decisions

- [x] Tenant management model → **A: central registry + provisioning (push API)**
- [x] SSO topology → **realm-per-tenant / Keycloak Organizations** (Orgs default, realms exceptional)
- [ ] Org vs dedicated realm — criteria for when a tenant "earns" its own realm
- [ ] Mirror `tenant_user_map` into Keycloak org membership automatically, or provision on demand
- [ ] Single logout (SLO) requirement level
- [ ] Do satellites keep standalone local login, or become launch-only from central
- [ ] Which satellite integrates first (suggest `hr` — this repo's code derives from it)
