<?php

// New translation keys introduced by controllers_flash i18n conversion.
// Covers DashboardController, IndexController, TenantController.
// Keys with placeholders use %name% syntax (NativeArray adapter).

return [
    'flash.name_required'                => ['en' => 'Name is required.', 'th' => 'กรุณาระบุชื่อ'],


    // ---- flash messages: custom attributes ----
    'flash.attribute_required'           => ['en' => 'Name and Applies To are required.', 'th' => 'กรุณาระบุชื่อและประเภทเอนทิตี้'],
    'flash.attribute_created'            => ['en' => 'Custom attribute created successfully.', 'th' => 'สร้างแอตทริบิวต์เรียบร้อยแล้ว'],
    'flash.attribute_not_found'          => ['en' => 'Attribute not found.', 'th' => 'ไม่พบแอตทริบิวต์'],
    'flash.attribute_updated'            => ['en' => 'Custom attribute updated successfully.', 'th' => 'อัปเดตแอตทริบิวต์เรียบร้อยแล้ว'],
    'flash.attribute_deleted'            => ['en' => 'Custom attribute deleted successfully.', 'th' => 'ลบแอตทริบิวต์เรียบร้อยแล้ว'],

    // ---- flash messages: super admin permissions (companies) ----
    'flash.super_admin_only_create'      => ['en' => 'Only Super Admins can create companies.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่สร้างบริษัทได้'],
    'flash.super_admin_only_edit'        => ['en' => 'Only Super Admins can edit companies.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่แก้ไขบริษัทได้'],
    'flash.super_admin_only_update'      => ['en' => 'Only Super Admins can update companies.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่อัปเดตบริษัทได้'],
    'flash.super_admin_only_delete'      => ['en' => 'Only Super Admins can delete companies.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่ลบบริษัทได้'],

    // ---- flash messages: super admin permissions (admin users) ----
    'flash.super_admin_only_create_admin'  => ['en' => 'Only Super Admins can create admin users.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่สร้างผู้ใช้ผู้ดูแลได้'],
    'flash.super_admin_only_edit_admin'    => ['en' => 'Only Super Admins can edit admin users.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่แก้ไขผู้ใช้ผู้ดูแลได้'],
    'flash.super_admin_only_update_admin'  => ['en' => 'Only Super Admins can update admin users.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่อัปเดตผู้ใช้ผู้ดูแลได้'],
    'flash.super_admin_only_delete_admin'  => ['en' => 'Only Super Admins can delete admin users.', 'th' => 'ผู้ดูแลระบบสูงสุดเท่านั้นที่ลบผู้ใช้ผู้ดูแลได้'],

    // ---- flash messages: admin users ----
    'flash.admin_user_required'              => ['en' => 'Name, email, and role are required.', 'th' => 'กรุณาระบุชื่อ อีเมล และบทบาท'],
    'flash.admin_user_invalid_role'          => ['en' => 'Invalid role selected.', 'th' => 'บทบาทที่เลือกไม่ถูกต้อง'],
    'flash.admin_user_duplicate'             => ['en' => 'An admin user with this email already exists.', 'th' => 'ผู้ใช้ผู้ดูแลที่มีอีเมลนี้มีอยู่แล้ว'],
    'flash.admin_user_email_failed'          => ['en' => 'Admin user created, but the invitation email could not be queued.', 'th' => 'สร้างผู้ใช้ผู้ดูแลแล้ว แต่ไม่สามารถส่งอีเมลคำเชิญได้'],
    'flash.admin_user_created'               => ['en' => 'Admin user created successfully and invitation email queued.', 'th' => 'สร้างผู้ใช้ผู้ดูแลเรียบร้อยแล้วและส่งอีเมลคำเชิญเข้าคิวแล้ว'],
    'flash.admin_user_email_template_missing'=> ['en' => 'Admin user created, but the invitation email template was not found.', 'th' => 'สร้างผู้ใช้ผู้ดูแลแล้ว แต่ไม่พบเทมเพลตอีเมลคำเชิญ'],
    'flash.admin_user_not_found'             => ['en' => 'Admin user not found.', 'th' => 'ไม่พบผู้ใช้ผู้ดูแล'],
    'flash.admin_user_updated'               => ['en' => 'Admin user updated successfully.', 'th' => 'อัปเดตผู้ใช้ผู้ดูแลเรียบร้อยแล้ว'],
    'flash.admin_user_self_delete'           => ['en' => 'You cannot delete your own account.', 'th' => 'คุณไม่สามารถลบบัญชีของตัวเองได้'],
    'flash.admin_user_deleted'               => ['en' => 'Admin user deleted successfully.', 'th' => 'ลบผู้ใช้ผู้ดูแลเรียบร้อยแล้ว'],


    // ---- flash messages: allowance rules ----


    // ---- flash messages: companies (IndexController) ----
    'flash.company_not_found'            => ['en' => 'Company not found.', 'th' => 'ไม่พบบริษัท'],
    'flash.company_name_required'        => ['en' => 'Company name is required.', 'th' => 'กรุณาระบุชื่อบริษัท'],
    'flash.company_slug_duplicate'       => ['en' => 'A company with this slug already exists.', 'th' => 'บริษัทที่มี slug นี้มีอยู่แล้ว'],
    'flash.company_created'              => ['en' => 'Company created successfully.', 'th' => 'สร้างบริษัทเรียบร้อยแล้ว'],
    'flash.company_updated'              => ['en' => 'Company updated successfully.', 'th' => 'อัปเดตบริษัทเรียบร้อยแล้ว'],
    'flash.company_deleted'              => ['en' => 'Company deleted successfully.', 'th' => 'ลบบริษัทเรียบร้อยแล้ว'],

    // ---- flash messages: password (IndexController) ----
    'flash.password_current_incorrect'   => ['en' => 'Current password is incorrect', 'th' => 'รหัสผ่านปัจจุบันไม่ถูกต้อง'],
    'flash.password_too_short'           => ['en' => 'New password must be at least 8 characters long', 'th' => 'รหัสผ่านใหม่ต้องมีความยาวอย่างน้อย 8 ตัวอักษร'],
    'flash.password_mismatch'            => ['en' => 'New password and confirmation do not match', 'th' => 'รหัสผ่านใหม่และการยืนยันไม่ตรงกัน'],
    'flash.password_updated'             => ['en' => 'Password updated successfully', 'th' => 'อัปเดตรหัสผ่านเรียบร้อยแล้ว'],
    'flash.password_update_failed'       => ['en' => 'Failed to update password. Please try again.', 'th' => 'ไม่สามารถอัปเดตรหัสผ่านได้ กรุณาลองอีกครั้ง'],
    'flash.admin_user_created_default_password' => ['en' => 'Admin user created. The default password is "password" — the user will be asked to change it on first login.', 'th' => 'สร้างผู้ใช้ผู้ดูแลเรียบร้อยแล้ว รหัสผ่านเริ่มต้นคือ "password" — ผู้ใช้จะถูกขอให้เปลี่ยนรหัสผ่านเมื่อเข้าสู่ระบบครั้งแรก'],

    // ---- flash messages: tenant admin permissions (TenantController) ----
    'flash.tenant_admin_only_create'     => ['en' => 'Only tenant admins can create companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่สร้างบริษัทได้'],
    'flash.tenant_admin_only_edit'       => ['en' => 'Only tenant admins can edit companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่แก้ไขบริษัทได้'],
    'flash.tenant_admin_only_update'     => ['en' => 'Only tenant admins can update companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่อัปเดตบริษัทได้'],
    'flash.tenant_admin_only_delete'     => ['en' => 'Only tenant admins can delete companies.', 'th' => 'ผู้ดูแลเทนนันต์เท่านั้นที่ลบบริษัทได้'],

    // ---- flash messages: tenant-specific company (TenantController) ----
    'flash.company_slug_reserved'          => ['en' => 'This slug is reserved and cannot be used. Please choose a different slug.', 'th' => 'slug นี้ถูกสงวนไว้และไม่สามารถใช้ได้ กรุณาเลือก slug อื่น'],
    'flash.company_slug_duplicate_tenant'  => ['en' => 'A company with this slug already exists under this tenant.', 'th' => 'บริษัทที่มี slug นี้มีอยู่แล้วในเทนนันต์นี้'],
    'flash.company_create_failed'          => ['en' => 'Failed to create company: %message%', 'th' => 'ไม่สามารถสร้างบริษัทได้: %message%'],
    'flash.company_not_found_tenant'       => ['en' => 'Company not found under this tenant.', 'th' => 'ไม่พบบริษัทในเทนนันต์นี้'],


    // ---- view titles: dashboard ----
    'dashboard.company_dashboard.title'  => ['en' => 'Company Dashboard', 'th' => 'แดชบอร์ดบริษัท'],


    // ---- view titles: settings ----
    'settings.system.title'                            => ['en' => 'System Settings', 'th' => 'ตั้งค่าระบบ'],
    'settings.custom_attributes.title'                 => ['en' => 'Custom Attributes', 'th' => 'แอตทริบิวต์เพิ่มเติม'],
    'settings.custom_attributes.new.title'             => ['en' => 'New Custom Attribute', 'th' => 'เพิ่มแอตทริบิวต์'],
    'settings.custom_attributes.edit.title'            => ['en' => 'Edit Custom Attribute', 'th' => 'แก้ไขแอตทริบิวต์'],
    'settings.admin_users.title'                       => ['en' => 'Admin Users', 'th' => 'ผู้ใช้ผู้ดูแล'],
    'settings.admin_users.new.title'                   => ['en' => 'New Admin User', 'th' => 'เพิ่มผู้ใช้ผู้ดูแล'],
    'settings.admin_users.edit.title'                  => ['en' => 'Edit Admin User', 'th' => 'แก้ไขผู้ใช้ผู้ดูแล'],


    // ---- view titles: company ----
    'company.list.title'                => ['en' => 'Companies', 'th' => 'บริษัท'],
    'company.new.title'                 => ['en' => 'New Company', 'th' => 'เพิ่มบริษัท'],
    'company.edit.title'                => ['en' => 'Edit Company', 'th' => 'แก้ไขบริษัท'],

    // ---- view titles: profile ----
    'profile.title'                     => ['en' => 'Profile', 'th' => 'โปรไฟล์'],

    // ---- view titles: tenant ----
    'tenant.dashboard.title'            => ['en' => 'Tenant Dashboard', 'th' => 'แดชบอร์ดเทนนันต์'],
    'tenant.billing.title'              => ['en' => 'Billing & Plan', 'th' => 'การเรียกเก็บเงินและแผน'],
    'tenant.select_company.title'       => ['en' => 'Select Company', 'th' => 'เลือกบริษัท'],

];
