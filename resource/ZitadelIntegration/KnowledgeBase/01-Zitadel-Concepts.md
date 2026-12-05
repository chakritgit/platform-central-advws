# 01 — Zitadel Core Concepts

Zitadel is an open-source identity and access management (IAM) platform: OIDC/OAuth2
provider, user store, MFA, and multi-organization B2B tenancy in one system. Available as
Zitadel Cloud (managed) or self-hosted (Docker/Kubernetes/binary).

---

## Object model

```
Instance                     ← one Zitadel deployment (cloud or self-hosted)
└── Organization (Org)       ← a tenant boundary; owns users, projects, policies
    ├── Users                ← human users and machine (service) users
    ├── Project              ← groups applications + defines roles
    │   ├── Application      ← OIDC/SAML client (web, native, API)
    │   └── Roles            ← role keys e.g. "super-admin", "admin", "member"
    └── User Grants          ← assigns project roles to a user (a.k.a. authorizations)
```

### Instance

The top-level deployment. Zitadel Cloud instances get a domain like
`https://<instance-name>-<id>.zitadel.cloud`; self-hosted uses your own domain. The
instance domain is the **OIDC issuer** — there is no realm path segment (unlike Keycloak).

### Organization

The tenancy primitive. Every user is owned by exactly one org (their "resource owner"),
but project grants can give them roles in other orgs — the role claim then carries an
org map (doc 05). Orgs hold their own branding, login policies, IDP links, domains,
and projects.

- Org-scoped data cannot leak across orgs at the API level.
- For Platform Central, an org maps naturally to a **tenant/company** (doc 05).

### Project

A container for applications that share the same role set. Think "one business
application". Recommended: **one project** e.g. `platform-central` containing the
web application client. Roles are defined on the project (`super-admin`, `admin`,
`member`) and assigned to users via grants.

### Application

An OIDC/SAML client inside a project. For this codebase: type **WEB**, auth method
**Code** (authorization code flow) with a client secret — matching what
`jumbojett/openid-connect-php` does today against Keycloak.

Key app settings:

| Setting | Effect |
|---------|--------|
| Redirect URIs | Exact-match allowlist for `redirect_uri` — must include `https://<host>/sso/callback` |
| Post-logout redirect URIs | Exact-match allowlist for `post_logout_redirect_uri` |
| Access Token Type | `Bearer` → opaque access token; `JWT` → self-contained. Either is fine here — roles come from the ID token, not the access token |
| User roles inside ID Token | ON — puts the roles claim into the verified ID token |
| Dev mode (Console) | Allows `http://localhost` redirect URIs — dev only |

### Users

- **Human users** — interactive login, profile, email/phone, MFA, passkeys.
- **Service users** (machine accounts) — no interactive login; authenticate via
  client credentials, private-key JWT, or Personal Access Token (doc 06).

`preferred_username` is the **loginname** in `user@org-domain` form
(e.g. `alice@acme.example.com`). `email` is a separate attribute.

### User grants (authorizations)

The link *user × project × roles*, scoped to an org. The claim
`urn:zitadel:iam:org:project:roles` in tokens is built from these grants. A user can
hold grants in multiple orgs for the same project — this is the mechanism to map
Zitadel orgs onto `admin_user_company_mappings` (doc 05).

### Managers

"Manager" roles are Zitadel-internal admin permissions (`IAM_OWNER`, `ORG_OWNER`,
`ORG_USER_MANAGER`, `PROJECT_OWNER`, …) for operating the Console and Management API.
They are **not** application roles — do not use them for application authorization
logic (they may surface in separate reserved claims/scopes meant for API access, not
in the project roles claim). Service accounts that will call the Management API need
a manager role — doc 06.

### Actions (optional)

Server-side hooks (JavaScript) that run at points in the auth lifecycle — e.g.
`preUserinfoCreation`/`preAccessTokenCreation` to inject custom claims, or external-
authentication triggers. Use only when scopes + project settings can't produce the
claims needed; keep the codebase's claim handling simple first.

---

## Key differences from a classic IdP mental model

- **No realms** — the instance domain itself is the issuer; orgs are the tenant unit.
- **Roles live on projects, not clients** — one shared role vocabulary per business app.
- **Roles in tokens are opt-in** — must be requested via reserved scope **and/or**
  enabled on the project ("Return user roles during authentication"; older docs:
  "Assert roles on authentication"). Otherwise the claim is absent.
- **Access tokens can be opaque** — and even when they are JWTs, `jumbojett`'s
  `getAccessTokenPayload()` decodes without verifying the signature. Take roles from
  the verified ID token (`getVerifiedClaims()`) or the userinfo endpoint instead
  (doc 04).
