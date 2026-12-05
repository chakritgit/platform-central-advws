# 07 — Migration from Keycloak

The existing SSO implementation targets Keycloak realm `advws`. This doc is the
diff-oriented guide for swapping in Zitadel.

---

## Concept mapping

| Keycloak | Zitadel | Notes |
|----------|---------|-------|
| Realm `advws` | Instance + organization | No realm layer; issuer = bare domain |
| Client `platform-central` | Application (type WEB) in project `platform-central` | Client ID format `<number>@<project>` |
| Realm roles | Project roles | Defined on the project, assigned per user via grants |
| `realm_access.roles` (array) | `urn:zitadel:iam:org:project:roles` (object keyed by role) | Different shape **and** different claim location logic |
| Users in realm | Human users in org | |
| Client service account | Service user + manager role | Zitadel separates API access by manager roles |
| Groups | No direct equivalent | Use project roles or org metadata instead |

## Endpoint mapping

| Purpose | Keycloak (current code) | Zitadel |
|---------|-------------------------|---------|
| Issuer | `{base_url}/realms/advws` | `https://{domain}` |
| Discovery | issuer + `/.well-known/openid-configuration` | same pattern |
| Logout URL | `{issuer}/protocol/openid-connect/logout` | `{domain}/oidc/v1/end_session` |
| Token/userinfo | discovered | discovered (`/oauth/v2/token`, `/oidc/v1/userinfo`) |

## Config diff — `config.php`

| Keycloak env var | Zitadel env var |
|------------------|-----------------|
| `KEYCLOAK_ENABLED` | `ZITADEL_ENABLED` |
| `KEYCLOAK_BASE_URL` + `KEYCLOAK_REALM` | `ZITADEL_DOMAIN` (one value replaces two) |
| `KEYCLOAK_CLIENT_ID` | `ZITADEL_CLIENT_ID` |
| `KEYCLOAK_CLIENT_SECRET` | `ZITADEL_CLIENT_SECRET` |
| `KEYCLOAK_REDIRECT_URI` | `ZITADEL_REDIRECT_URI` |
| — | `ZITADEL_PROJECT_ID` (new — needed for project-scoped role claims + API calls) |
| — | `ZITADEL_SERVICE_PAT` (new — Management API automation) |

## Code diff — `SsoController`

| Area | Keycloak version | Zitadel version |
|------|------------------|-----------------|
| Issuer | `rtrim($kc->base_url,'/').'/realms/'.$kc->realm` | `rtrim($z->domain,'/')` |
| Roles | `$payload->realm_access->roles` → array of strings | `{'urn:zitadel:iam:org:project:roles'}` → object, keys are roles (doc 04 §3) |
| Enable check | `$config->keycloak->enabled` | `$config->zitadel->enabled` |
| JIT/link writes | `auth_provider = 'sso'` | write `'zitadel'`; migrate legacy rows once (`auth_provider = 'keycloak' WHERE auth_provider = 'sso'`) so values stay meaningful — see doc 04 §4 |

## Code diff — `LoginController::logoutAction()`

Logout URL construction only (doc 04 §5). Session keys (`sso_id_token`, `auth`) are
unchanged — `sso_id_token` is provider-neutral and reused as `id_token_hint`.

## Data migration considerations

- **`sso_subject` values do not carry over.** Keycloak `sub` ≠ Zitadel `sub` for the same
  human. The existing email-link path in `resolveUser()` handles this automatically:
  first Zitadel login matches `admin_users.email` and rewrites `sso_subject` to the
  Zitadel subject. No bulk migration needed, *provided emails match*.
- **Verify emails first.** Export the Keycloak user list (or `admin_users`) and pre-create
  users in Zitadel with `isVerified: true` on their email (doc 06) so linking is safe.
- **Role continuity.** Recreate each user's project grant in Zitadel before cutover or
  everyone drops to the default `Member` on first login.
- **Cutover.** Flip `ZITADEL_ENABLED=true` / `KEYCLOAK_ENABLED=false` together; both
  being enabled should prefer one provider explicitly (doc 04 §6). Active sessions
  survive (they're local PHP sessions) but the next logout will hit whichever provider
  is enabled — keep `sso_id_token` handling tolerant of either issuer.

## Behavioural differences to expect

1. **Users without any grant** can be hard-blocked at login (project authorization check)
   — Keycloak had no equivalent at the realm level; decide before enabling.
2. **Token contents** — Zitadel id_tokens are leaner; email/name may only come from the
   userinfo endpoint. The controller already falls back.
3. **Registration** — if Zitadel self-registration is enabled on the org, unknown users
   can appear at login. Keep it disabled unless JIT onboarding is intentional.
4. **MFA/passkeys** are org-policy driven in Zitadel — configure in Console rather than code.
