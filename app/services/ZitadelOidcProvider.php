<?php

declare(strict_types=1);

use Jumbojett\OpenIDConnectClient;

/**
 * Zitadel implementation — issuer is the instance domain itself (no realm
 * path). Roles are read ONLY from verified sources per decision D5:
 *
 *   1. the signature-verified ID token (getVerifiedClaims), project-scoped
 *      role claim first, generic project claim as fallback;
 *   2. the server-to-server userinfo response as a secondary source.
 *
 * jumbojett's getAccessTokenPayload() is NEVER used: it base64-decodes
 * without verifying the signature, and the provisioned Zitadel access token
 * is opaque anyway. Role claims require the Console settings "Return user
 * roles during authentication" + "User roles inside ID Token" — both enabled
 * by provision.sh.
 */
class ZitadelOidcProvider implements OidcProviderInterface
{
    private object $config;

    public function __construct(object $zitadelConfig)
    {
        $this->config = $zitadelConfig;
    }

    public function name(): string
    {
        return 'zitadel';
    }

    public function oidcClient(): OpenIDConnectClient
    {
        $oidc = new OpenIDConnectClient(
            rtrim($this->config->domain, '/'),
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
        $projectId = (string) ($this->config->project_id ?? '');
        $claimKeys = [
            $projectId !== '' ? "urn:zitadel:iam:org:project:{$projectId}:roles" : null,
            'urn:zitadel:iam:org:project:roles',
        ];

        $sources = [];
        try {
            $claims = $oidc->getVerifiedClaims();
            if (is_object($claims)) {
                $sources[] = $claims;
            }
        } catch (\Throwable $e) {
            return []; // ID token failed verification — authenticate() must fail, not default
        }

        try {
            $info = $oidc->requestUserInfo();
            if (is_object($info)) {
                $sources[] = $info;
            }
        } catch (\Throwable $e) {
            // userinfo is best-effort; the ID token is the primary source
        }

        foreach ($sources as $source) {
            foreach ($claimKeys as $key) {
                if ($key === null) {
                    continue;
                }
                $roles = $source->{$key} ?? null;
                if (is_object($roles) && !empty((array) $roles)) {
                    return array_keys((array) $roles);
                }
            }
        }
        return [];
    }

    public function logoutUrl(?string $idToken, string $postLogout): string
    {
        $url = rtrim($this->config->domain, '/') . '/oidc/v1/end_session';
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
