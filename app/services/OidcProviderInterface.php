<?php

declare(strict_types=1);

use Jumbojett\OpenIDConnectClient;

/**
 * Provider abstraction for OIDC single sign-on (Keycloak / Zitadel).
 *
 * Implementations encapsulate everything provider-specific so SsoController
 * stays agnostic: client construction, role extraction (the claim shapes
 * differ completely), and the end-session logout URL.
 */
interface OidcProviderInterface
{
    /** Stored in admin_users.auth_provider — 'keycloak' or 'zitadel'. */
    public function name(): string;

    /** Configured client for the authorize/code-exchange flow. */
    public function oidcClient(): OpenIDConnectClient;

    /**
     * Provider-specific role keys extracted from VERIFIED sources only
     * (the signature-verified ID token or a server-to-server userinfo call —
     * never the unverified access-token payload). Keys are the lowercase
     * provider-native form, e.g. ['super-admin', 'member'].
     */
    public function extractRoles(OpenIDConnectClient $oidc): array;

    /**
     * End-session URL that signs the user out of the IdP and returns them
     * to $postLogout. $idToken is nullable: local/expired sessions have none,
     * and end_session must still be reachable without id_token_hint.
     */
    public function logoutUrl(?string $idToken, string $postLogout): string;

    /** Redirect URI registered at the IdP, or '' to derive it per-request. */
    public function configuredRedirectUri(): string;
}
