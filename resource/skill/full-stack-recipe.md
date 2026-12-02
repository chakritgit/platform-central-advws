# Full-Stack Recipe — Adding a New CRUD Entity

This guide walks through adding a new entity (e.g., "Task Categories") across all three layers: Phalcon backend, Svelte frontend, and Tailwind UI.

## Overview

```
Backend (Phalcon)                    Frontend (Svelte)                Styling (Tailwind)
┌─────────────────────┐              ┌──────────────────────┐        ┌──────────────────┐
│ 1. Migration SQL     │              │ 6. Store (cache)      │        │ 8. Semantic       │
│ 2. Model             │   API ────→  │ 7. Page (+page.svelte)│  CSS ← │    classes only   │
│ 3. Controller        │              │    Modal, Table, Form │        │    (auto-built)   │
│ 4. Routes            │              └──────────────────────┘        └──────────────────┘
│ 5. Middleware scoping│
└─────────────────────┘
```

## Step 1: Create Migration SQL

Create `app/migrations/NNN_entity_name.sql` with the next sequential number.

```sql
CREATE TABLE IF NOT EXISTS `task_categories` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `public_id` CHAR(36) NOT NULL,
    `tenant_id` INT UNSIGNED NOT NULL,
    `reason_key` VARCHAR(100) NOT NULL,
    `reason_label` VARCHAR(255) NOT NULL,
    `category` VARCHAR(50) NOT NULL DEFAULT 'general',
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `sort_order` INT NOT NULL DEFAULT 0,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_public_id` (`public_id`),
    KEY `idx_tenant` (`tenant_id`),
    KEY `idx_tenant_key` (`tenant_id`, `reason_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
```

### Required Columns

| Column | Type | Purpose |
|---|---|---|
| `id` | INT UNSIGNED AUTO_INCREMENT | Internal primary key |
| `public_id` | CHAR(36) UNIQUE | UUID v4 for external API |
| `tenant_id` | INT UNSIGNED, indexed | Multi-tenant isolation |
| `company_id` | INT UNSIGNED NULLABLE | Company scoping (if needed) |
| `territory_id` | INT UNSIGNED NULLABLE | Territory scoping (if needed) |
| `created_at` | DATETIME | Record creation |
| `updated_at` | DATETIME | Record modification |

## Step 2: Create Phalcon Model

Create `app/models/TaskCategories.php`:

```php
<?php
declare(strict_types=1);

use Phalcon\Mvc\Model;

class TaskCategories extends Model
{
    public const TABLE_NAME = 'task_categories';

    use TranslateUuidTrait;

    public function initialize(): void
    {
        $this->setSource(self::TABLE_NAME);
        $this->belongsTo('tenant_id', 'Tenants', 'id', ['alias' => 'Tenant']);
    }
}
```

### Key Points

- Class name is PascalCase plural (matches table name)
- `TABLE_NAME` constant matches the SQL table
- `TranslateUuidTrait` provides UUID generation and `findByUuid()` / `getIdByUuid()`
- Define relationships in `initialize()` using Phalcon's `belongsTo` / `hasMany` / `hasOne`
- No namespace needed — autoloader registers by directory

## Step 3: Create Phalcon Controller

Create `app/controllers/TaskCategoriesController.php`:

```php
<?php
declare(strict_types=1);

use Phalcon\Mvc\Controller;
use Phalcon\Http\Response;

class TaskCategoriesController extends Controller
{
    use ApiCrudTrait;

    protected string $modelClass = TaskCategories::class;
    protected string $entityName = 'task_categories';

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
            'reason_key' => 'required|string',
            'reason_label' => 'required|string',
            'category' => 'string',
            'is_active' => 'int',
            'sort_order' => 'int',
        ]);
    }

    public function updateAction(string $publicId): Response
    {
        return $this->updateRecord($publicId, [
            'reason_key' => 'string',
            'reason_label' => 'string',
            'category' => 'string',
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
            $conditions = '(reason_key LIKE :search: OR reason_label LIKE :search:)';
            $bind['search'] = '%' . $search . '%';
        }

        return ['conditions' => $conditions, 'bind' => $bind];
    }
}
```

### Key Points

- Controller name: PascalCase + `Controller` suffix
- `$modelClass` — the model class string
- `$entityName` — snake_case table name (used in error messages and audit logs)
- `createAction` field rules: `'field' => 'required|type'` (pipe-separated)
- `updateAction` field rules: same but without `required` (partial updates allowed)
- Override `listExtraConditions()` for custom search/filter logic
- For custom logic before/after CRUD, add code in the action method before/after the trait call

## Step 4: Register Routes

Add to `app/config/router.php` in the v1 API section:

```php
// Task Categories
$router->addGet('/api/v1/task-categories', ['controller' => 'task_categories', 'action' => 'index']);
$router->addGet('/api/v1/task-categories/{publicId:' . $uuid . '}', ['controller' => 'task_categories', 'action' => 'show']);
$router->addPost('/api/v1/task-categories', ['controller' => 'task_categories', 'action' => 'create']);
$router->addPut('/api/v1/task-categories/{publicId:' . $uuid . '}', ['controller' => 'task_categories', 'action' => 'update']);
$router->addDelete('/api/v1/task-categories/{publicId:' . $uuid . '}', ['controller' => 'task_categories', 'action' => 'delete']);
```

Optionally add non-versioned aliases:

```php
$router->addGet('/api/task-categories', ['controller' => 'task_categories', 'action' => 'index']);
// ... etc
```

### Key Points

- `$uuid` variable is already defined in `router.php` as the UUID regex pattern
- Controller name in route array is snake_case: `'task_categories'`
- Action names match method names without `Action` suffix: `'index'`, `'show'`, `'create'`, `'update'`, `'delete'`

## Step 5: Register in GatekeeperMiddleware

If the entity is tenant-scoped, add the model name to `app/middleware/GatekeeperMiddleware.php`:

```php
private array $tenantScopedModels = [
    // ... existing models
    'TaskCategories',
];
```

If the entity is also company-scoped:

```php
private array $companyScopedModels = [
    // ... existing models
    'TaskCategories',
];
```

If the entity is territory-scoped:

```php
private array $territoryScopedModels = [
    // ... existing models
    'TaskCategories',
];
```

### Key Points

- Use the **PascalCase model class name** (not snake_case)
- Only add to arrays that match the table's scoping columns
- The middleware auto-injects `WHERE tenant_id = ?`, `WHERE company_id = ?`, or territory filters
- `ApiCrudTrait` also checks `modelHasColumn()` before applying scoping, so adding a model that doesn't have the column is safe but unnecessary

## Step 6: Create Svelte Store

Create `svelte/src/lib/stores/taskCategories.ts`:

```typescript
import { writable } from 'svelte/store';
import { api } from '$lib/api/client';

export interface TaskCategoryOption {
  value: string;
  label: string;
}

interface CacheEntry {
  data: TaskCategoryOption[];
  loading: boolean;
  error: string | null;
}

const cache = writable<CacheEntry>({ data: [], loading: false, error: null });

export const taskCategories = {
  subscribe: cache.subscribe,

  async fetch(): Promise<TaskCategoryOption[]> {
    cache.update((c) => ({ ...c, loading: true, error: null }));
    try {
      const res = await api.get<{
        reason_key: string;
        reason_label: string;
        is_active: number;
        sort_order: number;
      }[]>('/api/v1/task-categories', { per_page: 100 });

      const data = (res.data ?? [])
        .filter((r) => r.is_active)
        .sort((a, b) => (a.sort_order ?? 0) - (b.sort_order ?? 0))
        .map((r) => ({ value: r.reason_key, label: r.reason_label }));

      cache.set({ data, loading: false, error: null });
      return data;
    } catch (e: any) {
      const msg = e.message ?? 'Failed to load task categories';
      cache.update((c) => ({ ...c, loading: false, error: msg }));
      return [];
    }
  },

  get(): TaskCategoryOption[] {
    let entry: CacheEntry | undefined;
    cache.subscribe((c) => { entry = c; })();
    return entry?.data ?? [];
  },

  async getOrFetch(): Promise<TaskCategoryOption[]> {
    const cached = this.get();
    if (cached.length > 0) {
      this.fetch().catch(() => {});
      return cached;
    }
    return this.fetch();
  },

  invalidate(): void {
    cache.set({ data: [], loading: false, error: null });
  },
};
```

### Key Points

- Store exports an object with `subscribe`, `fetch`, `get`, `getOrFetch`, `invalidate`
- `getOrFetch()` returns cached data immediately and refreshes in background
- `invalidate()` clears cache (call after create/update/delete)
- API path matches the route registered in Step 4

## Step 7: Create Svelte Page

Create `svelte/src/routes/settings/task-categories/+page.svelte`:

```svelte
<script lang="ts">
  import { api } from '$lib/api/client';
  import ConfirmModal from '$lib/components/ConfirmModal.svelte';
  import { toast } from '$lib/stores/toast';

  interface TaskCategory {
    public_id: string;
    tenant_id: number;
    reason_key: string;
    reason_label: string;
    category: string;
    is_active: number;
    sort_order: number;
  }

  let reasons = $state<TaskCategory[]>([]);
  let loading = $state(false);
  let error = $state<string | null>(null);

  let showModal = $state(false);
  let editing = $state<TaskCategory | null>(null);
  let deleteTarget = $state<TaskCategory | null>(null);
  let saving = $state(false);

  let form = $state({
    reason_key: '',
    reason_label: '',
    category: 'general',
    is_active: 1,
    sort_order: 0,
  });

  async function loadReasons() {
    loading = true;
    error = null;
    try {
      const res = await api.get<TaskCategory[]>('/api/v1/task-categories', { per_page: 100 });
      reasons = (res.data ?? []).sort((a, b) => (a.sort_order ?? 0) - (b.sort_order ?? 0));
    } catch (e: any) {
      error = e.message ?? 'Failed to load task categories';
    } finally {
      loading = false;
    }
  }

  function openCreate() {
    editing = null;
    form = { reason_key: '', reason_label: '', category: 'general', is_active: 1, sort_order: reasons.length + 1 };
    showModal = true;
  }

  function openEdit(r: TaskCategory) {
    editing = r;
    form = { reason_key: r.reason_key, reason_label: r.reason_label, category: r.category, is_active: r.is_active, sort_order: r.sort_order };
    showModal = true;
  }

  async function saveReason() {
    error = null;
    if (!form.reason_key.trim() || !form.reason_label.trim()) {
      error = 'Reason key and label are required.';
      return;
    }

    const payload = {
      reason_key: form.reason_key.trim().toLowerCase().replace(/\s+/g, '_'),
      reason_label: form.reason_label.trim(),
      category: form.category,
      is_active: form.is_active ? 1 : 0,
      sort_order: form.sort_order,
    };

    saving = true;
    try {
      const path = editing ? `/api/v1/task-categories/${editing.public_id}` : '/api/v1/task-categories';
      const method = editing ? 'put' : ('post' as const);
      await api[method](path, payload);
      showModal = false;
      toast.success(editing ? 'Reason updated' : 'Reason created');
      loadReasons();
    } catch (e: any) {
      error = e.message ?? 'Failed to save';
    } finally {
      saving = false;
    }
  }

  async function confirmDelete() {
    if (!deleteTarget) return;
    error = null;
    try {
      await api.delete(`/api/v1/task-categories/${deleteTarget.public_id}`);
      deleteTarget = null;
      toast.success('Reason deleted');
      loadReasons();
    } catch (e: any) {
      error = e.message ?? 'Failed to delete';
    }
  }

  async function toggleActive(r: TaskCategory) {
    try {
      await api.put(`/api/v1/task-categories/${r.public_id}`, {
        reason_key: r.reason_key,
        reason_label: r.reason_label,
        category: r.category,
        is_active: r.is_active ? 0 : 1,
        sort_order: r.sort_order,
      });
      loadReasons();
    } catch (e: any) {
      error = e.message ?? 'Failed to toggle';
    }
  }

  loadReasons();
</script>

<div class="space-y-6">
  <div>
    <h1 class="text-2xl font-bold text-text-primary">Task Categories</h1>
    <p class="text-sm text-text-secondary mt-1">
      Manage task categories for your organization.
    </p>
  </div>

  {#if error}
    <div class="rounded-lg bg-danger/10 border border-danger/20 p-4 text-sm text-danger">
      {error}
    </div>
  {/if}

  <div class="flex items-center justify-between">
    <h2 class="text-lg font-semibold text-text-primary">All Reasons</h2>
    <button
      type="button"
      onclick={openCreate}
      class="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-primary hover:bg-primary/90 text-white text-sm font-medium transition-colors"
    >
      <svg class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
        <path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4" />
      </svg>
      Add Reason
    </button>
  </div>

  {#if loading}
    <div class="space-y-2">
      {#each Array(4) as _}
        <div class="h-12 rounded-lg bg-surface-muted animate-pulse"></div>
      {/each}
    </div>
  {:else if reasons.length === 0}
    <div class="py-12 text-center rounded-lg border border-dashed border-border">
      <p class="text-sm text-text-muted">No task categories defined yet. Click "Add Category" to create one.</p>
    </div>
  {:else}
    <div class="overflow-x-auto rounded-xl border border-border shadow-sm">
      <table class="min-w-full divide-y divide-border text-sm">
        <thead class="bg-surface-muted">
          <tr>
            <th class="px-5 py-3 text-left text-xs font-semibold uppercase tracking-wider text-text-secondary">Label</th>
            <th class="px-5 py-3 text-left text-xs font-semibold uppercase tracking-wider text-text-secondary">Key</th>
            <th class="px-5 py-3 text-left text-xs font-semibold uppercase tracking-wider text-text-secondary">Category</th>
            <th class="px-5 py-3 text-center text-xs font-semibold uppercase tracking-wider text-text-secondary">Status</th>
            <th class="px-5 py-3 text-right text-xs font-semibold uppercase tracking-wider text-text-secondary">Actions</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-border bg-surface">
          {#each reasons as r}
            <tr class="hover:bg-surface-muted transition-colors">
              <td class="px-5 py-3 text-md font-medium text-text-primary">{r.reason_label}</td>
              <td class="px-5 py-3 text-xs">
                <code class="px-2 py-0.5 rounded bg-surface-muted font-mono text-text-secondary border border-border">{r.reason_key}</code>
              </td>
              <td class="px-5 py-3 text-xs text-text-secondary">{r.category}</td>
              <td class="px-5 py-3 text-xs text-center">
                <button
                  type="button"
                  onclick={() => toggleActive(r)}
                  class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium transition-colors
                    {r.is_active ? 'bg-success/10 text-success hover:bg-success/20' : 'bg-surface-muted text-text-muted hover:bg-border'}"
                >
                  <span class="w-1.5 h-1.5 rounded-full {r.is_active ? 'bg-success' : 'bg-text-muted'}"></span>
                  {r.is_active ? 'Active' : 'Inactive'}
                </button>
              </td>
              <td class="px-5 py-3 text-right text-xs whitespace-nowrap">
                <button type="button" onclick={() => openEdit(r)} class="text-primary hover:underline mr-3">Edit</button>
                <button type="button" onclick={() => (deleteTarget = r)} class="text-danger hover:underline">Delete</button>
              </td>
            </tr>
          {/each}
        </tbody>
      </table>
    </div>
  {/if}
</div>

{#if showModal}
  <div class="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4">
    <div class="w-full max-w-md bg-surface rounded-xl shadow-xl border border-border p-6">
      <h2 class="text-lg font-semibold text-text-primary mb-4">
        {editing ? 'Edit Task Category' : 'Add Task Category'}
      </h2>
      <form onsubmit={(e) => { e.preventDefault(); saveReason(); }} class="space-y-3">
        <div>
          <label for="lr-key" class="block text-xs font-medium text-text-secondary mb-1">Reason Key (snake_case)</label>
          <input
            id="lr-key"
            type="text"
            bind:value={form.reason_key}
            placeholder="e.g. price_too_high"
            required
            pattern="[a-z_][a-z0-9_]*"
            disabled={!!editing}
            class="w-full px-3 py-2 rounded-lg border border-border bg-surface-muted text-sm text-text-primary focus:outline-none focus:border-primary disabled:opacity-60"
          />
        </div>
        <div>
          <label for="lr-label" class="block text-xs font-medium text-text-secondary mb-1">Display Label</label>
          <input
            id="lr-label"
            type="text"
            bind:value={form.reason_label}
            placeholder="e.g. Price Too High"
            required
            class="w-full px-3 py-2 rounded-lg border border-border bg-surface-muted text-sm text-text-primary focus:outline-none focus:border-primary"
          />
        </div>
        <div>
          <label for="lr-category" class="block text-xs font-medium text-text-secondary mb-1">Category</label>
          <input
            id="lr-category"
            type="text"
            bind:value={form.category}
            placeholder="e.g. general"
            class="w-full px-3 py-2 rounded-lg border border-border bg-surface-muted text-sm text-text-primary focus:outline-none focus:border-primary"
          />
        </div>
        <div>
          <label for="lr-sort" class="block text-xs font-medium text-text-secondary mb-1">Sort Order</label>
          <input
            id="lr-sort"
            type="number"
            bind:value={form.sort_order}
            min="0"
            class="w-full px-3 py-2 rounded-lg border border-border bg-surface-muted text-sm text-text-primary focus:outline-none focus:border-primary"
          />
        </div>
        <div class="flex items-center gap-2">
          <input
            type="checkbox"
            id="lr-active"
            checked={form.is_active === 1}
            onchange={(e) => (form.is_active = e.currentTarget.checked ? 1 : 0)}
            class="w-4 h-4 rounded border-border text-primary focus:ring-primary"
          />
          <label for="lr-active" class="text-xs font-medium text-text-secondary">Active</label>
        </div>
        <div class="flex justify-end gap-2 pt-2">
          <button
            type="button"
            onclick={() => (showModal = false)}
            class="px-4 py-2 rounded-lg text-sm font-medium text-text-secondary hover:bg-surface-muted transition-colors"
          >
            Cancel
          </button>
          <button
            type="submit"
            disabled={saving}
            class="px-4 py-2 rounded-lg bg-primary hover:bg-primary/90 text-white text-sm font-medium transition-colors disabled:opacity-50"
          >
            {saving ? 'Saving…' : editing ? 'Save' : 'Create'}
          </button>
        </div>
      </form>
    </div>
  </div>
{/if}

<ConfirmModal
  open={!!deleteTarget}
  title="Delete Task Category"
  message={deleteTarget ? `Delete "${deleteTarget.reason_label}"?` : ''}
  onConfirm={confirmDelete}
  onCancel={() => (deleteTarget = null)}
/>
```

## Step 8: Add to Sidebar (Optional)

If the entity should appear in the navigation sidebar, update the sidebar menu store or `Sidebar.svelte` component in `svelte/src/lib/`.

The sidebar uses `sidebarMenus` store (`svelte/src/lib/stores/sidebarMenus.ts`) which may be dynamically configured. Check the existing pattern and add the new route:

```typescript
{ label: 'Task Categories', href: '/settings/task-categories', icon: '...' }
```

## Step 9: Build & Test

### Development

```bash
# Terminal 1: Start PHP-FPM (or Docker container)
# Terminal 2: Start Svelte dev server
cd svelte
npm run dev
```

The Vite dev server proxies `/api` to `http://localhost:80` (PHP-FPM). Navigate to `http://localhost:5173/settings/task-categories`.

### Type Check

```bash
cd svelte
npm run check
```

### Production Build

```bash
# SvelteKit build
cd svelte
npm run build
# Outputs to svelte/build/

# Docker multi-stage build (handles both frontend and backend)
docker build -t crm-advws .
```

### Testing the API

```bash
# List
curl -H "Authorization: Bearer <JWT>" http://localhost/api/v1/task-categories

# Create
curl -X POST -H "Authorization: Bearer <JWT>" -H "Content-Type: application/json" \
  -d '{"reason_key":"price_too_high","reason_label":"Price Too High","category":"pricing","is_active":1,"sort_order":1}' \
  http://localhost/api/v1/task-categories

# Update
curl -X PUT -H "Authorization: Bearer <JWT>" -H "Content-Type: application/json" \
  -d '{"reason_label":"Price Too High (Updated)"}' \
  http://localhost/api/v1/task-categories/{public_id}

# Delete
curl -X DELETE -H "Authorization: Bearer <JWT>" \
  http://localhost/api/v1/task-categories/{public_id}
```

## Checklist

- [ ] Migration SQL file created (`app/migrations/NNN_entity.sql`)
- [ ] Model created (`app/models/EntityName.php`) with `TranslateUuidTrait`
- [ ] Controller created (`app/controllers/EntityNameController.php`) with `ApiCrudTrait`
- [ ] Routes registered in `app/config/router.php` (both `/api/` and `/api/v1/`)
- [ ] Model added to `GatekeeperMiddleware` scoping arrays (if tenant/company/territory scoped)
- [ ] Svelte store created (`svelte/src/lib/stores/entityName.ts`)
- [ ] Svelte page created (`svelte/src/routes/settings/entity-name/+page.svelte`)
- [ ] Sidebar menu updated (if needed)
- [ ] `npm run check` passes (TypeScript)
- [ ] API endpoints tested with curl
- [ ] UI tested in browser
