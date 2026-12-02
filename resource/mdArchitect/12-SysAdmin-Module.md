# 12 — SysAdmin Module (System Admin Portal)

Working diagram of the `/sysadmin` portal, generated from the current codebase.
Scope: `SysLoginController`, `SysAdminController`, `app/views/sysadmin/*`,
`layouts/sysadmin.volt`, `TenantSyncService`, `SyncTask`, `EmailService`.

---

## 1. Route map

All routes are registered in `app/config/router.php` (lines ~260–378).
Phalcon matches routes in reverse order — the sysadmin block sits after the
catch-all legacy `/dashboard{params:.*}` and `/api{params:.*}` routes so these
specific paths win.

```mermaid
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
```

---

## 2. Login & session model

`SysLoginController` is a dedicated portal login — separate from the app
login (`/login` → `LoginController`, session key `auth`). Success writes
**both** `sys_auth` (portal credential) and `auth` (keeps `/dashboard`
links and forced password change working).

```mermaid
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
            SL-->>B: warning → /dashboard/change-password
        else
            SL-->>B: redirect sys_return_url or /sysadmin
        end
    end

    SA->>B: GET /sysadmin/login/logout
    SL->>S: remove sys_auth only (auth untouched)
    SL-->>B: /sysadmin/login
```

---

## 3. Per-request guard — `SysAdminController::initialize()`

Runs before **every** action (including `api*`). Three gates:

```mermaid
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
    I -- no --> I2["redirect /dashboard/change-password"]
    H -- no --> J["view->setVar('user')<br/>shareLocaleToView()"]
    J --> K[Action executes]
```

> Re-verifying the role on every request catches a Super Admin demoted
> while their `sys_auth` session is still alive.

---

## 4. Screens & actions → views

`layouts/sysadmin.volt` renders nav: Dashboard, Tenants, "Back to App"
(`→ /dashboard`), language switcher (POST `/sysadmin/portal/set-language`),
profile, logout (`/sysadmin/login/logout`).

```mermaid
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
```

---

## 5. Tenant lifecycle details

### Create (`tenantsStoreAction`)

```mermaid
flowchart LR
    IN["POST name, slug, status,<br/>plan, billing_email"] --> VAL{tenantInput +<br/>validateTenantInput}
    VAL -- fail --> ERR["flash error → /sysadmin/tenants/create"]
    VAL -- ok --> DUP{slug unique?}
    DUP -- no --> ERR
    DUP -- yes --> INS["INSERT INTO tenants<br/>(public_id=UUID(), ...) NOW()"]
    INS --> MAP["INSERT IGNORE tenant_user_map<br/>creator → tenant_admin"]
    MAP --> OK["flash success → /sysadmin/tenants"]
```

### Update (`tenantsUpdateAction`)

Same validation → `UPDATE tenants` → **`tenantSyncService->syncTenantLinks($id)`**
re-pushes the row to every live satellite link; any failure flashes
`links_resync_failed` and stays on the edit page.

### Delete (`tenantsDeleteAction` / `apiTenantDeleteAction`)

`deleteTenantCascade()` inside `db->begin()/commit()`:

```mermaid
flowchart TD
    DEL["DELETE tenants #{id}"] --> C1["companies WHERE tenant_id"]
    C1 --> C2["per company_id:<br/>company_attribute_values,<br/>custom_attributes, tenant_languages,<br/>company_user_map, activity_logs"]
    C2 --> C3["admin_users.default_company_id = NULL"]
    C3 --> C4["DELETE companies"]
    C4 --> C5["DELETE tenant_system_links"]
    C5 --> C6["DELETE tenant_user_map"]
    C6 --> C7["notification tables WHERE<br/>central_tenant_id (5 tables)"]
    C7 --> C8["DELETE tenants"]
```

The `admin_users` rows themselves are kept — they may belong to other
tenants.

---

## 6. Satellite link sync (`tenant_system_links`)

Systems (`TenantSystemLinks::SYSTEMS`): `adc`, `adapter-crm`, `crm`,
`executive`, `finance`, `hr`, `operations`. Each link stores
`remote_public_id` (the tenant's identity **in that satellite**) and
`sync_status` ∈ `pending | synced | failed | unlinked`.

```mermaid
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
```

Entry points:

| Trigger | Call |
|---|---|
| `linksStoreAction` (add/edit link) | `syncLinkById($linkId)` |
| `linksSyncAction` (manual retry) | `syncLinkById($linkId)` |
| `tenantsUpdateAction` (tenant edit) | `syncTenantLinks($id)` — all live links |
| `SyncTask` CLI `php app/console.php sync reconcile` (nightly) | `reconcileAll()` — re-sync all live links + report **orphans** (remote tenant rows no link claims; reported, not deleted) |

`uq_system_remote (system, remote_public_id)` is global — `linksStore`
refuses to re-point a remote row owned by another tenant.
`uq_tenant_system (tenant_id, system)` keeps links 1:1 per system
(`INSERT ... ON DUPLICATE KEY UPDATE`).

---

## 7. Tenant admin users & invite email

```mermaid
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
```

Update/delete notes:

- `tenantUsersUpdateAction` rewrites `admin_users` (name/email/global
  role), `tenant_user_map.role`, and rebuilds `company_user_map` rows for
  that tenant via `syncCompanyAccess` (validates company ids belong to the
  tenant).
- `tenantUsersDeleteAction` removes only the tenant's map rows — the
  `admin_users` row survives for other tenants; deleting yourself is
  blocked.

---

## 8. Data model touched by sysadmin

```mermaid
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
        enum sync_status "pending|synced|failed|unlinked"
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
```

---

## 9. Cross-cutting services

| Service | Role in sysadmin |
|---|---|
| `tenantSyncService` (`TenantSyncService`) | Direct-write upsert of `tenants` rows into satellite schemas; records `sync_status`/`last_error` on the link; `reconcileAll()` for nightly job |
| `emailService` (`EmailService`) | `queueEmail()` → `email_outbox`; `EmailTask`/`sendInternal()` drains via SMTP2GO |
| `locale` (`LocaleService` + `HasLocale`) | `sysadmin.*` translation keys; `active_language` session; `setLanguage` actions persist `admin_users.preferred_language` |
| `session` | `sys_auth` (portal), `auth` (app), `sys_return_url`, `active_language` |
| `db` | Central MariaDB (`config.database`); satellites get separate `Pdo\Mysql` adapters built in `TenantSyncService::remoteDb()` |

---

## 10. File map

| Concern | File |
|---|---|
| Routes | `app/config/router.php` (~L260–378) |
| Portal login | `app/controllers/SysLoginController.php` |
| Portal actions + guard + JSON API | `app/controllers/SysAdminController.php` |
| Views | `app/views/sysadmin/*.volt`, `app/views/layouts/sysadmin.volt` |
| Satellite sync | `app/services/TenantSyncService.php` |
| Nightly reconcile | `app/tasks/SyncTask.php` (`sync reconcile`) |
| Invite email | `SysAdminController::queueInviteEmail()` → `EmailService` → `EmailTask` |
| Link constants | `app/models/TenantSystemLinks.php` (`SYSTEMS`, `SYNC_*`) |
| DB schemas | `resource/mariadb.sql`, `resource/database-schema.sql` |
