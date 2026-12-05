{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="container mx-auto px-4 lg:px-8 py-8">
    <div class="mb-6">
        <h1 class="text-2xl font-bold text-slate-900 notosan">{{ t('sysadmin.diagram.title') }}</h1>
        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.diagram.subtitle') }}</p>
    </div>

    <!-- Section index -->
    <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-4 mb-6">
        <nav class="flex flex-wrap gap-2">
            <a href="#sec-routes" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.routes') }}</a>
            <a href="#sec-auth" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.auth') }}</a>
            <a href="#sec-guard" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.guard') }}</a>
            <a href="#sec-screens" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.screens') }}</a>
            <a href="#sec-lifecycle" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.lifecycle') }}</a>
            <a href="#sec-sync" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.sync') }}</a>
            <a href="#sec-users" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.users') }}</a>
            <a href="#sec-model" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.model') }}</a>
            <a href="#sec-services" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.services') }}</a>
            <a href="#sec-files" class="px-3 py-1 text-xs font-medium text-slate-600 bg-slate-100 rounded-full hover:bg-slate-200 notosan">{{ t('sysadmin.diagram.sec.files') }}</a>
        </nav>
    </div>

    <!-- 1. Route map -->
    <div id="sec-routes" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.routes') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.routes') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
flowchart LR
    subgraph Public["Public (no session)"]
        L1["GET /sysadmin/login<br/>sys-login#index"]
        L2["POST /sysadmin/login/authenticate<br/>sys-login#authenticate"]
        L3["GET /sysadmin/login/logout<br/>sys-login#logout"]
        L4["POST /sysadmin/set-language<br/>sys-login#setLanguage"]
    end

    subgraph Portal["Portal (requires sys_auth + Super Admin)"]
        P0["POST /sysadmin/portal/set-language<br/>sys-admin#setLanguage"]
        P1["GET /sysadmin<br/>sys-admin#index (dashboard)"]
        P2["GET /sysadmin/tenants<br/>sys-admin#tenants"]
        P3["GET /sysadmin/tenants/create<br/>sys-admin#tenantsCreate"]
        P4["POST /sysadmin/tenants/store<br/>sys-admin#tenantsStore"]
        P5["GET /sysadmin/tenants/edit/{id}<br/>sys-admin#tenantsEdit"]
        P6["POST /sysadmin/tenants/update/{id}<br/>sys-admin#tenantsUpdate"]
        P7["POST /sysadmin/tenants/delete/{id}<br/>sys-admin#tenantsDelete"]
        P8["POST /sysadmin/tenants/{id}/links/store<br/>sys-admin#linksStore"]
        P9["POST /sysadmin/tenants/{id}/links/sync/{link_id}<br/>sys-admin#linksSync"]
        P10["POST /sysadmin/tenants/{id}/links/delete/{link_id}<br/>sys-admin#linksDelete"]
        P11["GET /sysadmin/tenants/{id}/users<br/>sys-admin#tenantUsers"]
        P12["GET /sysadmin/tenants/{id}/users/create<br/>sys-admin#tenantUsersCreate"]
        P13["POST /sysadmin/tenants/{id}/users/store<br/>sys-admin#tenantUsersStore"]
        P14["GET /sysadmin/tenants/{id}/users/edit/{user_id}<br/>sys-admin#tenantUsersEdit"]
        P15["POST /sysadmin/tenants/{id}/users/update/{user_id}<br/>sys-admin#tenantUsersUpdate"]
        P16["POST /sysadmin/tenants/{id}/users/delete/{user_id}<br/>sys-admin#tenantUsersDelete"]
    end

    subgraph Api["JSON API (session auth, same guard)"]
        A1["GET /api/tenants<br/>sys-admin#apiTenants"]
        A2["GET /api/tenants/{public_id}<br/>sys-admin#apiTenantShow"]
        A3["POST /api/tenants<br/>sys-admin#apiTenantCreate"]
        A4["PUT|PATCH /api/tenants/{public_id}<br/>sys-admin#apiTenantUpdate"]
        A5["DELETE /api/tenants/{public_id}<br/>sys-admin#apiTenantDelete"]
    end
</pre>
        </div>
    </div>

    <!-- 2. Login & session model -->
    <div id="sec-auth" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.auth') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.auth') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
sequenceDiagram
    actor SA as Super Admin
    participant B as Browser
    participant SL as SysLoginController
    participant DB as admin_users
    participant S as Session

    SA->>B: GET /sysadmin/login
    B->>SL: indexAction
    SL->>S: sys_auth? → redirect /sysadmin if set
    SL->>S: store sys_return_url (validated: must start with '/', not '//')
    SL-->>B: sysadmin/login.volt

    SA->>B: POST /sysadmin/login/authenticate
    B->>SL: authenticateAction
    SL->>DB: SELECT ... WHERE email=? AND role='Super Admin'
    SL->>SL: LoginController::verifyPass (bcrypt, legacy sha256 rehashed on success)
    alt bad credentials
        SL-->>B: flash error → /sysadmin/login
    else ok
        SL->>S: set sys_auth {id,email,name,role}
        SL->>S: set auth (same payload)
        SL->>DB: UPDATE last_login_at
        SL->>S: restore preferred_language → active_language
        alt must_change_password = 1
            SL-->>B: warning → /change-password
        else
            SL-->>B: redirect sys_return_url or /sysadmin
        end
    end

    SA->>B: GET /sysadmin/login/logout
    SL->>S: remove sys_auth only (auth untouched)
    SL-->>B: /sysadmin/login
</pre>
        </div>
    </div>

    <!-- 3. Per-request guard -->
    <div id="sec-guard" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.guard') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.guard') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
flowchart TD
    A[Request hits sys-admin/* action] --> B{session sys_auth<br/>present?}
    B -- no --> C{action name<br/>starts with 'api'?}
    C -- yes --> C1["sendJsonError 401<br/>Authentication required"]
    C -- no --> C2["redirect /sysadmin/login?returnUrl=..."]
    B -- yes --> D["SELECT role, must_change_password<br/>FROM admin_users WHERE id=?"]
    D --> E{row exists AND<br/>role = 'Super Admin'?}
    E -- no --> F["session->remove('sys_auth')"]
    F --> G{isApi?}
    G -- yes --> G1["sendJsonError 403"]
    G -- no --> G2["redirect /sysadmin/login"]
    E -- yes --> H{must_change_password = 1?}
    H -- yes --> I{isApi?}
    I -- yes --> I1["sendJsonError 403<br/>Password change required"]
    I -- no --> I2["redirect /change-password"]
    H -- no --> J["view->setVar('user')<br/>shareLocaleToView()"]
    J --> K[Action executes]
</pre>
        </div>
    </div>

    <!-- 4. Screens & actions -->
    <div id="sec-screens" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.screens') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.screens') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
flowchart TD
    subgraph Views["app/views/sysadmin/"]
        V0["login.volt"]
        V1["dashboard.volt"]
        V2["tenants.volt"]
        V3["tenants-action.volt<br/>(create + edit, mode var)"]
        V4["tenant-users.volt"]
        V5["tenant-users-action.volt<br/>(create + edit)"]
    end

    MDB[("central MariaDB<br/>tenants · tenant_system_links ·<br/>tenant_user_map · admin_users ·<br/>companies · company_user_map")]

    subgraph Ctrl["SysAdminController"]
        I[indexAction] -->|counts + recent activity_logs| V1
        TA[tenantsAction] -->|tenants + counts subqueries| V2
        TC[tenantsCreateAction] --> V3
        TS_[tenantsStoreAction] -->|INSERT tenants<br/>+ INSERT IGNORE tenant_user_map| MDB
        TE[tenantsEditAction] -->|tenant + links +<br/>availableSystems| V3
        TU[tenantsUpdateAction] -->|UPDATE tenants<br/>+ syncTenantLinks| MDB
        TD[tenantsDeleteAction] -->|deleteTenantCascade<br/>in transaction| MDB
        TUA[tenantUsersAction] -->|tenant_user_map ⋈ admin_users| V4
        TUC[tenantUsersCreateAction] -->|active companies| V5
        TUS[tenantUsersStoreAction] -->|admin_users + maps +<br/>invite email| MDB
        TUE[tenantUsersEditAction] -->|user + tenant_role +<br/>selectedCompanyIds| V5
        TUU[tenantUsersUpdateAction] -->|UPDATE admin_users,<br/>tenant_user_map,<br/>syncCompanyAccess| MDB
        TUD[tenantUsersDeleteAction] -->|"DELETE maps only<br/>(self-delete blocked)"| MDB
    end

    L["linksStore / linksSync / linksDelete"] -->|tenant_system_links<br/>+ tenantSyncService| MDB
    API["apiTenants / apiTenantShow /<br/>apiTenantCreate / apiTenantUpdate /<br/>apiTenantDelete"] -->|"JSON via<br/>jsonResponse()"| MDB
</pre>
        </div>
    </div>

    <!-- 5. Tenant lifecycle -->
    <div id="sec-lifecycle" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.lifecycle') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.lifecycle') }}</p>

        <h3 class="text-sm font-semibold text-slate-700 mb-2 notosan">{{ t('sysadmin.diagram.sub.create') }}</h3>
        <div class="overflow-x-auto mb-4">
<pre class="mermaid">
flowchart LR
    IN["POST name, slug, status,<br/>plan, billing_email"] --> VAL{tenantInput +<br/>validateTenantInput}
    VAL -- fail --> ERR["flash error → /sysadmin/tenants/create"]
    VAL -- ok --> DUP{slug unique?}
    DUP -- no --> ERR
    DUP -- yes --> INS["INSERT INTO tenants<br/>(public_id=UUID(), ...) NOW()"]
    INS --> MAP["INSERT IGNORE tenant_user_map<br/>creator → tenant_admin"]
    MAP --> OK["flash success → /sysadmin/tenants"]
</pre>
        </div>

        <h3 class="text-sm font-semibold text-slate-700 mb-2 notosan">{{ t('sysadmin.diagram.sub.update') }}</h3>
        <p class="text-sm text-slate-600 mb-4 notosan">{{ t('sysadmin.diagram.text.update') }}</p>

        <h3 class="text-sm font-semibold text-slate-700 mb-2 notosan">{{ t('sysadmin.diagram.sub.delete') }}</h3>
        <p class="text-xs text-slate-500 mb-2 notosan">{{ t('sysadmin.diagram.note.delete') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
flowchart TD
    DEL["DELETE tenants #{id}"] --> C1["companies WHERE tenant_id"]
    C1 --> C2["per company_id:<br/>company_attribute_values,<br/>custom_attributes, tenant_languages,<br/>company_user_map, activity_logs"]
    C2 --> C3["admin_users.default_company_id = NULL"]
    C3 --> C4["DELETE companies"]
    C4 --> C5["DELETE tenant_system_links"]
    C5 --> C6["DELETE tenant_user_map"]
    C6 --> C7["notification tables WHERE<br/>central_tenant_id (5 tables)"]
    C7 --> C8["DELETE tenants"]
</pre>
        </div>
    </div>

    <!-- 6. Satellite link sync -->
    <div id="sec-sync" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.sync') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.sync') }}</p>
        <div class="overflow-x-auto mb-4">
<pre class="mermaid">
flowchart LR
    subgraph Central["platform-central DB"]
        T[(tenants)]
        L[(tenant_system_links)]
    end

    subgraph TSS[TenantSyncService]
        CL["COLUMN_MAP<br/>per-system column whitelist<br/>+ key col (public_id, or id for hr)"]
        RD["remoteDb()<br/>new Pdo\\Mysql per system"]
    end

    subgraph Sat["Satellite schemas<br/>(config.satellite_db.databases.*)<br/>same host/creds by default,<br/>SATELLITE_DB_* env overrides"]
        DB1[(tenants table<br/>per satellite)]
    end

    T -->|"syncLink(link, tenant)"| CL
    L -->|"remote_public_id = key"| CL
    CL --> RD --> DB1
    RD -->|"upsert by key col<br/>INSERT or UPDATE"| DB1
    RD -->|"UPDATE sync_status,<br/>last_synced_at / last_error"| L
</pre>
        </div>

        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-4 py-2">{{ t('sysadmin.diagram.col.trigger') }}</th>
                        <th class="px-4 py-2">{{ t('sysadmin.diagram.col.call') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    <tr><td class="px-4 py-2 text-slate-700">linksStoreAction (add/edit link)</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">syncLinkById($linkId)</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">linksSyncAction (manual retry)</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">syncLinkById($linkId)</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">tenantsUpdateAction (tenant edit)</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">syncTenantLinks($id) — all live links</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">SyncTask CLI <code class="text-xs">php app/console.php sync reconcile</code> (nightly)</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">reconcileAll() — re-sync + orphan report</td></tr>
                </tbody>
            </table>
        </div>
        <p class="text-xs text-slate-500 mt-3 notosan">{{ t('sysadmin.diagram.note.sync_constraints') }}</p>
    </div>

    <!-- 7. Tenant admin users & invite email -->
    <div id="sec-users" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.users') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.users') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
sequenceDiagram
    actor SA as Super Admin
    participant C as SysAdminController
    participant DB as Central DB
    participant EO as email_outbox
    participant ET as EmailTask (cron)
    participant SMTP as SMTP2GO
    actor IU as Invited user

    SA->>C: POST /sysadmin/tenants/{id}/users/store
    C->>DB: validate name, email, global_role (Super Admin/Admin/Member), tenant_role (tenant_admin/tenant_member)
    C->>DB: check email unique in admin_users
    C->>DB: BEGIN — INSERT admin_users (password_hash=NULL, set_password_token=bin2hex(random_bytes(32))), INSERT tenant_user_map, syncCompanyAccess → company_user_map, COMMIT
    C->>DB: SELECT notification_templates WHERE template_code='admin_user_invite'
    C->>EO: queueEmail(email, subject, body with /set-password/{token} link)
    Note over C,EO: template placeholders {name},{tenant},{url} — built-in fallback body if no template
    ET->>EO: sendInternal() loop (≤10/run)
    ET->>SMTP: send → status sent/failed
    IU->>C: GET /set-password/{token} → LoginController#setPassword
</pre>
        </div>
    </div>

    <!-- 8. Data model -->
    <div id="sec-model" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-1 notosan">{{ t('sysadmin.diagram.sec.model') }}</h2>
        <p class="text-xs text-slate-500 mb-4 notosan">{{ t('sysadmin.diagram.note.model') }}</p>
        <div class="overflow-x-auto">
<pre class="mermaid">
erDiagram
    tenants ||--o{ tenant_system_links : "has"
    tenants ||--o{ tenant_user_map : "memberships"
    tenants ||--o{ companies : "owns"
    admin_users ||--o{ tenant_user_map : "member of"
    admin_users ||--o{ company_user_map : "company grants"
    companies ||--o{ company_user_map : "granted to"
    admin_users ||--o{ activity_logs : "actor"
    tenants ||--o{ notification_tasks : "central_tenant_id (delete cascade)"

    tenants {
        int id PK
        char_36 public_id
        string name
        string slug UK
        enum status "active|suspended"
        string plan
        string billing_email
    }
    tenant_system_links {
        int id PK
        int tenant_id FK
        string system "adc|adapter-crm|crm|executive|finance|hr|operations"
        string remote_public_id
        enum sync_status "pending|synced|failed|unlinked|metadata"
        string last_error
    }
    tenant_user_map {
        int admin_user_id FK
        int tenant_id FK
        string role "tenant_admin|tenant_member"
    }
    admin_users {
        int id PK
        string name
        string email UK
        string password_hash "NULL until invite set"
        string set_password_token
        enum role "Super Admin|Admin|Member"
        int must_change_password
        string preferred_language
    }
    companies {
        int id PK
        int tenant_id FK
        string name
        enum status
    }
    company_user_map {
        int admin_user_id FK
        int company_id FK
        string role
    }
</pre>
        </div>
    </div>

    <!-- 9. Cross-cutting services -->
    <div id="sec-services" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-4 notosan">{{ t('sysadmin.diagram.sec.services') }}</h2>
        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-4 py-2">{{ t('sysadmin.diagram.col.service') }}</th>
                        <th class="px-4 py-2">{{ t('sysadmin.diagram.col.role') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    <tr><td class="px-4 py-2 text-slate-700 font-mono text-xs">tenantSyncService</td><td class="px-4 py-2 text-slate-600">Direct-write upsert of tenants rows into satellite schemas; records sync_status/last_error; reconcileAll() for nightly job</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700 font-mono text-xs">emailService</td><td class="px-4 py-2 text-slate-600">queueEmail() → email_outbox; EmailTask/sendInternal() drains via SMTP2GO</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700 font-mono text-xs">locale</td><td class="px-4 py-2 text-slate-600">sysadmin.* translation keys; active_language session; setLanguage persists admin_users.preferred_language</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700 font-mono text-xs">session</td><td class="px-4 py-2 text-slate-600">sys_auth (portal), auth (app), sys_return_url, active_language</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700 font-mono text-xs">db</td><td class="px-4 py-2 text-slate-600">Central MariaDB (config.database); satellites get separate Pdo\Mysql adapters in TenantSyncService::remoteDb()</td></tr>
                </tbody>
            </table>
        </div>
    </div>

    <!-- 10. File map -->
    <div id="sec-files" class="bg-white rounded-xl border border-slate-200 shadow-sm p-6 mb-6 scroll-mt-24">
        <h2 class="text-lg font-semibold text-slate-900 mb-4 notosan">{{ t('sysadmin.diagram.sec.files') }}</h2>
        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-4 py-2">{{ t('sysadmin.diagram.col.concern') }}</th>
                        <th class="px-4 py-2">{{ t('sysadmin.diagram.col.file') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    <tr><td class="px-4 py-2 text-slate-700">Routes</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/config/router.php (~L260–378)</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">Portal login</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/controllers/SysLoginController.php</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">Portal actions + guard + JSON API</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/controllers/SysAdminController.php</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">Views</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/views/sysadmin/*.volt, app/views/layouts/sysadmin.volt</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">Satellite sync</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/services/TenantSyncService.php</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">Nightly reconcile</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/tasks/SyncTask.php (sync reconcile)</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">Link constants</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">app/models/TenantSystemLinks.php (SYSTEMS, SYNC_*)</td></tr>
                    <tr><td class="px-4 py-2 text-slate-700">DB schemas</td><td class="px-4 py-2 text-slate-600 font-mono text-xs">resource/mariadb.sql, resource/database-schema.sql</td></tr>
                </tbody>
            </table>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.min.js"></script>
<script>
    mermaid.initialize({ startOnLoad: true, theme: 'neutral', securityLevel: 'loose' });
</script>
{% endblock %}
