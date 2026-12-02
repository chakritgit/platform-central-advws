<?php

declare(strict_types=1);

use Phalcon\Db\Enum as DbEnum;
use Phalcon\Http\Response;

class TenantController extends TenantBaseController
{
    use SendsNginx404;

    public function initialize(): void
    {
        parent::initialize();
        $this->db = $this->getDI()->get('db');
    }

    /**
     * Catch-all for the retired tenant/company section — every URL under
     * /{tenant_slug} or /{tenant_slug}/{company_slug} returns the
     * nginx-style 404 (except /companies/set-default, which stays live).
     */
    public function notFoundAction()
    {
        return $this->nginxNotFound();
    }

    /**
     * Set the user's default company within the current tenant.
     *
     * Accepts a company_id POST parameter. Validates that the company
     * belongs to the current tenant and that the user has access to it.
     * Responds with JSON for AJAX requests, or redirects back for
     * non-JS fallback.
     */
    public function setDefaultCompanyAction()
    {
        $user = $this->session->get('auth');
        $companyId = (int) $this->request->getPost('company_id', 'int', 0);
        $isAjax = $this->request->isAjax() || $this->request->getPost('ajax', 'int', 0) === 1;

        if ($companyId <= 0) {
            if ($isAjax) {
                return $this->jsonResponse(false, $this->locale->t('flash.company_id_required'));
            }
            $this->flashSession->error($this->locale->t('flash.company_id_required'));
            return $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/');
        }

        $resolver = new TenantResolver($this->db);

        // Verify the company belongs to this tenant and the user has access
        if (!$resolver->userHasCompanyAccess((int) $user['id'], $companyId)) {
            if ($isAjax) {
                return $this->jsonResponse(false, $this->locale->t('flash.company_no_access'));
            }
            $this->flashSession->error($this->locale->t('flash.company_no_access'));
            return $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/');
        }

        $company = $this->db->fetchOne(
            "SELECT id, tenant_id, name, slug, status FROM companies WHERE id = :id LIMIT 1",
            DbEnum::FETCH_ASSOC,
            ['id' => $companyId]
        );

        if (!$company || (int)$company['tenant_id'] !== $this->currentTenantId) {
            if ($isAjax) {
                return $this->jsonResponse(false, $this->locale->t('flash.company_not_found_tenant'));
            }
            $this->flashSession->error($this->locale->t('flash.company_not_found_tenant'));
            return $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/');
        }

        if (($company['status'] ?? '') !== 'active') {
            if ($isAjax) {
                return $this->jsonResponse(false, $this->locale->t('flash.company_suspended_default'));
            }
            $this->flashSession->error($this->locale->t('flash.company_suspended_default'));
            return $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/');
        }

        $this->db->execute(
            "UPDATE admin_users SET default_company_id = :company_id WHERE id = :id",
            ['company_id' => $companyId, 'id' => (int) $user['id']]
        );

        if ($isAjax) {
            return $this->jsonResponse(true, $this->locale->t('flash.default_company_set', ['name' => $company['name']]), [
                'company_id' => $companyId,
                'company_name' => $company['name'],
            ]);
        }

        $this->flashSession->success($this->locale->t('flash.default_company_set', ['name' => $company['name']]));
        return $this->response->redirect($_SERVER['HTTP_REFERER'] ?? '/');
    }

    /**
     * Return a JSON response. Disables the view and sets JSON content type.
     */
    protected function jsonResponse(bool $success, string $message, array $data = []): \Phalcon\Http\Response
    {
        $this->view->disable();
        $this->response->setContentType('application/json', 'UTF-8');
        $this->response->setJsonContent([
            'success' => $success,
            'message' => $message,
            'data' => $data,
        ]);
        return $this->response;
    }
}
