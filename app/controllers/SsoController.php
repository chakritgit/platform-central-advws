<?php

declare(strict_types=1);

use Jumbojett\OpenIDConnectClient;
use Phalcon\Mvc\Controller;

/**
 * Provider-agnostic OIDC single sign-on (Keycloak or Zitadel, selected by
 * OidcProviderFactory — Zitadel wins when fully configured).
 *
 *   GET /sso/login    starts the auth-code flow (redirects to the IdP)
 *   GET /sso/callback completes it: resolves the admin_users row by
 *                     sso_subject → email link → JIT provision, then
 *                     creates the same session('auth') as local login.
 *
 * The local password login is disabled — SSO is the only sign-in path.
 * SSO-only accounts have a NULL password_hash; auth_provider records which
 * IdP the account is linked to ('keycloak' / 'zitadel'; legacy rows say 'sso').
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
        $provider = $this->provider();
        if (!$provider) {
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
            $provider->oidcClient()->authenticate(); // redirects to the IdP
        } catch (\Throwable $e) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }
    }

    public function callbackAction()
    {
        $provider = $this->provider();
        if (!$provider) {
            return $this->response->redirect('/');
        }

        try {
            $oidc = $provider->oidcClient();
            $oidc->authenticate(); // exchanges the code for tokens
        } catch (\Throwable $e) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }

        $claims = $oidc->getVerifiedClaims();
        $sub = isset($claims->sub) ? (string) $claims->sub : '';
        $email = isset($claims->email) ? strtolower(trim((string) $claims->email)) : '';
        $name = isset($claims->name) ? trim((string) $claims->name) : '';
        $emailVerified = $claims->email_verified ?? null;

        // userinfo is needed when the ID token lacks profile claims, or when it
        // says nothing about email verification (the check below requires a
        // definitive answer from at least one source when available).
        $info = null;
        if ($email === '' || $name === '' || $emailVerified === null) {
            try {
                $info = $oidc->requestUserInfo();
                $email = $email !== '' ? $email : strtolower(trim((string) ($info->email ?? '')));
                $name = $name !== '' ? $name : trim((string) ($info->name ?? ''));
                if ($emailVerified === null) {
                    $emailVerified = $info->email_verified ?? null;
                }
            } catch (\Throwable $e) {
                // fall through — the empty-check below reports the failure
            }
        }

        if ($sub === '' || $email === '') {
            $this->flashSession->error($this->locale->t('auth.sso.no_email'));
            return $this->response->redirect('/');
        }

        // An explicitly UNVERIFIED email must never link or provision an
        // account — it would let an attacker adopt someone else's admin_users
        // row by registering a matching unverified address at the IdP.
        // A missing claim is tolerated (legacy IdPs) — only a definitive
        // "false" rejects.
        if ($emailVerified !== null && !filter_var($emailVerified, FILTER_VALIDATE_BOOLEAN)) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }

        $roleKeys = $provider->extractRoles($oidc);
        $role = $this->mapRole($roleKeys);
        if ($role === null) {
            // No known role — with the project authorization check enabled at
            // the IdP this should be unreachable; treating it as an error is
            // the fail-safe (never silently default to a privilege level).
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }

        $user = $this->resolveUser($sub, $email, $name, $role, $provider->name());
        if (!$user) {
            $this->flashSession->error($this->locale->t('auth.sso.failed'));
            return $this->response->redirect('/');
        }

        // Keep the id_token for the IdP end_session redirect on logout.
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
    private function resolveUser(string $sub, string $email, string $name, string $role, string $providerName): ?array
    {
        $user = $this->db->fetchOne(
            "SELECT * FROM admin_users WHERE sso_subject = :sub LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['sub' => $sub]
        );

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
                    "UPDATE admin_users SET sso_subject = :sub, auth_provider = :provider, role = :role WHERE id = :id",
                    ['sub' => $sub, 'provider' => $providerName, 'role' => $role, 'id' => $user['id']]
                );
                $user['sso_subject'] = $sub;
                $user['role'] = $role;
                return $user;
            }

            // JIT provisioning — no password; password form can't sign in.
            $this->db->execute(
                "INSERT INTO admin_users (name, email, role, auth_provider, sso_subject, password_hash, created_at) " .
                "VALUES (:name, :email, :role, :provider, :sub, NULL, NOW())",
                ['name' => $name, 'email' => $email, 'role' => $role, 'provider' => $providerName, 'sub' => $sub]
            );

            return $this->db->fetchOne(
                "SELECT * FROM admin_users WHERE id = :id LIMIT 1",
                Phalcon\Db\Enum::FETCH_ASSOC,
                ['id' => (int) $this->db->lastInsertId()]
            );
        }

        // Known SSO account — propagate role/name changes from the IdP.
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

    /**
     * Provider role keys → admin_users role string. Highest privilege wins
     * when several grants exist; returns null for no/unknown roles, which the
     * caller must treat as an authentication failure — never as a default.
     */
    private function mapRole(array $roleKeys): ?string
    {
        if (in_array('super-admin', $roleKeys, true)) {
            return 'Super Admin';
        }
        if (in_array('admin', $roleKeys, true)) {
            return 'Admin';
        }
        if (in_array('member', $roleKeys, true)) {
            return 'Member';
        }
        return null;
    }

    private function provider(): ?OidcProviderInterface
    {
        return (new OidcProviderFactory($this->config))->provider();
    }
}
