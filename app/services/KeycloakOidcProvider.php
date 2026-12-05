<?php

declare(strict_types=1);

use Jumbojett\OpenIDConnectClient;

/**
 * Keycloak implementation — realm-scoped issuer, realm_access.roles claim.
 *
 * NOTE: Keycloak signs its access tokens and roles live in the access-token
 * payload by design; historically this controller read them via the unverified
 * getAccessTokenPayload() decode. Kept as-is for behavioral parity during the
 * parallel-run phase — the Zitadel provider uses verified claims only, and
 * Keycloak is the legacy/rollback path.
 */
class KeycloakOidcProvider implements OidcProviderInterface
{
    private object $config;

    public function __construct(object $keycloakConfig)
    {
        $this->config = $keycloakConfig;
    }

    public function name(): string
    {
        return 'keycloak';
    }

    public function oidcClient(): OpenIDConnectClient
    {
        $oidc = new OpenIDConnectClient(
            rtrim($this->config->base_url, '/') . '/realms/' . $this->config->realm,
            $this->config->client_id,
            $this->config->client_secret
        );
        $redirectUri = $this->configuredRedirectUri();
        if ($redirectUri !== '') {
            $oidc->setRedirectURL($redirectUri); // empty → jumbojett derives the current URL per-request
        }
        $oidc->addScope(['openid', 'profile', 'email']);
        return $oidc;
    }

    public function extractRoles(OpenIDConnectClient $oidc): array
    {
        try {
            $payload = $oidc->getAccessTokenPayload();
            $roles = $payload->realm_access->roles ?? [];
            return is_array($roles) ? $roles : [];
        } catch (\Throwable $e) {
            return [];
        }
    }

    public function logoutUrl(?string $idToken, string $postLogout): string
    {
        $url = rtrim($this->config->base_url, '/') . '/realms/' . $this->config->realm
            . '/protocol/openid-connect/logout';
        $params = ['post_logout_redirect_uri' => $postLogout];
        if ($idToken !== null && $idToken !== '') {
            $params['id_token_hint'] = $idToken;
        }
        return $url . '?' . http_build_query($params);
    }

    public function configuredRedirectUri(): string
    {
        return (string) ($this->config->redirect_uri ?? '');
    }
}
