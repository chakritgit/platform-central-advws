# Zitadel Automation Hardening — Code Review Fixes Plan

Status: **implemented and validated 2026-12-08** — all 12 fixes landed in commit `1fa6a5a`;
`verifyFixture` regression holds at `SUMMARY pass=58 fail=0` (parity with the pre-hardening baseline)
Created: 2026-12-08
Related docs: `04-Stage2-Validation-Automation-Plan.md` (automation this hardens),
`02-Satellite-Federated-SSO-and-Multi-Tenancy.md` (§2.1 satellite contract)

## Goal

Fix the 12 issues identified in the code review of the Stage 2 automation
(`ZitadelManagementService.php`, `ZitadelTask.php`, `CurlService.php`) before
the service is promoted into Stage 3 production provisioning work (tenant
onboarding + Add-SSO-User flow, doc 02 §4).

Rationale for ordering: issues 1–2 are correctness/security items that become
load-bearing in Stage 3; issue 3 affects fixture trustworthiness; the rest are
defensive hardening that should land before the automation is re-run against
production for real tenant onboarding rather than disposable test fixtures.

---

## Phase 1 — blocking items (must fix before Stage 3 use)

### F1. Remove TLS 1.0 pinning from CurlService *(review issue 1)*

- **File:** `app/services/CurlService.php` line 136
- **Change:** delete `CURLOPT_SSLVERSION => CURL_SSLVERSION_TLSv1_0` entirely
  (modern PHP cURL negotiates TLS 1.2/1.3 correctly on its own). If a pin is
  considered necessary after testing, use `CURL_SSLVERSION_TLSv1_2`.
- **Verification:**
  - `php -l` on the file.
  - Live: `php app/console.php zitadel probe` against the production cloud
    instance (which only supports TLS 1.2+) must still report
    `reachable=true` with no transport error. On this Windows machine use the
    CA-bundle invocation documented in AGENTS.md.
  - Regression check: any other consumer of `CurlService` (sync replication,
    notification hub calls) still reaches its HTTPS endpoints.
- **Risk:** low — TLS 1.2+ is universally supported by ZITADEL Cloud and the
  satellites; the pin only ever constrained to something *worse*.

### F2. Satellite project creation must honor the §2.1 contract *(review issue 2)*

- **File:** `app/services/ZitadelManagementService.php` `createProject()` (~line 270)
- **Change:**
  1. Add an optional settings parameter to `createProject`, or better: add a
     dedicated `createSatelliteProject(string $name)` with
     `projectRoleAssertion: true`, `projectRoleCheck: true`,
     `hasProjectCheck: true` (the satellite contract values), while keeping the
     existing generic method for resource projects like `notification-central`.
  2. Make `ensureProject` accept the same flavor choice, or have the CLI
     surface the distinction explicitly (e.g. `ensureSatelliteProject` action).
  3. Document in the method docblock that generic `createProject` is only for
     resource/internal projects and must never be used for customer-facing
     satellite projects.
- **Verification:**
  - `php -l`.
  - `--dry-run` output shows the correct boolean set in the request body for
    each flavor.
  - Against the throwaway-org sandbox: create a test satellite project, confirm
    in Console that all three checks are ON; confirm `hasProjectCheck`
    enforcement by attempting authentication as an ungranted user (or reading
    the project back and asserting the flags).
- **Risk:** medium — changing behavior of `ensureProject` could affect the
  `notification-central` provisioning path. Mitigation: keep the generic method
  behavior-identical and add a *new* flavor rather than altering the default.

### F3. Fixture HR seed SQL must remove stale memberships *(review issue 3)*

- **File:** `app/tasks/ZitadelTask.php` `emitHrSql()` (~line 1193) and `verifyFixtureAction()`
- **Change:**
  1. For each fixture user, emit before the membership inserts:
     ```sql
     DELETE tum FROM tenant_user_map tum
     JOIN admin_users au ON au.id = tum.admin_user_id
     WHERE au.email = '<email>'
       AND tum.tenant_id NOT IN (SELECT id FROM tenants WHERE slug IN (<expected slugs>));
     ```
     (skipping entirely when the user has no memberships — the NOT IN list
     then covers nothing, so use a shape that deletes *all* rows for that
     user in that case).
  2. Add an automated verification check in `verifyFixture` or the emitted
     verify SQL: for every fixture user, count of `tenant_user_map` rows must
     exactly equal the cardinality of `hrMembership` — this catches stale rows
     the current per-row checks miss.
  3. The DELETE only targets rows *in HR tenant space* and is scoped strictly
     by the fixture email list; document that the emitted SQL is destructive
     for those rows by design (fixture semantics: HR state mirrors the fixture
     exactly).
- **Verification:**
  - Review the generated SQL for the `nomember` persona: it must delete all
    `tenant_user_map` rows for that email.
  - Re-run scenario: manually insert a stray membership for `stage2.nomember`,
    apply the regenerated seed SQL, confirm the row is gone.
- **Risk:** medium — this is the one destructive statement in the whole
  automation. It writes directly to the production-like HR database, so the
  emitted SQL keeps requiring manual review before application (already the
  documented flow).

---

## Phase 2 — correctness and edge cases

### F4. CurlService must never send a body on GET/HEAD *(review issue 4)*

- **File:** `app/services/CurlService.php` `execute()` (lines 52–59)
- **Change:** for `GET`/`HEAD`, if `$PARAMS` is non-empty, append
  `http_build_query($PARAMS)` to the URL query string (merging with any
  existing query) instead of setting `CURLOPT_POSTFIELDS`. `DELETE` behavior
  stays as-is (no body when empty; body allowed when explicitly provided, since
  some APIs do accept DELETE bodies).
- **Verification:**
  - `php -l`.
  - Unit-style check via a throwaway PHP snippet against a local `nc`/php
    dev server or `https://httpbin.org/get?probe=1`: confirm the query string
    arrives server-side and no body is sent.
  - Regression: `zitadel probe`, `loginPolicy`, `verifyFixture` still pass —
    they are the heaviest `CurlService` consumers.
- **Risk:** low — the Zitadel client never passes params on GET today, so this
  is pure hardening of a latent bug.

### F5. Cache IDP ownership resolution per command run *(review issue 5)*

- **File:** `app/tasks/ZitadelTask.php` `resolveIdpOwnership()` (~line 620) and
  its callers `printLoginPolicyScope()`, `loginPolicyLinkAction()`
- **Change:** add a per-instance memoization map keyed by `idpId` (a private
  array property on the task, reset per action — or simpler, pass an array by
  reference). `resolveIdpOwnership` returns the cached result on repeat keys.
- **Verification:**
  - `loginPolicy --org=<org>` output identical to pre-change.
  - In a dry-run with verbose curl logging, confirm each distinct IDP is only
    probed once even when it appears in both instance and org scopes.
- **Risk:** trivial — read-only caching within one process lifetime.

### F6. Paginate all search/list helpers *(review issue 6)*

- **File:** `app/services/ZitadelManagementService.php` — `listUserGrants`,
  `listProjectGrants`, `listApps`, `findUsersByEmail`, `findOrgByName`/
  `findOrgById` (limit 10), `listLoginPolicyIdpLinks`
- **Change:**
  1. Extract a private `pagedSearch(string $path, array $baseBody, ...)` helper
     that loops `offset` until a page returns fewer rows than `limit`
     (or zero), concatenating `result` rows.
  2. Route all list/search methods through it.
  3. Keep a safety ceiling (e.g. 1000 rows or 10 pages) that throws a
     `ZitadelApiException` with a clear message rather than looping forever —
     hitting the ceiling in production indicates either a runaway or a data
     shape the operator should look at.
- **Verification:**
  - `verifyFixture` still passes 58/58 unchanged (regression proof).
  - Synthetic test: if more than 100 rows existed, all are returned — hard to
    prove against production; verify the loop logic with a small unit-style
    harness using a mocked `CurlService` (the constructor already accepts one
    — this is why it was injectable).
- **Risk:** medium-low — pagination correctness (offset arithmetic, stop
  condition) must be exact or searches silently lose rows, which is the exact
  failure mode being fixed. The mocked-curl harness is the required proof, not
  optional.

### F7. Validate `autoLinking` values strictly *(review issue 7)*

- **File:** `app/services/ZitadelManagementService.php` `normalizedIdpOptions()` (~line 774)
- **Change:** after numeric-enum mapping, validate the final string against
  `['AUTO_LINKING_OPTION_UNSPECIFIED','AUTO_LINKING_OPTION_USERNAME','AUTO_LINKING_OPTION_EMAIL']`;
  on mismatch throw `ZitadelApiException` with the offending value and a note
  that the API response shape has drifted — never pass an unrecognized value
  into a PUT body.
- **Verification:**
  - `configureGoogleIdp` against the live template still produces the correct
    read-modify-write cycle (it currently round-trips cleanly).
  - Negative unit check: feed `['autoLinking' => 'email']` (lowercase) and
    assert the exception.
- **Risk:** trivial — fail-fast is strictly safer than pass-through.

### F8. Strict boolean parsing for `--manual-*` / `--auto-*` flags *(review issue 8)*

- **File:** `app/tasks/ZitadelTask.php` `boolOverride()`
- **Change:** when the flag is present with a value, interpret
  `true/1/yes/on` as enable and `false/0/no/off` as disable; bare presence
  (no `=`) is enable; anything else is a usage error via `fail()`.
  Same parsing applies to the `--no-<name>` inverse flag.
- **Verification:**
  - `--manual-linking=0` produces `isLinkingAllowed: false` in the drift table.
  - `--manual-linking=banana` errors out.
- **Risk:** trivial.

---

## Phase 3 — polish and documentation

### F9. Skip HR SQL file emission in dry-run *(review issue 9)*

- **File:** `app/tasks/ZitadelTask.php` `provisionFixtureAction()` /
  `verifyFixtureAction()`
- **Change:** when `--dry-run` is set, either skip `emitHrSql`/`emitHrSqlVerify`
  entirely (print the intended path instead) or write to a `-dry-run.sql`
  suffixed file so the artifact cannot be mistaken for the reviewed production
  seed. Decision: **write to a suffixed file** — operators reviewing a dry-run
  usually want to see the SQL, and the distinct name preserves the safety.
- **Verification:** dry-run output names the suffixed file; real run names the
  canonical one.
- **Risk:** trivial.

### F10. Record org context in the dry-run log *(review issue 10)*

- **File:** `app/services/ZitadelManagementService.php` `request()` /
  `dryRunLog()`
- **Change:** store the effective org id (the `x-zitadel-orgid` value actually
  that would be sent — explicit `$orgContextId` if set, else
  `$projectOwnerOrgId` when `useProjectOrgContext`, else empty/instance) in
  `$this->plannedCalls`, and render it in `dryRunLog()` as a suffix
  `[org: 402…]` / `[org: instance]`.
- **Verification:** `--dry-run` runs of `provisionFixture` show the correct
  per-call org scope — cross-check a user-grant call which must show the
  granting org, and a project-grant call which must show the project-owner org.
- **Risk:** trivial, and materially improves the reviewability the dry-run
  exists for.

### F11. Update doc 04 status header *(review issue 11)*

- **File:** `resource/ZitadelIntegration/Plan/04-Stage2-Validation-Automation-Plan.md`
- **Change:** status line → `implemented and validated 2026-12-08 (see doc 02
  §6.1)`; keep the historical draft notes intact in the body.
- **Risk:** none.

### F12. CurlService style modernization *(review issue 12)*

- **File:** `app/services/CurlService.php`
- **Change:** scoped to what F1/F4 already touch:
  - typed parameters/returns on `execute()` and `genOptions()`
    (`string $url, string $method, array $headers, array $params, bool $paramIsJson`);
  - normalize parameter naming to camelCase;
  - remove dead commented-out code (`ob_start`, commented curl options) only
    where already editing those regions.
- **Explicitly out of scope:** renaming the `CURL_*` global constants or the
  global `$CURL_CONFIG` mechanism — too many consumers; not worth the churn.
- **Verification:** `php -l` + the same live probes as F1/F4. Because
  `CurlService` has other consumers beyond the Zitadel automation, keep the
  signature compatible: no parameter reordering, no removed parameters.
- **Risk:** low if signature-compatible; medium if allowed to grow — hence the
  explicit scope cap.

---

## Execution order and gates

```
Phase 1:  F1 → F2 → F3          (independent; can be separate commits)
Phase 2:  F4 → F5 → F6 → F7/F8  (F6 is the biggest single piece — needs the
                                  mocked-curl harness; F4 lands first since
                                  it touches the same CurlService region as F1
                                  and should ride in the same regression pass)
Phase 3:  F9/F10/F11 → F12      (F12 last — pure style, benefits from the
                                  behavioral changes already being verified)
```

**Gates between phases:**

1. After Phase 1: `php app/console.php zitadel verifyFixture
   resource/ZitadelIntegration/fixtures/stage2-second-tenant.json` must still
   report `pass=58 fail=0` (or current full count) against the live
   environment — this is the end-to-end regression harness.
2. After Phase 2: same gate, plus `zitadel probe` and a `configureGoogleIdp
   --dry-run` round-trip showing correct org-scoped request shapes (now with
   F10's annotations).
3. After Phase 3: full dry-run of `provisionFixture` reviewed end-to-end as
   final evidence, committed to `fixtures/output/` (git-ignored local evidence)
   and referenced in the validation record if desired.

**Commit strategy:** one commit per fix or per small cluster within a phase —
these are independent, reviewable changes against production-facing automation,
and the bisect-ability is worth more than commit-count economy.

**Explicitly not in this plan:**

- The `--reset-password` escape hatch for `ensureUser` (separate small feature,
  not a review defect).
- Deletion of the orphaned org-owned Google template `402580236530678467`
  (deliberate operational hold).
- PAT hardening / scoped machine identity (Stage 4 concern per doc 02 rollout).
- Any change to `tenant_system_links` sync behavior — out of scope; F3 only
  touches the fixture-side SQL emission.

## Success criteria

The plan is done when:

1. all 12 review issues are closed with the verification evidence above;
2. `verifyFixture` passes unchanged end-to-end after each phase;
3. no consumer of `CurlService` outside the Zitadel automation regresses
   (spot-checked sync replication + notification hub calls);
4. the fixture HR SQL is destructive-safe by construction (F3) and dry-run
   artifacts can no longer be confused with reviewed production seeds (F9).
