# 03 — OIDC Endpoints, Scopes, and Claims

Reference for the protocol surface of a Zitadel instance. `{DOMAIN}` is the instance
domain, e.g. `https://my-instance-abc123.zitadel.cloud` — **no path suffix** (unlike
Keycloak's `/realms/{realm}`).

---

## Endpoints

| Purpose | URL |
|---------|-----|
| Discovery | `{DOMAIN}/.well-known/openid-configuration` |
| Authorization | `{DOMAIN}/oauth/v2/authorize` |
| Token | `{DOMAIN}/oauth/v2/token` |
| Introspection | `{DOMAIN}/oauth/v2/introspect` |
| Revocation | `{DOMAIN}/oauth/v2/revoke` |
| UserInfo | `{DOMAIN}/oidc/v1/userinfo` |
| End session (logout) | `{DOMAIN}/oidc/v1/end_session` |
| JWKS (signing keys) | `{DOMAIN}/oauth/v2/keys` |
| Issuer value (`iss`) | `{DOMAIN}` |

`jumbojett/openid-connect-php` discovers all of this automatically when constructed
with just the domain — see doc 04.

---

## Standard scopes

`openid` (required), `profile`, `email`, `phone`, `address`, `offline_access`
(refresh tokens).

Per the OIDC spec, when an access token is issued the ID token omits `profile`/`email`/
`phone`/`address` claims — fetch them from userinfo, or enable "User Info inside ID
Token" on the application. The existing controller already falls back to userinfo.

## Reserved Zitadel scopes (verified)

| Scope | Effect |
|-------|--------|
| `urn:zitadel:iam:org:project:role:{rolekey}` | Request the `urn:zitadel:iam:org:project:roles` claim to be asserted when possible — unnecessary when the project already asserts roles on authentication |
| `urn:zitadel:iam:org:projects:roles` | Assert `urn:zitadel:iam:org:project:{projectid}:roles` for each project in the token audience |
| `urn:zitadel:iam:org:id:{id}` | Restrict login to members of that org; asserts `urn:zitadel:iam:user:resourceowner` claims |
| `urn:zitadel:iam:org:domain:primary:{domain}` | Restrict login to members of the org whose primary domain matches; username must be suffixed by the domain |
| `urn:zitadel:iam:org:roles:id:{orgID}` | Filter roles in the claims to grants of the given org(s); repeatable; downscope-only in token exchange |
| `urn:zitadel:iam:org:project:id:{projectid}:aud` | Add a project ID to the token audience |
| `urn:zitadel:iam:org:project:id:zitadel:aud` | **Required to call Zitadel's own APIs** (Management/Admin) — adds the Zitadel API project to the audience |
| `urn:zitadel:iam:user:resourceowner` | Assert the user's owning-org id/name/primary domain |
| `urn:zitadel:iam:user:metadata` | Assert user metadata key/value pairs |

If the project's **"Return user roles during authentication"** setting (older docs:
"Assert roles on authentication") is ON, the roles claim is embedded without
requesting role scopes — the simplest setup for this codebase.

---

## Claims

### Standard claims used by `SsoController`

| Claim | Notes |
|-------|-------|
| `sub` | Immutable user ID — stored in `admin_users.sso_subject` |
| `email` / `email_verified` | Used for account linking; verify `email_verified` if trusting it |
| `name` | Display name; fallback derives from email |
| `preferred_username` | Zitadel loginname, `user@org-domain` form |

### Role claims (the important part)

```
urn:zitadel:iam:org:project:roles                  ← current project (backwards compat)
urn:zitadel:iam:org:project:{projectId}:roles      ← per-project, recommended going forward
```

Shape — object keyed by **role key**; each value maps **org ID → org primary domain**
in which the grant exists:

```json
"urn:zitadel:iam:org:project:roles": {
  "admin": {
    "178204173316174381": "acme.example.com"
  },
  "member": {
    "178204173316174381": "acme.example.com",
    "223344556677889900": "globex.example.com"
  }
}
```

Reading rules for this codebase:

1. Claim keys are the role keys (`super-admin`/`admin`/`member`), *not* an array of
   role strings like Keycloak's `realm_access.roles`.
2. The org entries tell you **which** companies the role applies to — the basis of the
   multi-tenant mapping in doc 05.
3. PHP: the URN keys need object access via `->{'urn:zitadel:iam:org:project:roles'}`
   or a cast to array.

### Where each claim appears

| Claim | UserInfo | Introspection | ID Token | Access Token |
|-------|----------|---------------|----------|--------------|
| `urn:zitadel:iam:org:project:roles` | when requested | when requested | when requested **or configured** | when JWT **and** requested or configured |
| `urn:zitadel:iam:user:resourceowner` | when requested | when requested | when requested | when JWT and requested |

"Configured" = project setting *"Return user roles during authentication"* (plus the
application settings "User roles inside ID Token" / "Add user roles to the access
token" controlling which token type carries it).

---

## Token types

| Token | Format | Notes |
|-------|--------|-------|
| ID token | Always JWT | `getVerifiedClaims()` reads this **with signature verification** — the safe source for roles |
| Access token | JWT or opaque | Depends on the application's **Access Token Type** (Bearer/JWT). **Warning:** `jumbojett`'s `getAccessTokenPayload()` only base64-decodes the payload — it does **not** verify the signature. Do not use it for authorization decisions; use the ID token or userinfo instead |
| Refresh token | opaque | Only with `offline_access` scope |

The "User roles inside ID Token" application setting plus "Return user roles during
authentication" project setting put the roles claim into the verified ID token —
this is the configuration this codebase should use.

## Logout (RP-initiated)

```
GET {DOMAIN}/oidc/v1/end_session
    ?id_token_hint=<id_token>
    &post_logout_redirect_uri=https://<host>/
    [&state=...]
```

- `post_logout_redirect_uri` must be registered in the application's post-logout
  redirect URIs (exact match).
- Without a valid `id_token_hint` the user may get an interactive confirmation page.
- Zitadel also supports front/back-channel logout if ever needed — not required here.
