# Stage 3 — Tenant Provisioning Automation Implementation Plan

Status: **validated** — created 2026-12-08, validated in production 2026-12-09 (see validation record at the end)
Related docs: `02-Satellite-Federated-SSO-and-Multi-Tenancy.md` §4 (the design
this implements), `04-Stage2-Validation-Automation-Plan.md` (the API client
discipline), `05-Automation-Hardening-Fixes-Plan.md` (hardened service baseline)

## Goal

Implement doc 02 §4 end-to-end: tenant onboarding automation (ZITADEL org +
project grants at tenant creation) and the Add-SSO-User flow from the tenants
page, with per-user/per-satellite mirror state in Platform Central, direct-write
convergence into satellite user tables, and deprovisioning. Exit criteria per
the rollout table: *Add-SSO-user flow end-to-end from the UI; deprovisioning
verified.*

## Architecture decisions (implementing doc 02 §4, filling the gaps)

### D1. Mirror table shape — one row per (tenant, email, satellite)

`tenant_sso_users` carries per-satellite granularity because role and sync
state are per-satellite (a push to `hr` can succeed while a push to a future
`crm` fails). The ZITADEL user id is repeated across a user's rows — it is a
cache of the identity-layer fact, not a normalization target.

```sql
tenant_sso_users:
  id, public_id, tenant_id (FK tenants.id),
  email, display_name,
  zitadel_user_id varchar(64) null,   -- filled once ZITADEL user is ensured
  system varchar(50),                 -- satellite system, e.g. 'hr'
  role varchar(50),                   -- zitadel role key: super-admin|admin|member
  sync_status enum('pending','synced','failed'),
  last_error varchar(500) null,
  invited_at datetime null,           -- invite mail last triggered
  created_at, updated_at
  UNIQUE (tenant_id, email, system)
```

### D2. Satellite → ZITADEL project mapping

Convention: the satellite's ZITADEL project is named exactly after the system
(`hr` → project `hr`), resolved by `ensureProject`-style search in the owner
org context. Overridable per system via env `ZITADEL_PROJECT_NAME_<SYSTEM>`
(uppercased, dashes → underscores) for environments whose project names differ.
Unknown/unresolvable projects fail that satellite's step only — never the
whole flow.

### D3. Project grants carry the full role set

Tenant-org project grants are ensured with all three role keys
(`super-admin`, `admin`, `member`) so any user-grant role combination is
permitted. Role narrowing is a per-user-grant concern.

### D4. User identity — instance-wide uniqueness, first-tenant home org

`ensureUser` searches instance-wide by email (hardened in plan 05). A user
already existing — homed in whatever org — is reused as-is; their home org is
the first tenant that provisioned them. This is the validated stage2 fixture
shape (`stage2.multi` homed in the stage2 org, granted in `ADVWS-Tenant`).

New users are created **without a password**; the invite mail is triggered
explicitly through `POST /v2/users/{id}/invite_code` (`send_code` verification,
application name `ADVWS`). This is the doc-02-decided invite-primary flow;
the temporary-password fallback remains a manual Console operation for broken
mail delivery.

Invites are sent exactly once per provisioning — on user creation. Re-runs of
`addSsoUser` for an existing user do **not** re-send (the operator can resend
in Console). `invited_at` records the send.

### D5. Satellite convergence — direct-write, same discipline as TenantSyncService

Push targets per satellite (validated shape from the stage2 fixture SQL):

- `admin_users`: upsert by email. INSERT carries a garbage `password_hash`
  (SSO-only row — password login impossible), `auth_provider='local'` (flips
  to `zitadel` on first SSO login per the satellite's existing linker),
  `must_change_password=0`, global role `Member`. UPDATE touches **only**
  `name` — never the password hash, auth provider, or sso_subject of an
  existing row.
- `tenant_user_map`: upsert membership for the tenant's row in the satellite
  (resolved by the tenant's central `public_id`, the replication key), role
  derived from the ZITADEL role: `super-admin`/`admin` → `tenant_admin`,
  `member` → `tenant_member`.

Push failure never blocks the ZITADEL-side flow — enforcement is ZITADEL's
project grants, the satellite row is convergence. Failure marks the mirror
row `sync_status='failed'` with `last_error`; the UI retry button re-pushes.

D5a. The push runs inline in the same request (the existing direct-write
pattern), not through a queue — satellites are few, writes are small, and
`sync_status` provides the retry surface.

### D6. Satellite schema drift

Only `hr` is live today. The push queries the remote information schema once
per run per system and skips satellites whose `admin_users`/`tenant_user_map`
shape is missing or incompatible, recording the reason as `last_error` —
never throwing. Future satellites opt in by matching the contract.

### D7. Tenant onboarding — eager org creation

On tenant creation (web) or `zitadel onboardTenant` (CLI):

```
1. ensureOrg(<tenant slug>)                          — idempotent
2. upsert tenant_system_links zitadel row            — metadata link
     system='zitadel', remote_public_id=<org id>,
     remote_name=<org name>, sync_status='metadata'
3. for each satellite link of the tenant:
     ensureProjectGrant(<project>, <org>, full role set)
4. syncZitadelOrgDirectories()                       — existing replication push
```

Any ZITADEL-side failure leaves the tenant created (central state is primary)
and surfaces as a flash warning / CLI non-zero exit with the failing step
named. The zitadel link row is only upserted once the org id is known —
a failed org creation writes nothing, so retry is clean.

Onboarding also runs implicitly when the first SSO user is added to a tenant
whose zitadel link is missing — the lazy safety net for tenants created
before this automation existed.

### D8. Deprovisioning — grant revocation first, satellite convergence second

`removeSsoUser(tenant, email, system?)`:

```
1. delete the user grant(s) for the tenant org's project grant(s)
   (DELETE /management/v1/users/{uid}/grants/{grantId} in the tenant org ctx)
2. delete tenant_user_map row in the satellite(s); keep the satellite
   admin_users row (other tenants may still reference it — same rule as
   central tenantUsersDeleteAction)
3. delete the tenant_sso_users mirror row(s)
4. ZITADEL user deactivation is NOT automated in v1 — a user whose last
   grant vanishes can still authenticate but is rejected everywhere for
   lack of grants (validated by the stage2 nogrants persona). Console
   deactivation stays a manual operator decision.
```

### D9. CLI-first validation, then UI

All orchestration lives in `ZitadelProvisioningService` (shared). CLI
commands in `ZitadelTask` expose it first — same validation path as every
previous stage — then the web controller wires the same service:

```
php app/console.php zitadel onboardTenant <tenantId> [--dry-run|--yes]
php app/console.php zitadel addSsoUser <tenantId> <email> --name="X" --role=hr:admin [--dry-run|--yes]
php app/console.php zitadel removeSsoUser <tenantId> <email> [--system=hr] [--dry-run|--yes]
php app/console.php zitadel ssoUsers <tenantId>
```

`--role` is repeatable (`--role=hr:admin --role=crm:member`); unknown systems
or roles fail validation before any write.

### D10. Web UI surface

`sysadmin/tenants-action.volt` edit mode gains an **SSO users** card below the
links card (create mode hides it — no tenant id yet):

- per-user rows grouped by email: display name, zitadel link state, per-satellite
  role chip + sync status chip, invited_at
- Add SSO user form: email, display name, one role select per linked satellite
  (only satellites the tenant is actually linked into are offered — D3 of doc 02:
  grants are scoped to subscribed satellites)
- per-row actions: retry sync (failed rows), remove (with confirm)
- the card is inert when the tenant has no zitadel link: shows a hint + a
  "Provision ZITADEL org" button posting to the onboard endpoint

Role choices in the UI are the coarse ZITADEL roles only
(`super-admin`/`admin`/`member`) — fine-grained roles stay satellite-owned
per doc 02 §2.2a.

### D11. super-admin seeding rule

Doc 02 §4.3: tenant onboarding seeds exactly ONE super-admin — the satellite's
future role governor. Enforcement is a UI/service warning, not a hard
constraint: the service warns when a tenant ends up with zero super-admin
grants for a satellite it is linked into, and the UI shows the warning in the
SSO users card. Hard-blocking legitimate multi-super-admin or temporary-zero
states is worse than warning.

## Failure handling matrix

| Step fails | State left | Retry path |
|---|---|---|
| org creation | nothing written | re-run onboard |
| link upsert | org exists, no link | re-run onboard (idempotent) |
| project grant | link exists, grant missing | re-run onboard |
| zitadel user create | mirror row NOT written | re-run addSsoUser |
| invite send | user exists, mirror row written, `invited_at` null | manual Console resend; documented |
| user grant | mirror row written `sync_status='failed'` | retry button / re-run |
| satellite push | mirror row `sync_status='failed'` + last_error | retry button / re-run |

ZITADEL is the enforcement layer (doc 02 §4.4): partial failure never creates
satellite access — worst case a user exists but can do nothing.

## Non-goals (explicitly)

- PAT hardening / scoped machine identity — Stage 4.
- Back-channel logout — Stage 4.
- Employee-portal population — later stage.
- Bulk import of existing satellite users — a future migration tool, not v1
  provisioning.
- HR-side changes — the satellite contract is already live; nothing in this
  plan requires touching hr.advws.com.

## Verification plan

1. `php -l` on all changed PHP files.
2. CLI dry-run against production: `onboardTenant` + `addSsoUser` print exact
   API shapes with org-context annotations (plan-05 F10 format) and zero writes.
3. Live CLI validation against the **stage2 test tenant** (id 2,
   `zitadel-stage2-test`) — purpose-built disposable fixture tenant:
   - onboard: already-linked tenant reconciles clean (all `created=false`)
   - addSsoUser for a NEW email end-to-end: zitadel user + invite + grant +
     mirror row + HR `admin_users`/`tenant_user_map` rows appear
   - first-login proof: the new user can actually log into hr.advws.com
     (operator browser check)
   - removeSsoUser: grant revoked (login loses access), satellite membership
     row gone, mirror row gone
4. Web UI smoke: add/retry/remove from the tenants page for the same tenant.
5. Regression: `verifyFixture` must still pass 58/58 afterwards — the stage2
   fixture personas must remain untouched by the new automation.

## Execution order

```
S1  migration + model                          (no dependencies)
S2  management-service additions               (deleteUserGrant, createInviteCode)
S3  ZitadelProvisioningService + satellite push
S4  CLI commands                               → dry-run reviewable
S5  live CLI validation vs stage2 tenant       → evidence for the record
S6  web wiring (controller + UI + tenant hook)
S7  validation record + doc updates
```

## Validation record (2026-12-09)

All verification-plan steps passed against the production cloud instance and the
stage2 test tenant (central id 2, `zitadel-stage2-test`):

**CLI dry-run evidence** — exact API shapes with org-context annotations, zero
writes: user creation in the tenant org (`POST /v2/users/human` with
`organization.orgId` = tenant org), invite via `POST /v2/users/{id}/invite_code`,
user grant correctly scoped `[org: <tenant-org>]` on the management API.

**Onboarding idempotency** — `onboardTenant` against the already-linked tenant
reconciled clean: org `403028566322721085` and project grant `403028570936468745`
both `created=false`, link upserted, org-directory replication triggered.

**Add-SSO-user end-to-end** — `chakrit+stage3test@advws.com` (zitadel user
`403089033992894036`) created homed in the tenant org; invite mail triggered and
**confirmed delivered** — resolving the open uncertainty whether `invite_code`
works for users created with a pre-verified email (it does); grant created;
mirror row `synced`; HR satellite rows pushed. HR rows verified in the exact
validated contract shape: `admin_users.auth_provider='local'`,
`sso_subject=NULL` pre-first-login, garbage password hash written on insert
only, `tenant_user_map` role `tenant_admin` on `zitadel-stage2-test`.

**First-login proof** — operator-confirmed browser login at hr.advws.com after
invite completion: landed in `zitadel-stage2-test` with admin access. First
ever fully automation-provisioned user — no manual step anywhere in the chain.

**Idempotent convergence** — re-add after deprovisioning correctly reported
`created=false`, skipped the invite (D4: exactly once, on creation), recreated
only the missing grant, re-synced satellite rows.

**Deprovisioning** — dry-run showed exactly **1** grant targeted for revocation
(the `projectGrantId`-precise matching cross-tenant safety proof); live run
revoked the grant, removed the HR membership row, deleted the mirror row. The
ZITADEL user intentionally survives (visible in Console) — by design, since the
identity may hold grants for other tenants.

**Web UI smoke** — SSO users card on the tenant edit page renders correct state
(empty state, super-admin advisory warning, add form with per-satellite role
selectors); the browser delete action round-tripped the service — grants
revoked and memberships converged. Web-container ZITADEL env confirmed working
(no CONFIG_MISSING).

**Regression** — `verifyFixture` still **pass=58 fail=0**: the stage2 fixture
personas are untouched by the provisioning automation.

Implementation notes recorded in `AGENTS.md`: the dual DI registration trap
(`services.php` vs `console.php` — commit `1311949`) and the Phalcon 5.23 volt
parser quirk (nested `{% for %}` inside `{% if %}…{% elseif %}` chains).

Known leftovers: the super-admin seeding rule is advisory-only by design (D11)
and stage2 currently has none; re-provisioning an existing ZITADEL user never
resends the invite (manual Console resend, or delete+recreate the user, is the
documented escape); the zitadel username derives with `+` → `-` (cosmetic only).
