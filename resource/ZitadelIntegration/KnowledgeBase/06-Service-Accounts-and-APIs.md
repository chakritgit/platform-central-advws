# 06 — Service Accounts and Management APIs

Machine-to-machine access for provisioning: creating orgs/users, assigning grants,
syncing tenant data. Not needed for the basic login flow (docs 02–04 cover that).

---

## API families

| API | Base path | Purpose |
|-----|-----------|---------|
| Auth API | `/auth/v1` | Actions of the authenticated user on their own account |
| Management API | `/management/v1` | Org-scoped administration: users, projects, grants, orgs |
| Admin API | `/admin/v1` | Instance-level administration |
| System API | (self-hosted only) | Superordinate instance control |
| v2 API (new) | `/v2/...` | Successor API (users, sessions, orgs…) — preferred for new code where available |

Note: several `/management/v1` endpoints are marked **deprecated** upstream in favour of
v2 services (e.g. `AuthorizationService`), but they remain functional and are simpler for
scripting. Check the API reference before building production automation on v1.

**Every API call requires the audience scope** `urn:zitadel:iam:org:project:id:zitadel:aud`
in the token, except Auth API. A 401/`invalid audience` almost always means this scope
was missing.

---

## Authenticating a service account — three methods

### 1. Personal Access Token (simplest)

Console → service account → **Personal Access Tokens** → New. Then:

```
Authorization: Bearer <PAT>
```

No token exchange, no expiry handling in your code. Rotate manually. Best for cron-style
tasks and this codebase's `tasks/` console commands.

### 2. Client credentials

```
POST {DOMAIN}/oauth/v2/token
Content-Type: application/x-www-form-urlencoded
Authorization: Basic base64(client_id:client_secret)

grant_type=client_credentials&scope=openid profile urn:zitadel:iam:org:project:id:zitadel:aud
```

- Scope must include `openid` and the zitadel-audience scope.
- Secret is shown once at generation.
- Less secure than JWT profile (shared secret, server-side validation per request) but
  simple. Fits the existing `CurlService`/`ApiCallerService` patterns.

### 3. Private key JWT (most secure)

Console → service account → **Keys** → download JSON key. Build a JWT signed with the
key (`sub`/`iss` = user ID, `aud` = instance domain, scope includes the zitadel audience)
and exchange it at the token endpoint with
`grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer`. More moving parts; use only if
credentials-rotation policy demands it.

## Manager roles

The service account needs a **manager** assignment or every call 403s:

| Manager role | Allows |
|--------------|--------|
| `IAM_OWNER` | Instance-wide incl. creating new organizations |
| `IAM_OWNER_VIEWER` | Read-only instance-wide |
| `ORG_OWNER` | Everything within one org |
| `ORG_USER_MANAGER` | User CRUD within the org |
| `ORG_PROJECT_CREATOR` | Create projects within the org |
| `PROJECT_OWNER` / `PROJECT_GRANT_OWNER` | Project-level management |

(Keys verified against `internal/domain/roles.go` in the Zitadel source — there is no
`IAM_ORG_MANAGER` role in current versions.)

Practical minimum for tenant provisioning (create org + users + grants): `IAM_OWNER`.
If everything stays in one org (Option A, doc 05), `ORG_OWNER` on that org suffices.

---

## Recipes

### Create an organization

```
POST {DOMAIN}/management/v1/orgs
Authorization: Bearer <token>
Content-Type: application/json

{ "name": "Customer A" }
```

Response carries the org id — store it on `companies.zitadel_org_id` (doc 05).

### Create a human user

```
POST {DOMAIN}/v2/users/human
Authorization: Bearer <token>

{
  "username": "new.user",
  "organization": { "orgId": "<target org id>" },
  "profile": { "givenName": "New", "familyName": "User" },
  "email":   { "email": "new.user@example.com", "isVerified": true },
  "password": { "password": "Password1!", "changeRequired": false }
}
```

(Shapes verified against `proto/zitadel/user/v2` in the Zitadel source: `organization`
is a oneof of `orgId`/`orgDomain`; `isVerified`/`changeRequired` are the exact JSON
field names. The endpoint is marked deprecated upstream in favour of `POST /v2/users/new`
but remains the documented admin-provisioning endpoint in v4.x.)

Alternative for org targeting: omit `organization` and set the org-context header
`x-zitadel-orgid` to the target org ID (verified in `internal/api/http/header.go`).

### Add a user grant (assign project roles)

```
POST {DOMAIN}/management/v1/users/{user_id}/grants
Authorization: Bearer <token>

{
  "projectId": "<platform-central project id>",
  "roleKeys": ["member"]
}
```

- `projectGrantId` is additionally required when granting via a project grant to another
  org (Option B flow).
- Update roles: `PUT /management/v1/users/{user_id}/grants/{grant_id}` with the full
  `roleKeys` list.
- Remove access: `DELETE` the same grant URL.
- **API-created users do not trigger login-flow Actions** (e.g. "post creation"
  triggers) — always assign the grant explicitly via API.

### Grant the project to a customer org (Option B)

```
POST {DOMAIN}/management/v1/projects/{project_id}/grants

{ "grantedOrgId": "<customer org id>", "roleKeys": ["admin", "member"] }
```

`roleKeys` here limits which roles the customer org may assign to its users.

### Where this lives in the codebase

- Server-side calls fit `app/services/` (new `ZitadelManagementService`) using the
  existing `CurlService` HTTP plumbing.
- Batch/scheduled provisioning fits `app/tasks/` + `app/console.php` CLI.
- Cache the client-credentials token for its lifetime (`expires_in`) instead of
  re-authenticating per request.
