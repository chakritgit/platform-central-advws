<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Mvc\Controller;

/**
 * Dedicated System Admin portal login (Super Admin accounts only).
 *
 * Separate from the regular application login: success stores a `sys_auth`
 * session which is the only credential SysAdminController accepts. The
 * regular `auth` session is also populated so the sysadmin layout's
 * "Back to App" link and the forced change-password flow under /dashboard
 * keep working without a second login.
 */
class SysLoginController extends Controller
{
    use HasLocale;

    public function initialize()
    {
        $this->view->setVar('user', []);
        $this->shareLocaleToView();
    }

    public function indexAction()
    {
        // If already logged in as System Admin, skip the form.
        $auth = $this->session->get('sys_auth');
        if ($auth && !empty($auth['id'])) {
            return $this->response->redirect('/sysadmin');
        }

        $returnUrl = $this->request->getQuery('returnUrl', 'string', '');
        if (!is_string($returnUrl) || !str_starts_with($returnUrl, '/') || str_starts_with($returnUrl, '//')) {
            $returnUrl = '';
        }
        $this->session->set('sys_return_url', $returnUrl);

        $this->view->setVar('title', $this->locale->t('sysadmin.auth.sign_in'));
        $this->view->pick('sysadmin/login');
    }

    public function authenticateAction()
    {
        $email = $this->request->getPost('email', 'string');
        $password = $this->request->getPost('password', 'string');

        // Authenticate against admin_users, but ONLY accept Super Admins.
        $user = $this->db->fetchOne(
            "SELECT id, name, email, role, password_hash, must_change_password, preferred_language " .
            "FROM admin_users WHERE email = :email AND role = 'Super Admin' LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['email' => $email]
        );

        if (!$user || !LoginController::verifyPass($password, $user['password_hash'])) {
            $this->flashSession->error($this->locale->t('sysadmin.auth.invalid_credentials'));
            return $this->response->redirect('/sysadmin/login');
        }

        // Rehash legacy sha256 passwords (and any hash using an outdated
        // algorithm) to bcrypt on successful login.
        if (LoginController::isLegacyHash($user['password_hash']) || password_needs_rehash($user['password_hash'], PASSWORD_BCRYPT)) {
            $this->db->execute(
                "UPDATE admin_users SET password_hash = :password_hash WHERE id = :id",
                ['password_hash' => LoginController::encryptPass($password), 'id' => $user['id']]
            );
        }

        $sessionUser = [
            'id'    => (int) $user['id'],
            'email' => $user['email'],
            'name'  => $user['name'],
            'role'  => $user['role'],
        ];
        $this->session->set('sys_auth', $sessionUser);
        // Also grant the regular app session so /dashboard links inside the
        // sysadmin portal keep working for this user.
        $this->session->set('auth', $sessionUser);

        $this->db->execute("UPDATE admin_users SET last_login_at = NOW() WHERE id = :id", ['id' => $user['id']]);

        // Restore the user's preferred language from their profile, but only
        // if they haven't already chosen one on the login page.
        $prefLang = $user['preferred_language'] ?? null;
        if ($prefLang && $prefLang !== LocaleService::DEFAULT_LANGUAGE && !$this->session->has('active_language')) {
            $this->session->set('active_language', $prefLang);
        }

        // Force password change on first login (or when flagged by admin).
        if ((int) ($user['must_change_password'] ?? 0) === 1) {
            $this->flashSession->warning($this->locale->t('auth.must_change_password_notice'));
            return $this->response->redirect('/dashboard/change-password');
        }

        $returnUrl = $this->session->get('sys_return_url');
        $this->session->remove('sys_return_url');

        return $this->response->redirect($returnUrl ?: '/sysadmin');
    }

    public function logoutAction()
    {
        // Only end the sysadmin session; any app session stays untouched.
        $this->session->remove('sys_auth');
        return $this->response->redirect('/sysadmin/login');
    }

    /**
     * Language switching for the login page (public — no sys_auth required).
     */
    public function setLanguageAction()
    {
        $code = trim($this->request->getPost('language_code', 'string', ''));

        if ($this->locale->isSupported($code)) {
            if ($code === LocaleService::DEFAULT_LANGUAGE) {
                $this->session->remove('active_language');
            } else {
                $this->session->set('active_language', $code);
            }
        }

        return $this->response->redirect('/sysadmin/login');
    }
}
