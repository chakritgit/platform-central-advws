# Stage 4a — Second Satellite Onboarding: crm.advws.com Implementation Plan

Status: **validated in production** — created 2026-12-09, validated 2026-12-09
Related docs: `02-Satellite-Federated-SSO-and-Multi-Tenancy.md` (the contract),
`06-Stage3-Provisioning-Automation-Plan.md` (the provisioning machinery this
extends), hr.advws.com `SsoController`/`ZitadelOidcProvider` (the validated
reference implementation).

## Goal

Onboard crm.advws.com as the second federated-SSO satellite — the template
validation proving the org-per-tenant design generalizes beyond HR. Covers the
ZITADEL-side project, central-side provisioning adaptations, and the CRM-side
OIDC integration, validated first against test tenants before any customer
tenant is linked.

## Production facts established (operator-confirmed 2026-12-09)

1. **CRM is genuinely multi-tenant** — many customer tenants actively use the
   deployment. Every change is a live-production change; validation uses test
   tenants first, customer tenants last.
2. **The per-tenant SAML path is vestigial** — never used by any customer.
   It stays in place untouched (zero regression risk) but is legacy; OIDC is
   the strategic path. No migration needed because there is nothing to migrate.
3. Rollout shape: full org-aware pattern implemented directly (the HR-proven
   design), validated in stages — test tenants first, one pilot customer
   tenant, then general availability.

## Architecture comparison — what makes CRM different from HR

| Aspect | HR (validated template) | CRM (this plan) |
|---|---|---|
| Tenancy | `tenants` + many-to-many `tenant_user_map` | `tenants` + single-tenant FK `admin_users.tenant_id` |
| User identity | one `admin_users` row per email, memberships via map | one row **per (email, tenant)** — email NOT unique globally |
| Internal scoping | tenant membership is the only dimension | additional `companies` + `admin_user_company_mappings` dimension inside a tenant |
| RBAC | `tenant_user_map.role` string (`tenant_admin`/`tenant_member`) | tenant-scoped `roles` table rows, `admin_users.role_id` FK |
| Existing SSO | none before ZITADEL | vestigial per-tenant SAML (OneLogin), unused |
| Post-auth artifacts | PHP session | JWT access+refresh **and** PHP session; SPA bridges via `/api/auth/session-token` |
| Central awareness | full: tenant rows, `tenant_zitadel_orgs`, `tenant_peers` | partial: `tenants` sync COLUMN_MAP already registered (`public_id`,`name`); no zitadel tables yet |

What is already in place centrally (discovered during planning — do not
rebuild):

- `TenantSystemLinks::SATELLITE_SYSTEMS` already includes `crm`.
- `TenantSyncService::COLUMN_MAP['crm']` already replicates central tenant rows
  (public_id + name) into the CRM `tenants` table.
- `syncPeerDirectory` / `syncZitadelOrgDirectories` iterate all satellite
  systems generically — they will write into CRM the moment CRM has the target
  tables (`tenant_peers`, `tenant_zitadel_orgs`).

## Design decisions

### E1. User identity: per-(email, tenant) rows, picked across tenants

CRM's existing model — one `admin_users` row per tenant membership — is kept.
It fits org-per-tenant naturally: a ZITADEL grant in org X maps to the user row
in CRM tenant X. A person with grants in two tenants has two rows; the SSO
callback resolves all rows by subject/email and intersects with the
grant-informed org→tenant mapping, exactly mirroring HR's picker logic but
grouping rows per tenant instead of reading a map table.

### E2. SSO subject column: new `sso_subject`, not reused `saml_id`

Mirrors HR naming, keeps the vestigial SAML column's semantics honest, and
costs one nullable column. Lazy linking by verified email populates it on
first SSO login — same rule as HR: never overwrite an existing value, link
exactly once, only when the zitadel email claim is verified.

### E3. Authentication artifacts: reuse the SAML ACS bridge shape

The SAML ACS already demonstrates CRM's external-identity convergence point:
find user → issue JWT access+refresh → set PHP session → redirect, with the
SPA picking tokens up through `/api/auth/session-token`. The OIDC callback
produces the identical end state. No changes to JWT issuance, refresh flow,
or the SPA token machinery.

### E4. Role mapping: zitadel coarse roles seed tenant-scoped role rows

ZITADEL `super-admin`/`admin`/`member` are coarse bootstrap roles (doc 02
§2.2a); CRM-internal RBAC stays authoritative and tenant-admin-managed.
Mapping rule for provisioning and first-login:

- the satellite push assigns the tenant-scoped `roles` row named by
  convention — `SSO Admin` for zitadel `super-admin`/`admin`, `SSO Member`
  for zitadel `member` — creating that role row in the tenant if absent,
  with a permission set the tenant admin can afterwards edit freely (it is
  a normal CRM role);
- role rows are seeded with a sensible default permission template
  (SSO Admin ≈ full module access, SSO Member ≈ read+write core modules —
  exact set fixed at implementation time from `PermissionMap::MODULES`);
- central never manages permissions — only the initial role assignment.
  Tenant admins reassign users to their own roles at will; the push never
  rewrites `role_id` on an existing row (same non-destructive principle as
  password hashes in HR).

Implementation-time verification: confirm how `GatekeeperMiddleware` treats a
null `role_id` — if null is survivable, initial assignment can also be
deferred entirely to tenant admins; the seeded-role approach above is the
default unless null proves harmless.

### E5. Companies: central provisions tenant access only

Company assignment is CRM-internal business structure — central never learns
it. A provisioned user starts with zero company mappings; the tenant admin
assigns companies inside CRM. Implementation-time verification: confirm the
post-login UX with zero companies is a survivable empty state (or a
"contact your administrator" state), not a crash or a redirect loop. If it
is broken, the cheapest fix is a dedicated zero-company landing notice in
the SPA, not central company knowledge.

### E6. Satellite push adapter: per-system shape, HR extracted as the first

`ZitadelProvisioningService::pushSatelliteRows` is currently HR-shaped
(`tenant_user_map`, string `role` column, `must_change_password`).
Refactor into per-system adapters:

- **hr adapter** — extracted unchanged (regression: stage2 tenant push must
  stay byte-equivalent in effect);
- **crm adapter** — upsert `admin_users` keyed by `(email, tenant_id)` where
  tenant_id resolves through the replicated central public_id; insert with
  garbage `password_hash` (column is NOT NULL), `is_active=1`, the mapped
  seeded role (E4); never overwrite `password_hash`/`sso_subject`/`role_id`
  on existing rows; no tenant_user_map equivalent exists or is needed — the
  row's existence in the tenant IS the membership;
- removal **deactivates** rather than deletes (refined during
  implementation): the row may own CRM records, so removal sets
  `is_active=0` — reversible and referentially safe. It applies to rows
  that are SSO-linked (`sso_subject` set) or central-provisioned, the
  latter detected by a `!central!` password_hash provenance prefix —
  necessary because CRM password hashes are unsalted sha256 hex, exactly
  colliding in shape with a random garbage hash. Pre-existing password
  users with neither marker are never touched: their access predates
  central, and grant revocation is the enforcement layer for their SSO
  path. Known gap: a provisioned user who sets a real password via CRM's
  set-password flow before SSO-linking loses the marker — removal then
  leaves the row active.

### E7. tenant_user_map absence means the mirror is the only membership record

In HR, membership state exists in three places (zitadel grant, mirror row,
tenant_user_map). In CRM it exists in two (zitadel grant, the CRM row
itself). The central `tenant_sso_users` mirror keeps its role as the
operator-visible sync state machine unchanged.

### E8. Entry points and picker UX

- `/sso/login` on crm.advws.com — mirrors HR; linked from the CRM login page
  as a "Sign in with SSO" button alongside the password form (coexistence,
  no cutover — customer password users are untouched).
- Tenant picker when grants span multiple CRM-linked tenants; auto-select on
  single tenant. After tenant selection, the existing company-resolution
  logic (`TenantResolver::findCompaniesForUser`) runs unchanged — the
  company dimension stays downstream of tenant selection, exactly as the
  SAML flow already does it.
- Deep-link/returnUrl handling mirrors HR's tenant-aware returnUrl rules.

### E9. ZITADEL-side objects

- project `crm` in the owner org, roles `super-admin`/`admin`/`member` —
  created by a small fixture-style CLI path reusing `ensureProject`
  discipline (not a fixture JSON — these are production objects);
- OIDC web application `crm.advws.com` in project `crm`, redirect URIs for
  production + the test environment, token settings mirroring the HR app
  (auth code, roles in token — verify against the HR app's exact settings
  at implementation time);
- per-tenant project grants then flow through the existing
  `onboardTenant`/`addSsoUser` machinery unchanged — `--role=crm:admin`
  already validates once the project exists.

### E10. CRM-side tables

Migration adds: `tenant_zitadel_orgs` (same shape as HR — org_id, org_name,
tenant public id, synced_at), `tenant_peers` (same shape as HR), and
`admin_users.sso_subject` nullable + index. Central replication fills the
first two the moment they exist — verify with the stage2 tenant link before
any CRM code depends on them.

## Failure handling additions beyond plan 06's matrix

| Step fails | State left | Retry path |
|---|---|---|
| crm adapter push: tenant not replicated | mirror row failed + error | retry after link sync |
| role seeding fails inside push | mirror row failed; zitadel side complete | retry — enforcement unaffected |
| zero-company login | user authenticated, no company scope | CRM-internal admin task; documented |

## Non-goals

- Migrating or removing the SAML path (vestigial but harmless; removal is a
  separate cleanup decision).
- Employee/customer-portal populations — CRM's customer-facing portal users
  are out of scope exactly as HR's `employees` are.
- Company-structure provisioning — permanently satellite-owned (E5).
- Back-channel logout — Stage 4b concern, evaluated once across satellites.

## Validation plan

1. CRM migration applied in the CRM pod; confirm `tenant_zitadel_orgs` fills
   for the stage2 tenant after a central re-sync.
2. Link the stage2 test tenant to `crm` in central; `onboardTenant 2 --yes`
   — expect the crm project grant created.
3. `addSsoUser 2 <test-email> --role=crm:admin` — verify CRM-side rows:
   `admin_users` row with correct tenant_id, garbage hash, seeded role;
   mirror row synced.
4. Browser: invite completion, first login at crm.advws.com/sso/login,
   picker behavior with a second granted tenant, zero-company UX check,
   password-login regression for an existing customer user (must be
   untouched), logout round-trip.
5. Deprovisioning: grant revoked → login rejected; CRM row handling per E6.
6. HR regression: `verifyFixture` 58/58 and one HR SSO login — the adapter
   refactor must not drift the HR push.
7. Pilot: repeat for ONE real customer tenant with an operator-present
   first login before declaring general availability.

## Execution order

```
C1  crm project + OIDC app in ZITADEL (CLI, production objects)
C2  CRM migration: tenant_zitadel_orgs, tenant_peers, sso_subject
C3  central: adapter refactor (extract hr, add crm) + tests via stage2
C4  CRM: ZitadelOidcProvider port + SsoController + login-page button
C5  validation steps 1-6 against test tenants
C6  pilot customer tenant + validation record + doc updates
```

## Validation record — 2026-12-09 (production, crm.advws.com)

All exit criteria passed against live production tenant ADVWS-Tenant (central tenant id 1):

- **C1** provisionSatellite created project 403161211086088819, roles idempotently, OIDC app 403161214156313893 with config mirrored from the validated hr app (refresh-token grant included — proof the template-mirroring approach earns its keep). Secret captured to k8s.
- **C2** migration 116 applied; sso_subject non-unique index (per-(email,tenant) model — one subject links multiple rows).
- **C3** adapter live: push upserts per-(email,tenant) rows with !central! provenance marker + seeded SSO Admin/Member roles; removal deactivates (is_active=0) rather than deleting — verified: row preserved, re-provisioning reactivated same row, no duplicate.
- **C4** full OIDC flow validated: login → zitadel → callback → direct dashboard landing. Lazy linking confirmed: sso_subject populated, auth_provider=zitadel after first login.
- **Deprovisioning round-trip**: exactly 1 grant revoked, correctly scoped (hr grants untouched); is_active=0; SPA bootstrap 401; restore clean.
- **Defects found and fixed during validation** (each a genuine second-satellite catch):
  1. Satellite tenant lookup keyed by central public_id instead of link remote_public_id — latent in the hr adapter too (central commit 94f9a81).
  2. /sso/* unreachable in production — ingress only proxies /api/* to PHP-FPM; moved to /api/sso/* (crm commit 81b756e1). Same trap documented in-codebase for /files and /api/v1/liff; also explains why /saml/* never worked in production.
  3. Session loss across the callback: openid-connect-php pre-starts a native PHP session before the DI session service resolves, skipping Phalcon save-handler registration — auth landed in native sess_<id> files while the unprefixed Stream adapter read bare <id> files. Fixed by aligning adapter prefix sess_ (crm commit a4d268d9), documented in crm AGENTS.md.

Remaining fast-follows (documented, non-blocking): zitadel logout chaining, Keycloak button label i18n rename, dry-run says "delete" where crm removal deactivates, picker test with a second granted org, pre-existing CRM password-security observations (unsalted sha256; form-login missing is_active check at LoginController.php:65).

## Validation record addendum — 2026-12-09 (picker, logout, hardening, scoped credential)

- **Multi-tenant picker validated live**: user granted crm roles in two tenant orgs (super-admin @ ADVWS-Tenant, SSO Member @ stage2) — callback rendered the workspace picker, both selections landed with correct effective role behavior. Every code path of the federated design has now executed in production.
- **Logout chaining** (crm commit 102eef65): /api/sso/logout destroys the PHP session then chains into zitadel end_session with the callback-captured id_token hint; re-login requires the zitadel password again. The legacy /auth/login/logout was unreachable in production (non-/api ingress trap) and the SPA logout never hit the backend at all — both fixed.
- **Switch workspace menu item** (crm commit 889e5535): re-runs /api/sso/login — the live zitadel session makes the round-trip passwordless and the picker re-presents. No switching logic of its own.
- **Password security hardening** (crm commits 50cbe65b, f4dd6356): bcrypt migration with transparent legacy-sha256 verify + upgrade-on-login; all login paths enforce is_active at lookup; change-password endpoint fixed to verify in PHP rather than SQL-string comparison. Deployed and validated.
- **Scoped machine credential validated**: instance-level IAM_ORG_MANAGER membership for the provisioner service account — verifyFixture 58/58, runtime operations clean. Key learning: zitadel instance roles only confer instance-wide power when assigned at the instance level; org-level assignment yields the confusing half-working state (management API yes, admin API no). PAT rotated after rotation, owner assignment removed; owner PAT is break-glass-only.
- **Back-channel logout — decision**: not built, deliberately. Zitadel does not push session-revocation webhooks for grant changes, so no satellite machinery could react anyway. The enforcement answer is what CRM already does: /api/auth/session-token re-validates is_active on every SPA bootstrap, and zitadel grant revocation blocks re-authentication at the identity layer. Documented here as the standing decision unless zitadel grows revocation events.
