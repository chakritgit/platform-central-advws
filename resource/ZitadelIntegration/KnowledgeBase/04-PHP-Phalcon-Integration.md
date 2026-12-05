# 04 — PHP / Phalcon Integration Guide

Concrete wiring of Zitadel into this codebase. The existing `SsoController` is written
against Keycloak but is 90% reusable — Zitadel is *simpler* (no realm path). This doc
shows the deltas with code shaped to existing conventions.

---

## 1. Config block — `app/config/config.php`

Mirror the existing `keycloak` block:

```php
// Zitadel SSO — OIDC login replacing the Keycloak provider
'zitadel' => [
    'enabled'       => filter_var(getenv('ZITADEL_ENABLED') ?: 'false', FILTER_VALIDATE_BOOLEAN),
    'domain'        => getenv('ZITADEL_DOMAIN') ?: 'https://your-instance.zitadel.cloud',
    'project_id'    => getenv('ZITADEL_PROJECT_ID') ?: '',
    'client_id'     => getenv('ZITADEL_CLIENT_ID') ?: '',
    'client_secret' => getenv('ZITADEL_CLIENT_SECRET') ?: '',
    'redirect_uri'  => getenv('ZITADEL_REDIRECT_URI') ?: '',
    // Management API (doc 06) — only if automating provisioning
    'service_pat'   => getenv('ZITADEL_SERVICE_PAT') ?: '',
],
```

Note: `domain` is the bare issuer — **no** `/realms/...` suffix.

## 2. OIDC client construction

Keycloak version (current):

```php
$oidc = new OpenIDConnectClient(
    rtrim($kc->base_url, '/') . '/realms/' . $kc->realm,
    $kc->client_id,
    $kc->client_secret
);
```

Zitadel version:

```php
$z = $this->config->zitadel;
$oidc = new OpenIDConnectClient(
    rtrim($z->domain, '/'),   // issuer = bare domain; discovery at /.well-known/openid-configuration
    $z->client_id,
    $z->client_secret
);
$oidc->setRedirectURL($this->redirectUri());
$oidc->addScope(['openid', 'profile', 'email']);
```

Optional hardening scopes (doc 03):

```php
// Lock login to members of the platform-owner org — the user's loginname
// must be suffixed by this domain:
$oidc->addScope('urn:zitadel:iam:org:domain:primary:advws.example.com');
```

If the project has **"Return user roles during authentication"** ON, no role scope is
needed.

## 3. Role extraction — the real difference

Keycloak reads `$payload->realm_access->roles` (array of strings). Zitadel's role claim
is an **object keyed by role key** (doc 03). Replacement for `realmRoles()`/`mapRole()`:

**Security note:** `jumbojett`'s `getAccessTokenPayload()` only base64-decodes the
access-token payload — it does **not** verify the JWT signature, and it throws/returns
garbage for opaque tokens. Never use it for authorization decisions. Roles must come
from the verified ID token (`getVerifiedClaims()`) or the userinfo endpoint
(`requestUserInfo()`, a server-to-server TLS call to Zitadel). Configure the app so
roles land there (project "Return user roles during authentication" ON + application
"User roles inside ID Token" ON — doc 02 §4).

```php
/**
 * Role keys granted on this project, across orgs.
 * Reads verified ID-token claims first, userinfo as fallback.
 * Project-scoped claim wins over the generic one.
 */
private function zitadelRoles(OpenIDConnectClient $oidc): array
{
    $projectId = (string) ($this->config->zitadel->project_id ?? '');
    $claimKeys = [
        $projectId !== '' ? 'urn:zitadel:iam:org:project:' . $projectId . ':roles' : null,
        'urn:zitadel:iam:org:project:roles',
    ];

    $sources = [];
    try {
        $claims = $oidc->getVerifiedClaims(); // id_token — signature verified by authenticate()
        if (is_object($claims)) {
            $sources[] = $claims;
        }
    } catch (\Throwable $e) {
        // no verified claims — cannot trust any downstream source for roles
        return [];
    }

    try {
        $info = $oidc->requestUserInfo();
        if (is_object($info)) {
            $sources[] = $info;
        }
    } catch (\Throwable $e) {
        // userinfo is a fallback only — its absence is not fatal
    }

    foreach ($sources as $source) {
        foreach ($claimKeys as $key) {
            if ($key === null) {
                continue;
            }
            $roles = $source->{$key} ?? null;
            if (is_object($roles) && !empty((array) $roles)) {
                return array_keys((array) $roles); // ['super-admin', 'member', ...]
            }
        }
    }
    return [];
}
```

`mapRole()` itself is unchanged — it maps `super-admin`/`admin` → `Super Admin`/`Admin`,
defaulting to `Member`. Decide explicitly what an empty role list means:
- project *authorization check ON* ("Only authorized users can authenticate") →
  unreachable in practice, keep `Member` fallback;
- check OFF → users with no grant arrive here; choose reject vs. `Member` deliberately.

Caution: an empty list from `zitadelRoles()` conflates "user has no grants" with
"claims unreadable". Defaulting to `Member` is a fail-open for the second case —
acceptable for a low-privilege default, but never write role-extraction code that
defaults to `Admin`/`Super Admin`, and prefer logging the empty-result case during
rollout so misconfiguration is visible.

## 4. User resolution — unchanged logic, new provider value

`resolveUser()` (sso_subject → email link → JIT) works identically; Zitadel's `sub` is
stable and immutable. Two adjustments:

1. `auth_provider` value — the current code writes `'sso'` while the model defines
   `PROVIDER_KEYCLOAK = 'keycloak'`. Normalize on a provider-per-source scheme:
   add `PROVIDER_ZITADEL = 'zitadel'` to `AdminUsers`, write the actual provider name
   in the JIT INSERT/link UPDATE, and migrate legacy rows once
   (`UPDATE admin_users SET auth_provider = 'keycloak' WHERE auth_provider = 'sso'`
   before cutover — verify no other writer depends on `'sso'` first). The column is
   `varchar(20)` in `database-schema.sql` — verify the live DB matches.
2. Email verification — **require** `email_verified === true` before linking an
   existing local account by email. If the claim is false or missing, do not link:
   either reject the login or treat the login as a distinct identity that cannot
   claim the existing account. Check the claim on both the ID token and the userinfo
   fallback. Without this, anyone who can register a Zitadel user with an unverified
   email matching an existing admin can take over that account.

## 5. Logout — `LoginController::logoutAction()`

Keycloak builds `.../realms/{realm}/protocol/openid-connect/logout`. Zitadel:

```php
$z = $this->config->zitadel ?? null;
if ($idToken && $z && ($z->enabled ?? false)) {
    $postLogout = $this->request->getScheme() . '://'
        . $this->request->getHttpHost() . '/';
    $url = rtrim($z->domain, '/') . '/oidc/v1/end_session'
        . '?id_token_hint=' . urlencode($idToken)
        . '&post_logout_redirect_uri=' . urlencode($postLogout);
    return $this->response->redirect($url, true);
}
```

`sso_id_token` session storage in `SsoController::callbackAction()` is unchanged —
still needed as the `id_token_hint`.

## 6. Provider abstraction (optional, recommended)

If both Keycloak and Zitadel configs must coexist during migration, extract a small
provider interface instead of branching inside every method:

```
ZitadelOidcProvider / KeycloakOidcProvider
  + enabled(): bool
  + client(): OpenIDConnectClient
  + roleKeys(OpenIDConnectClient): array
  + logoutUrl(?string $idToken, string $postLogout): string
```

`logoutUrl` takes a **nullable** id token: `LoginController` may not have one in the
session (local/password sessions, expired sessions). Implementations omit the
`id_token_hint` parameter when it is null — Zitadel then shows a session-picker
confirmation page instead of silently failing, which is acceptable.

`SsoController` then depends on a factory that picks the provider from config
(`$config->zitadel->enabled` takes precedence). The session creation, JIT
provisioning, locale bootstrap, and `returnUrl` handling stay provider-agnostic.

## 7. Routes — no changes

`/sso/login` and `/sso/callback` are provider-neutral already. Only the Console-side
redirect URI registration matters — exact match including scheme and host.

## 8. Gotchas specific to this stack

- **Exact redirect matching** — Zitadel rejects `redirect_uri` mismatches before showing
  any login UI; the user sees an error page on the *Zitadel* domain. Check scheme,
  trailing slash, port.
- **`http://localhost` requires dev mode** on the application in Console.
- **Claim access in PHP** — URN keys are not valid identifiers:
  `$claims->{'urn:zitadel:iam:org:project:roles'}` or cast `(array) $claims`.
- **jumbojett discovery** — the client fetches `{issuer}/.well-known/openid-configuration`;
  make sure outbound HTTPS from PHP/cURL works in the Docker image (CA bundle present).
  `.htaccess` already forwards `Authorization` headers, irrelevant for the browser flow
  but needed if API tokens are ever validated server-side.
- **Session storage** — `sso_id_token` can be large; Stream adapter files it under the
  system temp dir, same as today.
