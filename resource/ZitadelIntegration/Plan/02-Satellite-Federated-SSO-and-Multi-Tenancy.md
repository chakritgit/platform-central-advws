# Design — Federated SSO for Satellites & Multi-Tenancy

Status: **Stage 3 validated** (org-to-tenant mapping sync and HR org-aware login deployed 2026-12-06; multi-tenant picker/isolation matrix validated 2026-12-08 — §6.1; tenants-page provisioning automation validated end-to-end 2026-12-09 — §6.2).
Depends on: `01-Implementation-Plan.md` (platform-central SSO, completed for the sandbox).
First satellite candidate: **hr.advws.com**.

This document is the contract satellites integrate against. It covers the Zitadel
object model, the claim-parsing contract every satellite implements, entry-point
and picker UX rules, the tenant/user provisioning flow driven from the Platform
Central tenants page, and the staged rollout.

---

## 1. Concepts and object model

### 1.1 Zitadel objects

| Domain concept | Zitadel construct | Example |
|---|---|---|
| Platform operator (ADVWS) | Organization `advws` — owns all projects | existing |
| Satellite application | **Project per satellite** in org `advws`, each with its own OIDC client(s) and coarse bootstrap role keys | project `hr`, roles `super-admin`, `admin`, `member` |
| Tenant (customer company) | **Organization per tenant** | org `acme-corp` |
| "Tenant X subscribes to satellite S" | **Project grant** — project S granted to tenant X's org | `hr` → `acme-corp` |
| "User U is role R at tenant X" | **User grant** — user U gets role R within the scope of tenant X's project grant | somchai → `admin` @ acme-corp |
| Platform Central itself | Project `platform-central` (existing) — platform staff only | existing |

Role keys use the coarse bootstrap vocabulary `super-admin`/`admin`/`member`.
The same keys may exist in multiple satellite projects because Zitadel projects
are separate role namespaces; hr.advws.com's finer-grained RBAC remains internal
to the satellite (see §2.2a).

### 1.2 User populations — keep them separate

- **Platform staff** (admins operating Platform Central): human users in org `advws`,
  grants on project `platform-central`. Roles `super-admin`/`admin`/`member` — unchanged.
- **Tenant users** (employees of customer companies): human users in *their tenant's
  org*, grants on *satellite* projects only. They never receive grants on
  `platform-central` — the D4 authorization check keeps them out of the admin
  platform entirely.
- **Cross-over users** (platform support staff who need to see a tenant's satellite):
  hold grants in both populations. Nothing special needed — grants are additive.

### 1.3 Tenant ↔ org linkage

`tenant_system_links` is the source of truth inside Platform Central:

```
tenant_system_links row:  system='zitadel', remote_public_id=<zitadel org id>,
                          remote_name=<org name>, sync_status='metadata'
```

This is what migration `001_tenant_system_links_zitadel_metadata.sql` prepared.
Satellites resolve token org IDs to tenant public IDs through a synced copy of
this mapping (see §5 — satellites never call the Zitadel Management API themselves).

The implemented replicated copy is a dedicated `tenant_zitadel_orgs` table in
each satellite database. Platform Central rebuilds it authoritatively from
`tenant_system_links`: each row contains the target satellite's tenant
`remote_public_id`, the Zitadel organization ID, the organization display name,
and the sync timestamp. A dedicated table is used instead of `tenant_peers` so
identity mappings cannot be mistaken for satellite-to-satellite discovery rows.
The DDL must pin `COLLATE=utf8mb4_unicode_ci` — MySQL 8 otherwise applies its
`uca1400_ai_ci` server default, which cannot join against the satellites'
existing `utf8mb4_unicode_ci` tables (production incident 2026-12-06).

---

## 2. The satellite integration contract

Every satellite implements the same contract. The PHP/Phalcon implementation is
the reference — the provider abstraction built for Platform Central
(`app/services/ZitadelOidcProvider.php` et al.) is portable with minimal changes.

### 2.1 OIDC client registration

- One OIDC application per satellite per environment (mirroring the
  `platform-central` / `platform-central-dev` split: e.g. `hr` and `hr-dev`).
- WEB type, CODE flow, `client_secret_basic` auth method, dev mode OFF for prod
  clients, ON for localhost dev clients.
- Redirect URI: `<satellite-base>/sso/callback`; post-logout: `<satellite-base>/`.
- Token settings: **"User roles inside ID Token" ON**, access token type Bearer
  (opaque), "Add user roles to the access token" OFF.
- Project settings: **"Return user roles during authentication" ON**,
  **"Only authorized users can authenticate" ON**, and — unlike platform-central —
  **"Authentication is restricted to users from organizations that have been
  granted access to this project" ON** (`hasProjectCheck`). The last one is what
  makes tenant subscription enforcement an IdP concern: a user whose org holds no
  project grant cannot authenticate at all.

### 2.2 Authentication flow requirements

Same non-negotiables as Platform Central (see KnowledgeBase doc 04):

1. Roles only from `getVerifiedClaims()` (signature-verified ID token) with
   userinfo fallback — never the unverified access-token payload.
2. Explicitly unverified email (`email_verified === false`) → reject.
3. No/unknown role → reject, never default.
4. State/nonce handling per the OIDC library's defaults; HTTPS in production.

### 2.2a Role authority — the satellite owns fine-grained roles (decided 2026-12-05)

The IdP carries only the **coarse bootstrap role** (`super-admin`/`admin`/`member`,
same key vocabulary reused per satellite project — projects are separate
namespaces). Fine-grained roles/permissions live inside the satellite:

- hr.advws.com already implements full internal RBAC (`roles` table with system
  + per-tenant custom roles, `module.action` permission strings) governed by the
  tenant's Super Admin. The IdP must not compete with it.
- Therefore the satellite contract differs from Platform Central in one critical
  way: **the claim-derived coarse role is applied at provisioning/first-login
  only — afterwards the satellite's internal RBAC is authoritative.** SSO login
  MUST NOT re-sync the IdP role over the satellite's role assignment on every
  login (that would silently clobber in-app customization — platform-central's
  re-sync behavior is correct THERE because Zitadel is its role authority, and
  wrong here).
- The claims still answer: "may this user enter at all, and for which tenants"
  (access + scoping) — never "what is their permission set" after first login.
- Bootstrap consequence: tenant onboarding in Platform Central provisions exactly
  one `super-admin` grant (the person who will run the satellite for that tenant);
  all further user/role management happens inside the satellite's own UI.

### 2.3 Tenant resolution — the core algorithm

The org-scoped role claim in the verified ID token:

```json
"urn:zitadel:iam:org:project:<hr-project-id>:roles": {
  "admin": { "402600111222333444": "acme-corp.advws.com" },
  "member": {
    "402600111222333444": "acme-corp.advws.com",
    "402600555666777888": "advws-plc.advws.com"
  }
}
```

The satellite MUST implement:

```
1. Extract the project-scoped role claim for ITS OWN project id
   (fallback to the generic urn:zitadel:iam:org:project:roles claim).
2. Build the inverse map:  orgId → set of role keys the user holds in that org.
3. Resolve each orgId to a tenant via the synced `tenant_zitadel_orgs` mapping
   table (zitadel org id → tenant public id). Orgs without a mapping row are
   IGNORED (they concern other platforms/environments).
4. If exactly one tenant resolves → establish session with that tenant context.
   If several → tenant picker (see §3.3). If none → reject login
   ("not provisioned for any tenant").
5. Every data query in the satellite is scoped by the active tenant —
   Zitadel does NOT enforce row-level isolation; that remains application code.
```

Role claims are evaluated per active tenant for access and tenant scoping. They
do not reassert permissions after first login: satellite-internal RBAC remains
authoritative (§2.2a). When provisioning/bootstrap is implemented in Stage 3,
only the coarse role keys valid for the relevant tenant may seed the initial
satellite role assignment.

### 2.4 Logout semantics (honest limitations)

Single logout across a federation is a known-hard problem; we deliberately keep
it simple:

- Satellite logout destroys the satellite session and redirects through Zitadel
  `end_session` (same pattern as platform-central). This kills the Zitadel
  session too, so subsequent satellite visits re-authenticate.
- It does NOT proactively kill sessions in *other* satellites. Accepted risk for
  v1 — sessions are short-lived; document it, don't engineer around it yet.
  (Zitadel supports back-channel logout — `backchannel_logout_supported: true`
  in the discovery document — as a later hardening stage.)

---

## 3. Entry points and picker UX

### 3.1 Primary entry: satellite-first

Users bookmark and start at their satellite (`https://hr.advws.com`). The
satellite initiates its own OIDC flow. Because the Zitadel session is shared,
the second and subsequent satellites are seamless — no password re-entry.

This sidesteps the bootstrap paradox entirely: tenant users never need to
authenticate against the `platform-central` project, so D4 never blocks them.

### 3.2 Portal as convenience hub (not the primary path)

`platform-manager.advws.com` may offer a launchpad for users who *do* have
platform access (platform staff) and — optionally — for pure tenant users:

- Launchpad entries are computed from the user's satellite assignments as
  mirrored in the Platform Central DB (not from live Management API calls).
- Clicking a satellite simply navigates to its URL; the satellite's own OIDC
  flow does the rest. No ticket brokering, no custom token formats.
- For pure tenant users to transit the portal, they would need a baseline grant
  on `platform-central` — **rejected for v1**: it pollutes the admin platform's
  user table and weakens the D4 perimeter. Portal v1 serves platform staff only.
  Revisit if customers demand a central landing page.

### 3.3 Pickers

Two distinct pickers, don't conflate them:

1. **Satellite picker** (at Platform Central, platform staff only in v1): which
   satellite to open. Trivial read of local assignment data.
2. **Tenant picker** (inside a satellite): shown after login when the user's
   claims resolve to more than one tenant (§2.3 step 4). Once chosen, the active
   tenant is fixed in the session; switching requires an explicit switcher action
   that re-runs only steps 4-5 locally — no re-authentication needed.

---

## 4. Provisioning flow (tenants page → Zitadel → satellite)

### 4.1 Actor and credential

Platform Central backend calls the Zitadel Management API using a machine-user
credential. **Open security item:** the sandbox `provisioner` PAT is `IAM_OWNER`
(god-mode). Acceptable for sandbox iteration; before production cutover either
scope it down (org creation genuinely requires instance-level rights, so the
pragmatic floor is a dedicated instance machine user whose PAT is stored in the
k8s secret `platform-manager-env-secret` with strict audience) or isolate all
calls in a dedicated worker service. Decision deferred to Phase 3 hardening.

### 4.2 Tenant onboarding sequence

Triggered when a tenant is created in Platform Central (or when the first SSO
user is provisioned for it — lazy variant; v1 choice: **eager at tenant creation**):

```
1. Create zitadel org named by tenant slug (skip if it exists — idempotent).
2. Upsert tenant_system_links row: system='zitadel', remote_public_id=<org id>,
   sync_status='metadata'.  ← the migration template, now exercised
3. For each satellite the tenant subscribes to:
   create project grant  satellite-project → tenant org.
```

### 4.3 Add-SSO-user flow (the tenants-page action requested)

Input: tenant, satellite list, user email (+name), role per satellite.

```
1. Resolve/create the human user in Zitadel:
   - search by email; create in the TENANT'S ORG if absent
     (POST /v2/users/human with organization.orgId).
   - first-password flow (decided 2026-12-05): INVITE EMAIL is primary —
     Zitadel sends the initialization/verification mail (cloud default SMTP
     works but is generic-branded; custom SMTP in instance settings is the
     polish option). Fallback: admin-set temporary password with
     changeRequired=true for environments where mail delivery is broken.
2. For each selected satellite: create user grant with the chosen role keys,
   scoped to the tenant org's project grant. Tenant onboarding specifically
   seeds exactly ONE super-admin grant — the satellite's future role governor.
3. Mirror the assignment into the Platform Central DB — NEW dedicated table
   (decided 2026-12-05; tenant_system_links is per-tenant-per-system and does
   not fit per-user granularity — spec the table when implementing, include at
   minimum: tenant ref, user email/id, satellite system, coarse role, zitadel
   user id, sync status) — and emit sync jobs so the satellite's local user
   table converges (existing tenant_system_links sync pattern).
4. Result visible in tenants-action.volt: per-user rows with per-satellite
   role + sync state.
```

Deprovisioning is the mirror: revoke grants first (immediate IdP enforcement),
then sync the removal to the satellite, then optionally deactivate the Zitadel
user (they may still hold grants in other tenants — only deactivate when the
last grant vanishes).

### 4.4 Idempotency and failure handling

All operations are search-before-create and safe to retry — same discipline as
`provision.sh`. Failed steps leave the tenant_system_links/satellite-user rows
in `sync_status='pending'/'failed'` with `last_error` populated; the existing
"Sync now" button retries. Zitadel is the enforcement layer, so partial failure
never creates satellite access — worst case a user exists but can do nothing.

---

## 5. What satellites must NEVER do

- Never call the Zitadel Management API — management is Platform Central's job
  exclusively. Satellites consume the *results* (tokens, synced user data).
- Never trust tenant context from client-supplied input (headers, params) —
  only from verified token claims intersected with the synced mapping.
- Never implement their own user provisioning UI for SSO users — the tenants
  page in Platform Central is the single provisioning surface.
- Never store Zitadel org IDs as their primary tenant key — always resolve
  through to the tenant public_id (UUID) so the IdP stays replaceable.

---

## 6. Rollout stages

| Stage | Content | Exit criteria |
|---|---|---|
| 1 | hr.advws.com as federated OIDC client, **single tenant** (users in org `advws`), **scope: `admin_users` only** | implemented and first production login validated 2026-12-06; logout/deep-link negative-path matrix still open |
| 2 | Org-per-tenant model: tenant orgs, project grants, tenant resolution per §2.3, tenant picker | **validated 2026-12-08** — single-tenant path 2026-12-06, multi-tenant picker/isolation matrix 2026-12-08 (§6.1) |
| 3 | Tenants-page provisioning automation (§4) + portal launchpad for staff | **provisioning validated 2026-12-09** — Add-SSO-user flow end-to-end from CLI and UI, deprovisioning verified (§6.2); portal launchpad not yet built |
| 4 | Hardening: scoped machine credential, back-channel logout evaluation, second satellite onboarded as template validation | Checklist TBD when we get here |
| later | Employee-portal SSO (the `employees` population — every worker of every tenant) | explicitly out of v1 scope — same mechanism, much larger wave |

**v1 scope decision (2026-12-05): `admin_users` only.** hr.advws.com has two
separate login populations — `admin_users` (HR staff, `/loginhrm`, RBAC) and
`employees` (self-service portal, `/login`). Only the first is in scope.

### 6.1 Stage 2 multi-tenant validation record (2026-12-08)

Fixture: `resource/ZitadelIntegration/fixtures/stage2-second-tenant.json` against
the production cloud instance, provisioned and verified with
`zitadel provisionFixture` / `zitadel verifyFixture` (doc 04 automation).

Scripted evidence — `verifyFixture` **58/58 PASS**:
- orgs `zitadel-stage2-test` (`403028566322721085`), `zitadel-stage2-unlinked`,
  and pre-existing `ADVWS-Tenant` all active, project grants covering the fixture
  role set; provisioning fully idempotent (`created=false` throughout, zero
  role-drift correction needed on the production `ADVWS-Tenant` grant);
- all five personas exist exactly once instance-wide, homed in
  `zitadel-stage2-test`, active, email verified — the cross-org instance-wide
  user search correctness proof (doc 04 §1.1a);
- cross-org grant shapes exact: `stage2.multi` carries `member` on the real
  `ADVWS-Tenant` grant and `admin` on the fixture org grant, each referencing the
  correct `projectGrantId`; negative persona `stage2.nogrants` confirmed grantless;
- central tenant `zitadel-stage2-test` linked to its org
  (`linkTenantOrg` → `link_synced=true`), replication evidence verified.

HR-side: fixture seed SQL applied in the HR pod (SSO-only `admin_users` rows,
`tenant_user_map` memberships per persona — including deliberate absence for
`nomember`), verification SQL checklist clean.

Browser matrix (operator-confirmed 2026-12-08):

| Persona | Result |
|---|---|
| `stage2.multi` | picker shows both `zitadel-stage2-test` and `advws-plc`; lands in each |
| `stage2.single` | no picker — auto-selects the single tenant |
| `stage2.nomember` | no HR access despite valid grant — `tenant_user_map` is authoritative |
| `stage2.unlinked` | unlinked org invisible in picker despite valid grant — unmapped orgs correctly ignored |
| `stage2.nogrants` | rejected at the SSO boundary |
| logout | round-trip regression confirmed working |

Same-day enabling fix — **IDP lazy linking**: first-time SSO users now link
silently by verified email (`autoLinking=EMAIL` on the Google template, applied
via `zitadel configureGoogleIdp`). The `validation_failed` root cause (org-owned
IDP linked only in the default org's custom login policy + either-or policy
shadowing) is documented in doc 04 §1.6; the end-state is one instance-level
Google template linked in the instance default policy and replicated into every
org custom policy, inspectable/repairable via `zitadel loginPolicy`.

Known leftovers: fixture users/orgs/tenants remain in production as test data
(manual teardown per doc 04 — no automated delete paths); fixture user passwords
were reset manually in Console (users pre-existed, so the fixture printed none);
the org-owned Google template `402580236530678467` is orphaned but not yet
deleted — verify no user links reference it before Console deletion.

### 6.2 Stage 3 provisioning validation record (2026-12-09)

Tenants-page provisioning automation (§4) implemented per plan 06 and validated
against production on the stage2 test tenant (central id 2). Full evidence in
`06-Stage3-Provisioning-Automation-Plan.md` → Validation record; summary:

- **onboarding idempotent** — re-running against the already-linked tenant
  reconciles clean (org + grant `created=false`, replication triggered);
- **Add-SSO-user end-to-end** — user created in the tenant org, invite mail
  confirmed delivered (the `invite_code`-on-verified-email uncertainty is
  resolved), grant created in tenant-org context, HR `admin_users` /
  `tenant_user_map` rows pushed in the exact validated contract shape
  (`auth_provider='local'`, `sso_subject=NULL` pre-first-login, no credential
  overwrite), mirror row `synced`;
- **first-ever fully automation-provisioned login** operator-confirmed at
  hr.advws.com — no manual step anywhere in the chain;
- **deprovisioning verified** — exactly one grant revoked
  (`projectGrantId`-precise matching: other-tenant grants in the same project
  untouchable), satellite membership removed, mirror rows deleted; the ZITADEL
  identity intentionally survives;
- **UI smoke passed** — SSO users card on the tenant edit page renders correct
  state; browser delete action round-trips the service correctly; web-container
  ZITADEL env confirmed present;
- **regression clean** — `verifyFixture` still 58/58.

---

## 7. Open items — RESOLVED 2026-12-05, and remaining facts established

1. **Schema** — RESOLVED: new dedicated table for user↔satellite assignments
   (tenant_system_links stays per-tenant-per-system).
2. **Role vocabulary** — RESOLVED: coarse `super-admin`/`admin`/`member` per
   satellite project; satellite-internal RBAC authoritative after bootstrap
   (see §2.2a). Fact established: hr.advws.com already has full internal RBAC
   with system + per-tenant custom roles.
3. **First-password flow** — RESOLVED: invite email primary, admin-set temp
   password (changeRequired) as fallback. Note: cloud instance sends mail via
   default Zitadel SMTP — functional but unbranded; custom SMTP is optional polish.
4. **hr.advws.com user migration** — RESOLVED with facts: NOT greenfield. Both
   `admin_users` and `employees` populations exist and log in with passwords
   today. Migration uses the same email-link pattern as platform-central
   (match by email on first SSO login → rewrite to sso_subject + auth_provider,
   preserving all existing data and role assignments).
5. **Tenant orgs vanity login domains** — open, low priority: skip in v1 (default).
6. **hr.advws.com already multi-tenant internally** — fact: own `tenants` table,
   `tenant_user_map`, tenant-scoped data. SSO introduces no tenant model there,
   only the zitadel-org↔tenant mapping via synced tenant_system_links.
