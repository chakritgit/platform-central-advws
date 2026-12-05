# 08 — Troubleshooting and Reference

---

## Common errors

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Error page on Zitadel domain before any login UI | `redirect_uri` not registered | Register exact URI in Console app settings — scheme, host, path must match `/sso/callback` byte-for-byte |
| `invalid audience` calling Management API | missing `urn:zitadel:iam:org:project:id:zitadel:aud` scope in token request | Add the scope (doc 06) |
| 403 on Management API calls | service account has no manager role | Assign `ORG_OWNER`/`IAM` manager role in Console (doc 06) |
| No roles in token | assertion not configured | Enable project **"Return user roles during authentication"** + application **"User roles inside ID Token"** — then read roles from the verified ID token, not the access token |
| `getAccessTokenPayload()` returns nothing/throws | access token is opaque — **and this method never verifies the signature even for JWT tokens** | Do not use it for roles at all; read from `getVerifiedClaims()` (verified ID token) or `requestUserInfo()` instead. No token-type change makes `getAccessTokenPayload()` safe for authorization |
| Login succeeds but user has `Member` role unexpectedly | no user grant exists for the project | Add a grant in Console → user → Authorizations |
| User blocked entirely at Zitadel login | project **"Only authorized users can authenticate"** ON + no grant | Expected behaviour — grant a role, or disable the check |
| `http://localhost` redirect rejected | production mode application | Enable dev mode on the app for local dev only |
| Logout lands on Zitadel confirmation page instead of redirecting | missing/invalid `id_token_hint` or unregistered `post_logout_redirect_uri` | Keep `sso_id_token` in session; register the post-logout URI exactly |
| Empty `email` claim | id_token omits profile claims when access token issued (per OIDC spec) | Controller already falls back to userinfo — check userinfo call succeeded |
| Discovery fails (`/.well-known/openid-configuration` unreachable) | wrong domain value / outbound TLS broken in container | `ZITADEL_DOMAIN` must be bare origin, no path; verify CA bundle in Docker image |

## Debugging checklist

1. `curl https://<domain>/.well-known/openid-configuration` — issuer resolves and
   endpoints listed?
2. Decode the id_token (e.g. jwt.io) — is `urn:zitadel:iam:org:project:roles` present?
   If absent: project setting or scopes.
3. Decode the access token — JWT or opaque? Matches the app setting?
4. `sub` in token == `admin_users.sso_subject` after first login?
5. Zitadel Console → user → Authorizations — grant exists for `platform-central`?
6. Exact redirect URIs registered (both sign-in and post-logout)?

## Environment variable reference

| Var | Required | Purpose |
|-----|----------|---------|
| `ZITADEL_ENABLED` | yes | Master switch for the SSO path |
| `ZITADEL_DOMAIN` | yes | Instance origin, e.g. `https://xyz.zitadel.cloud` (no trailing path) |
| `ZITADEL_CLIENT_ID` | yes | Web application client ID |
| `ZITADEL_CLIENT_SECRET` | yes | Web application secret |
| `ZITADEL_PROJECT_ID` | recommended | For project-scoped role claim + API calls |
| `ZITADEL_REDIRECT_URI` | optional | Override callback URL; derived from request host when empty |
| `ZITADEL_SERVICE_PAT` | optional | Personal access token for Management API automation |

## Official documentation anchors

| Topic | URL |
|-------|-----|
| OIDC endpoints | https://zitadel.com/docs/apis/openidoauth/endpoints |
| Reserved scopes | https://zitadel.com/docs/apis/openidoauth/scopes |
| Claims | https://zitadel.com/docs/apis/openidoauth/claims |
| Retrieve user roles | https://zitadel.com/docs/guides/integrate/retrieve-user-roles |
| Service account auth | https://zitadel.com/docs/guides/integrate/service-accounts/authenticate-service-accounts |
| Client credentials flow | https://zitadel.com/docs/guides/integrate/service-accounts/client-credentials |
| Accessing Zitadel APIs | https://zitadel.com/docs/guides/integrate/zitadel-apis/access-zitadel-apis |
| API reference | https://zitadel.com/docs/apis/introduction |
