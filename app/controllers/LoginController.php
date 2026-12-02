<?php

use Phalcon\Mvc\Controller;
use Phalcon\Http\Request;

class LoginController extends Controller
{
    use HasLocale;
    use SendsNginx404;

    public function initialize()
    {
        // Local password authentication is disabled — sign-in is via Keycloak
        // SSO (/sso/login) or the system-admin portal (/sysadmin/login).
        // Only logout remains reachable; everything else returns a generic
        // nginx 404 page. exit() is used because Phalcon 5 cannot stop the
        // action once initialize() has been called.
        if (strtolower($this->dispatcher->getActionName()) !== 'logout') {
            $this->nginxNotFound()->send();
            exit;
        }

        $this->view->setVar('user', []);
        $this->shareLocaleToView();
    }

    public function indexAction()
    {
        // Generate CSRF token
        // $tokenKey = $this->security->getTokenKey();
        // $tokenValue = $this->security->getToken();

        // Store in session
        // $this->session->set('csrfKey', $tokenKey);
        // $this->session->set('csrfValue', $tokenValue);

        $returnUrl = $this->request->getQuery('returnUrl', 'string');
        $this->session->set('returnUrl', $returnUrl);
        $this->view->setVar('returnUrl', $returnUrl);
        $this->view->setVar('keycloakEnabled', (bool) ($this->config->keycloak->enabled ?? false));

        // Pass to view
        // $this->view->setVars([
        //     'csrfKey' => $tokenKey,
        //     'csrfValue' => $tokenValue,
        // ]);
    }

    public function authenticateAction()
    {
        // vd($_SERVER);

        // var_dump($this->request->getPost());
        // die();

        // Validate CSRF token
        // $csrfKey = $this->session->get('csrfKey');
        // $csrfValue = $this->session->get('csrfValue');

        // vd($this->request->getPost());
        // vd($csrfKey);
        // vd($csrfValue);
        // die();

        // if (
        //     $csrfKey !== $this->request->getPost('csrfKey') ||
        //     $csrfValue !== $this->request->getPost('csrfValue')
        // ) {
        //     $this->flashSession->error('Invalid CSRF token');
        //     $this->response->redirect($this->config['loginPath']);
        //     return;
        // }

        // Process login as before
        $email = $this->request->getPost('email', 'string');
        $password = $this->request->getPost('password', 'string');

        $user = $this->db->fetchOne(
            "SELECT * FROM admin_users WHERE email = :email",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['email' => $email]
        );

        if ($user && self::verifyPass($password, $user['password_hash'])) {
            // Rehash legacy sha256 passwords (and any hash using an outdated
            // algorithm) to bcrypt on successful login.
            if (self::isLegacyHash($user['password_hash']) || password_needs_rehash($user['password_hash'], PASSWORD_BCRYPT)) {
                $this->db->execute(
                    "UPDATE admin_users SET password_hash = :password_hash WHERE id = :id",
                    ['password_hash' => self::encryptPass($password), 'id' => $user['id']]
                );
            }
            $this->session->set('auth', [
                'id' => $user['id'],
                'email' => $user['email'],
                'name' => $user['name'],
                'role' => $user['role'],
            ]);

            //Update last_login_at for user
            $this->db->execute("UPDATE admin_users SET last_login_at = NOW() WHERE id = :id", ['id' => $user['id']]);

            // Restore the user's preferred language from their profile, but
            // only if they haven't already chosen one on the login page
            // (which would have set active_language in the session already).
            $prefLang = $user['preferred_language'] ?? null;
            $defaultLang = LocaleService::DEFAULT_LANGUAGE;
            if ($prefLang && $prefLang !== $defaultLang && !$this->session->has('active_language')) {
                $this->session->set('active_language', $prefLang);
            }

            // Force password change on first login (or when flagged by admin).
            if ((int)($user['must_change_password'] ?? 0) === 1) {
                $this->flashSession->warning($this->locale->t('auth.must_change_password_notice'));
                return $this->response->redirect('/dashboard/change-password');
            }

            return $this->response->redirect('/dashboard');
        }

        $this->flashSession->error($this->locale->t('auth.invalid_credentials'));
        return $this->response->redirect($this->config['loginPath']);
    }

    public function setPasswordAction()
    {
        $token = $this->dispatcher->getParam('token', 'string', '');

        if (empty($token)) {
            $this->flashSession->error($this->locale->t('auth.token_missing'));
            $this->response->redirect($this->config['loginPath']);
            return;
        }

        $user = $this->db->fetchOne(
            "SELECT id FROM admin_users WHERE set_password_token = :token LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['token' => $token]
        );

        if (!$user) {
            $this->flashSession->error($this->locale->t('auth.token_invalid'));
            $this->response->redirect($this->config['loginPath']);
            return;
        }

        $this->view->setVar('title', $this->locale->t('auth.set_password'));
        $this->view->setVar('token', $token);
        $this->view->pick('login/set-password');
    }

    public function setPasswordSaveAction()
    {
        $token = $this->dispatcher->getParam('token', 'string', '');
        $password = $this->request->getPost('password', 'string', '');
        $confirmPassword = $this->request->getPost('confirm_password', 'string', '');

        if (empty($token)) {
            $this->flashSession->error($this->locale->t('auth.token_missing'));
            $this->response->redirect($this->config['loginPath']);
            return;
        }

        $user = $this->db->fetchOne(
            "SELECT id, name, email, role FROM admin_users WHERE set_password_token = :token LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['token' => $token]
        );

        if (!$user) {
            $this->flashSession->error($this->locale->t('auth.token_invalid'));
            $this->response->redirect($this->config['loginPath']);
            return;
        }

        if (empty($password) || empty($confirmPassword)) {
            $this->flashSession->error($this->locale->t('auth.password_required'));
            $this->response->redirect('/set-password/' . $token);
            return;
        }

        if ($password !== $confirmPassword) {
            $this->flashSession->error($this->locale->t('auth.password_mismatch'));
            $this->response->redirect('/set-password/' . $token);
            return;
        }

        if (strlen($password) < 8 ||
            !preg_match('/[A-Z]/', $password) ||
            !preg_match('/[a-z]/', $password) ||
            !preg_match('/[0-9]/', $password) ||
            !preg_match('/[^A-Za-z0-9]/', $password)) {
            $this->flashSession->error($this->locale->t('auth.password_weak'));
            $this->response->redirect('/set-password/' . $token);
            return;
        }

        $passwordHash = self::encryptPass($password);

        $this->db->execute(
            "UPDATE admin_users SET password_hash = :password_hash, set_password_token = NULL WHERE id = :id",
            ['password_hash' => $passwordHash, 'id' => $user['id']]
        );

        $this->session->set('auth', [
            'id' => $user['id'],
            'email' => $user['email'],
            'name' => $user['name'],
            'role' => $user['role'],
        ]);

        $this->db->execute("UPDATE admin_users SET last_login_at = NOW() WHERE id = :id", ['id' => $user['id']]);

        $this->flashSession->success($this->locale->t('auth.password_set'));
        $this->response->redirect('/dashboard');
    }

    // public function selectTenantAction()
    // {
    //     $resolver = new TenantResolver($this->db);
    //     $companies = $resolver->findCompaniesForUser((int) $user['id']);

    //     if (count($companies) === 1) {
    //         return $this->response->redirect("/{$companies[0]['slug']}/dashboard");
    //     }

    //     $this->view->setVar('companies', $companies);
    // }

    // public function chooseTenantAction()
    // {
    //     $slug = $this->request->getPost('slug', 'string');
    //     $resolver = new TenantResolver($this->db);
    //     $company = $resolver->resolveBySlug($slug);

    //     if (!$company || !$resolver->userHasAccess((int) $user['id'], (int) $company['id'])) {
    //         $this->flashSession->error('Invalid tenant selection.');
    //         return $this->response->redirect('/select-tenant');
    //     }

    //     return $this->response->redirect("/{$company['slug']}/dashboard");
    // }

    static public function encryptPass($password)
    {
        return password_hash($password, PASSWORD_BCRYPT);
    }

    /**
     * Legacy hashing scheme: sha256(base64(password)). Kept so existing
     * accounts can still log in; their hash is upgraded to bcrypt on success.
     */
    static public function legacyEncryptPass($password)
    {
        return hash("sha256", base64_encode($password));
    }

    static public function isLegacyHash($storedHash): bool
    {
        return is_string($storedHash)
            && strlen($storedHash) === 64
            && ctype_xdigit($storedHash);
    }

    static public function verifyPass($password, $storedHash): bool
    {
        if (empty($storedHash)) {
            return false;
        }
        if (self::isLegacyHash($storedHash)) {
            return hash_equals($storedHash, self::legacyEncryptPass($password));
        }
        return password_verify($password, $storedHash);
    }

    public function logoutAction()
    {
        // SSO sessions sign out of Keycloak too (end_session endpoint).
        $idToken = $this->session->get('sso_id_token');
        $this->session->destroy();

        $kc = $this->config->keycloak ?? null;
        if ($idToken && $kc && ($kc->enabled ?? false)) {
            $postLogout = $this->request->getScheme() . '://'
                . $this->request->getHttpHost() . '/';
            $url = rtrim($kc->base_url, '/') . '/realms/' . $kc->realm
                . '/protocol/openid-connect/logout'
                . '?id_token_hint=' . urlencode($idToken)
                . '&post_logout_redirect_uri=' . urlencode($postLogout);
            return $this->response->redirect($url, true);
        }

        $this->response->redirect('/');
    }


}
