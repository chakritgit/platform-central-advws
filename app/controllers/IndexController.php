<?php

declare(strict_types=1);

use Phalcon\Mvc\Controller;
use Phalcon\Db\Enum as DbEnum;

class IndexController extends Controller
{
    use HasLocale;
    use SendsNginx404;

    /**
     * @var HttpResponse
     */
    protected $response;

    /**
     * @var HttpRequest
     */
    protected $request;

    /**
     * @var ViewManager
     */
    protected $view;
    // Authentication is handled by the active admin_users session flow.

    /**
     * @var ErrorService
     */
    protected $errorService;

    const VERIFY_URL = "https://www.google.com/recaptcha/api/siteverify";
    //This key can be used publicly
    const SITE_KEY = "6Lel73IUAAAAAIhAeKtuzsB6rUL6Ecm2pwNgXRXn";
    //This key must be kept secret
    const SECRET_KEY = "6Lel73IUAAAAAHojmxLfRquLOca0VmuCKNl6dCKU";

    protected $userID;

    public function initialize(): void
    {
        $this->session->start();

        $this->response = $this->di->get('response');
        $this->request = $this->di->get('request');
        $this->view = $this->di->get('view');

        // $this->auth = $this->di->get('auth');
        $this->errorService = $this->di->get('errorService');

        $user = $this->session->get('auth');

        if (!$user) {
            if ($this->dispatcher->getActionName() !== 'index') {
                $this->response->redirect('/sso/login');
                return;
            }
        }
        $this->view->setVar('user', (object) $user);

        // Force password change: if the admin user still has must_change_password
        // set, only allow the change-password actions (and logout). Redirect
        // everything else to the forced change-password page.
        $mustChange = false;
        if ($user && !empty($user['id'])) {
            $row = $this->db->fetchOne(
                "SELECT must_change_password FROM admin_users WHERE id = :id LIMIT 1",
                DbEnum::FETCH_ASSOC,
                ['id' => (int) $user['id']]
            );
            $mustChange = $row && (int)$row['must_change_password'] === 1;
        }
        $this->view->setVar('mustChange', $mustChange);

        if ($mustChange) {
            $action = strtolower($this->dispatcher->getActionName());
            if (!in_array($action, ['changepassword', 'changepasswordsave', 'index'], true)) {
                $this->response->redirect('/change-password')->send();
                exit;
            }
        }

        $this->shareLocaleToView();
    }

    public function indexAction()
    {
        // The landing page is shut down — respond like a bare nginx server.
        return $this->nginxNotFound();
    }

    /**
     * Catch-all for the retired dashboard: every legacy /dashboard and /api
     * URL responds like a bare nginx 404.
     */
    public function notFoundAction()
    {
        return $this->nginxNotFound();
    }

    private function setSidebarContext(): void
    {
        $user = $this->session->get('auth');
        if (!$user) {
            return;
        }

        $resolver = new TenantResolver($this->db);
        $userCompanies = $resolver->findCompaniesForUser((int) $user['id']);
        $this->view->setVar('userCompanies', $userCompanies);

        $defaultCompany = $userCompanies[0] ?? null;
        if ($defaultCompany) {
            $this->view->setVar('currentTenantSlug', $defaultCompany['tenant_slug'] ?? 'default');
            $this->view->setVar('currentTenant', (object) ['name' => $defaultCompany['tenant_name'] ?? 'Default', 'slug' => $defaultCompany['tenant_slug'] ?? 'default']);
            $this->view->setVar('currentCompanySlug', $defaultCompany['slug']);
            $this->view->setVar('currentCompany', (object) $defaultCompany);
            $this->view->setVar('navCompanySlug', $defaultCompany['slug']);
        } else {
            $this->view->setVar('currentTenantSlug', '');
            $this->view->setVar('currentTenant', (object) ['name' => '', 'slug' => '', 'status' => '']);
            $this->view->setVar('currentCompanySlug', '');
            $this->view->setVar('currentCompany', (object) ['name' => '', 'slug' => '', 'status' => '']);
            $this->view->setVar('navCompanySlug', '');
        }

        $uriPath = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?: '/';
        $pathParts = explode('/', trim($uriPath, '/'));
        $this->view->setVar('currentPathSuffix', '/' . implode('/', $pathParts));

        $isCompaniesPage = strpos($uriPath, '/dashboard/companies') !== false;
        $this->view->setVar('isCompaniesPage', $isCompaniesPage);

        $isProfilePage = strpos($uriPath, '/dashboard/profile') !== false;
        $this->view->setVar('isProfilePage', $isProfilePage);
    }

    /**
     * Global language switcher (works on every page, no tenant/company
     * context required). Sets/clears the session active_language and
     * persists the choice to admin_users.preferred_language so it can be
     * restored on subsequent logins.
     */
    public function setLanguageAction()
    {
        $code = trim($this->request->getPost('language_code', 'string', ''));
        $default = LocaleService::DEFAULT_LANGUAGE;

        // 1. UI locale (Layer A): only supported UI languages (th/en)
        //    set/clear the session. Thai (default) clears the key so the
        //    absence-of-session => Thai rule holds.
        if ($this->locale->isSupported($code)) {
            if ($code === $default) {
                $this->session->remove('active_language');
            } else {
                $this->session->set('active_language', $code);
            }
        } elseif ($code !== '') {
            // 2. Entity-content locale (Layer B): a tenant-installed
            //    language that is not a UI language still sets
            //    active_language so TranslationService resolves translated
            //    record values. Install validation is skipped here because
            //    this endpoint has no company context; content languages
            //    are only surfaced in the selector on company-scoped pages
            //    where they are already filtered to active installs.
            $this->session->set('active_language', $code);
        }

        // 3. Persist the choice to the user's record.
        $auth = $this->session->get('auth');
        if ($auth && !empty($auth['id'])) {
            $storeCode = ($code === '' || $code === $default) ? null : $code;
            $this->db->execute(
                "UPDATE admin_users SET preferred_language = :lang WHERE id = :id",
                ['lang' => $storeCode, 'id' => (int) $auth['id']]
            );
        }

        $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/');
    }

    /**
     * Forced password change page — shown when admin_users.must_change_password = 1.
     * The sidebar is hidden by the layout when mustChange is true.
     */
    public function changePasswordAction()
    {
        $this->setSidebarContext();
        $this->view->setVar('title', $this->locale->t('auth.change_password'));
        $this->view->pick('change-password');
    }

    public function changePasswordSaveAction()
    {
        if (!$this->request->isPost()) {
            $this->response->redirect('/change-password');
            return;
        }

        $newPassword = $this->request->getPost('new_password', 'string', '');
        $confirmPassword = $this->request->getPost('confirm_password', 'string', '');
        $auth = $this->session->get('auth');

        if (empty($newPassword) || empty($confirmPassword)) {
            $this->flashSession->error($this->locale->t('auth.password_required'));
            $this->response->redirect('/change-password');
            return;
        }

        if ($newPassword !== $confirmPassword) {
            $this->flashSession->error($this->locale->t('auth.password_mismatch'));
            $this->response->redirect('/change-password');
            return;
        }

        if (strlen($newPassword) < 8 ||
            !preg_match('/[A-Z]/', $newPassword) ||
            !preg_match('/[a-z]/', $newPassword) ||
            !preg_match('/[0-9]/', $newPassword) ||
            !preg_match('/[^A-Za-z0-9]/', $newPassword)) {
            $this->flashSession->error($this->locale->t('auth.password_weak'));
            $this->response->redirect('/change-password');
            return;
        }

        $passwordHash = LoginController::encryptPass($newPassword);

        $success = $this->db->execute(
            "UPDATE admin_users SET password_hash = :password_hash, must_change_password = 0 WHERE id = :id",
            [
                'password_hash' => $passwordHash,
                'id' => (int) $auth['id'],
            ]
        );

        if ($success) {
            $this->flashSession->success($this->locale->t('auth.password_set'));
            // After changing the password, send the user to their default tenant dashboard.
            $resolver = new TenantResolver($this->db);
            $tenant = $resolver->findDefaultTenantForUser((int) $auth['id']);
            if ($tenant && !empty($tenant['slug'])) {
                $this->response->redirect('/' . $tenant['slug']);
            } else {
                $this->response->redirect('/');
            }
        } else {
            $this->flashSession->error($this->locale->t('flash.password_update_failed'));
            $this->response->redirect('/change-password');
        }
    }

}
