# Stage 2 Validation Automation Plan

Status: **implemented and validated 2026-12-08** (see doc 02 §6.1 for the validation record; hardening follow-ups in doc 05)
Created: 2026-12-06
Related docs: `02-Satellite-Federated-SSO-and-Multi-Tenancy.md` (§4 provisioning contract),
`../KnowledgeBase/06-Service-Accounts-and-APIs.md` (API recipes), `../provision/` (existing bash machinery)

## Goal

Automate the manual runbook steps for second-tenant Stage 2 validation:

1. Create the second Zitadel org and grant the `hr` project to it (was step 1.3).
2. Link the org to the central tenant and verify replication into HR (was 1.4).
3. Prepare HR local user/membership state (was 1.5).
4. Create/grant Zitadel test users in both tenant orgs (was 1.6).
5. Execute the Stage 2 validation matrix with scripted evidence capture (was 1.7).

## Strategic framing — read first

**This is not a throwaway test script.** The Zitadel operations needed for the test
fixture (create org, grant project to org, create user, grant user) are exactly the
core operations Stage 3 provisioning automation requires (doc 02 §4). Therefore:

- The Zitadel Management API client is implemented **once**, as
  `app/services/ZitadelManagementService.php` in Platform Central — the Stage 3 core service.
- The fixture/test automation is built as **CLI tasks** (`app/tasks/ZitadelTask.php`)
  that call that service — thin wrappers, no duplicated API logic.
- When validation completes, Stage 3 becomes "UI + persistence + retry logic around
  an already-proven service" instead of starting from scratch.

### Rejected alternative: extend `provision.sh` bash machinery

The bash script already implements org/project/user/grant creation with curl.
Extending it would be faster for the fixture alone, but:

- the result would be thrown away or ported later (double work);
- bash stringly-typed JSON parsing (`json_str` grep/sed) is dev-grade, not
  production-automation grade;
- Stage 3 needs the logic inside Platform Central's runtime anyway.

`provision.sh` remains the correct tool for **initial instance/project bootstrap**
(dev environments, new satellite projects). It is not the runtime provisioning path.

## Non-goals

- No Stage 3 UI work (tenant users screen integration) — separate plan.
- No deprovisioning/teardown automation in v1 (destructive ops stay manual until
  idempotency is battle-tested).
- No changes to HR application code — HR Stage 2 behavior is the system under test.
- No Playwright/browser automation in the first pass (see Phase E — the first
  validation run may execute browser steps manually while everything else is scripted).

---

## 1. Architecture

```
app/services/ZitadelManagementService.php   ← Stage 3 core (new)
        ▲
        │ uses
app/tasks/ZitadelTask.php                   ← CLI fixture/provisioning commands (new)
        ▲
        │ php app/console.php zitadel <action> [params]   ← Phalcon CLI task/action args
operator / verification scripts
```

**CLI invocation convention** (verified against `app/console.php` + `SyncTask`):
Phalcon CLI dispatches `php app/console.php <task> <action>` as separate arguments —
e.g. the existing reconciliation runs as `php app/console.php sync reconcile`.
There is no colon syntax. Actions below are written as camelCase method names;
hyphenated names in prose map accordingly (`ensure-org` → `ensureOrgAction`).

### 1.1 `ZitadelManagementService` API surface

Thin, typed client over the Management API. Uses the existing `CurlService`
plumbing. Token/PAT comes from env (`ZITADEL_SERVICE_PAT`); no client-credentials
flow in v1 (documented as a Stage 3 hardening item).

| Method | Zitadel endpoint | Notes |
|--------|------------------|-------|
| `findOrgByName(string $name): ?array` | `POST /admin/v1/orgs/_search` | exact-match query; instance-level API |
| `createOrg(string $name): array` | `POST /management/v1/orgs` | |
| `ensureOrg(string $name): array` | composite | search-before-create, returns `['id' => …, 'created' => bool]` |
| `findProjectByName(string $name): ?array` | `POST /management/v1/projects/_search` | needed to resolve the `hr` project id |
| `findProjectById(string $id): ?array` | `GET /management/v1/projects/{id}` | numeric project references |
| `createProject(string $name): array` / `ensureProject(string $name): array` | `POST /management/v1/projects` / composite | creates resource projects such as `notification-central` |
| `renameProject(string $id, string $newName, array $project): array` | `PUT /management/v1/projects/{id}` | renames a project while re-sending its existing enforcement/private-labeling settings because the v1 update replaces project configuration as a unit |
| `listApps` / `findAppByName` | `POST /management/v1/projects/{id}/apps/_search` | idempotent application lookup |
| `createNotificationPkceApp` / `updateNotificationPkceAppConfig` | `POST/PUT /management/v1/projects/{id}/apps…` | dedicated public user-agent PKCE client with JWT access tokens and no secret |
| `grantProjectToOrg(string $projectId, string $orgId, array $roleKeys): array` | `POST /management/v1/projects/{id}/grants` | **the key org-tenancy operation**; response carries the project grant id |
| `listProjectGrants(string $projectId): array` | `POST /management/v1/projects/{id}/grants/_search` | for verification + idempotency |
| `findUserByEmail(string $email): ?array` | `POST /v2/users` (ListUsers) with `emailAddress` query | **must be instance-wide — see §1.1a** |
| `createHumanUser(string $username, string $email, string $homeOrgId, ?string $password): array` | `POST /v2/users/human` | verified email; `organization.orgId` in body |
| `grantUserRoles(string $userId, string $projectId, ?string $projectGrantId, array $roleKeys): array` | `POST /management/v1/users/{id}/grants` | **`projectGrantId` is required when granting via a project grant to another org** — this is the per-tenant-org grant path |
| `listUserGrants(string $userId): array` | search endpoint | verification |

Error handling: throw a typed `ZitadelApiException` carrying the Zitadel error
code/message; the CLI layer renders it. No silent swallowing — the bash script's
`assert_ok` lesson applies here too.

### 1.1a User identity model — home orgs and instance-wide search (correctness-critical)

In the org-per-tenant model a Zitadel user **belongs to exactly one org** — their
*home org* — for their entire lifetime. Cross-tenant access never means "the user
is in multiple orgs"; it means the user (homed in one org) holds **user grants
scoped to project grants of several tenant orgs**. HR's `roles_by_org` claim
mapping reads the grants, not the home org.

Two consequences the service must honor:

1. **`findUserByEmail` must search instance-wide**, or it will miss users homed in
   other tenant orgs and try to create duplicates. The proven pattern in
   `provision.sh` (`POST /management/v1/users/_search` with the `x-zitadel-orgid`
   header) is **org-scoped and wrong for this purpose**. Use the v2 user search
   (`POST /v2/users`, verified working against the cloud instance in the prior
   session) with an exact email query. Phase B must include an explicit cross-org
   test: create a user in org X, then prove `findUserByEmail` finds them while
   scoped to nothing/org Y.
2. **Home org assignment rule** (per doc 02 §4.3): a user is created in the tenant
   org of the first tenant they are provisioned for, and stays there. Fixture users
   therefore declare a `homeOrg`; `createHumanUser` is only ever called when the
   instance-wide search finds nothing.

### 1.2 CLI commands (`ZitadelTask`)

Invoked as `php app/console.php zitadel <action> [args]`. All commands are
idempotent (search-before-create) and print machine-checkable output lines
(`RESULT org_id=… created=true`).

| Invocation | Action method | Purpose |
|------------|---------------|---------|
| `zitadel probe` | `probeAction` | connectivity + PAT scope check (org search round-trip at instance level) |
| `zitadel ensureOrg <name>` | `ensureOrgAction` | ensureOrg, print org id |
| `zitadel grantProject <projectName> <orgId> <roles>` | `grantProjectAction` | grant project to org, print project grant id |
| `zitadel ensureProject <name>` | `ensureProjectAction` | find-or-create a project and print its id |
| `zitadel projectInfo <project>` | `projectInfoAction` | read-only project inspection by numeric id or exact name in the owner-org context |
| `zitadel renameProject <project> <newName>` | `renameProjectAction` | rename a project while preserving its id, applications, grants, and existing enforcement settings; refuses if another project already uses the target name |
| `zitadel ensureNotificationApp <project> <name> <redirectUri> <postLogoutUri>` | `ensureNotificationAppAction` | find-or-create the public notification PKCE app; existing drift requires explicit `--reconcile` |
| `zitadel ensureUser <email> <homeOrgId> [--password=…]` | `ensureUserAction` | instance-wide search first; create human user if missing, print user id |
| `zitadel grantUser <email> <projectName> <orgId> <role>` | `grantUserAction` | resolve project grant for org, create user grant with correct `projectGrantId` |
| `zitadel userGrants <email>` | `userGrantsAction` | list grants as JSON for the verifier |
| `zitadel provisionFixture <fixtureFile> [--password=…]` | `provisionFixtureAction` | **composite** — runs the whole fixture from a definition file, prints a result manifest |
| `zitadel verifyFixture <fixtureFile>` | `verifyFixtureAction` | runs the automated verification half of the matrix (§1.5), PASS/FAIL per check |
| `zitadel linkTenantOrg <tenantId> <orgId> [orgName]` | `linkTenantOrgAction` | upsert the central `zitadel` metadata link and trigger replication (§1.4) |
| `zitadel configureGoogleIdp <idpId> [--org=<owningOrgId>] [--auto-linking=email] [option flags]` | `configureGoogleIdpAction` | read-modify-write a Google IDP template's options; instance-level by default, org-scoped management API when `--org` is passed (org-owned providers are invisible to the instance endpoint); default change is only `autoLinking=email` (lazy linking by verified email), creation policy preserved unless explicit `--no-manual-creation`/`--no-auto-creation` etc. flags are passed |
| `zitadel loginPolicy [--org=<orgId>]` | `loginPolicyAction` | read-only inspection of login policies and their IDP links — instance default always, plus one org with `--org`; each linked IDP is enriched with ownership resolution (instance-level vs org-owned-by-which-org) because org-owned providers can only ever be active inside their owning org |
| `zitadel loginPolicyLink <idpId> [--org=<orgId>]` | `loginPolicyLinkAction` | idempotently link an IDP into a login policy; refuses structurally broken configurations (org-owned IDP in another org's policy, org-owned IDP in the instance default of a multi-tenant instance — the 2026-12-08 `validation_failed` root cause); org-level writes send the required `ownerType` |
| `zitadel loginPolicyUnlink <idpId> [--org=<orgId>]` | `loginPolicyUnlinkAction` | idempotently remove an IDP link from a login policy; touches neither the IDP template nor existing user links (those can no longer authenticate in that scope — check Console first) |

Notification Hub HR-first slice commands:

```bash
php app/console.php zitadel ensureProject notification-central --yes
php app/console.php zitadel ensureNotificationApp \
  402635188808486460 \
  hr-notification-spa \
  https://hr.advws.com/notifications/callback \
  https://hr.advws.com/ \
  --yes
```

Use `--dry-run` first when validating a new PAT or owner-org context. The second
command prints the public PKCE `client_id` required by the Notification Hub's
`ZITADEL_CLIENT_SYSTEM_MAP`. It never prints or requires a client secret because
the app is created with `OIDC_AUTH_METHOD_TYPE_NONE`.

The desired notification-client configuration includes
`accessTokenRoleAssertion=true`; without it ZITADEL omits project role claims
from JWT access tokens even when `urn:zitadel:iam:org:projects:roles` and the
product-project audience are requested. Apps created before this correction
must be reconciled once:

```bash
php app/console.php zitadel ensureNotificationApp \
  402635188808486460 \
  hr-notification-spa \
  https://hr.advws.com/notifications/callback \
  https://hr.advws.com/ \
  --reconcile \
  --yes
```

`ensureProject` is find-or-create, not a rename. If an existing `notification-hub`
project must become `notification-central` while preserving its ID, applications,
and grants, use `zitadel projectInfo` to confirm the source/target state first,
then `zitadel renameProject notification-hub notification-central --yes`. The
rename command refuses to proceed when a different project already owns the
target name.

Argument-passing detail to settle in implementation: Phalcon CLI passes extra
params positionally to the action; `--flags` need manual parsing from `$argv` or
`$this->dispatcher->getParams()`. Keep the surface small — the composite fixture
file is the primary interface; the single-step commands exist for debugging.

Global flags: `--dry-run` (print intended API calls, write nothing),
`--yes` (required for any run targeting the production instance — see §3 safety).

### 1.3 Fixture definition file

A small JSON file, e.g. `resource/ZitadelIntegration/fixtures/stage2-second-tenant.json`
(**git-committed but secret-free** — passwords come from the `--password` flag or are
generated and printed once to stdout):

```json
{
  "tenant": {
    "slug": "zitadel-stage2-test",
    "name": "Zitadel Stage2 Test",
    "orgName": "zitadel-stage2-test"
  },
  "project": "hr",
  "roles": ["super-admin", "admin", "member"],
  "otherTenantOrg": "<org name or id of the already-validated first tenant>",
  "unlinkedOrg": {
    "orgName": "zitadel-stage2-unlinked",
    "purpose": "granted but NEVER linked in central — tests that unmapped orgs are ignored"
  },
  "users": [
    {
      "email": "stage2.multi@advws.example.com",
      "name": "Stage2 Multi",
      "homeOrg": "zitadel-stage2-test",
      "hrMembership": ["zitadel-stage2-test", "<first-tenant-slug>"],
      "grants": [
        { "org": "<first-tenant-org>", "role": "member" },
        { "org": "zitadel-stage2-test", "role": "admin" }
      ]
    },
    {
      "email": "stage2.single@advws.example.com",
      "name": "Stage2 Single",
      "homeOrg": "zitadel-stage2-test",
      "hrMembership": ["zitadel-stage2-test"],
      "grants": [
        { "org": "zitadel-stage2-test", "role": "member" }
      ]
    },
    {
      "email": "stage2.nomember@advws.example.com",
      "name": "Stage2 NoMembership",
      "homeOrg": "zitadel-stage2-test",
      "hrMembership": [],
      "grants": [
        { "org": "zitadel-stage2-test", "role": "member" }
      ]
    },
    {
      "email": "stage2.unlinked@advws.example.com",
      "name": "Stage2 UnlinkedOrg",
      "homeOrg": "zitadel-stage2-test",
      "hrMembership": ["zitadel-stage2-test"],
      "grants": [
        { "org": "zitadel-stage2-test", "role": "member" },
        { "org": "zitadel-stage2-unlinked", "role": "member" }
      ]
    },
    {
      "email": "stage2.nogrants@advws.example.com",
      "name": "Stage2 NoGrants",
      "homeOrg": "zitadel-stage2-test",
      "hrMembership": ["zitadel-stage2-test"],
      "grants": []
    }
  ]
}
```

The five personas map onto the validation matrix rows:

| Persona | Matrix coverage | Expected rejection/pass layer |
|---------|-----------------|-------------------------------|
| `multi` | picker row, tenant selection both ways, isolation row | passes; picker must show exactly 2 tenants |
| `single` | single-org auto-select row | passes; no picker |
| `nomember` | "Zitadel role but no `tenant_user_map` row" | rejected at **HR** — valid token, no local membership |
| `unlinked` | "grant in org with no mapping row" | passes into `zitadel-stage2-test` only — the unlinked org must never appear in picker/entitlements |
| `nogrants` | "no grants at all" | rejected at **Zitadel** — `projectRoleCheck=true` denies authentication before HR is involved |

Note the two different rejection layers — verification must distinguish them,
because they prove different things (IdP enforcement vs. satellite fail-closed).

### 1.4 HR-side and central-side state

Zitadel is only half the fixture. The composite command must also produce the
**non-Zitadel setup in executable form**:

- **Central tenant creation**: remains a **manual one-time UI step** (create tenant
  with `hr` satellite link) — it happens once per fixture, the provisioning path is
  already tested, and automating controller-level tenant creation is out of scope.
  The fixture file references the tenant by slug/public_id; `verifyFixture` checks
  the remote HR tenant row exists.
- **Central zitadel metadata link** (`zitadel linkTenantOrg`): automated, but —
  **confirmed during plan review** — the link upsert logic currently lives in
  `SysAdminController::createLinkAndSync()`, a **private controller method** that no
  CLI task can reach. A prerequisite refactor is therefore part of this plan (not an
  open question): extract the upsert + validation into a shared method on
  `TenantSystemLinks` (or a small `TenantLinkService`) used by both the controller
  and the CLI task. The CLI then calls the shared upsert and
  `TenantSyncService::syncZitadelOrgDirectories()` (already public) — no
  hand-written replication SQL.
- **HR `admin_users` / `tenant_user_map` rows**: emitted as an idempotent SQL file
  (`INSERT … ON DUPLICATE KEY UPDATE` / `INSERT IGNORE`) parameterized with the
  fixture values, honoring each user's `hrMembership` list (empty list = row in
  `admin_users` only or entirely absent — see persona table), to be applied inside
  the HR database pod. This is acceptable for a disposable test fixture; production
  user provisioning in Stage 3 goes through the replication layer instead.
- **Known limitation — `sso_subject` cannot be pre-linked**: the subject is captured
  from the ID token on first SSO login. The fixture creates the email row; the
  subject link completes interactively on first login. This is by design and must
  be part of the matrix flow, not treated as a failure.

### 1.5 Verification runner

`zitadel verifyFixture <fixtureFile>` automates the non-interactive half of the
matrix. Zitadel-side checks run through `ZitadelManagementService`; central-side
checks query the central DB directly (the CLI already has `db` in the DI container);
HR-side checks are emitted as a SQL checklist to run in the HR pod (direct HR DB
access from Platform Central's CLI is not assumed).

Automated checks:
- org exists in Zitadel and is active; unlinked org also exists (but see central check);
- project grant exists per fixture org with correct roleKeys subset;
- each fixture user exists **in the correct home org**, email verified, active;
- instance-wide `findUserByEmail` returns exactly one user per fixture email
  (duplicate detection);
- user grants carry correct `projectGrantId` + role per org;
- central `tenant_system_links` row for `zitadel` on the test tenant is `synced`
  with `last_error` empty, and **no central link exists for the unlinked org**;
- central-side replication evidence: sync ran after the link upsert.

HR-side SQL checklist (manual application, scripted output):
- `tenant_zitadel_orgs` contains exactly the expected mapping (and NOT the unlinked org);
- `admin_users` rows exist per fixture with correct auth_provider expectations;
- `tenant_user_map` rows match each persona's `hrMembership` exactly — including
  the deliberate absence for `nomember`.

Output: one PASS/FAIL line per check plus a summary count — suitable for pasting
into the validation record.

Browser-interactive checks (Phase E, may be manual in pass 1):
picker rendering, deep-link auto-selection, cross-tenant 403, logout round-trip.

### 1.6 Login policy IDP links — either-or shadowing (correctness-critical)

Hard-won knowledge from the 2026-12-08 `validation_failed` incident; verified
against the ZITADEL backend source (`internal/query/idp_login_policy_link.go`,
`apps/login/src/app/(login)/loginname/page.tsx`,
`apps/login/src/lib/server/idp-linking.ts`):

- **Active-IDP resolution is either-or, never merged.** The backend picks exactly
  one login policy per org context: the org's custom policy if one exists,
  otherwise the instance default (`ORDER BY is_default LIMIT 1`). The moment an
  org gains a custom login policy, the instance default's IDP links stop applying
  to it — they must be replicated into the org's links explicitly. ZITADEL
  auto-creates such a custom policy when an org-level IDP is added in Console,
  so this shadowing appears as a side effect of seemingly unrelated experiments.
- **Org-owned IDPs can only ever be active inside their owning org.** Linking one
  into another org's policy — or into the instance default policy of a
  multi-tenant instance — is structurally broken: the login-time linking
  validation (`validateIDPLinkingPermissions`) checks activeness in the *user's
  home org* and fails with `validation_failed` for every cross-org user.
  `zitadel loginPolicyLink` refuses these configurations outright.
- **The loginname page renders IDP buttons in the org context of its URL
  `organization` param, falling back to the instance default org** — even when
  the underlying OIDC auth request carries a different org scope. The user search
  and linking validation, however, run in the org inherited from the auth
  request. These two contexts can therefore disagree, and when they do, the user
  is offered IDPs that validation will reject.
- **IDP lazy linking** (`autoLinking=EMAIL` on the IDP template) silently links a
  pre-provisioned user on first SSO login when the external email is verified,
  the ZITADEL email is verified, and the match is unambiguous *within the login
  flow's org*. Configure with `zitadel configureGoogleIdp`; verify links with
  `zitadel loginPolicy [--org=<id>]`.

Reference end-state for this platform (achieved 2026-12-08): one instance-level
Google IDP template, linked in the instance default policy **and replicated into
every org custom policy** (including the default org `cdi-advws-test`); no
org-owned Google templates. Inspect/repair is reproducible via
`zitadel loginPolicy`, `zitadel loginPolicyLink`, `zitadel loginPolicyUnlink`.

Stage 3 runbook rule: after **any** org login-policy customization (manual or
scripted), re-inspect with `zitadel loginPolicy --org=<id>` — inheritance does
not merge, so drift is silent until users hit `validation_failed`.

---

## 2. Execution phases

### Phase A — service core + org/project-grant operations

Deliverables: `ZitadelManagementService` with probe/org/project-grant methods,
`zitadel probe`, `zitadel ensureOrg`, `zitadel grantProject`.

Validation:
- `--dry-run` prints correct request shapes without side effects;
- create a **throwaway org** (`zitadel-autotest-<timestamp>`) on the cloud sandbox,
  grant the `hr` project to it, confirm visible in Console;
- re-run: idempotent, reports `created=false`, no duplicates;
- `zitadel probe` confirms the production PAT scope question (instance-level
  `IAM_OWNER` or not) — record the answer;
- no HR/central databases touched in this phase.

### Phase B — user operations + the cross-org search proof

Deliverables: user create/search/grant methods + CLI commands.

Validation:
- create users in the throwaway org, grant roles through the project grant
  (verify `projectGrantId` path — the documented Option B caveat), list grants
  back and diff against expectation;
- **the cross-org proof**: user created in throwaway org X must be found by
  `findUserByEmail` when the caller's context is org Y or instance-wide — and a
  second `ensureUser` run must NOT attempt a duplicate create. This test is the
  correctness core of the future Add-SSO-user flow; do not skip it.

### Phase C — link-upsert refactor + composite fixture + HR/central state

Deliverables:
- extraction of the link upsert out of `SysAdminController::createLinkAndSync()`
  into shared code (controller keeps working unchanged — verified by the tenant UI
  manual checklist);
- `zitadel linkTenantOrg`, `zitadel provisionFixture`, `zitadel verifyFixture`;
- SQL emitter for HR rows, result manifest output.

Validation:
- full fixture run against the **real second-tenant test** (see D7 for the
  first-tenant exposure decision);
- manifest contains every id needed by the matrix (org ids, project grant ids, user ids);
- automated verification all-PASS before any browser testing begins.

### Phase D — validation matrix execution

- Scripted checks run as part of Phase C verification.
- Browser matrix (picker, deep-link, isolation, logout regression) executed per the
  operational runbook — manually in pass 1, with results recorded in the validation
  record table.
- Evidence (manifest + verification output + browser matrix results) committed to
  the plan folder or recorded in doc 02's validation section. Manifests contain ids
  and pass/fail lines only — never passwords or secrets.

### Phase E — optional browser automation (deferred decision)

If the matrix will be re-run often (e.g. per release), invest in Playwright specs
covering: login → picker → tenant land → cross-tenant 403 → logout. Requires test
users with static passwords, which the fixture already creates. **Decision deferred
until after pass 1** — only automate what proves repetitive.

### Phase F — promotion into Stage 3

Once validated, `ZitadelManagementService` becomes the backend for doc 02 §4:
tenant onboarding automation + Add SSO User flow. Remaining Stage 3 work is then:
persistence (`tenant_sso_users` mirror table), retry/status tracking, UI wiring,
and PAT hardening (scoped machine identity replacing the god-mode sandbox PAT).

---

## 3. Safety rails

1. **`--dry-run` first** for every new operation against production.
2. **`--yes` required when `ZITADEL_DOMAIN` does not point at localhost/sandbox** —
   a blunt but effective production confirmation gate.
3. **No destructive operations**: v1 has no delete/deactivate paths at all. Grant
   removal for negative tests is done manually in the Console and re-added by re-running
   the idempotent fixture command.
3a. **Role-drift policy (amended 2026-12-08, operator-approved)**: `ensureProjectGrant`/
   `ensureUserGrant` auto-correct drift by UNION — missing roles are added to existing
   grants (`PUT` with the merged set), extra roles are never removed automatically.
   Because widening the REAL first tenant's project grant is a production configuration
   mutation (D7), `provisionFixture` prints a prominent WARNING whenever correction
   fires on the `otherTenantOrg` grant. This supersedes the original report-only v1
   wording in §4/D-table above.
4. **Secrets discipline**: PAT only via env/`ZITADEL_SERVICE_PAT` or the existing
   git-ignored `.env`; result manifests must not contain passwords or secrets;
   generated user passwords printed once to stdout, never written to committed files.
5. **Idempotency by search-before-create**, never by local state files.
6. Fixture tenant/org names carry the `zitadel-stage2-`/`autotest-` prefix so they
   are visually unmistakable in the Console and trivially enumerable for later cleanup.

## 4. Decision points

| # | Decision | Recommendation |
|---|----------|----------------|
| D1 | Implementation language/host | PHP service + CLI task in platform-central (accepted in framing above) |
| D2 | Central link automation depth | **RESOLVED in review**: the upsert logic is controller-private, so extracting it into shared code is a required Phase C deliverable — then CLI and UI share one implementation. Raw SQL bypass rejected |
| D3 | HR row seeding mechanism | Idempotent SQL file applied in the HR pod for test fixtures only; production path is Stage 3 replication |
| D4 | Passwords for fixture users | Generated once, printed to stdout (or supplied via `--password`); acceptable because personas are disposable test identities in dedicated test orgs |
| D5 | Browser automation | Defer to Phase E decision after first manual pass |
| D6 | Production vs sandbox for matrix | The matrix validates production behavior, so Phase C/D run against production with disposable fixture data; Phase A/B iterate on throwaway orgs first |
| D7 | Picker test's "other org": real first tenant vs. second disposable org | **Recommended: real first tenant.** Rationale: picker behavior for real users is the thing being validated, and blast radius is limited — HR access additionally requires a `tenant_user_map` row, which the fixture controls, and the persona gets only `member` role there. Mitigations: grant only the minimum role, use a clearly-named test identity, remove the grant manually in the Console after validation (v1 has no automated teardown). Alternative (two disposable tenants) is fully isolated but never exercises the real tenant's picker path |

## 5. Open questions

- Does the machine PAT on the production instance have instance-level scope
  (`IAM_OWNER` or equivalent) needed for cross-org grants and instance-wide user
  search? Verify with `zitadel probe` in Phase A before assuming — this is now a
  hard gate because §1.1a depends on instance-wide search.
- HR DB access pattern for applying fixture SQL (kubectl exec vs. migration-runner
  style script) — pick whichever matches current operational practice.
- Whether `POST /v2/users` email search requires any additional scope beyond what
  the PAT already carries — settled empirically in Phase B's cross-org proof.

## 6. Success criteria

The automation is done when:

1. one manual tenant creation + `zitadel provisionFixture` + the HR SQL +
   `zitadel linkTenantOrg` take the second-tenant setup from zero to "ready for
   browser testing" with no Zitadel Console clicks;
2. `zitadel verifyFixture` output is all-PASS and is stored as validation evidence;
3. the browser matrix results are recorded;
4. `ZitadelManagementService` exists in `app/services/` with no fixture-specific
   logic in it — it is purely the Stage 3 core;
5. the link-upsert extraction is shared by controller and CLI with no behavioral
   change to the tenant UI;
6. re-running everything is idempotent and produces no duplicates — including no
   duplicate users across org boundaries.
