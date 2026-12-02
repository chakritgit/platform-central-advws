# Tailwind CSS 4 — Skills Reference

## 1. CSS Setup

### SvelteKit Frontend (`svelte/src/app.css`)

Tailwind CSS 4 is imported via the `@tailwindcss/vite` plugin. The main stylesheet uses the new CSS-first configuration:

```css
@import 'tailwindcss';

@theme {
  --color-primary: #4f46e5;
  --color-primary-hover: #4338ca;
  --color-primary-light: #eef2ff;
  /* ... more tokens ... */
}
```

No `tailwind.config.js` file is needed — Tailwind 4 uses CSS `@theme` blocks for configuration.

### Legacy Phalcon Views (`resource/css/main.css`)

```css
@import "tailwindcss";

.notosan {
    font-family: "Noto Sans Thai", sans-serif;
    font-optical-sizing: auto;
    font-style: normal;
    font-variation-settings: "wdth" 100;
}
```

Compiled via standalone Tailwind CLI or `@tailwindcss/cli` during Docker build:

```bash
tailwindcss -i /app/resource/css/main.css -o /app/public/css/main.css
```

## 2. Design Tokens

All color tokens are defined in `app.css` under `@theme` and mirrored in `:root` for runtime override:

| Token | Value | Usage |
|---|---|---|
| `--color-primary` | `#4f46e5` | Primary buttons, links, active states |
| `--color-primary-hover` | `#4338ca` | Hover state for primary |
| `--color-primary-light` | `#eef2ff` | Light backgrounds, spinner borders |
| `--color-danger` | `#dc2626` | Delete buttons, error messages |
| `--color-danger-hover` | `#b91c1c` | Hover state for danger |
| `--color-success` | `#16a34a` | Active badges, success states |
| `--color-success-hover` | `#15803d` | Hover state for success |
| `--color-info` | `#2563eb` | Info elements |
| `--color-info-hover` | `#1d4ed8` | Hover state for info |
| `--color-warning` | `#d97706` | Warning elements |
| `--color-warning-hover` | `#b45309` | Hover state for warning |
| `--color-surface` | `#ffffff` | Card backgrounds, table rows |
| `--color-surface-muted` | `#f9fafb` | Muted backgrounds, table headers |
| `--color-app-bg` | `#f9fafb` | App background |
| `--color-text-primary` | `#111827` | Primary text |
| `--color-text-secondary` | `#6b7280` | Secondary text, labels |
| `--color-text-muted` | `#9ca3af` | Muted text, placeholders |
| `--color-border` | `#e5e7eb` | Borders, dividers |
| `--color-border-muted` | `#f3f4f6` | Subtle borders |

### Global Styles

```css
button,
a {
  cursor: pointer;
}
```

## 3. Multi-Tenant Theming

The CRM supports white-label branding per tenant. Brand colors are injected at runtime via CSS variables.

### How It Works

1. Phalcon API returns `brand` object in the JWT payload: `{ primary, primaryHover, primaryLight }`
2. Svelte `session` store holds the brand data
3. `applyTheme()` in `session.ts` injects CSS variables onto `:root`:

```typescript
export function applyTheme(brand?: TenantBrand | null): void {
  if (!browser) return;
  const root = document.documentElement;
  if (brand?.primary) root.style.setProperty('--color-primary', brand.primary);
  if (brand?.primaryHover) root.style.setProperty('--color-primary-hover', brand.primaryHover);
  if (brand?.primaryLight) root.style.setProperty('--color-primary-light', brand.primaryLight);
}
```

4. Called from `+layout.svelte` in a `$effect`:

```svelte
$effect(() => {
  if (browser) {
    applyTheme($session.user?.brand);
  }
});
```

5. All `bg-primary`, `text-primary`, `border-primary` classes automatically reflect the tenant's brand color.

### Rules

- **NEVER** hardcode color values (e.g., `bg-blue-600`, `text-indigo-500`) in components
- **ALWAYS** use semantic tokens: `bg-primary`, `text-text-primary`, `border-border`
- **NEVER** construct Tailwind class names dynamically via string concatenation — the compiler cannot detect them at build time

## 4. Class Conventions

### Semantic Utility Classes

| Purpose | Class | Example |
|---|---|---|
| Primary background | `bg-primary` | Button backgrounds |
| Primary hover | `hover:bg-primary/90` | Button hover (90% opacity) |
| Primary text | `text-primary` | Links, active labels |
| Danger background | `bg-danger` | Delete buttons |
| Danger text | `text-danger` | Error text, delete links |
| Success text | `text-success` | Active status badges |
| Surface background | `bg-surface` | Cards, table rows, modals |
| Muted surface | `bg-surface-muted` | Table headers, input backgrounds |
| App background | `bg-app-bg` | Page background |
| Primary text | `text-text-primary` | Headings, main content |
| Secondary text | `text-text-secondary` | Labels, descriptions |
| Muted text | `text-text-muted` | Placeholders, hints |
| Border | `border-border` | Card borders, table dividers |
| Muted border | `border-border-muted` | Subtle dividers |

### Opacity Modifiers

Tailwind 4 supports `/N` opacity syntax on semantic colors:

- `bg-primary/90` — 90% opacity primary
- `bg-danger/10` — 10% opacity danger (light red background)
- `border-danger/20` — 20% opacity danger border
- `bg-success/10` — Light green background for badges

## 5. Component Styling Patterns

### Buttons

**Primary Button:**
```html
class="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-primary hover:bg-primary/90 text-white text-sm font-medium transition-colors"
```

**Danger Button:**
```html
class="px-4 py-2 rounded-lg bg-danger hover:bg-danger-hover text-white text-sm font-medium transition-colors"
```

**Secondary/Ghost Button:**
```html
class="px-4 py-2 rounded-lg text-sm font-medium text-text-secondary hover:bg-surface-muted transition-colors"
```

**Disabled State:**
```html
class="... disabled:opacity-50"
```

### Form Inputs

**Text Input:**
```html
class="w-full px-3 py-2 rounded-lg border border-border bg-surface-muted text-sm text-text-primary focus:outline-none focus:border-primary"
```

**Disabled Input:**
```html
class="... disabled:opacity-60"
```

**Checkbox:**
```html
class="w-4 h-4 rounded border-border text-primary focus:ring-primary"
```

**Select:**
```html
class="w-full px-3 py-2 rounded-lg border border-border bg-surface text-sm text-text-primary focus:outline-none focus:border-primary"
```

### Tables

**Table Container:**
```html
class="overflow-x-auto rounded-xl border border-border shadow-sm"
```

**Table:**
```html
class="min-w-full divide-y divide-border text-sm"
```

**Table Header:**
```html
class="bg-surface-muted"
```

**Header Cell:**
```html
class="px-5 py-3 text-left text-xs font-semibold uppercase tracking-wider text-text-secondary"
```

**Right-aligned Header Cell:**
```html
class="px-5 py-3 text-right text-xs font-semibold uppercase tracking-wider text-text-secondary"
```

**Table Body:**
```html
class="divide-y divide-border bg-surface"
```

**Table Row:**
```html
class="hover:bg-surface-muted transition-colors"
```

**Table Cell:**
```html
class="px-5 py-3 text-md font-medium text-text-primary"
```

### Modals

**Overlay:**
```html
class="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4"
```

**Modal Container:**
```html
class="w-full max-w-md bg-surface rounded-xl shadow-xl border border-border p-6"
```

**Modal Title:**
```html
class="text-lg font-semibold text-text-primary mb-4"
```

### Cards

```html
class="bg-surface rounded-xl border border-border shadow-sm p-6"
```

### Badges / Status Pills

**Active Badge:**
```html
class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-success/10 text-success hover:bg-success/20 transition-colors"
```

**Inactive Badge:**
```html
class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-medium bg-surface-muted text-text-muted hover:bg-border transition-colors"
```

**Status Dot:**
```html
class="w-1.5 h-1.5 rounded-full bg-success"
<!-- or -->
class="w-1.5 h-1.5 rounded-full bg-text-muted"
```

### Code/Key Display

```html
<code class="px-2 py-0.5 rounded bg-surface-muted font-mono text-text-secondary border border-border">
  {value}
</code>
```

### Order Number Badge

```html
class="inline-flex items-center justify-center min-w-[1.75rem] px-2 py-0.5 rounded-full bg-surface-muted text-text-secondary font-medium border border-border"
```

### Error Alert

```html
class="rounded-lg bg-danger/10 border border-danger/20 p-4 text-sm text-danger"
```

### Empty State

```html
class="py-12 text-center rounded-lg border border-dashed border-border"
```

With muted text:
```html
<p class="text-sm text-text-muted">No items defined yet. Click "Add" to create one.</p>
```

### Loading Skeleton

```html
<div class="space-y-2">
  {#each Array(4) as _}
    <div class="h-12 rounded-lg bg-surface-muted animate-pulse"></div>
  {/each}
</div>
```

### Spinner

```html
<div class="w-10 h-10 border-4 border-primary-light border-t-primary rounded-full animate-spin"></div>
```

### Page Layout

**Page Container:**
```html
<div class="space-y-6">
```

**Page Header:**
```html
<div>
  <h1 class="text-2xl font-bold text-text-primary">Page Title</h1>
  <p class="text-sm text-text-secondary mt-1">Description text.</p>
</div>
```

**Section Header with Action:**
```html
<div class="flex items-center justify-between">
  <h2 class="text-lg font-semibold text-text-primary">Section Title</h2>
  <button class="...">Add Item</button>
</div>
```

### App Shell (from `+layout.svelte`)

**Root:**
```html
<div class="min-h-screen bg-app-bg">
```

**Top Bar:**
```html
<header class="bg-surface border-b border-border sticky top-0 z-10">
  <div class="px-4 sm:px-6 lg:px-8">
    <div class="flex items-center justify-between h-16">
```

**Main Content:**
```html
<main class="flex-1 px-4 sm:px-6 lg:px-8 py-8">
```

### Toast Notifications

**Container:**
```html
class="fixed top-4 right-4 z-[100] flex flex-col gap-2 pointer-events-none"
```

**Success Toast:**
```html
class="pointer-events-auto flex items-start gap-3 rounded-lg shadow-lg border p-4 min-w-[300px] max-w-md transition-all duration-300 bg-green-50 border-green-200 text-green-800"
```

**Error Toast:**
```html
class="... bg-red-50 border-red-200 text-red-800"
```

### Icons (Inline SVG)

Standard icon sizing:
```html
<svg class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
  <path stroke-linecap="round" stroke-linejoin="round" d="..." />
</svg>
```

Common icon sizes: `w-3 h-3`, `w-4 h-4`, `w-5 h-5`

## 6. Responsive Patterns

### Breakpoint Usage

The project uses mobile-first responsive prefixes:

- `sm:` — 640px and up
- `md:` — 768px and up
- `lg:` — 1024px and up

### Common Responsive Patterns

**Padding:**
```html
class="px-4 sm:px-6 lg:px-8"
```

**Grid Layouts:**
```html
class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6"
```

**Flex to Stacked:**
```html
class="flex flex-col sm:flex-row gap-4"
```

## 7. Build Pipeline

### SvelteKit (Primary)

Tailwind is integrated via `@tailwindcss/vite` plugin in `vite.config.ts`:

```typescript
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  plugins: [tailwindcss(), sveltekit()],
  // ...
});
```

No separate build step needed — Tailwind compiles during Vite build.

### Legacy Phalcon Views

Compiled via `@tailwindcss/cli` (root `package.json`):

```json
{
  "scripts": {
    "build": "tailwindcss -i /app/resource/css/main.css -o /app/public/css/main.css && vite build"
  }
}
```

In Docker development mode, the standalone Tailwind CLI watches for changes:

```bash
./tailwindcss-linux-x64 -i ../resource/css/main.css -o ../public/css/main.css --watch --minify
```

## 8. Tailwind CSS 4 Key Differences

### No `tailwind.config.js`

Tailwind 4 uses CSS-first configuration. All customization goes in `@theme` blocks within CSS files. The `@tailwindcss/vite` plugin handles everything automatically.

### `@import` Instead of Directives

```css
/* Tailwind 3 (old) */
@tailwind base;
@tailwind components;
@tailwind utilities;

/* Tailwind 4 (new) */
@import 'tailwindcss';
```

### `@theme` for Custom Tokens

```css
@theme {
  --color-primary: #4f46e5;
  --color-primary-hover: #4338ca;
}
```

This generates utilities like `bg-primary`, `text-primary`, `border-primary`, `hover:bg-primary-hover`, etc.

### Opacity Modifiers Work on Custom Colors

All custom theme colors support `/N` opacity syntax:

```html
class="bg-primary/10"     <!-- 10% opacity -->
class="border-danger/20"  <!-- 20% opacity -->
```
