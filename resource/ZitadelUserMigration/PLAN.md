# Bulk ZITADEL User Provisioning — Implementation Plan

Date: 2026-12-12. Status: implemented in 50de6c5; dry-run verification pending.

## Goal

Provision every active CRM `admin_users` row that lacks `sso_subject` into
ZITADEL so central notifications can be addressed to them and the SSO path
exists at all. Treats password-only users as a migration state, not a user
category. Does NOT change CRM login behavior — users may keep password login;
ZITADEL login appears as the notification sign-in interstitial.

## Recorded product decisions (2026-12-12)

1. **Silent provision, invite later.** No mass invite mails. Accounts are
   created passwordless without triggering `sendUserInvite`; invites are sent
   later in controlled waves or on demand (existing ZITADEL Console/manual or
   a follow-up `invitePending` action). The mirror row's `invited_at` stays
   NULL as the tracking signal for who still needs an invite.
2. **Scope: all CRM tenants** linked via `tenant_system_links` (system='crm').
   Report per-tenant; a `--tenant=N` filter must exist for piloting/retries.
3. **Duplicate emails: skip and report.** Emails appearing on more than one
   active user row in the same tenant are NOT linked; they are listed in the
   report for manual cleanup. (Matches data-quality reality: one email = one
   ZITADEL identity; silently merging distinct people would be wrong, and
   distinguishing them is a human decision.)
4. **Role: `member` for everyone.** ZITADEL project roles authorize nothing in
   satellites (product-local RBAC is authoritative); `member` passes all Hub
   checks identically. Elevation is a deliberate per-user operation later.

## Existing machinery to reuse (do not rebuild)

- `ZitadelProvisioningService::addSsoUser` — reference flow, but it
  auto-invites on creation, so bulk provisioning composes its parts instead:
  - `ZitadelManagementService::ensureUser(email, displayName, orgId, null)` —
    idempotent resolve-or-create, collision-safe.
  - `ZitadelManagementService::ensureUserGrant(userId, projectId, ...)` with
    role `member` on the CRM satellite project — union-merge idempotent.
  - `tenant_sso_users` mirror rows with `sync_status` tracking.
  - satellite push writing `sso_subject` + `auth_provider` into CRM
    `admin_users` (inspect `provisionAssignment` push step for exact wiring).
- `ZitadelProvisioningService::onboardTenant` — lazy safety net for tenants
  without a zitadel org link (D7).
- Satellite DB access pattern from `SyncTask` / replication (same
  SATELLITE_DB_* credential resolution).

## Implementation shape

New CLI action in `app/tasks/ZitadelTask.php` + service method in
`ZitadelProvisioningService`:

```
php app/console.php zitadel bulkProvisionCrmUsers [--tenant=N] [--dry-run] [--limit=N]
```

Algorithm per tenant:
1. Resolve zitadel org (implicit onboarding fallback as in addSsoUser).
2. Read CRM satellite `admin_users` WHERE is_active=1 AND (sso_subject IS NULL
   OR sso_subject='') — project id/email/name fields only.
3. Group by lower(email); emails with count>1 go to the skip-report.
4. Per remaining user: ensureUser (NO invite) → ensureUserGrant(member, crm
   project) → mirror row → push sso_subject/auth_provider to CRM admin_users.
   Per-user failures are isolated: mirror row sync_status='failed' + last_error,
   never abort the batch.
5. Output: per-tenant counts (provisioned/already-linked/skipped-duplicates/
   failed) + the duplicate email list.

Safety requirements:
- `--dry-run` prints the full plan with zero writes (ZITADEL + satellite).
- Idempotent re-runs: already-linked users are skipped cheaply.
- Never log passwords/tokens; emails may appear in output.
- Batch-friendly: no per-user transaction coupling across the batch.

## Open implementation questions (resolve during build)

- Exact satellite push wiring inside `provisionAssignment` — reuse vs extract.
- Whether ensureUser flags creation distinctly so invite suppression is clean.
- Display name source: CRM first/last name vs email fallback.
- Rate limiting for large tenants (ZITADEL cloud API courtesy).

## Verification gates

1. Dry-run on production data prints sane counts without writes.
2. Pilot one tenant with `--tenant=N`: provisioned users appear in ZITADEL
   Console with member grant; CRM admin_users rows carry sso_subject +
   auth_provider='zitadel'; NO invite mails sent.
3. CRM bell test: a provisioned user's first notification sign-in reaches the
   ZITADEL login screen (account exists), completes after password set.
4. Re-run is a no-op.
5. Duplicate-email report matches manual verification.
