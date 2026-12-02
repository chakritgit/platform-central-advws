# Phalcon 5.23 Volt Frontend — Skills Reference

Server-rendered frontend for hub.samtstore.com using **Phalcon 5.23.0** + **Volt** template engine + **Tailwind CSS 4** (compiled to `public/css/main.css`).

## 1. Project Structure

```
app/
├── config/
│   ├── config.php          # viewsDir => APP_PATH/views/, cacheDir => BASE_PATH/cache/, baseUri => '/'
│   ├── services.php        # 'view' service — registers .volt + .phtml engines and all custom compiler functions
│   └── router.php          # Web routes → controller/action; view file picked implicitly or via view->pick()
├── controllers/            # 20 web controllers (ControllerBase, Index, Auth, DashboardHub, DashboardAdmin, DashboardUser, ...)
│   └── api/                # JSON API controllers (no views)
├── views/
│   ├── layouts/            # 6 base layouts (see §3)
│   ├── partials/           # flash, index-nav, index-footer, profile-menu
│   ├── index/              # Public pages: landing, detail, booking-confirm/success/feedback, privacy, terms
│   ├── auth/               # login, register, forgot/reset-password (auth layout)
│   ├── login/              # Legacy login
│   ├── dashboard/          # Old user dashboard (index, password-change, receiving-bank)
│   ├── dashboardHub/       # Hub manager UI — index, profile, reports, reservation
│   │   ├── dashboard/      # v1.volt, v2.volt (JS-driven SPA-ish dashboard)
│   │   ├── branch/         # branch-detail, branch-select, new, edit
│   │   ├── booking/        # bookings, booking
│   │   ├── room/           # rooms, room, room-type, room-types
│   │   ├── entity/         # list, detail, new, edit
│   │   ├── admin/          # admins, new, edit
│   │   └── withdraw/       # withdraw, withdraw-detail, withdrawal-create
│   ├── dashboardAdmin/     # Platform admin (mwladmin): index, bookings, branches, wallets, withdraws, reports-sales, hub-entities, settings
│   ├── dashboardUser/      # End-user dashboard: bookings, favorites, profile, statement, support, booking-cancel/reschedule
│   ├── bookings/           # Branch-admin CRUD: index, detail, new, result
│   ├── branches/           # index, show, form, new, action
│   ├── branch-admins/      # new, edit
│   ├── rooms/, room-types/, amenities/   # CRUD index/form/show
│   ├── search/             # Search results
│   ├── error/              # 404
│   └── system-log/         # Dev/testing pages
├── views cache             # Compiled PHP → BASE_PATH/cache/ ('always' => true in dev)
public/
├── css/main.css            # Compiled Tailwind output (source: resource/css/main.css)
├── js/, img/, icons/       # Static assets
resource/
└── css/main.css            # Tailwind 4 source: `@import "tailwindcss";` + .notosan font class
```

## 2. View Engine Setup (`app/config/services.php`)

```php
$di->setShared('view', function () {
    $view = new View();
    $view->setDI($this);
    $view->setViewsDir($config->application->viewsDir);   // APP_PATH . '/views/'

    $view->registerEngines([
        '.volt' => function ($view) {
            $volt = new VoltEngine($view, $this);
            $volt->setOptions([
                'path'         => $config->application->cacheDir,   // BASE_PATH/cache/
                'separator'    => '_',
                'compiledPath' => $config->application->cacheDir,
                'always'       => true,   // recompile on every request (dev mode)
            ]);
            $compiler = $volt->getCompiler();
            // ... custom addFunction() registrations (see §4)
            return $volt;
        },
        '.phtml' => PhpEngine::class
    ]);
    return $view;
});
```

Notes:
- `'always' => true` disables compiled-template caching — Volt recompiles every request. Safe to edit `.volt` files and see changes instantly; consider removing for production.
- `.phtml` files render through `Phalcon\Mvc\View\Engine\Php` (plain PHP views).
- Raw PHP `<?php ... ?>` / `<?= ... ?>` tags work inside `.volt` files and are used in layouts (e.g., flash-session → JS toast bridge).

## 3. Layouts & Template Inheritance

All page views use `{% extends 'layouts/<name>.volt' %}` + `{% block content %}`. Usage counts:

| Layout | Used by | Key features |
|---|---|---|
| `layouts/hub.volt` | 33+2 views — `dashboardHub/*` | Tailwind, sticky header, `user`/`userWalletBalance` header, `hideFooter` flag, toast JS |
| `layouts/main.volt` | 17+3 views — `index/*`, `search/*`, public pages | Same shell as hub + footer links |
| `layouts/admin-dashboard.volt` | 21 views — `bookings/*`, `branches/*`, `rooms/*`, `room-types/*`, `amenities/*`, `branch-admins/*` | Bootstrap (AdminLTE-style), `{{ pageTitle\|default('SAMT Music') }}`, `{{ custom_scripts\|default('') }}` |
| `layouts/mwladmin.volt` | 7+6 views — `dashboardAdmin/*` | Tailwind admin shell |
| `layouts/auth.volt` | 2 views — `auth/*` | `{{ content() }}{% block content %}{% endblock %}`, `title`/`subTitle`/`footerLinks` vars |
| `layouts/admin.volt` | older dashboard | Tailwind |

### Inheritance mechanics

```volt
{% extends 'layouts/hub.volt' %}
{% block title %}Branch Details{% endblock %}
{% block content %}
    <h1>{{ branch.name }}</h1>
{% endblock %}
```

- Parent layouts declare `{% block content %}{% endblock %}` where child output goes.
- **Gotcha**: `admin-dashboard.volt` only declares `{% block content %}`. `{% block title %}` / `{% block footer_scripts %}` declared in its children are **silently ignored** — set `pageTitle` / `custom_scripts` view vars instead. `main.volt`/`hub.volt` have hardcoded `<title>` tags; `block title` is also ignored there.
- `{{ content() }}` renders the action view in layouts that mix both styles (`auth.volt`, `mwladmin.volt`).

### Partials

```volt
{{ partial('partials/flash') }}              {# flashSession success/error/warning/info/validation boxes #}
{% include 'partials/profile-menu.volt' %}   {# sidebar profile menu #}
<?php $this->partial('partials/header'); ?>  {# raw-PHP style, also works #}
```

`partials/flash.volt` reads `flashSession.has('success')` etc. — used in `auth/*` views.

## 4. Custom Volt Compiler Functions

Registered via `$compiler->addFunction()` in `services.php`. Call as `{{ fn(arg) }}` or in `{% ... %}` expressions:

| Function | Compiles to | Notes |
|---|---|---|
| `server('KEY')` | `$_SERVER['KEY']` | Superglobal access |
| `number_format(n, d)` | `number_format(n,".",",")` | ⚠️ Only passes 1st arg — decimals arg is ignored at compile time. For decimals use PHP or `money_format_cent` |
| `urldecode(s)` | `urldecode(s)` | |
| `basename(p)` | `basename(p)` | |
| `contains_text(h, n)` | `mb_stripos(...)` or `stripos(...)` | Case-insensitive substring check |
| `base64_encode(s)` | `base64_encode(s)` | Used for `returnUrl` login param |
| `json_encode(v)` | `json_encode(v)` | |
| `json_encode_beautiful(v)` | `json_encode(v, JSON_PRETTY_PRINT \| ...)` | ⚠️ Emits a trailing `;` — do not add one |
| `ceil(n)` / `floor(n)` / `round()` | PHP fns | |
| `date(s)` | `date("F j, Y", strtotime(s))` | "October 28, 2026" |
| `date_time(s)` | `date("F j, Y H:i", strtotime(s))` | |
| `time(s)` | `date("g:i A", strtotime(s))` | "3:45 PM" |
| `from_unixtime(ts)` | `date("Y-m-d H:i", ts)` | |
| `from_unixtime_dateonly(ts)` | `date("Y-m-d", ts)` | |
| `from_unixtime_timeonly(ts)` | `date("H:i", ts)` | |
| `http_build_query(arr)` | `http_build_query(arr)` | Query strings for filter forms |
| `datetimeLocal(s)` | `date("Y-m-d\TH:i", strtotime(s))` | For `<input type="datetime-local">` values |
| `bankAccountNumberDisplay(s)` | `substr(...)` chunks → `XXX-XXX-XXXX` | |
| `money_format_cent(c)` | `number_format(substr(c,0,-2)) . "." . substr(c,-2)` | Integer cents → "1,234.56" |

Register new ones in the same block:

```php
$compiler->addFunction('my_helper', function ($resolvedArgs) {
    return 'my_php_fn(' . $resolvedArgs . ')';
});
```

## 5. Volt Syntax Essentials

```volt
{# Comment (not in output) #}

{{ user.full_name }}                    {# escaped output #}
{{ booking.id | format("%06d") }}       {# filters: "%06d"|format(booking.id) also used #}
{{ room.status | capitalize }}
{{ room.floor_number | default(1) }}
{{ pageTitle | default('SAMT Music') }}

{% if user %} ... {% elseif x %} ... {% else %} ... {% endif %}
{% if rooms.count() > 0 %} ... {% endif %}
{% if page.items is iterable and page.items.count() > 0 %} ... {% endif %}

{% for room in rooms %} ... {% endfor %}
{% for i in 1..page.last %} ... {% endfor %}
{% if loop.index <= 6 %} ... {% endif %}          {# loop.index available #}

{% set title = 'Reset your password' %}
{% set amenities = room.amenities.limit(3) %}     {# call model methods on resultsets #}
{% set footerLinks = [{"text": "Sign up", "url": "register"}] %}

{% switch booking.status %}
    {% case constant('Booking::STATUS_PENDING') %} ... {% break %}
    {% case constant('Booking::STATUS_PAID') %} ... {% break %}
{% endswitch %}

{{ url('dashboard/branches/' ~ branchId ~ '/amenities') }}   {# url() helper, ~ = concat #}
{{ constant('Booking::STATUS_PENDING') }}                   {# PHP constant access #}
```

- Objects passed from controllers are accessed with `.` (works for model properties, relations, and methods): `room.roomType.name`, `booking.user.full_name`, `room.getMaxGuests()`.
- Resultsets: `.count()`, `.limit(n)`, `is iterable` check, iterate directly in `for`.
- Ternary in attributes: `{{ type.id == selectedId ? 'selected' : '' }}`.
- Raw PHP allowed: `<?= date('Y') ?>`, `<?= $this->tag->hiddenField([...]) ?>`.

## 6. Controller → View Data Flow

### Passing variables

```php
$this->view->setVar('title', 'Dashboard Admin');
$this->view->setVars([
    'title'   => 'Branch',
    'branch'  => $branch,
    'page'    => $page,          // paginator page object
    'hideFooter' => true,
]);
```

### Choosing the view

- Default: `views/<controller>/<action>.volt` matches dispatched names.
- Explicit: `$this->view->pick('dashboardHub/entity/list');` — most actions call `pick()` explicitly.
- Multi-version pages: `$this->view->pick('dashboardHub/dashboard/v' . $PAGE_VER);`

### Global vars set in `initialize()`

| Var | Set by | Purpose |
|---|---|---|
| `user` | `AuthMiddleware::__construct` → `$this->view->setVar('user', $this->auth->user())` | Current user (or null) — used in every layout header |
| `userWalletBalance` | `IndexController`/`DashboardUserController`/`SearchController` initialize | Wallet balance in header (฿) |
| `apiKey` | Hub/user controllers initialize | `ApiKey::findFirstOrCreate($userId)->key` — used by view JS for `/api` calls |
| `csrf_token` | `DashboardHubController::initialize` (`security->getToken()`, also stored in session) | Forms + AJAX |
| `prefixes` | `DashboardHubController` | `config->prefixes` |
| `clarityOn` | `IndexController`/`DashboardAdminController` | Toggle MS Clarity script |
| `searchQuery` | `IndexController` | location/date/time/duration/roomType query params |
| `hideFooter` | per-action | `hub.volt` footer toggle |

### Flash + redirect pattern

```php
$this->flashSession->error('Branch not found');
$this->response->redirect('/dashboard');
return;
```

Rendered by `{{ partial('partials/flash') }}` in auth views, and by a raw-PHP bridge in `main.volt`/`hub.volt` that converts `$this->flashSession->getMessages()` into JS toast notifications.

## 7. DI Services Available in Volt

Any `setShared` service is reachable directly in templates:

```volt
{{ request.getScheme() ~ '://' ~ request.getServerName() ~ request.getURI() }}
{{ request.getQuery('page') }}
{{ security.getTokenKey() }}  {{ security.getToken() }}  {{ security.getTokenField() }}
{{ flashSession.has('error') }}  {{ flashSession.getMessages('error') }}
{{ url('rooms/new/' ~ branch.id) }}
{{ session.get('user').id }}
```

Also in raw PHP blocks: `$this->flashSession`, `$this->tag->form()/hiddenField()/endForm()`, `$this->security`.

## 8. CSRF Patterns

```volt
{# Hidden field (most common) #}
<input type="hidden" name="{{ security.getTokenKey() }}" value="{{ security.getToken() }}">

{# Token field helper #}
{{ security.getTokenField() }}

{# Raw PHP tag helper #}
<?= $this->tag->hiddenField(['_token', 'value' => $this->security->getToken()]) ?>

{# AJAX/fetch header #}
'X-CSRF-TOKEN': '{{ security.getToken() }}'

{# Or token-key: token-value JSON body #}
{{ security.getTokenKey() }}: {{ security.getToken() }}
```

Controllers validate via `$this->security->checkToken()` (see `AuthController` — failure → `flashSession->error('Invalid security token...')`).

## 9. Standard Page Patterns

### A. List page with paginator

Controller (`PaginatorQueryBuilder`):

```php
use Phalcon\Paginator\Adapter\QueryBuilder as PaginatorQueryBuilder;

$builder = $this->modelsManager->createBuilder()
    ->from('Booking')->orderBy('created_at DESC');

$paginator = new PaginatorQueryBuilder([
    'builder' => $builder,
    'limit'   => $limit,   // from ?limit=, default ~10
    'page'    => $page,    // from ?page= or route param
]);
$page = $paginator->paginate();

$this->view->setVars(['page' => $page, 'bookings' => $page->items]);
```

View — `page` object exposes `items`, `current`, `before`, `next`, `last`, `total_pages`, `total_items`, `limit`:

```volt
{% for booking in page.items %}
    <td>#{{ "%06d"|format(booking.id) }}</td>
{% endfor %}

{% if page.current > 1 %}
    <a href="?page={{ page.before }}">Prev</a>
{% endif %}
{% for i in 1..page.last %}
    <a href="?page={{ i }}" class="{{ page.current == i ? 'active' : '' }}">{{ i }}</a>
{% endfor %}
{% if page.current < page.last %}
    <a href="?page={{ page.next }}">Next</a>
{% endif %}
```

Limit selector reuses `http_build_query` (see `bookings/index.volt`).

### B. Create/Edit form

```volt
{% extends 'layouts/admin-dashboard.volt' %}
{% block title %}{{ room.id ? 'Edit' : 'New' }} Room{% endblock %}
{% block content %}
<form method="post" enctype="multipart/form-data"
      action="{{ url('.../' ~ (room.id ? room.id ~ '/update' : 'create')) }}"
      class="needs-validation" novalidate>
    <input type="hidden" name="{{ security.getTokenKey() }}" value="{{ security.getToken() }}">
    <input type="text" name="name" value="{{ room.name_or_number }}" required class="form-control">
    <select name="room_type_id" class="form-select" required>
        {% for type in roomTypes %}
            <option value="{{ type.id }}" {{ room.room_type_id == type.id ? 'selected' : '' }}>
                {{ type.name }}
            </option>
        {% endfor %}
    </select>
    <input type="datetime-local" name="start" value="{{ datetimeLocal(booking.start_time) }}">
    <button type="submit" class="btn btn-primary">Save</button>
</form>
{% endblock %}
```

- Same view handles create + edit via `room.id ? ... : ...` ternaries.
- GET filters use `method="get"` + `onchange="this.form.submit()"`.

### C. Status badge / action switch

```volt
<span class="badge bg-{{ room.status == 'available' ? 'success' :
    (room.status == 'occupied' ? 'danger' :
    (room.status == 'maintenance' ? 'dark' : 'warning')) }}">
    {{ room.status|capitalize }}
</span>

{% switch booking.status %}
    {% case constant('Booking::STATUS_PAID') %}
        <button id="check-in-button">Check In</button>
    {% break %}
{% endswitch %}
```

### D. Hybrid JS-driven view (`dashboardHub/dashboard/v2.volt`)

Heavier pages render a shell server-side, then hydrate with vanilla JS:

- Volt emits HTML skeleton, modals, and `<template id="...-view-template">` blocks.
- Inline `<script>` fetches `/api/...` endpoints with `X-API-Key: {{ apiKey }}` (from `initialize()`), CSRF token, and `X-CSRF-TOKEN`.
- Client renders templates into `#main-content`, swaps bottom-nav views (`data-view` attributes).
- Same pattern in `dashboardAdmin/*` reports pages (fetch → render → Chart.js).

```javascript
const response = await fetch('/api/...', {
    headers: { 'X-API-Key': '{{ apiKey }}', 'Content-Type': 'application/json' }
});
```

### E. Money / dates / IDs

```volt
฿ {{ number_format(userWalletBalance) }}
{{ money_format_cent(withdrawal.amount) }}      {# cents int → formatted #}
{{ bankAccountNumberDisplay(account.number) }}
#{{ "%06d"|format(booking.id) }}
{{ date(booking.created_at) }} {{ time(booking.start_time) }}
{{ from_unixtime(payment.paid_at) }}
```

## 10. Assets & Styling

- **Tailwind CSS 4**: source `resource/css/main.css` (`@import "tailwindcss";` + `.notosan` class) → compiled to `public/css/main.css`, loaded via `<link rel="stylesheet" href="/css/main.css">` in every layout. Build: `npx @tailwindcss/cli -i resource/css/main.css -o public/css/main.css` (deps in root `package.json` devDependencies).
- **Typography**: `lang="th"`, Noto Sans Thai from Google Fonts; `.notosan` utility class.
- **Admin pages**: Bootstrap 5 classes (`card`, `btn`, `table`, `form-control`, `badge`) — `admin-dashboard.volt` loads Bootstrap + AdminLTE-style markup.
- **Icons**: Font Awesome (`<i class="fas fa-...">`) in admin views; inline Heroicons SVGs in Tailwind views.
- **Utility patterns**: `print:hidden` on header/footer, sticky headers (`sticky top-0 z-50`), `scrollbar-hide`, toast container + `createToast()` JS in layouts.
- **JS**: page-specific inline `<script>` at bottom of view; shared libs loaded in layouts. No bundler for view JS (root `package.json` is Tailwind-only).

## 11. Conventions & Gotchas

1. **Recompile always on** — `cache/` holds compiled PHP; `always => true` means edits are instant but every request recompiles.
2. **`number_format` ignores extra args** — the compiler registration only passes the first argument; `{{ number_format(x, 2) }}` compiles to `number_format(x,".",",")`. Pass pre-formatted values or use `money_format_cent`.
3. **`json_encode_beautiful` emits `;`** — don't append your own semicolon.
4. **Unused blocks are dropped** — `{% block title %}`/`footer_scripts`/`scripts` only render if the *layout* declares them. `admin-dashboard.volt` uses `pageTitle`/`custom_scripts` vars instead.
5. **`user` var is globally available** (set by `AuthMiddleware`) but may be a guest stub — check `{% if user %}` and `{% if user.id > 0 %}` before dereferencing.
6. **Model method calls in templates are normal** — `room.getMaxGuests()`, `room.amenities.limit(3)`, `BranchAdmin::isUserSuperAdmin` via `constant()`/`static` calls where registered.
7. **`pick()` path uses slashes, no extension**: `pick('dashboardHub/entity/list')` → `views/dashboardHub/entity/list.volt`.
8. **API auth from views** — internal `/api` routes require `X-API-Key` header (`AuthMiddleware` checks `ApiKey` model); `apiKey` view var is pre-populated for logged-in users.
9. **Thai language** — `<html lang="th">`, most UI copy is Thai; keep copy in Thai when extending pages.
10. **Debug helper** — `vd($anything)` (defined at bottom of `services.php`) dumps vars; `db:beforeQuery` event handler in services.php can echo all SQL when uncommented.
11. **`response->redirect()` needs `return`** after it in actions, or execution continues.
12. **Duplicate view files exist** — e.g. `dashboardHub/bookings.volt` vs `dashboardHub/booking/bookings.volt`, `dashboard/index.volt` vs `index2.volt`. Check which file `pick()` actually renders before editing.
