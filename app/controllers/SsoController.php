<?php

declare(strict_types=1);

use Jumbojett\OpenIDConnectClient;
use Phalcon\Mvc\Controller;

/**
 * Phase 3 — OIDC single sign-on via Keycloak (realm `advws`).
 *
 *   GET /sso/login    starts the auth-code flow (redirects to Keycloak)
 *   GET /sso/callback completes it: resolves the admin_users row by
 *                     sso_subject → email link → JIT provision, then
 *                     creates the same session('auth') as local login.
 *
 * The local password login is disabled — SSO is the only sign-in path.
 * SSO-only accounts have a NULL password_hash and auth_provider='sso'.
 */
class SsoController extends Controller
{
    use HasLocale;

    public function initialize()
    {
        $this->view->setVar('user', []);
        $this->shareLocaleToView();
    }

    public function loginAction()
    {
        if (!$this->keycloakEnabled()) {
            return $this->response->redirect('/');
        }

        // Preserve the post-login destination the same way the old login
        // page did (?returnUrl=) so deep links keep working through SSO.
        // Header links send it base64-encoded; decode when it is.
        $returnUrl = $this->request->getQuery('returnUrl', 'string');
        if ($returnUrl) {
            $decoded = base64_decode($returnUrl, true);
            if ($decoded !== false && preg_match('#^https?://#', $decoded)) {
                $returnUrl = $decoded;
            }
            $this->session->set('returnUrl', $returnUrl);
        }

        try {
            $this->oidcClient()->authenticate(); // redirects to Keycloak
        } catch (\Throwable $e) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }
    }

    public function callbackAction()
    {
        if (!$this->keycloakEnabled()) {
            return $this->response->redirect('/');
        }

        try {
            $oidc = $this->oidcClient();
            $oidc->authenticate(); // exchanges the code for tokens
        } catch (\Throwable $e) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }

        $claims = $oidc->getVerifiedClaims();
        $sub = isset($claims->sub) ? (string) $claims->sub : '';
        $email = isset($claims->email) ? strtolower(trim((string) $claims->email)) : '';
        $name = isset($claims->name) ? trim((string) $claims->name) : '';

        if ($email === '' || $name === '') {
            try {
                $info = $oidc->requestUserInfo();
                $email = $email !== '' ? $email : strtolower(trim((string) ($info->email ?? '')));
                $name = $name !== '' ? $name : trim((string) ($info->name ?? ''));
            } catch (\Throwable $e) {
                // fall through — the empty-check below reports the failure
            }
        }

        if ($sub === '' || $email === '') {
            $this->flashSession->error($this->locale->t('auth.sso.no_email'));
            return $this->response->redirect('/');
        }

        $realmRoles = $this->realmRoles($oidc);
        $user = $this->resolveUser($sub, $email, $name, $realmRoles);
        if (!$user) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }

        // Keep the id_token for the Keycloak end_session redirect on logout.
        $this->session->set('sso_id_token', $oidc->getIdToken());
        $this->session->set('auth', [
            'id'    => $user['id'],
            'email' => $user['email'],
            'name'  => $user['name'],
            'role'  => $user['role'],
        ]);
        $this->db->execute("UPDATE admin_users SET last_login_at = NOW() WHERE id = :id", ['id' => $user['id']]);

        $prefLang = $user['preferred_language'] ?? null;
        $defaultLang = LocaleService::DEFAULT_LANGUAGE;
        if ($prefLang && $prefLang !== $defaultLang && !$this->session->has('active_language')) {
            $this->session->set('active_language', $prefLang);
        }

        return $this->response->redirect($this->session->get('returnUrl') ?: '/dashboard');
    }

    /**
     * sso_subject match → email link → JIT provision. Returns the
     * admin_users row on success.
     */
    private function resolveUser(string $sub, string $email, string $name, array $realmRoles): ?array
    {
        $user = $this->db->fetchOne(
            "SELECT * FROM admin_users WHERE sso_subject = :sub LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['sub' => $sub]
        );

        $role = $this->mapRole($realmRoles);
        $name = $name !== '' ? $name : strtok($email, '@');

        if (!$user) {
            // Existing local account with the same email → link it.
            $user = $this->db->fetchOne(
                "SELECT * FROM admin_users WHERE email = :email LIMIT 1",
                Phalcon\Db\Enum::FETCH_ASSOC,
                ['email' => $email]
            );
            if ($user) {
                $this->db->execute(
                    "UPDATE admin_users SET sso_subject = :sub, auth_provider = 'sso', role = :role WHERE id = :id",
                    ['sub' => $sub, 'role' => $role, 'id' => $user['id']]
                );
                $user['sso_subject'] = $sub;
                $user['role'] = $role;
                return $user;
            }

            // JIT provisioning — no password; password form can't sign in.
            $this->db->execute(
                "INSERT INTO admin_users (name, email, role, auth_provider, sso_subject, password_hash, created_at) " .
                "VALUES (:name, :email, :role, 'sso', :sub, NULL, NOW())",
                ['name' => $name, 'email' => $email, 'role' => $role, 'sub' => $sub]
            );

            return $this->db->fetchOne(
                "SELECT * FROM admin_users WHERE id = :id LIMIT 1",
                Phalcon\Db\Enum::FETCH_ASSOC,
                ['id' => (int) $this->db->lastInsertId()]
            );
        }

        // Known SSO account — propagate role/name changes from Keycloak.
        if ($user['role'] !== $role || $user['name'] !== $name) {
            $this->db->execute(
                "UPDATE admin_users SET role = :role, name = :name WHERE id = :id",
                ['role' => $role, 'name' => $name, 'id' => $user['id']]
            );
            $user['role'] = $role;
            $user['name'] = $name;
        }

        return $user;
    }

    private function realmRoles(OpenIDConnectClient $oidc): array
    {
        try {
            $payload = $oidc->getAccessTokenPayload();
            $roles = $payload->realm_access->roles ?? [];
            return is_array($roles) ? $roles : [];
        } catch (\Throwable $e) {
            return [];
        }
    }

    private function mapRole(array $realmRoles): string
    {
        if (in_array('super-admin', $realmRoles, true)) {
            return 'Super Admin';
        }
        if (in_array('admin', $realmRoles, true)) {
            return 'Admin';
        }
        return 'Member';
    }

    private function keycloakEnabled(): bool
    {
        return (bool) ($this->config->keycloak->enabled ?? false);
    }

    private function oidcClient(): OpenIDConnectClient
    {
        $kc = $this->config->keycloak;
        $oidc = new OpenIDConnectClient(
            rtrim($kc->base_url, '/') . '/realms/' . $kc->realm,
            $kc->client_id,
            $kc->client_secret
        );
        $oidc->setRedirectURL($this->redirectUri());
        $oidc->addScope(['openid', 'profile', 'email']);
        return $oidc;
    }

    private function redirectUri(): string
    {
        $uri = (string) ($this->config->keycloak->redirect_uri ?? '');
        if ($uri !== '') {
            return $uri;
        }
        return $this->request->getScheme() . '://' . $this->request->getHttpHost() . '/sso/callback';
    }
}
