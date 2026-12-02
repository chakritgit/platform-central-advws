# Phalcon PHP 5 Backend — Skills Reference

## 1. Project Structure

```
app/
├── config/           # DI services, router, loader, config
│   ├── config.php    # Phalcon\Config\Config — DB, app paths, JWT, RabbitMQ, SAML, SMTP
│   ├── loader.php    # Autoloader directory registration
│   ├── router.php    # All route definitions (730+ lines)
│   └── services.php  # DI container registrations (473 lines)
├── controllers/      # 46 controllers — one per resource
├── models/           # 46 Phalcon\Mvc\Model classes
├── services/         # 14 DI-registered service classes
├── helpers/          # 6 utility classes (resolvers, validators, encryption)
├── traits/           # ApiCrudTrait, TranslateUuidTrait
├── middleware/       # GatekeeperMiddleware (auth + multi-tenant scoping)
├── migrations/       # SQL migration files (NNN_description.sql)
├── workers/          # RabbitMQ consumer workers (6 workers)
├── tasks/            # CLI task dispatchers for workers
├── credentials/      # Service account JSON files (gitignored)
└── console.php       # CLI entry point
```

## 2. Entry Point & Bootstrap

### `public/index.php`

The application entry point. Defines `BASE_PATH` and `APP_PATH`, includes Composer autoloader, creates `FactoryDefault` DI, then includes the three config files in order:

```php
define('BASE_PATH', dirname(__DIR__));
define('APP_PATH', BASE_PATH . '/app');
require_once BASE_PATH . '/vendor/autoload.php';

$di = new FactoryDefault();
include APP_PATH . '/config/services.php';   // Register DI services
include APP_PATH . '/config/router.php';      // Define routes
include APP_PATH . '/config/loader.php';      // Register autoloader directories
```

CORS headers are set from `CORS_ALLOWED_ORIGINS` env var. `OPTIONS` requests return 204. Errors are caught and returned as JSON `{ status, message, file, line, trace }`.

### `app/config/loader.php`

Registers directories for Phalcon's autoloader:

```php
$loader = new \Phalcon\Autoload\Loader();
$loader->setDirectories([
    $config->application->apiControllersDir,
    $config->application->controllersDir,
    $config->application->modelsDir,
    $config->application->traitsDir,
    $config->application->middleWareDir,
    $config->application->servicesDir,
    $config->application->helpersDir,
]);
$loader->register();
```

All controllers, models, services, helpers, traits, and middleware are autoloaded by directory — no namespace declarations required in class files.

### `app/config/config.php`

Returns a `Phalcon\Config\Config` object. Key sections:

- **database**: adapter (Mysql/Postgresql), host, username, password, dbname, charset — all env-driven via `getenv()`
- **application**: directory paths (controllersDir, modelsDir, servicesDir, etc.), cacheDir, baseUri
- **jwt**: secret, ttl, issuer, audience
- **rabbitmq**: host, port, username, password, vhost, queue names (audit, automation, marketing, media, reporting, activity)
- **saml**: SP/IdP entity IDs, ACS/SLO URLs, x509 cert
- **encryption**: credentialsKey for encrypting stored API credentials
- **cookie**: signKey for signed cookies

## 3. Dependency Injection (`services.php`)

Services are registered on the DI container. Key shared services:

| Service Name | Class | Purpose |
|---|---|---|
| `config` | `Phalcon\Config\Config` | App configuration (shared) |
| `session` | `Phalcon\Session\Manager` | Session management with Stream adapter |
| `jwt` | `JwtService` | JWT issue/verify |
| `audit` | `AuditService` | Audit log dispatch (RabbitMQ or DB fallback) |
| `rabbitmq` | `RabbitMQService` | RabbitMQ publisher |
| `dispatcher` | `Phalcon\Mvc\Dispatcher` | Dispatcher with GatekeeperMiddleware attached |
| `db` | `Phalcon\Db\Adapter\Pdo\Mysql` | Database connection |
| `view` | `Phalcon\Mvc\View` | Volt + PHP view engines |
| `url` | `Phalcon\Mvc\Url` | URL resolver |
| `security` | `Phalcon\Encryption\Security` | Security utilities (work factor 12) |
| `cache` | `Phalcon\Storage\Adapter\Stream` | Cache (JSON serializer, 7200s lifetime) |
| `cookies` | `Phalcon\Http\Response\Cookies` | Signed cookies |
| `apicaller` | `ApiCallerService` | Internal API caller with own DB connection |
| `curl` | `CurlService` | cURL wrapper |
| `errorService` | `ErrorService` | Error handling |
| `emailService` | `EmailService` | SMTP2GO email sending |
| `flash` | `Phalcon\Flash\Direct` | Flash messages with Bootstrap classes |
| `modelsMetadata` | `MetaDataAdapter` | Model metadata (Memory) |

### Registering a New Service

```php
// In app/config/services.php
$di->setShared('myService', function () {
    $config = $this->getConfig();
    return new MyService($config->mySection->toArray());
});
```

Then access in any controller via `$this->di->get('myService')` or `$this->getDi()->get('myService')`.

### Volt View Engine

The view service registers `.volt` and `.phtml` engines. Volt has many custom compiler functions registered: `server()`, `number_format()`, `urldecode()`, `basename()`, `contains_text()`, `base64_encode()`, `json_encode()`, `json_encode_beautiful()`, `ceil()`, `floor()`, `round()`, `format_minutes()`, `date()`, `date_time()`, `time()`, `from_unixtime()`, `http_build_query()`, `datetimeLocal()`, `str_replace()`, `strtotime()`, `bankAccountNumberDisplay()`.

## 4. Routing (`router.php`)

### Conventions

- All API routes use RESTful verbs: `addGet`, `addPost`, `addPut`, `addDelete`
- Resource paths use plural nouns: `/api/v1/campaigns`, `/api/v1/tasks`
- UUID path parameters use regex pattern: `([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})`
- Both `/api/<resource>` and `/api/v1/<resource>` aliases are registered
- Controller names use snake_case in the array: `['controller' => 'campaigns', 'action' => 'index']`
- Trailing slashes are removed: `$router->removeExtraSlashes(true)`
- Default route falls back to `index/index`

### Standard CRUD Route Set

```php
$uuid = '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})';

$router->addGet('/api/v1/campaigns', ['controller' => 'campaigns', 'action' => 'index']);
$router->addGet('/api/v1/campaigns/{publicId:' . $uuid . '}', ['controller' => 'campaigns', 'action' => 'show']);
$router->addPost('/api/v1/campaigns', ['controller' => 'campaigns', 'action' => 'create']);
$router->addPut('/api/v1/campaigns/{publicId:' . $uuid . '}', ['controller' => 'campaigns', 'action' => 'update']);
$router->addDelete('/api/v1/campaigns/{publicId:' . $uuid . '}', ['controller' => 'campaigns', 'action' => 'delete']);
```

### Nested Routes

```php
$router->addGet('/api/quotations/{quotationPublicId:' . $uuid . '}/items', [
    'controller' => 'quotation_items', 'action' => 'index'
]);
```

### Public Routes (No Auth Required)

Defined in `GatekeeperMiddleware::$publicRoutes`: `/logincrm`, `/saml/*`, `/api/auth/login`, `/api/staff/auth/login`, `/set-password`, and any URI ending in `/telephony`.

## 5. Controller Pattern — `ApiCrudTrait`

Most CRUD controllers follow the same pattern using `ApiCrudTrait`.

### Minimal Controller Example

```php
<?php
declare(strict_types=1);

use Phalcon\Mvc\Controller;
use Phalcon\Http\Response;

class CampaignsController extends Controller
{
    use ApiCrudTrait;

    protected string $modelClass = Campaigns::class;
    protected string $entityName = 'campaigns';

    public function indexAction(): Response
    {
        return $this->listRecords();
    }

    public function showAction(string $publicId): Response
    {
        return $this->getRecord($publicId);
    }

    public function createAction(): Response
    {
        return $this->createRecord([
            'source_key' => 'required|string',
            'source_label' => 'required|string',
            'is_active' => 'int',
            'sort_order' => 'int',
        ]);
    }

    public function updateAction(string $publicId): Response
    {
        return $this->updateRecord($publicId, [
            'source_key' => 'string',
            'source_label' => 'string',
            'is_active' => 'int',
            'sort_order' => 'int',
        ]);
    }

    public function deleteAction(string $publicId): Response
    {
        return $this->deleteRecord($publicId);
    }

    protected function listExtraConditions(): array
    {
        $search = $this->request->getQuery('search', 'string');
        $conditions = '';
        $bind = [];
        if ($search) {
            $conditions = '(source_key LIKE :search: OR source_label LIKE :search:)';
            $bind['search'] = '%' . $search . '%';
        }
        return ['conditions' => $conditions, 'bind' => $bind];
    }
}
```

### `ApiCrudTrait` Capabilities

The trait provides these protected methods:

- **`listRecords()`** — Paginated list with tenant/company/territory scoping. Supports `page`, `per_page` (max 100) query params. Calls `listExtraConditions()` for custom filters.
- **`getRecord(string $publicId, array $relations = [])`** — Single record by UUID with optional eager-loaded relations.
- **`createRecord(array $fieldRules)`** — Validates input, generates `public_id`, inserts via raw SQL, triggers audit log. Returns 201.
- **`updateRecord(string $publicId, array $fieldRules)`** — Finds by UUID+tenant, validates, updates via raw SQL, triggers audit log.
- **`deleteRecord(string $publicId)`** — Finds by UUID+tenant, deletes, triggers audit log.
- **`validateInput(array $input, array $rules, bool $requireRequired = true)`** — Field validation with pipe-separated rules.

### Field Validation Rules

Rules use `|`-separated format: `'field' => 'required|type'`

| Type | Behavior |
|---|---|
| `required` | Must be present and non-empty |
| `string` | Cast to string |
| `int` | Must be numeric, cast to int |
| `bool` | Filter_var boolean, cast to int |
| `float` | Must be numeric, cast to float |
| `email` | Must pass FILTER_VALIDATE_EMAIL |

### Overridable Hooks

- **`listExtraConditions(): array`** — Add custom WHERE conditions for list queries
- **`createDefaults(): array`** — Inject default values on create
- **`serializeRecord($record): array`** — Customize record serialization (default: `$record->toArray()`)
- **`modelHasColumn(string $modelClass, string $column): bool`** — Check if model has a column

### Custom Logic in Actions

Controllers can add custom logic before/after calling trait methods. Example from `CampaignsController::createAction()`:

```php
public function createAction(): Response
{
    $input = $this->request->getJsonRawBody(true) ?? $_POST;
    $sortOrder = (int) ($input['sort_order'] ?? 0);
    $tenantId = $this->getTenantId();

    if ($sortOrder > 0 && $tenantId) {
        $db = $this->getDi()->get('db');
        $db->execute(
            'UPDATE `campaigns` SET `sort_order` = `sort_order` + 1 WHERE `tenant_id` = ? AND `sort_order` >= ?',
            [$tenantId, $sortOrder]
        );
    }

    return $this->createRecord([...]);
}
```

### Getting Auth Context

```php
$auth = $this->getAuthContext();    // Returns array from DI 'authContext'
$tenantId = $this->getTenantId();   // Shortcut for $auth['tenant_id']
```

## 6. Model Pattern — `TranslateUuidTrait`

### Minimal Model Example

```php
<?php
declare(strict_types=1);

use Phalcon\Mvc\Model;

class Campaigns extends Model
{
    public const TABLE_NAME = 'campaigns';

    use TranslateUuidTrait;

    public function initialize(): void
    {
        $this->setSource(self::TABLE_NAME);
        $this->belongsTo('tenant_id', 'Tenants', 'id', ['alias' => 'Tenant']);
    }
}
```

### `TranslateUuidTrait` Capabilities

- **`beforeValidationOnCreate()`** — Auto-generates UUIDv4 for `public_id` if empty
- **`generateUuid(): string`** — Native PHP UUIDv4 generation using `random_bytes()`
- **`findByUuid(string $uuid, ?int $companyId = null)`** — Find by `public_id` with optional company scoping
- **`getIdByUuid(string $uuid, ?int $companyId = null): ?int`** — Translate UUID to internal integer ID

### Model Relationships

```php
// In initialize()
$this->belongsTo('tenant_id', 'Tenants', 'id', ['alias' => 'Tenant']);
$this->belongsTo('company_id', 'Companies', 'id', ['alias' => 'Company']);
$this->hasOne('id', 'SomeModel', 'foreign_key', ['alias' => 'Relation']);
```

### JSON Field Setters

For models with JSON columns (e.g., `custom_data`, `query_definition`, `layout_config`), create setter methods. `ApiCrudTrait` auto-detects array values and calls `set<Field>()` methods:

```php
public function setCustomData(array $data): void
{
    $this->custom_data = json_encode($data);
}
```

The trait's create/update logic checks for setters matching the field name pattern `set` + PascalCase(field_name).

## 7. Middleware — `GatekeeperMiddleware`

Attached to the dispatcher via events manager in `services.php`. Runs `beforeExecuteRoute` and `afterExecuteRoute`.

### Authentication Flow

1. Check if URI is in `$publicRoutes` — if so, allow
2. Try JWT auth: extract `Authorization: Bearer <token>` header, verify via `JwtService`
3. Try session auth: read `auth` from session (or `staff_auth` for staff users)
4. If no auth found: redirect to login (API requests get 401 JSON, web requests get redirect)
5. Mount auth context to DI as `authContext`
6. Register model query interceptor for tenant/company/territory scoping

### Auth Context Structure

```php
[
    'user_id' => int|null,
    'tenant_id' => int|null,
    'role_id' => int|null,
    'territory_id' => int|null,
    'email' => string|null,
    'company_id' => int|null,    // From X-Company-Id header
    'is_staff' => bool,           // Only for staff auth
    'staff_id' => int|null,       // Only for staff auth
]
```

### Multi-Tenant Scoping

The middleware intercepts `model:beforeQuery` events and injects WHERE clauses:

- **Tenant scoping**: Models in `$tenantScopedModels` get `WHERE tenant_id = {id}` injected
- **Company scoping**: When `X-Company-Id` header is present, models in `$companyScopedModels` get `WHERE company_id = {id}` injected
- **Territory scoping**: Models in `$territoryScopedModels` get territory filtering via `TerritoryResolver`

### Field-Level Security (afterExecuteRoute)

After controller execution, `FieldSecurityResolver` checks `field_security_matrices` for the user's role. Restricted fields are nullified/removed from the response JSON.

### Adding a Model to Scoping Arrays

When creating a new tenant-scoped model, add it to the appropriate array in `GatekeeperMiddleware`:

```php
private array $tenantScopedModels = [
    // ... existing models
    'MyNewModel',        // Add here
];

private array $companyScopedModels = [
    // ... existing models
    'MyNewModel',        // Add here if company-scoped
];
```

## 8. Services

### `JwtService`

- `issue(array $payload): string` — Creates JWT with iss/aud/iat/exp claims
- `verify(string $token): ?array` — Decodes and verifies, returns payload or null
- `extractFromHeader(?string $authHeader): ?string` — Extracts Bearer token from header

### `AuditService`

- `log(action, table, recordPublicId, oldValue, newValue)` — Dispatches to RabbitMQ audit_queue, falls back to synchronous DB insert
- `logRead()`, `logCreate()`, `logUpdate()`, `logDelete()` — Convenience methods

### `RabbitMQService`

- `publish(string $queueName, array $payload): bool` — Generic publish with persistent delivery
- `publishAudit()`, `publishAutomation()`, `publishMedia()`, `publishMarketing()` — Queue-specific helpers
- Uses `PhpAmqpLib\Connection\AMQPStreamConnection` with dead-letter exchange support

### Other Services

- **`AuthService`** — Login/authentication logic
- **`EmailService`** — SMTP2GO API integration
- **`CurlService`** — cURL wrapper for external API calls
- **`ApiCallerService`** — Internal API caller with own DB connection
- **`ErrorService`** — Centralized error handling
- **`LineAuthService`** — LINE platform OAuth
- **`CallDispositionService`** — Telephony call disposition
- **`ActivityService`** — Activity logging
- **`AutomationDispatcher`** / **`AutomationEvaluator`** — Workflow automation engine
- **`MediaProcessingService`** — Media file processing

## 9. Helpers

| Helper | Purpose |
|---|---|
| `FieldSecurityResolver` | Resolves restricted fields per role+tenant, filters payloads |
| `TenantResolver` | Resolves tenant context from request |
| `TerritoryResolver` | Returns authorized territory IDs for a given territory (tree traversal) |
| `CredentialEncryption` | Encrypt/decrypt stored API credentials using `ENCRYPTION_CREDENTIALS_KEY` |
| `AuditQueryBuilder` | Builds audit log query filters |
| `ActivityPayloadValidator` | Validates activity payload structure |

## 10. Migrations

SQL files in `app/migrations/` with naming convention `NNN_description.sql` (zero-padded 3-digit sequence).

Example migration (`033_campaigns.sql`):

```sql
CREATE TABLE IF NOT EXISTS `campaigns` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `public_id` CHAR(36) NOT NULL,
    `tenant_id` INT UNSIGNED NOT NULL,
    `source_key` VARCHAR(100) NOT NULL,
    `source_label` VARCHAR(255) NOT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `sort_order` INT NOT NULL DEFAULT 0,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_public_id` (`public_id`),
    KEY `idx_tenant` (`tenant_id`),
    KEY `idx_tenant_key` (`tenant_id`, `source_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
```

### Standard Table Conventions

- `id` — INT UNSIGNED AUTO_INCREMENT primary key
- `public_id` — CHAR(36) UUID v4, UNIQUE, used for all external API references
- `tenant_id` — INT UNSIGNED, indexed, for multi-tenant isolation
- `company_id` — INT UNSIGNED NULLABLE, for company-scoped models
- `territory_id` — INT UNSIGNED NULLABLE, for territory-scoped models
- `created_at` / `updated_at` — DATETIME with defaults
- `is_active` — TINYINT(1) for soft-enable flags

## 11. Async Workers

Workers consume RabbitMQ queues. Each worker is paired with a task that dispatches it.

| Worker | Queue | Task |
|---|---|---|
| `ActivityWorker` | activity_queue | `ActivityTask` |
| `AutomationWorker` | automation_queue | `AutomationTask` |
| `MarketingWorker` | marketing_queue | `MarketingTask` |
| `MediaWorker` | media_processing_queue | `MediaTask` |
| `ReportingWorker` | reporting_queue | `ReportingTask` |

Workers are PHP CLI scripts that connect to RabbitMQ, consume messages, and process them. Tasks are the entry points that start workers.

## 12. Response Envelope

All API responses follow this JSON structure:

### Success

```json
{
    "status": "success",
    "data": { ... } | [ ... ],
    "meta": {
        "pagination": {
            "page": 1,
            "per_page": 20,
            "total": 100,
            "total_pages": 5
        }
    }
}
```

### Error

```json
{
    "status": "error",
    "message": "Human-readable error description",
    "code": "NOT_FOUND"
}
```

### Common Error Codes

| Code | HTTP Status | Meaning |
|---|---|---|
| `NOT_FOUND` | 404 | Record not found |
| `VALIDATION_ERROR` | 422 | Input validation failed |
| `DELETE_ERROR` | 422 | Delete operation failed |
| `LOAD_ERROR` | 500 | Failed to load created record |

## 13. Environment Variables

Key env vars (see `.env.example`):

- `DB_ADAPTER`, `DB_HOST`, `DB_USERNAME`, `DB_PASSWORD`, `DB_NAME`, `DB_CHARSET`
- `JWT_SECRET`, `JWT_TTL`, `JWT_ISSUER`, `JWT_AUDIENCE`
- `RABBITMQ_HOST`, `RABBITMQ_PORT`, `RABBITMQ_USER`, `RABBITMQ_PASSWORD`, `RABBITMQ_VHOST`
- `SAML_*` — SAML SSO configuration
- `CORS_ALLOWED_ORIGINS` — Comma-separated allowed origins
- `APP_DEBUG` — Enable debug mode
- `APP_LOGIN_PATH` — Login page path (default: `/logincrm`)

## 14. Docker Build

The Dockerfile uses a multi-stage build:

1. **Stage 1 (frontend-builder)**: `node:20-bookworm-slim` — installs Svelte deps, runs `npm run build`, outputs to `/app/svelte/build`
2. **Stage 2 (API)**: `phalconphp/cphalcon:v5.9.2-php8.4` — installs RabbitMQ/SAML/MySQL/BCMath extensions, Composer deps, copies compiled frontend to `/app/public`

Production: PHP-FPM serves both API and static frontend files. Development: Vite dev server runs separately with proxy to PHP-FPM.
