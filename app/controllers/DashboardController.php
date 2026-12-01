<?php

use Phalcon\Http\Response;
use Phalcon\Db\Enum as DbEnum;


class DashboardController extends TenantBaseController
{

    public function initialize(): void
    {
        parent::initialize();
        $this->db = $this->getDI()->get('db');
    }

    public function companiesDashboardAction()
    {
        $this->view->setVar('title', $this->locale->t('dashboard.company_dashboard.title'));
        $this->view->pick('dashboard/companies-dashboard');
    }

    public function settingsAction()
    {
        $this->view->setVar('title', $this->locale->t('settings.system.title'));
        $this->view->pick('dashboard/settings/index');
    }

    /**
     * Help Center — Super Admin operational hub.
     * Route: GET /{tenant_slug}/{company_slug}/dashboard/help-center
     *
     * Gated to the 'Super Admin' role via isSuperAdmin(). The page is
     * read-only and shows platform-wide status counts plus curated links
     * to the operational documentation in resource/mdSource.
     */
    public function helpCenterAction()
    {
        // 1. Role guard — Super Admin only.
        if (!$this->isSuperAdmin()) {
            $this->flashSession->error($this->locale->t('flash.super_admin_only_help_center'));
            $this->response->redirect($this->tenantUrl('/dashboard'));
            return;
        }

        // 2. View variables.
        $this->view->setVar('title', $this->locale->t('help_center.title'));
        $this->view->setVar('isSuperAdmin', true);

        $this->view->pick('dashboard/help-center');
    }

    /**
     * Custom Attributes
     */
    public function customAttributesAction()
    {
        $this->view->setVar('title', $this->locale->t('settings.custom_attributes.title'));

        $entityFilter = $this->request->getQuery('entity', 'string', '');
        $this->view->setVar('entityFilter', $entityFilter);

        $sql = "SELECT id, name, attribute_entity, field_type, is_required, show_in_list, show_in_dashboard FROM custom_attributes WHERE company_id = :company_id";
        $params = ['company_id' => $this->currentCompanyId];

        if (in_array($entityFilter, ['companies'], true)) {
            $sql .= " AND attribute_entity = :entity";
            $params['entity'] = $entityFilter;
        }

        $sql .= " ORDER BY name ASC";

        $attributes = $this->db->fetchAll($sql, Phalcon\Db\Enum::FETCH_ASSOC, $params);

        $this->view->setVar('attributes', $attributes);
        $this->view->pick('dashboard/settings/custom-attributes');
    }

    public function customAttributesCreateAction()
    {
        $this->view->setVar('title', $this->locale->t('settings.custom_attributes.new.title'));
        $this->view->setVar('mode', 'create');
        $this->view->pick('dashboard/settings/custom-attributes-action');
    }

    public function customAttributesStoreAction()
    {
        $name = trim($this->request->getPost('name', 'string', ''));
        $attributeEntity = $this->request->getPost('attribute_entity', 'string', '');
        $fieldType = $this->request->getPost('field_type', 'string', 'text');
        $isRequired = $this->request->getPost('is_required', 'int', 0);
        $showInList = $this->request->getPost('show_in_list', 'int', 0);
        $showInDashboard = $this->request->getPost('show_in_dashboard', 'int', 0);

        $dropdownOptionsRaw = $this->request->getPost('dropdown_options', null, '[]');
        $dropdownChoice = json_decode($dropdownOptionsRaw, true);
        if (!is_array($dropdownChoice)) {
            $dropdownChoice = [];
        }
        $dropdownChoice = array_values(array_filter(array_map('trim', $dropdownChoice)));

        if (empty($name) || empty($attributeEntity)) {
            $this->flashSession->error($this->locale->t('flash.attribute_required'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/custom-attributes/create'));
            return;
        }

        $this->db->execute(
            "INSERT INTO custom_attributes (company_id, name, attribute_entity, field_type, is_required, show_in_list, show_in_dashboard, dropdown_choice) VALUES (:company_id, :name, :attribute_entity, :field_type, :is_required, :show_in_list, :show_in_dashboard, :dropdown_choice)",
            [
                'company_id' => $this->currentCompanyId,
                'name' => $name,
                'attribute_entity' => $attributeEntity,
                'field_type' => $fieldType,
                'is_required' => $isRequired ? 1 : 0,
                'show_in_list' => $showInList ? 1 : 0,
                'show_in_dashboard' => $showInDashboard ? 1 : 0,
                'dropdown_choice' => json_encode($dropdownChoice)
            ]
        );

        $this->flashSession->success($this->locale->t('flash.attribute_created'));
        $this->response->redirect($this->tenantUrl('/dashboard/settings/custom-attributes'));
    }

    public function customAttributesEditAction()
    {
        $id = (int)$this->dispatcher->getParam('id');

        $attribute = $this->db->fetchOne(
            "SELECT id, name, attribute_entity, field_type, is_required, show_in_list, show_in_dashboard, dropdown_choice FROM custom_attributes WHERE id = :id AND company_id = :company_id LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['id' => $id, 'company_id' => $this->currentCompanyId]
        );

        if (!$attribute) {
            $this->flashSession->error($this->locale->t('flash.attribute_not_found'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/custom-attributes'));
            return;
        }

        $this->view->setVar('title', $this->locale->t('settings.custom_attributes.edit.title'));
        $this->view->setVar('mode', 'edit');
        $this->view->setVar('attribute', $attribute);
        $this->view->pick('dashboard/settings/custom-attributes-action');
    }

    public function customAttributesUpdateAction()
    {
        $id = (int)$this->dispatcher->getParam('id');
        $name = trim($this->request->getPost('name', 'string', ''));
        $attributeEntity = $this->request->getPost('attribute_entity', 'string', '');
        $fieldType = $this->request->getPost('field_type', 'string', 'text');
        $isRequired = $this->request->getPost('is_required', 'int', 0);
        $showInList = $this->request->getPost('show_in_list', 'int', 0);
        $showInDashboard = $this->request->getPost('show_in_dashboard', 'int', 0);

        $dropdownOptionsRaw = $this->request->getPost('dropdown_options', null, '[]');
        $dropdownChoice = json_decode($dropdownOptionsRaw, true);
        if (!is_array($dropdownChoice)) {
            $dropdownChoice = [];
        }
        $dropdownChoice = array_values(array_filter(array_map('trim', $dropdownChoice)));

        if (empty($name) || empty($attributeEntity)) {
            $this->flashSession->error($this->locale->t('flash.attribute_required'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/custom-attributes/edit/' . $id));
            return;
        }

        $this->db->execute(
            "UPDATE custom_attributes SET name = :name, attribute_entity = :attribute_entity, field_type = :field_type, is_required = :is_required, show_in_list = :show_in_list, show_in_dashboard = :show_in_dashboard, dropdown_choice = :dropdown_choice WHERE id = :id AND company_id = :company_id",
            [
                'id' => $id,
                'company_id' => $this->currentCompanyId,
                'name' => $name,
                'attribute_entity' => $attributeEntity,
                'field_type' => $fieldType,
                'is_required' => $isRequired ? 1 : 0,
                'show_in_list' => $showInList ? 1 : 0,
                'show_in_dashboard' => $showInDashboard ? 1 : 0,
                'dropdown_choice' => json_encode($dropdownChoice)
            ]
        );

        $this->flashSession->success($this->locale->t('flash.attribute_updated'));
        $this->response->redirect($this->tenantUrl('/dashboard/settings/custom-attributes'));
    }

    public function customAttributesDeleteAction()
    {
        $id = (int)$this->dispatcher->getParam('id');

        $this->db->execute(
            "DELETE FROM custom_attributes WHERE id = :id AND company_id = :company_id",
            ['id' => $id, 'company_id' => $this->currentCompanyId]
        );

        $this->flashSession->success($this->locale->t('flash.attribute_deleted'));
        $this->response->redirect($this->tenantUrl('/dashboard/settings/custom-attributes'));
    }

    /**
     * Admin Users
     */
    private function isSuperAdmin(): bool
    {
        $user = $this->session->get('auth');
        return ($user['role'] ?? '') === 'Super Admin';
    }

    public function adminUsersAction()
    {
        $this->view->setVar('title', $this->locale->t('settings.admin_users.title'));

        $adminUsers = $this->db->fetchAll(
            "SELECT id, name, email, role, created_at FROM admin_users ORDER BY name ASC, email ASC",
            Phalcon\Db\Enum::FETCH_ASSOC
        );

        $userIds = array_column($adminUsers, 'id');
        $companyMappings = [];
        if (!empty($userIds)) {
            $placeholders = implode(',', array_fill(0, count($userIds), '?'));
            $rows = $this->db->fetchAll(
                "SELECT cum.admin_user_id, c.id AS company_id, c.name AS company_name " .
                "FROM company_user_map cum " .
                "JOIN companies c ON c.id = cum.company_id " .
                "WHERE cum.admin_user_id IN (" . $placeholders . ") " .
                "ORDER BY c.name ASC",
                Phalcon\Db\Enum::FETCH_ASSOC,
                $userIds
            );
            foreach ($rows as $row) {
                $companyMappings[(int)$row['admin_user_id']][] = [
                    'id' => (int)$row['company_id'],
                    'name' => $row['company_name']
                ];
            }
        }

        foreach ($adminUsers as &$user) {
            $user['companies'] = $companyMappings[(int)$user['id']] ?? [];
            $user['created_at_display'] = !empty($user['created_at'])
                ? date('M j, Y', strtotime($user['created_at']))
                : '-';
        }
        unset($user);

        $this->view->setVar('adminUsers', $adminUsers);
        $this->view->setVar('isSuperAdmin', $this->isSuperAdmin());
        $this->view->pick('dashboard/settings/admin-users-list');
    }

    public function adminUsersCreateAction()
    {
        if (!$this->isSuperAdmin()) {
            $this->flashSession->error($this->locale->t('flash.super_admin_only_create_admin'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        $companies = $this->db->fetchAll(
            "SELECT id, name FROM companies ORDER BY name ASC",
            Phalcon\Db\Enum::FETCH_ASSOC
        );

        $this->view->setVar('title', $this->locale->t('settings.admin_users.new.title'));
        $this->view->setVar('mode', 'create');
        $this->view->setVar('companies', $companies);
        $this->view->setVar('selectedCompanyIds', []);
        $this->view->pick('dashboard/settings/admin-users-action');
    }

    public function adminUsersStoreAction()
    {
        if (!$this->isSuperAdmin()) {
            $this->flashSession->error($this->locale->t('flash.super_admin_only_create_admin'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        $name = trim($this->request->getPost('name', 'string', ''));
        $email = trim($this->request->getPost('email', 'string', ''));
        $role = $this->request->getPost('role', 'string', '');
        $companyIds = $this->request->getPost('company_ids', null, []);
        if (!is_array($companyIds)) {
            $companyIds = [];
        }
        $companyIds = array_filter(array_map('intval', $companyIds));

        if (empty($name) || empty($email) || empty($role)) {
            $this->flashSession->error($this->locale->t('flash.admin_user_required'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users/create'));
            return;
        }

        if (!in_array($role, ['Super Admin', 'Admin', 'Member'], true)) {
            $this->flashSession->error($this->locale->t('flash.admin_user_invalid_role'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users/create'));
            return;
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['email' => $email]
        );
        if ($existing) {
            $this->flashSession->error($this->locale->t('flash.admin_user_duplicate'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users/create'));
            return;
        }

        // Set the initial password to "password" and flag the account so the
        // user is forced to choose a new password on first login (see
        // LoginController::authenticateAction and IndexController::changePasswordAction).
        $passwordHash = LoginController::encryptPass('password');

        $this->db->execute(
            "INSERT INTO admin_users (name, email, password_hash, role, must_change_password, created_at) VALUES (:name, :email, :password_hash, :role, 1, NOW())",
            [
                'name' => $name,
                'email' => $email,
                'password_hash' => $passwordHash,
                'role' => $role,
            ]
        );

        $newUserId = (int)$this->db->lastInsertId();

        // Map the new admin user to the current tenant so tenant-scoped login
        // (TenantResolver::userHasTenantAccess) succeeds. Role is always
        // tenant_admin here.
        // INSERT IGNORE guards against the rare case of a pre-existing mapping row.
        $this->db->execute(
            "INSERT IGNORE INTO tenant_user_map (admin_user_id, tenant_id, role, created_at)
             VALUES (:admin_user_id, :tenant_id, 'tenant_admin', NOW())",
            [
                'admin_user_id' => $newUserId,
                'tenant_id'     => $this->currentTenantId,
            ]
        );

        foreach ($companyIds as $companyId) {
            $this->db->execute(
                "INSERT INTO company_user_map (admin_user_id, company_id, role) VALUES (:admin_user_id, :company_id, :role)",
                [
                    'admin_user_id' => $newUserId,
                    'company_id' => $companyId,
                    'role' => $role
                ]
            );
        }

        $this->flashSession->success($this->locale->t('flash.admin_user_created_default_password'));

        $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
    }

    public function adminUsersEditAction()
    {
        if (!$this->isSuperAdmin()) {
            $this->flashSession->error($this->locale->t('flash.super_admin_only_edit_admin'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        $id = (int)$this->dispatcher->getParam('id');

        $adminUser = $this->db->fetchOne(
            "SELECT id, name, email, role FROM admin_users WHERE id = :id LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['id' => $id]
        );

        if (!$adminUser) {
            $this->flashSession->error($this->locale->t('flash.admin_user_not_found'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        $companies = $this->db->fetchAll(
            "SELECT id, name FROM companies ORDER BY name ASC",
            Phalcon\Db\Enum::FETCH_ASSOC
        );

        $selectedCompanyIds = [];
        $mappings = $this->db->fetchAll(
            "SELECT company_id FROM company_user_map WHERE admin_user_id = :admin_user_id",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['admin_user_id' => $id]
        );
        foreach ($mappings as $mapping) {
            $selectedCompanyIds[] = (int)$mapping['company_id'];
        }

        $this->view->setVar('title', $this->locale->t('settings.admin_users.edit.title'));
        $this->view->setVar('mode', 'edit');
        $this->view->setVar('adminUser', $adminUser);
        $this->view->setVar('companies', $companies);
        $this->view->setVar('selectedCompanyIds', $selectedCompanyIds);
        $this->view->pick('dashboard/settings/admin-users-action');
    }

    public function adminUsersUpdateAction()
    {
        if (!$this->isSuperAdmin()) {
            $this->flashSession->error($this->locale->t('flash.super_admin_only_update_admin'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        $id = (int)$this->dispatcher->getParam('id');

        $name = trim($this->request->getPost('name', 'string', ''));
        $email = trim($this->request->getPost('email', 'string', ''));
        $role = $this->request->getPost('role', 'string', '');
        $companyIds = $this->request->getPost('company_ids', null, []);
        if (!is_array($companyIds)) {
            $companyIds = [];
        }
        $companyIds = array_filter(array_map('intval', $companyIds));

        if (empty($name) || empty($email) || empty($role)) {
            $this->flashSession->error($this->locale->t('flash.admin_user_required'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users/edit/' . $id));
            return;
        }

        if (!in_array($role, ['Super Admin', 'Admin', 'Member'], true)) {
            $this->flashSession->error($this->locale->t('flash.admin_user_invalid_role'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users/edit/' . $id));
            return;
        }

        $existing = $this->db->fetchOne(
            "SELECT id FROM admin_users WHERE email = :email AND id != :id LIMIT 1",
            Phalcon\Db\Enum::FETCH_ASSOC,
            ['email' => $email, 'id' => $id]
        );
        if ($existing) {
            $this->flashSession->error($this->locale->t('flash.admin_user_duplicate'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users/edit/' . $id));
            return;
        }

        $this->db->execute(
            "UPDATE admin_users SET name = :name, email = :email, role = :role WHERE id = :id",
            [
                'id' => $id,
                'name' => $name,
                'email' => $email,
                'role' => $role
            ]
        );

        $this->db->execute(
            "DELETE FROM company_user_map WHERE admin_user_id = :admin_user_id",
            ['admin_user_id' => $id]
        );

        foreach ($companyIds as $companyId) {
            $this->db->execute(
                "INSERT INTO company_user_map (admin_user_id, company_id, role) VALUES (:admin_user_id, :company_id, :role)",
                [
                    'admin_user_id' => $id,
                    'company_id' => $companyId,
                    'role' => $role
                ]
            );
        }

        // Keep the tenant mapping in sync: ensure the user is mapped to the
        // current tenant as a tenant_admin (idempotent upsert).
        $this->db->execute(
            "INSERT INTO tenant_user_map (admin_user_id, tenant_id, role, created_at)
             VALUES (:admin_user_id, :tenant_id, 'tenant_admin', NOW())
             ON DUPLICATE KEY UPDATE role = 'tenant_admin'",
            [
                'admin_user_id' => $id,
                'tenant_id'     => $this->currentTenantId,
            ]
        );

        $this->flashSession->success($this->locale->t('flash.admin_user_updated'));
        $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
    }

    public function adminUsersDeleteAction()
    {
        if (!$this->isSuperAdmin()) {
            $this->flashSession->error($this->locale->t('flash.super_admin_only_delete_admin'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        $id = (int)$this->dispatcher->getParam('id');

        $auth = $this->session->get('auth');
        if ((int)$auth['id'] === $id) {
            $this->flashSession->error($this->locale->t('flash.admin_user_self_delete'));
            $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
            return;
        }

        // Remove the tenant and company mappings before deleting the admin
        // user so no orphaned tenant_user_map / company_user_map rows remain.
        $this->db->execute(
            "DELETE FROM tenant_user_map WHERE admin_user_id = :admin_user_id",
            ['admin_user_id' => $id]
        );

        $this->db->execute(
            "DELETE FROM company_user_map WHERE admin_user_id = :admin_user_id",
            ['admin_user_id' => $id]
        );

        $this->db->execute(
            "DELETE FROM admin_users WHERE id = :id",
            ['id' => $id]
        );

        $this->flashSession->success($this->locale->t('flash.admin_user_deleted'));
        $this->response->redirect($this->tenantUrl('/dashboard/settings/admin-users'));
    }

}
