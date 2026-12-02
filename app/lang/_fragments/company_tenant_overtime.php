<?php

// Fragment: Company, Tenant, and Profile view strings.
// Covers dashboard/companies.volt, companies-action.volt, companies-dashboard.volt,
// select-company.volt, tenant-dashboard.volt, tenant-companies.volt, tenant-billing.volt,
// profile.volt.
// Also includes related flash messages and view titles.
// Thai is the default UI language; English is the fallback.

return [
    // ---- company list (companies.volt) ----
    'company.list.subtitle'        => ['en' => 'View and manage your organizations.', 'th' => 'ดูและจัดการองค์กรของคุณ'],
    'company.list.new'             => ['en' => 'New Company', 'th' => 'เพิ่มบริษัท'],
    'company.list.search_placeholder' => ['en' => 'Search companies...', 'th' => 'ค้นหาบริษัท...'],
    'company.list.slug'            => ['en' => 'Slug', 'th' => 'Slug'],
    'company.list.no_companies'    => ['en' => 'No companies yet', 'th' => 'ยังไม่มีบริษัท'],
    'company.list.no_companies_hint' => ['en' => 'Get started by adding your first company.', 'th' => 'เริ่มต้นโดยเพิ่มบริษัทแรกของคุณ'],
    'company.list.add'             => ['en' => 'Add Company', 'th' => 'เพิ่มบริษัท'],
    'company.list.confirm_delete'  => ['en' => 'Are you sure you want to delete this company?', 'th' => 'คุณแน่ใจหรือไม่ว่าต้องการลบบริษัทนี้?'],

    // ---- tenant list (dashboard/tenants.volt) ----
    'nav.tenants'                      => ['en' => 'Tenants', 'th' => 'ผู้เช่า'],
    'tenant.list.title'                => ['en' => 'Tenants', 'th' => 'ผู้เช่า'],
    'tenant.list.subtitle'             => ['en' => 'View and manage platform tenants.', 'th' => 'ดูและจัดการผู้เช่าของแพลตฟอร์ม'],
    'tenant.list.new'                  => ['en' => 'New Tenant', 'th' => 'ผู้เช่าใหม่'],
    'tenant.list.add'                  => ['en' => 'Add Tenant', 'th' => 'เพิ่มผู้เช่า'],
    'tenant.list.search_placeholder'   => ['en' => 'Search tenants...', 'th' => 'ค้นหาผู้เช่า...'],
    'tenant.list.no_tenants'           => ['en' => 'No tenants yet', 'th' => 'ยังไม่มีผู้เช่า'],
    'tenant.list.no_tenants_hint'      => ['en' => 'Get started by adding your first tenant.', 'th' => 'เริ่มต้นโดยเพิ่มผู้เช่ารายแรกของคุณ'],
    'tenant.list.plan'                 => ['en' => 'Plan', 'th' => 'แผน'],
    'tenant.list.companies'            => ['en' => 'Companies', 'th' => 'บริษัท'],
    'tenant.list.users'                => ['en' => 'Users', 'th' => 'ผู้ใช้'],
    'tenant.list.systems'              => ['en' => 'Linked Systems', 'th' => 'ระบบที่เชื่อม'],
    'tenant.list.manage'               => ['en' => 'Manage', 'th' => 'จัดการ'],

    // ---- company status ----
    'company.status.suspended'     => ['en' => 'Suspended', 'th' => 'ถูกระงับ'],

    // ---- company action (companies-action.volt) ----
    'company.action.edit_title'    => ['en' => 'Edit Company', 'th' => 'แก้ไขบริษัท'],
    'company.action.new_title'     => ['en' => 'New Company', 'th' => 'เพิ่มบริษัท'],
    'company.action.edit_subtitle' => ['en' => 'Update company details.', 'th' => 'อัปเดตรายละเอียดบริษัท'],
    'company.action.new_subtitle'  => ['en' => 'Create a new organization.', 'th' => 'สร้างองค์กรใหม่'],
    'company.action.back'          => ['en' => 'Back to Companies', 'th' => 'กลับไปยังบริษัท'],
    'company.action.name'          => ['en' => 'Company Name', 'th' => 'ชื่อบริษัท'],
    'company.action.name_placeholder' => ['en' => 'Acme Corporation', 'th' => 'Acme Corporation'],
    'company.action.slug_placeholder' => ['en' => 'acme-corporation', 'th' => 'acme-corporation'],
    'company.action.slug_hint'     => ['en' => 'Auto-generated from name. Used in URLs.', 'th' => 'สร้างอัตโนมัติจากชื่อ ใช้ใน URL'],
    'company.action.custom_fields' => ['en' => 'Custom Fields', 'th' => 'ฟิลด์เพิ่มเติม'],
    'company.action.select_option' => ['en' => '-- Select --', 'th' => '-- เลือก --'],
    'company.action.enter_value'   => ['en' => 'Enter value', 'th' => 'กรอกค่า'],
    'company.action.update'        => ['en' => 'Update Company', 'th' => 'อัปเดตบริษัท'],
    'company.action.create'        => ['en' => 'Create Company', 'th' => 'สร้างบริษัท'],

    // ---- company dashboard (companies-dashboard.volt) ----
    'company.dashboard.subtitle'   => ['en' => 'Company overview and metrics.', 'th' => 'ภาพรวมและสถิติของบริษัท'],

    // ---- company select (select-company.volt) ----
    'company.select.title'         => ['en' => 'Select Company', 'th' => 'เลือกบริษัท'],
    'company.select.subtitle_prefix' => ['en' => 'Choose a company under', 'th' => 'เลือกบริษัทภายใต้'],
    'company.select.subtitle_suffix' => ['en' => 'to continue.', 'th' => 'เพื่อดำเนินการต่อ'],
    'company.select.redirect_prefix' => ['en' => "You'll be taken to", 'th' => 'คุณจะถูกนำไปยัง'],
    'company.select.open'          => ['en' => 'Open', 'th' => 'เปิด'],
    'company.select.no_companies'  => ['en' => 'No companies available', 'th' => 'ไม่มีบริษัทให้เลือก'],
    'company.select.no_access_prefix' => ['en' => "You don't have access to any companies under", 'th' => 'คุณยังไม่มีสิทธิ์เข้าถึงบริษัทใดๆ ภายใต้'],
    'company.select.no_access_suffix' => ['en' => 'yet.', 'th' => ''],
    'company.select.contact_admin' => ['en' => 'Please contact a tenant administrator to be assigned to a company.', 'th' => 'กรุณาติดต่อผู้ดูแลเทนนันต์เพื่อให้มอบหมายบริษัทให้คุณ'],

    // ---- tenant dashboard (tenant-dashboard.volt) ----
    'tenant.dashboard.subtitle'    => ['en' => 'Tenant dashboard — overview of all companies under this tenant.', 'th' => 'แดชบอร์ดเทนนันต์ — ภาพรวมบริษัททั้งหมดภายใต้เทนนันต์นี้'],
    'tenant.dashboard.total_companies' => ['en' => 'Total Companies', 'th' => 'บริษัททั้งหมด'],
    'tenant.dashboard.plan_billing' => ['en' => 'Plan & Billing', 'th' => 'แผนและการเรียกเก็บเงิน'],
    'tenant.dashboard.manage'      => ['en' => 'Manage', 'th' => 'จัดการ'],
    'tenant.dashboard.current_plan' => ['en' => 'Current Plan', 'th' => 'แผนปัจจุบัน'],
    'tenant.dashboard.billing_email' => ['en' => 'Billing Email', 'th' => 'อีเมลเรียกเก็บเงิน'],
    'tenant.dashboard.view_all'    => ['en' => 'View all', 'th' => 'ดูทั้งหมด'],
    'tenant.dashboard.view_dashboard' => ['en' => 'View Dashboard', 'th' => 'ดูแดชบอร์ด'],
    'tenant.dashboard.no_companies_hint' => ['en' => 'Get started by adding your first company under this tenant.', 'th' => 'เริ่มต้นโดยเพิ่มบริษัทแรกของคุณภายใต้เทนนันต์นี้'],
    'tenant.not_set'               => ['en' => 'Not set', 'th' => 'ไม่ได้ตั้งค่า'],

    // ---- tenant companies (tenant-companies.volt) ----
    'tenant.companies.subtitle_prefix' => ['en' => 'Companies under', 'th' => 'บริษัทภายใต้'],

    // ---- tenant billing (tenant-billing.volt) ----
    'tenant.billing.title'         => ['en' => 'Billing & Plan', 'th' => 'การเรียกเก็บเงินและแผน'],
    'tenant.billing.subtitle_prefix' => ['en' => 'Manage the subscription plan for', 'th' => 'จัดการแผนสมัครสมาชิกสำหรับ'],
    'tenant.billing.plan'          => ['en' => 'Plan', 'th' => 'แผน'],
    'tenant.billing.tenant_created' => ['en' => 'Tenant created', 'th' => 'สร้างเทนนันต์เมื่อ'],
    'tenant.billing.usage'         => ['en' => 'Usage', 'th' => 'การใช้งาน'],
    'tenant.billing.coming_soon'   => ['en' => 'Billing management coming soon', 'th' => 'การจัดการการเรียกเก็บเงินจะมาเร็วๆ นี้'],
    'tenant.billing.placeholder_text' => ['en' => 'This is a placeholder for the billing/plan management interface. Integration with a billing provider (e.g. Stripe) will be added here.', 'th' => 'นี่คือพื้นที่สำหรับส่วนติดต่อจัดการการเรียกเก็บเงิน/แผน การเชื่อมต่อกับผู้ให้บริการเรียกเก็บเงิน (เช่น Stripe) จะถูกเพิ่มที่นี่'],

    // ---- profile (profile.volt) ----
    'profile.subtitle'             => ['en' => 'Manage your account settings and security', 'th' => 'จัดการการตั้งค่าบัญชีและความปลอดภัยของคุณ'],
    'profile.back_to_dashboard'    => ['en' => 'Back to Dashboard', 'th' => 'กลับไปยังแดชบอร์ด'],
    'profile.current_password'     => ['en' => 'Current Password', 'th' => 'รหัสผ่านปัจจุบัน'],
    'profile.new_password'         => ['en' => 'New Password', 'th' => 'รหัสผ่านใหม่'],
    'profile.password_strength'    => ['en' => 'Password strength: ', 'th' => 'ความแข็งแกร่งของรหัสผ่าน: '],
    'profile.strength.very_weak'   => ['en' => 'Very Weak', 'th' => 'อ่อนมาก'],
    'profile.strength.weak'        => ['en' => 'Weak', 'th' => 'อ่อน'],
    'profile.strength.moderate'    => ['en' => 'Moderate', 'th' => 'ปานกลาง'],
    'profile.strength.strong'      => ['en' => 'Strong', 'th' => 'แข็งแกร่ง'],
    'profile.strength.very_strong' => ['en' => 'Very Strong', 'th' => 'แข็งแกร่งมาก'],
    'profile.confirm_password'     => ['en' => 'Confirm New Password', 'th' => 'ยืนยันรหัสผ่านใหม่'],
    'profile.update_password'      => ['en' => 'Update Password', 'th' => 'อัปเดตรหัสผ่าน'],
    'profile.passwords_match'      => ['en' => 'Passwords match!', 'th' => 'รหัสผ่านตรงกัน!'],
    'profile.password_min_length'  => ['en' => 'Password must be at least 8 characters long', 'th' => 'รหัสผ่านต้องมีความยาวอย่างน้อย 8 ตัวอักษร'],





    'flash.name_required'          => ['en' => 'Name is required.', 'th' => 'กรุณาระบุชื่อ'],

    // ---- flash messages: companies ----
    'flash.company_not_found'      => ['en' => 'Company not found.', 'th' => 'ไม่พบบริษัท'],
    'flash.company_name_required'  => ['en' => 'Company name is required.', 'th' => 'กรุณาระบุชื่อบริษัท'],
    'flash.company_slug_duplicate' => ['en' => 'A company with this slug already exists.', 'th' => 'บริษัทที่มี slug นี้มีอยู่แล้ว'],
    'flash.company_created'        => ['en' => 'Company created successfully.', 'th' => 'สร้างบริษัทเรียบร้อยแล้ว'],
    'flash.company_updated'        => ['en' => 'Company updated successfully.', 'th' => 'อัปเดตบริษัทเรียบร้อยแล้ว'],
    'flash.company_deleted'        => ['en' => 'Company deleted successfully.', 'th' => 'ลบบริษัทเรียบร้อยแล้ว'],

    // ---- flash messages: password (profile) ----
    'flash.password_current_incorrect' => ['en' => 'Current password is incorrect', 'th' => 'รหัสผ่านปัจจุบันไม่ถูกต้อง'],
    'flash.password_too_short'     => ['en' => 'New password must be at least 8 characters long', 'th' => 'รหัสผ่านใหม่ต้องมีความยาวอย่างน้อย 8 ตัวอักษร'],
    'flash.password_mismatch'      => ['en' => 'New password and confirmation do not match', 'th' => 'รหัสผ่านใหม่และการยืนยันไม่ตรงกัน'],
    'flash.password_updated'       => ['en' => 'Password updated successfully', 'th' => 'อัปเดตรหัสผ่านเรียบร้อยแล้ว'],
    'flash.password_update_failed' => ['en' => 'Failed to update password. Please try again.', 'th' => 'ไม่สามารถอัปเดตรหัสผ่านได้ กรุณาลองอีกครั้ง'],

    // ---- flash messages: tenant admin permissions ----
    'flash.tenant_admin_only_create' => ['en' => 'Only tenant admins can create companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่สร้างบริษัทได้'],
    'flash.tenant_admin_only_edit' => ['en' => 'Only tenant admins can edit companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่แก้ไขบริษัทได้'],
    'flash.tenant_admin_only_update' => ['en' => 'Only tenant admins can update companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่อัปเดตบริษัทได้'],
    'flash.tenant_admin_only_delete' => ['en' => 'Only tenant admins can delete companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่ลบบริษัทได้'],

    // ---- flash messages: tenant-specific company ----
    'flash.company_slug_reserved'  => ['en' => 'This slug is reserved and cannot be used. Please choose a different slug.', 'th' => 'slug นี้ถูกสงวนไว้และไม่สามารถใช้ได้ กรุณาเลือก slug อื่น'],
    'flash.company_slug_duplicate_tenant' => ['en' => 'A company with this slug already exists under this tenant.', 'th' => 'บริษัทที่มี slug นี้มีอยู่แล้วในเทนนันต์นี้'],
    'flash.company_create_failed'  => ['en' => 'Failed to create company: %message%', 'th' => 'ไม่สามารถสร้างบริษัทได้: %message%'],
    'flash.company_not_found_tenant' => ['en' => 'Company not found under this tenant.', 'th' => 'ไม่พบบริษัทในเทนนันต์นี้'],


    // ---- view titles: company ----
    'company.list.title'           => ['en' => 'Companies', 'th' => 'บริษัท'],
    'company.new.title'            => ['en' => 'New Company', 'th' => 'เพิ่มบริษัท'],
    'company.edit.title'           => ['en' => 'Edit Company', 'th' => 'แก้ไขบริษัท'],

    // ---- view titles: profile ----
    'profile.title'                => ['en' => 'Profile', 'th' => 'โปรไฟล์'],

    // ---- view titles: tenant ----
    'tenant.dashboard.title'       => ['en' => 'Tenant Dashboard', 'th' => 'แดชบอร์ดเทนนันต์'],
    'tenant.select_company.title'  => ['en' => 'Select Company', 'th' => 'เลือกบริษัท'],

];
