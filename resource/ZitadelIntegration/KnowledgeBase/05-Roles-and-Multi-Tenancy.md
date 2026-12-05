# 05 — Roles and Multi-Tenancy Mapping

How Zitadel's org/project/grant model maps onto Platform Central's `admin_users`,
`companies`, and `admin_user_company_mappings` tables.

---

## Current local model

| Table | Purpose |
|-------|---------|
| `admin_users` | Identity — `role` is one of `Super Admin` / `Admin` / `Member` (platform-wide) |
| `admin_user_company_mappings` | Per-company access — `workspace_role` is `Owner` / `Admin` / `Viewer` |
| `companies` | Tenants (isolated by `company_id` on every query) |

There are **two role layers**: the platform role on `admin_users.role` and the
per-company `workspace_role`. Zitadel can drive both, or just the first.

## Zitadel mapping options

### Option A — single org, platform roles only (simplest, mirrors Keycloak today)

- One org (`advws`) holds all users and the `platform-central` project.
- Project roles `super-admin`/`admin`/`member` → `admin_users.role` (exactly what
  `SsoController::mapRole()` does now).
- Company-level `workspace_role` stays locally managed in `admin_user_company_mappings`
  as it is today. Zitadel knows nothing about companies.

Choose this when migrating from Keycloak with minimal behavioural change. Multi-org
B2B onboarding can be layered on later.

### Option B — one Zitadel org per customer company

- Org `advws` owns the project; each customer company is its own org (`acme`, `globex`, …).
- The project is **granted** to customer orgs (`POST /management/v1/projects/{id}/grants`,
  doc 06), letting customer orgs manage their own users' role assignments.
- The roles claim then carries per-org structure:

```json
"urn:zitadel:iam:org:project:roles": {
  "admin":  { "178204173316174381": "acme.example.com" },
  "member": { "223344556677889900": "globex.example.com" }
}
```

- `admin_users.role` ← highest role across all orgs (`super-admin` > `admin` > `member`).
- `admin_user_company_mappings` ← sync from the org entries: match Zitadel org (by org
  ID or primary domain) to `companies`, derive `workspace_role` from the role key
  (`admin` → `Owner`/`Admin`, `member` → `Viewer` — decide the exact table).
- Store the Zitadel org ID on `companies` (new column, e.g. `zitadel_org_id`) so the
  mapping doesn't depend on mutable domain names.

Benefits: customer admins can manage their own users in the Zitadel Console (or
embedded user management), real org-level isolation, per-org branding/IdP federation.
Cost: provisioning automation becomes mandatory (service account, doc 06) and
login-time sync logic grows.

### Recommended rollout stages

(Numbered as *stages* to avoid confusion with the implementation plan's phases.)

1. **Stage 1** — Option A: swap provider, keep everything else. Validate login/logout/roles.
2. **Stage 2** — introduce orgs for new customers; write the `companies.zitadel_org_id`
   column and grant-sync on login. Requires the Management API automation (doc 06);
   manual Console provisioning does not scale past a handful of customer orgs.
3. **Stage 3** — self-service user management for customer org admins via Zitadel Console
   or the Management API.

## Role claim parsing — authoritative rules

Given the object shape `{"roleKey": {"orgId": "primaryDomain"}}`:

```php
// Flat list of role keys (platform role decision):
$roleKeys = array_keys((array) $rolesClaim);

// Per-org assignments (company mapping):
$orgAssignments = []; // orgId => [roleKeys]
foreach ((array) $rolesClaim as $roleKey => $orgs) {
    foreach ((array) $orgs as $orgId => $primaryDomain) {
        $orgAssignments[$orgId][] = $roleKey;
    }
}
```

- A user may appear with **no claim at all** (no grants, or assertion not configured) —
  distinguish "no claim" from "empty claim"; both currently mean default `Member` or reject.
- The same user can hold different roles in different orgs; never assume one role per user.
- `super-admin` should normally be confined to the owner org (`advws`) — enforce by
  checking which org ID carries it, if you adopt Option B.

## Scoping logins to an org

If the app should only accept users of one org, add the reserved scope:

```
urn:zitadel:iam:org:domain:primary:advws.example.com
```

Zitadel then rejects non-members during login — before your callback runs. For
multi-org operation omit it and filter per-org in the callback instead.
