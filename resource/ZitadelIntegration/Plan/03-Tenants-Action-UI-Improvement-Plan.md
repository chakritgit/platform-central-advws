# Tenants Action UI Improvement Plan

Status: **implemented**  
Created: 2026-12-08  
Implemented: 2026-12-08  
Primary screen: `app/views/sysadmin/tenants-action.volt`  
Related controller: `app/controllers/SysAdminController.php`

## Goal

Modernize the tenant create/edit screen into a professional SaaS-style admin page while preserving the existing behavior contract:

- Same routes and form actions.
- Same POST field names.
- Same create/update/provision/sync/delete backend behavior.
- Same bilingual Thai/English support.
- No new frontend framework or large dependency.

The design should make important tenant information visible at a glance, make provisioning choices easier to understand, and keep destructive or technical actions clearly separated from everyday editing.

---

## 1. Target user experience

### 1.1 Page structure

Use a responsive two-column admin layout in edit mode:

```
+--------------------------------------------------------------+
| Back to tenants                                              |
| Tenant name / New Tenant                         status plan |
| subtitle                                                     |
+--------------------------------------------------------------+
| Main column                             | Sidebar            |
| - Tenant details form                   | - Tenant overview  |
| - Satellite system provisioning/create  | - Sync health      |
| - System links/edit                     | - Identity details |
| - sticky action bar                     |                    |
+--------------------------------------------------------------+
```

Responsive behavior:

- Desktop `xl` and wider: main content plus sticky right sidebar.
- Tablet/mobile: single column; overview appears before the main form in edit mode.
- Create mode can remain mostly single-column because there is no persisted tenant overview yet.

### 1.2 Information hierarchy

The page should answer these questions without scrolling or scanning dense table cells:

1. Which tenant am I editing?
2. Is the tenant active or suspended?
3. What plan is it on?
4. What is its stable cross-system public ID?
5. How many satellite systems are linked?
6. Are any links pending or failed?
7. What will happen when I save?

Technical values such as remote IDs remain available, but they should not dominate the page.

---

## 2. Implementation phases

## Phase 0 — Baseline and constraints

Before editing:

1. Capture current screenshots of:
   - `/sysadmin/tenants/create`
   - `/sysadmin/tenants/edit/{id}` with at least one linked system
   - `/sysadmin/tenants/edit/{id}` with a failed link if available
2. Confirm there is a non-production tenant that can be used for form testing.
3. Do not change:
   - Route definitions in `app/config/router.php`
   - POST parameter names (`name`, `slug`, `status`, `plan`, `billing_email`, `systems[]`, `link_remote_ids[...]`, `link_remote_names[...]`)
   - `TenantSyncService` behavior
   - Database schema

**Exit criteria:** current behavior is understood and can be compared after the UI change.

---

## Phase 1 — Prepare view data and translations

### 1.1 Controller data

In `SysAdminController::tenantsEditAction()` add lightweight summary data for the sidebar.

Recommended variables:

- `tenantStats`
  - `companies_count`
  - `users_count`
- `syncSummary`
  - `total`
  - `synced`
  - `pending`
  - `failed`
  - `metadata`
  - `unlinked`

Implementation notes:

- Compute `syncSummary` in PHP from the already-fetched `$links` array.
- Fetch company/user counts with a small additional query, mirroring the counts used by `tenantsAction()`.
- Do not change `fetchTenant()` because it is shared by several actions.

Create mode does not need these variables.

### 1.2 Translation keys

Add missing translations to:

- `app/lang/_fragments/system_admin.php`
- `app/lang/en.php`
- `app/lang/th.php`

Important: `app/lang/merge_fragments.ps1` currently contains hard-coded paths for the `hr.advws.com` workspace, so do **not** run it blindly for this repository. Either correct/copy the merge workflow first or manually keep the fragment and generated language files in sync.

Likely new keys:

| Key | Purpose |
|---|---|
| `sysadmin.tenants.overview` | Sidebar title |
| `sysadmin.tenants.identity` | Public ID/identity subsection |
| `sysadmin.tenants.sync_health` | Sync summary title |
| `sysadmin.tenants.save_sync_hint` | Sticky action-bar hint that saving re-syncs linked systems |
| `sysadmin.tenants.copy_success` | Copy feedback text or aria-live message |
| `sysadmin.tenants.slug_auto_hint` | Explains automatic slug generation |
| `sysadmin.links.summary_total` | Total linked systems label |
| `sysadmin.links.details` | Expand/collapse technical details |
| `sysadmin.links.confirm_delete_title` | Styled delete-link modal title |
| `sysadmin.links.confirm_delete_body` | Styled delete-link modal body |
| `sysadmin.links.provision_select_hint` | Short instruction above provisioning cards |
| `sysadmin.links.metadata_requires_id` | Helper text for metadata-only systems such as Zitadel |

Reuse existing keys where possible, especially `common.required`, `common.status`, `common.cancel`, `common.delete`, `sysadmin.tenants.companies`, `sysadmin.tenants.users`, `sysadmin.tenants.links`, and the existing sync-status labels.

**Exit criteria:** edit page has all data needed by the new sidebar, and no hard-coded English/Thai copy is introduced in the Volt template.

---

## Phase 2 — Page layout and tenant overview

### 2.1 Header improvements

Update the top of `tenants-action.volt`:

- Add a compact breadcrumb/back link using the existing `/sysadmin/tenants` URL.
- In edit mode, use the tenant name as the visible page heading.
- Keep the existing translated create/edit subtitles.
- Show status and plan as compact badges next to the title in edit mode.
- Keep the back action available, but reduce its visual weight compared with primary actions.

Recommended visual style:

- Page background remains `bg-slate-50`.
- Main width increases from `max-w-3xl` to approximately `max-w-7xl` so the two-column layout has enough room.
- Header uses clear hierarchy: small breadcrumb, large title, one-line subtitle.

### 2.2 Two-column grid

Wrap edit-mode content in a responsive grid similar to:

```html
<div class="grid grid-cols-1 xl:grid-cols-[minmax(0,1fr)_320px] gap-6 items-start">
    <div class="min-w-0 space-y-6">
        <!-- form and system-links cards -->
    </div>

    <aside class="xl:sticky xl:top-24 space-y-4">
        <!-- tenant overview -->
    </aside>
</div>
```

Do not nest the system-links forms inside the tenant edit form. Preserve the current separation between the tenant update form and link sync/delete/add forms.

### 2.3 Tenant overview sidebar

In edit mode, add a sticky overview card containing:

- Tenant status badge.
- Plan badge or plain plan value.
- Tenant slug.
- Billing email.
- Created date.
- Public ID with copy action.
- Companies count.
- Users count.
- Linked-systems count.

Add a compact sync-health section:

- Total links.
- Synced count.
- Pending count.
- Failed count, visually emphasized when greater than zero.
- Metadata/unlinked counts only when relevant.

Use concise rows rather than large stat cards; the sidebar should support scanning, not become a dashboard.

**Exit criteria:** at desktop width, important tenant state remains visible while the operator scrolls through the form and links.

---

## Phase 3 — Tenant form polish

### 3.1 Form semantics and accessibility

Improve the existing tenant-details card without changing field names:

- Connect every label with `for` matching the input `id`.
- Add visible required indication to `name`; reuse `common.required`.
- Add `maxlength` where backend limits are known.
- Add `pattern="[A-Za-z0-9_-]+"` to slug to match server validation.
- Add `autocomplete="organization"` only if it does not cause confusing browser autofill; otherwise omit autocomplete.
- Add `aria-describedby` for hint text.
- Ensure focus rings are visible and consistent across input, select, button, and card-checkbox interactions.

### 3.2 Input presentation

Use a shared visual rhythm:

- Consistent input height, approximately `h-10` or equivalent padding.
- Consistent border color, radius, focus ring, and disabled state.
- Monospace styling only for technical IDs and slugs.
- Hint text below inputs in `text-xs text-slate-500`.
- Avoid decorative icons inside every input; use icons only where they clarify meaning.

### 3.3 Slug generation UX

Keep the current automatic slug behavior, but make it clearer:

- Show a short auto-generation hint below the slug field.
- If the operator manually edits the slug, treat it as manually controlled exactly as the current JavaScript does.
- Do not overwrite manual edits.
- Preserve the existing Unicode normalization behavior.

### 3.4 Sticky action bar

Refine the existing sticky action bar:

- Keep it inside the tenant form.
- Use a lighter shadow and clearer border so it does not feel like a floating modal.
- Add a short hint in edit mode: saving tenant details triggers re-sync of linked systems.
- Disable the submit button and show a spinner while a valid form submission is in progress.
- Do not disable the button when browser validation fails.

**Exit criteria:** the form is easier to scan, keyboard accessible, and the consequences of saving are clear.

---

## Phase 4 — Provisioning and system-link UX

### 4.1 Create-mode satellite selection cards

Keep the current checkbox behavior and POST structure, but improve presentation:

- Use clearly selectable cards with hover, focus, checked, and disabled states.
- Show the system name prominently in monospace because these are system identifiers.
- Add a short generic explanation above the grid rather than repeating long text inside every card.
- Keep remote ID/name inputs collapsed until the card is checked.
- Keep inputs disabled while unchecked so they are not submitted accidentally.
- Add a visible checked state using border, ring, and light background.
- Add keyboard support through the native checkbox; do not implement click behavior that bypasses the input.

For Zitadel or other metadata-only systems, show the “remote ID required” helper when such systems are present. Create mode currently passes only `SATELLITE_SYSTEMS`, so this mainly affects edit mode and future changes.

### 4.2 Edit-mode system-link summary

At the top of the System Links card, add a compact health strip generated from `syncSummary`:

- `n total`
- `n synced`
- `n pending`
- `n failed`

Failed should use red styling only when non-zero. Avoid turning every count into a large card; use compact pills or inline stats.

### 4.3 System-link table improvements

Keep the table on desktop because it is dense and appropriate for operators, but improve readability:

- Reduce visual weight of remote IDs with `text-xs` and muted color.
- Keep badges aligned and consistently sized.
- Use whitespace-sensitive date display and fallback `—` as today.
- Keep row actions compact but easier to hit.
- Move destructive action visually away from sync action where practical.
- Keep the additional error row, but style it as expandable/collapsible if error text is long.

Mobile behavior:

- At small widths the existing horizontal scroll is acceptable as a first iteration.
- Do not force a card rewrite unless testing shows the table is genuinely unusable.

### 4.4 Add-link form

Improve the existing add-link form at the bottom of the System Links card:

- Use clearer section separation and slightly wider inputs.
- Add helper text explaining blank remote ID behavior for satellite systems.
- Add a metadata-system warning/helper when `zitadel` is selected.
- Keep the POST action and field names unchanged.

Optional progressive enhancement:

- When the selected system is metadata-only, mark Remote Public ID as required in the browser.
- When the selected system is a satellite system, explain that blank means provision a new remote tenant.

Do not hard-code this distinction in JavaScript if it can be emitted from PHP using `TenantSystemLinks::isMetadataSystem()` / a small data attribute map.

**Exit criteria:** operators can understand provisioning state and add/select links without reading raw table data first.

---

## Phase 5 — Feedback, confirmation, and micro-interactions

### 5.1 Styled confirmation modal

Replace the inline browser `confirm()` for link deletion with a small styled confirmation modal local to this page.

Implementation approach:

1. Add `data-confirm-title` and `data-confirm-body` attributes to delete forms.
2. Remove the inline `onsubmit` handler.
3. Add one hidden modal near the bottom of the template.
4. On submit, prevent default, store the pending form, and open the modal.
5. Confirming calls the stored form's native `submit()` method.
6. Cancel, backdrop click, and Escape close the modal without submitting.
7. Return focus to the triggering button when closed.

Keep this modal local unless another page needs it immediately. Do not create a broad design-system abstraction prematurely.

### 5.2 Copy feedback

Keep the copy button lightweight:

- Preserve the current icon swap success state.
- Add an `aria-live` visually hidden status message or toast-like text feedback for accessibility.
- Handle clipboard failure gracefully with a small error state.

### 5.3 Submit feedback

- Primary submit button receives a spinner and disabled state during valid submission.
- Sync buttons may remain normal POST buttons unless testing shows double-submit problems.
- Delete confirmation prevents accidental destructive action; no additional server behavior is needed.

**Exit criteria:** destructive actions use consistent in-product confirmation, copy and submit actions provide clear feedback, and no double-submit regression is introduced.

---

## Phase 6 — Verification

### 6.1 Automated/static checks

Run:

```powershell
php -l app/controllers/SysAdminController.php
php -l app/lang/en.php
php -l app/lang/th.php
php -l app/lang/_fragments/system_admin.php
```

If the project has a CSS build command, run it after template class changes. If Tailwind scans templates dynamically, confirm that newly introduced class combinations are present in generated CSS.

### 6.2 Manual browser verification

Verify both English and Thai where practical.

Create mode:

1. Open `/sysadmin/tenants/create`.
2. Confirm the page is readable at mobile, tablet, and desktop widths.
3. Type a tenant name and confirm the slug auto-generates.
4. Manually edit the slug, then change the name again; the manual slug must not be overwritten.
5. Select and unselect satellite cards; inputs must enable/disable correctly.
6. Submit with a missing name and confirm browser/server validation still works.
7. Create a test tenant only in an appropriate test environment.

Edit mode:

1. Open `/sysadmin/tenants/edit/{id}`.
2. Confirm tenant identity, status, plan, counts, and sync summary display correctly.
3. Copy the public ID and verify clipboard contents.
4. Save valid tenant changes and confirm the submit loading state does not block submission.
5. Confirm linked systems still re-sync exactly as before.
6. Add a system link and confirm the POST fields are unchanged.
7. Delete-cancel must not submit; delete-confirm must submit exactly once.
8. Test keyboard-only navigation through form controls, cards, modal, and buttons.

Responsive checks:

- 375 px mobile width.
- 768 px tablet width.
- 1280/1440 px desktop width.
- Sticky sidebar must not overlap the sticky header or action bar.

Accessibility checks:

- Labels are programmatically associated.
- Focus is visible.
- Status badges are not color-only; they include text/icons.
- Confirmation modal is keyboard operable.
- Copy success is announced or visibly persistent long enough to notice.

### 6.3 Regression comparison

Compare against the Phase 0 baseline:

- Same routes.
- Same form actions.
- Same field names.
- Same create/update behavior.
- Same link provisioning behavior.
- No new console errors.

---

## 7. Design constraints and non-goals

### Constraints

- Follow the existing Tailwind-style utility-class approach already used in sysadmin templates.
- Use Font Awesome icons already loaded by `layouts/sysadmin.volt`.
- Keep visual language consistent with `tenants.volt`.
- Keep all user-facing copy translatable.
- Make surgical changes only; do not redesign the sidebar/header layout as part of this task.

### Non-goals

- No migration to React/Vue or another SPA framework.
- No new UI component library dependency.
- No database schema changes.
- No changes to tenant sync semantics.
- No redesign of the tenants list page, except where a shared pattern is naturally reused.
- No broad refactor of unrelated sysadmin templates.

---

## 8. Recommended implementation order

1. Controller summary data and translation keys.
2. Page header, responsive grid, and tenant overview sidebar.
3. Tenant form polish and sticky action bar.
4. Create-mode provisioning cards.
5. Edit-mode sync summary and table/add-form refinements.
6. Confirmation modal, copy feedback, and submit loading state.
7. Responsive/accessibility verification and final regression pass.

This order keeps the page functional after every step and makes visual regressions easier to isolate.

---

## 9. Acceptance criteria

The implementation is complete when:

- Edit mode clearly shows tenant identity, status, plan, usage counts, and sync health without scanning the links table.
- Create mode makes satellite selection feel deliberate and understandable rather than a plain checkbox list.
- Important actions have clear hierarchy: save/create primary, cancel secondary, delete destructive.
- Forms remain fully compatible with the existing controller endpoints.
- Thai and English UI copy both render correctly.
- Mobile and desktop layouts are usable without horizontal page overflow.
- Keyboard and focus behavior are acceptable for an internal admin console.
- No backend provisioning, sync, or deletion behavior changes accidentally.
