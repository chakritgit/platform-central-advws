<?php

declare(strict_types=1);

/**
 * Picks the active SSO provider. Zitadel wins when enabled — but ONLY if its
 * configuration is complete; a half-configured Zitadel must not silently
 * disable all SSO, it falls back to Keycloak (the rollback path). Returns
 * null when neither provider is usable (SSO off).
 */
class OidcProviderFactory
{
    private object $config;

    public function __construct(object $config)
    {
        $this->config = $config;
    }

    public function provider(): ?OidcProviderInterface
    {
        $zitadel = $this->config->zitadel ?? null;
        if (
            $zitadel
            && ($zitadel->enabled ?? false)
            && (string) ($zitadel->domain ?? '') !== ''
            && (string) ($zitadel->client_id ?? '') !== ''
            && (string) ($zitadel->client_secret ?? '') !== ''
        ) {
            return new ZitadelOidcProvider($zitadel);
        }

        $keycloak = $this->config->keycloak ?? null;
        if ($keycloak && ($keycloak->enabled ?? false)) {
            return new KeycloakOidcProvider($keycloak);
        }

        return null;
    }
}
