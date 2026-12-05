# 02 — Zitadel Console Setup Guide

Step-by-step setup of a Zitadel organization, project, application, and service account
for Platform Central. Console URL: `https://<your-instance>.zitadel.cloud/ui/console`
(or your self-hosted domain).

---

## 1. Create / choose the organization

1. Console → Organizations → **New**.
2. Name it e.g. `advws` (the platform owner org that hosts the project).
3. Tenant-specific orgs (one per customer company) can be added later — doc 05.

The project must live in **one** org (the "resource owner" org). Customer orgs get
access through project grants, not by duplicating the project.

## 2. Create the project

1. In org `advws` → Projects → **New** → name: `platform-central`.
2. Open the project → note the **project ID** (numeric, e.g. `278901234567890123`).
   Needed for env config and API calls.
3. Project settings (exact Console labels) — enable:
   - **"Return user roles during authentication"** → roles appear in tokens/userinfo
     without extra scopes.
   - **"Only authorized users can authenticate"** → users *without* any role grant on
     this project are denied at login. Recommended ON: it prevents random registered
     users from signing in with no role at all. (If JIT provisioning must accept
     grantless users, leave OFF and handle the empty-role case in code.)
   - **"Authentication is restricted to users from organizations that have been
     granted access to this project"** — leave OFF for Option A (single org);
     relevant only when granting the project to other orgs (Option B, doc 05).

## 3. Define project roles

Project → Roles → **New** — matching `admin_users.role` mapping:

| Role key | Display name | Maps to (`admin_users.role`) |
|----------|--------------|------------------------------|
| `super-admin` | Super Admin | `Super Admin` |
| `admin` | Admin | `Admin` |
| `member` | Member | `Member` |

Keys are case-sensitive, immutable, and appear verbatim in token claims.

## 4. Create the web applications (two — one per environment)

Create **two** applications, not one shared client:

| | `platform-central` (prod) | `platform-central-dev` (dev) |
|---|---|---|
| Redirect URIs | `https://<prod-host>/sso/callback` | `http://localhost:8000/sso/callback`, `http://localhost/sso/callback` |
| Post-logout redirect URIs | `https://<prod-host>/` | `http://localhost:8000/`, `http://localhost/` |
| Dev mode | **OFF** | **ON** (required for `http://` redirect URIs) |

Separate clients give each environment its own client secret, clean per-environment
audit trails, and keep the dev-mode weakening off the production client.

For each app:

1. Project → **New Application** → name per the table.
2. Type: **WEB** → Authentication method: **CODE** (authorization code flow).
   - Zitadel issues a **Client ID** (format: `<number>@<project>`) and, for web apps,
     a **Client Secret**. Store the secret as an env var — never commit it.
   - Alternatively choose **PKCE**; `jumbojett/openid-connect-php` supports PKCE but
     the existing codebase already uses a client secret with Keycloak — keep the same shape.
3. Redirect settings per the table — **exact matches required**: trailing slashes
   are significant (`/sso/callback` ≠ `/sso/callback/`) and wildcards are not supported.
   The paths mirror `SsoController::callbackAction` and the app-root post-logout
   target built by `LoginController::logoutAction`.
4. Application token settings (exact Console labels):
   - **"User roles inside ID Token": ON** — the role claim lands in the verified ID
     token, where `getVerifiedClaims()` can read it safely (doc 04 §3).
   - **"Include user's profile info in the ID Token": optional** — embeds email/name
     in the ID token; the controller's userinfo fallback already covers this, and
     Zitadel flags this option as spec-breaking, so prefer leaving it OFF.
   - **"Add user roles to the access token": OFF** — not needed; do not read roles
     from the access token (unverified decode — doc 04 §3).
   - **"Access Token Type": Bearer Token (opaque)** is fine — the app never needs to
     parse the access token. JWT is only needed if access tokens must be
     introspectable offline by other resource servers.

## 5. Create users and grant roles

1. Console → Users → **New** (human user) — set email + verified email.
2. User detail → **Authorizations** (grants) → New:
   - Project: `platform-central`
   - Roles: pick one of `super-admin` / `admin` / `member`
3. Without a grant, the user either cannot log in (project check ON) or arrives with
   no roles (check OFF) — the app must default them to `Member` or reject.

## 6. Create the service account (for Management API automation)

Needed only for automated provisioning (creating orgs/users/grants from this app):

1. Console → Service Accounts → **New** → name e.g. `platform-central-provisioner`.
2. Grant a manager role — Console → Organization `advws` → Settings → Managers →
   New → select the service account → choose the role:
   - `ORG_OWNER` — enough for everything within org `advws` (Option A), or
   - `IAM_OWNER` — needed to *create new organizations* (Option B). Granted under
     instance-level/default settings → Managers instead of org settings.
3. Credentials — pick one (doc 06 details the trade-offs):
   - **Generate Client Secret** → client credentials flow, or
   - **New key** (JSON) → private-key JWT flow, or
   - **Personal Access Token** → simplest, no token exchange.

## 7. Collect configuration values

| Value | Where found | Env var (proposed) |
|-------|-------------|--------------------|
| Instance domain | Console URL / instance settings | `ZITADEL_DOMAIN` |
| Project ID | Project detail page | `ZITADEL_PROJECT_ID` |
| Client ID | Application detail | `ZITADEL_CLIENT_ID` |
| Client Secret | Shown once at generation | `ZITADEL_CLIENT_SECRET` |
| Service-account credential | PAT / secret / key JSON | `ZITADEL_SERVICE_PAT` (or `…_CLIENT_ID`/`…_CLIENT_SECRET`) |

Enable-dev-mode note: Zitadel rejects `http://` redirect URIs unless the application
is in dev mode — which is why the dev client (`platform-central-dev`) has it ON and
the production client must use HTTPS redirect URIs instead.

Env-var note: `ZITADEL_CLIENT_ID`/`ZITADEL_CLIENT_SECRET` hold the credentials of
whichever app serves that environment — the dev client on workstations, the prod
client on the production server. `provision.sh` emits both sets in
`provisioning-output.env` (prod block commented out) — copy the right one.
