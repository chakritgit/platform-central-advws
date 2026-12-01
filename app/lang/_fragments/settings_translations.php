<?php
// New translation keys introduced during i18n of dashboard settings & translations views.
// Thai is the default UI language; English is the fallback.
// Keys already present in app/lang/en.php are NOT included here.
return [
    // ---- settings/index.volt ----
    'settings.index.title'                          => ['en' => 'Settings', 'th' => 'ตั้งค่า'],
    'settings.index.subtitle'                       => ['en' => "Manage your organization's settings and configurations.", 'th' => 'จัดการการตั้งค่าและการกำหนดค่าขององค์กร'],
    'settings.index.company'                        => ['en' => 'Company', 'th' => 'บริษัท'],
    'settings.index.company_desc'                   => ['en' => 'Manage company details and branding.', 'th' => 'จัดการข้อมูลบริษัทและการสร้างแบรนด์'],
    'settings.index.iam'                            => ['en' => 'Identity & Access', 'th' => 'การจัดการสิทธิ์การเข้าถึง'],
    'settings.index.iam_desc'                       => ['en' => 'Manage admin users and their access to companies.', 'th' => 'จัดการผู้ดูแลระบบและสิทธิ์การเข้าถึงบริษัท'],
    'settings.index.custom_attributes'              => ['en' => 'Custom Attributes', 'th' => 'คุณสมบัติเพิ่มเติม'],
    'settings.index.custom_attributes_desc'         => ['en' => 'Create custom fields for companies.', 'th' => 'สร้างฟิลด์เพิ่มเติมสำหรับบริษัท'],
    'settings.index.localization'                   => ['en' => 'Localization', 'th' => 'การแปลภาษา'],
    'settings.index.localization_desc'              => ['en' => 'Manage languages and content translations.', 'th' => 'จัดการภาษาและการแปลเนื้อหา'],
    'settings.index.audit'                          => ['en' => 'Audit Log', 'th' => 'บันทึกการตรวจสอบ'],
    'settings.index.audit_desc'                     => ['en' => 'View audit logs and system activity.', 'th' => 'ดูบันทึกการตรวจสอบและกิจกรรมของระบบ'],

    // ---- settings/company-holidays.volt ----

    // ---- settings/admin-users-list.volt ----
    'settings.admin_users.title'                    => ['en' => 'Admin Users', 'th' => 'ผู้ดูแลระบบ'],
    'settings.admin_users.subtitle'                 => ['en' => 'Manage admin users and their access to companies.', 'th' => 'จัดการผู้ดูแลระบบและสิทธิ์การเข้าถึงบริษัท'],
    'settings.admin_users.new'                      => ['en' => 'New Admin User', 'th' => 'เพิ่มผู้ดูแลระบบ'],
    'settings.admin_users.search_placeholder'       => ['en' => 'Search admin users...', 'th' => 'ค้นหาผู้ดูแลระบบ...'],
    'settings.admin_users.role'                     => ['en' => 'Role', 'th' => 'บทบาท'],
    'settings.admin_users.companies'                => ['en' => 'Companies', 'th' => 'บริษัท'],
    'settings.admin_users.created_at'               => ['en' => 'Created At', 'th' => 'วันที่สร้าง'],
    'settings.admin_users.no_company_access'        => ['en' => 'No company access', 'th' => 'ไม่มีสิทธิ์เข้าถึงบริษัท'],
    'settings.admin_users.confirm_delete'           => ['en' => 'Are you sure you want to delete this admin user?', 'th' => 'คุณแน่ใจหรือไม่ว่าต้องการลบผู้ดูแลระบบนี้?'],
    'settings.admin_users.no_users'                 => ['en' => 'No admin users found', 'th' => 'ไม่พบผู้ดูแลระบบ'],
    'settings.admin_users.no_users_desc'            => ['en' => 'Get started by creating your first admin user.', 'th' => 'เริ่มต้นโดยการสร้างผู้ดูแลระบบคนแรกของคุณ'],
    'settings.admin_users.create_first'             => ['en' => 'Create First Admin User', 'th' => 'สร้างผู้ดูแลระบบคนแรก'],

    // ---- settings/admin-users-action.volt ----
    'settings.admin_users.back'                     => ['en' => 'Back to Admin Users', 'th' => 'กลับไปยังผู้ดูแลระบบ'],
    'settings.admin_users.new_label'                => ['en' => 'New', 'th' => 'เพิ่ม'],
    'settings.admin_users.admin_user'               => ['en' => 'Admin User', 'th' => 'ผู้ดูแลระบบ'],
    'settings.admin_users.edit_subtitle'            => ['en' => "Edit this admin user's details and company access.", 'th' => 'แก้ไขข้อมูลและสิทธิ์การเข้าถึงบริษัทของผู้ดูแลระบบ'],
    'settings.admin_users.create_subtitle'          => ['en' => 'Create a new admin user and assign company access.', 'th' => 'สร้างผู้ดูแลระบบใหม่และกำหนดสิทธิ์การเข้าถึงบริษัท'],
    'settings.admin_users.full_name'                => ['en' => 'Full Name', 'th' => 'ชื่อ-นามสกุล'],
    'settings.admin_users.name_placeholder'         => ['en' => 'Enter full name', 'th' => 'กรอกชื่อ-นามสกุล'],
    'settings.admin_users.email_address'            => ['en' => 'Email Address', 'th' => 'ที่อยู่อีเมล'],
    'settings.admin_users.email_placeholder'        => ['en' => 'Enter email address', 'th' => 'กรอกที่อยู่อีเมล'],
    'settings.admin_users.email_hint'               => ['en' => 'The admin user will use this email to sign in.', 'th' => 'ผู้ดูแลระบบจะใช้อีเมลนี้ในการเข้าสู่ระบบ'],
    'settings.admin_users.select_role'              => ['en' => 'Select a role', 'th' => 'เลือกบทบาท'],
    'settings.admin_users.role_hint'                => ['en' => 'Super Admin: full access. Admin: limited access. Member: read-only.', 'th' => 'Super Admin: เข้าถึงทั้งหมด Admin: เข้าถึงบางส่วน Member: อ่านเท่านั้น'],
    'settings.admin_users.company_access'           => ['en' => 'Company Access', 'th' => 'สิทธิ์การเข้าถึงบริษัท'],
    'settings.admin_users.no_companies'             => ['en' => 'No companies available', 'th' => 'ไม่มีบริษัทให้เลือก'],
    'settings.admin_users.company_access_hint'      => ['en' => 'Select the companies this admin user can access.', 'th' => 'เลือกบริษัทที่ผู้ดูแลระบบนี้สามารถเข้าถึงได้'],
    'settings.admin_users.update'                   => ['en' => 'Update', 'th' => 'อัปเดต'],
    'settings.admin_users.create'                   => ['en' => 'Create', 'th' => 'สร้าง'],

    // ---- settings/custom-attributes.volt ----
    'settings.custom_attributes.title'              => ['en' => 'Custom Attributes', 'th' => 'คุณสมบัติเพิ่มเติม'],
    'settings.custom_attributes.subtitle'           => ['en' => 'Create custom fields for companies.', 'th' => 'สร้างฟิลด์เพิ่มเติมสำหรับบริษัท'],
    'settings.custom_attributes.new'                => ['en' => 'New Custom Attribute', 'th' => 'เพิ่มคุณสมบัติเพิ่มเติม'],
    'settings.custom_attributes.search_placeholder' => ['en' => 'Search attributes...', 'th' => 'ค้นหาคุณสมบัติเพิ่มเติม...'],
    'settings.custom_attributes.applies_to'         => ['en' => 'Applies To', 'th' => 'ใช้กับ'],
    'settings.custom_attributes.type'               => ['en' => 'Type', 'th' => 'ประเภท'],
    'settings.custom_attributes.show_in_list'       => ['en' => 'Show in List', 'th' => 'แสดงในรายการ'],
    'settings.custom_attributes.show_in_dashboard'  => ['en' => 'Show in Dashboard', 'th' => 'แสดงในแดชบอร์ด'],
    'settings.custom_attributes.confirm_delete'     => ['en' => 'Are you sure you want to delete this custom attribute?', 'th' => 'คุณแน่ใจหรือไม่ว่าต้องการลบคุณสมบัติเพิ่มเติมนี้?'],
    'settings.custom_attributes.no_attributes'      => ['en' => 'No custom attributes found', 'th' => 'ไม่พบคุณสมบัติเพิ่มเติม'],
    'settings.custom_attributes.no_attributes_desc' => ['en' => 'Create custom fields to capture additional information for your organization.', 'th' => 'สร้างฟิลด์เพิ่มเติมเพื่อเก็บข้อมูลเพิ่มเติมสำหรับองค์กรของคุณ'],
    'settings.custom_attributes.create_first'       => ['en' => 'Create First Custom Attribute', 'th' => 'สร้างคุณสมบัติเพิ่มเติมแรก'],

    // ---- settings/custom-attributes-action.volt ----
    'settings.custom_attributes.back'               => ['en' => 'Back to Custom Attributes', 'th' => 'กลับไปยังคุณสมบัติเพิ่มเติม'],
    'settings.custom_attributes.new_label'          => ['en' => 'New', 'th' => 'เพิ่ม'],
    'settings.custom_attributes.attribute_label'    => ['en' => 'Custom Attribute', 'th' => 'คุณสมบัติเพิ่มเติม'],
    'settings.custom_attributes.edit_subtitle'      => ['en' => "Edit this custom attribute's settings.", 'th' => 'แก้ไขการตั้งค่าคุณสมบัติเพิ่มเติมนี้'],
    'settings.custom_attributes.create_subtitle'    => ['en' => 'Create a new custom attribute for your organization.', 'th' => 'สร้างคุณสมบัติเพิ่มเติมใหม่สำหรับองค์กรของคุณ'],
    'settings.custom_attributes.field_name'         => ['en' => 'Field Name', 'th' => 'ชื่อฟิลด์'],
    'settings.custom_attributes.name_placeholder'   => ['en' => 'Enter field name', 'th' => 'กรอกชื่อฟิลด์'],
    'settings.custom_attributes.select_entity'      => ['en' => 'Select an entity', 'th' => 'เลือกเอนทิตี'],
    'settings.custom_attributes.applies_to_hint'    => ['en' => 'Choose which entity this attribute applies to.', 'th' => 'เลือกเอนทิตีที่คุณสมบัตินี้ใช้กับ'],
    'settings.custom_attributes.type_text'          => ['en' => 'Text', 'th' => 'ข้อความ'],
    'settings.custom_attributes.type_number'        => ['en' => 'Number', 'th' => 'ตัวเลข'],
    'settings.custom_attributes.type_date'          => ['en' => 'Date', 'th' => 'วันที่'],
    'settings.custom_attributes.type_boolean'       => ['en' => 'Boolean', 'th' => 'ค่าตรรกะ'],
    'settings.custom_attributes.type_dropdown'      => ['en' => 'Dropdown', 'th' => 'รายการเลือก'],
    'settings.custom_attributes.type_hint'          => ['en' => 'Choose the data type for this field.', 'th' => 'เลือกประเภทข้อมูลสำหรับฟิลด์นี้'],
    'settings.custom_attributes.dropdown_options'   => ['en' => 'Dropdown Options', 'th' => 'ตัวเลือกในรายการเลือก'],
    'settings.custom_attributes.option_placeholder' => ['en' => 'Enter an option value', 'th' => 'กรอกค่าตัวเลือก'],
    'settings.custom_attributes.add'                => ['en' => 'Add', 'th' => 'เพิ่ม'],
    'settings.custom_attributes.dropdown_hint'      => ['en' => 'Add options for the dropdown field.', 'th' => 'เพิ่มตัวเลือกสำหรับฟิลด์รายการเลือก'],
    'settings.custom_attributes.required_field'     => ['en' => 'Required field', 'th' => 'ฟิลด์ที่จำเป็น'],
    'settings.custom_attributes.required_hint'      => ['en' => 'When checked, this field must be filled in.', 'th' => 'เมื่อเลือก ฟิลด์นี้จะต้องกรอกข้อมูล'],
    'settings.custom_attributes.show_in_list_hint'  => ['en' => 'When checked, this field appears in list views.', 'th' => 'เมื่อเลือก ฟิลด์นี้จะปรากฏในมุมมองรายการ'],
    'settings.custom_attributes.show_in_dashboard_hint' => ['en' => 'When checked, this field appears on the dashboard.', 'th' => 'เมื่อเลือก ฟิลด์นี้จะปรากฏบนแดชบอร์ด'],
    'settings.custom_attributes.update'             => ['en' => 'Update', 'th' => 'อัปเดต'],
    'settings.custom_attributes.create'             => ['en' => 'Create', 'th' => 'สร้าง'],
    'settings.custom_attributes.remove'             => ['en' => 'Remove', 'th' => 'ลบ'],
    'settings.custom_attributes.option_exists'      => ['en' => 'This option already exists.', 'th' => 'ตัวเลือกนี้มีอยู่แล้ว'],



    // ---- settings/languages.volt (new keys only; rest in en.php) ----
    'settings.languages.active'                     => ['en' => 'Active', 'th' => 'ใช้งาน'],
    'settings.languages.code_placeholder'           => ['en' => 'e.g., th, es', 'th' => 'เช่น th, es'],
    'settings.languages.confirm_remove'             => ['en' => 'Are you sure you want to remove this language and all its translations?', 'th' => 'คุณแน่ใจหรือไม่ว่าต้องการลบภาษานี้และการแปลทั้งหมด?'],
    'settings.languages.install_first'              => ['en' => 'Install First Language', 'th' => 'ติดตั้งภาษาแรก'],
    'settings.languages.installed_column'           => ['en' => 'Installed', 'th' => 'วันที่ติดตั้ง'],
    'settings.languages.name_placeholder'           => ['en' => 'e.g., Thai, Spanish', 'th' => 'เช่น ภาษาไทย, ภาษาสเปน'],
    'settings.languages.no_languages_desc'          => ['en' => 'Install at least one language before you can start translating fields.', 'th' => 'ติดตั้งอย่างน้อยหนึ่งภาษาก่อนที่คุณจะสามารถเริ่มแปลฟิลด์ได้'],
    'settings.languages.remove'                     => ['en' => 'Remove', 'th' => 'ลบ'],
    'settings.languages.search_placeholder'         => ['en' => 'Search languages...', 'th' => 'ค้นหาภาษา...'],







    // ---- translations-index.volt / translations-browse.volt / translations-manage.volt (new keys only) ----
    'translations.back'                             => ['en' => 'Back to Translations', 'th' => 'กลับไปยังการแปล'],
    'translations.browse_word'                      => ['en' => 'Browse', 'th' => 'เรียกดู'],
    'translations.confirm_delete'                   => ['en' => 'Are you sure you want to delete this translation?', 'th' => 'คุณแน่ใจหรือไม่ว่าต้องการลบคำแปลนี้?'],
    'translations.delete_failed'                    => ['en' => 'Failed to delete translation.', 'th' => 'ไม่สามารถลบคำแปลได้'],
    'translations.deleted_short'                    => ['en' => 'Translation deleted.', 'th' => 'ลบคำแปลแล้ว'],
    'translations.field'                            => ['en' => 'Field', 'th' => 'ฟิลด์'],
    'translations.network_error'                    => ['en' => 'A network error occurred. Please try again.', 'th' => 'เกิดข้อผิดพลาดของเครือข่าย กรุณาลองอีกครั้ง'],
    'translations.no_languages_prompt_record'       => ['en' => 'Install at least one language before you can start translating fields.', 'th' => 'ติดตั้งอย่างน้อยหนึ่งภาษาก่อนที่คุณจะสามารถเริ่มแปลฟิลด์ได้'],
    'translations.no_records'                       => ['en' => 'No records found', 'th' => 'ไม่พบระเบียน'],
    'translations.no_records_desc'                  => ['en' => 'There are no records to translate in this entity.', 'th' => 'ไม่มีระเบียนให้แปลในเอนทิตีนี้'],
    'translations.original_value'                   => ['en' => 'Original Value', 'th' => 'ค่าเดิม'],
    'translations.original_values_hint'             => ['en' => 'Edit the original values below. Translations are shown for each installed language.', 'th' => 'แก้ไขค่าเดิมด้านล่าง การแปลจะแสดงสำหรับแต่ละภาษาที่ติดตั้ง'],
    'translations.save_failed_short'                => ['en' => 'Failed to save translation.', 'th' => 'ไม่สามารถบันทึกคำแปลได้'],
    'translations.saved_short'                      => ['en' => 'Translation saved.', 'th' => 'บันทึกคำแปลแล้ว'],
    'translations.search_placeholder'               => ['en' => 'Search records...', 'th' => 'ค้นหาระเบียน...'],
    'translations.select_record'                    => ['en' => 'Select a record to translate its fields.', 'th' => 'เลือกระเบียนเพื่อแปลฟิลด์'],
    'translations.translate'                        => ['en' => 'Translate', 'th' => 'แปล'],
];
