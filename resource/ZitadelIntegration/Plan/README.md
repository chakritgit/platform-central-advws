# Zitadel Integration — Implementation Plan

This folder contains the implementation plan for integrating Zitadel as the identity
provider for Platform Central. It is written against the knowledge base in
`../KnowledgeBase/` — read those docs for protocol details; this plan only covers
**what changes, in what order, and how we verify**.

## Documents

| File | Purpose |
|------|---------|
| `01-Implementation-Plan.md` | Platform-central SSO plan: decisions, file-by-file changes, verification, rollback |
| `02-Satellite-Federated-SSO-and-Multi-Tenancy.md` | Design contract for satellite SSO (hr.advws.com first): org-per-tenant model, claim contract, provisioning flow |
| `03-Tenants-Action-UI-Improvement-Plan.md` | UI/UX implementation plan for the tenant create/edit screen: overview sidebar, provisioning cards, sync-health display, validation feedback |
| `04-Stage2-Validation-Automation-Plan.md` | Automation plan for second-tenant Stage 2 validation (org/user/grant fixture provisioning + verification) designed so the API client becomes the Stage 3 core service |
| `05-Automation-Hardening-Fixes-Plan.md` | Fix plan for the 12 code-review findings in the Stage 2 automation (TLS hardening, satellite project defaults, fixture SQL correctness, pagination, dry-run evidence quality) — prerequisite hardening before Stage 3 production provisioning use |
| `06-Stage3-Provisioning-Automation-Plan.md` | Stage 3 implementation plan: tenant onboarding + Add-SSO-user automation, mirror-table convergence, deprovisioning — validated in production 2026-12-09 |

## Status tracker

| Phase | State |
|-------|-------|
| 0 — Pre-decisions & Zitadel provisioning | done (sandbox) — decisions confirmed 2026-12-05 (D2: Option A single-org first, D4: authz check ON, role mapping locked); cloud sandbox provisioned: org `402589569561720551`, project `402589570534800067`, apps + test users; self-hosted k8s manifests ready in `../provision/k8s/`, deferred |
| 1 — Codebase integration (login/logout) | done — provider abstraction + controller refactor implemented; end-to-end login verified against the cloud sandbox in production 2026-12-05 |
| 2 — Data prep & user migration | **closed as unnecessary 2026-12-05** — verified zero legacy `auth_provider='sso'` rows in live DB (Keycloak never deployed); user base is 2 staff rows that self-link/JIT; email-link proof deferred to hr.advws.com where real users exist |
| 3 — Provisioning automation (Management API) | partially delivered — `../provision/provision.sh` automates initial setup; runtime provisioning service still pending (see doc 02 §4) — becomes critical-path for satellite rollout |
| 4 — Cutover & validation | **substantially verified 2026-12-05** — JIT provisioning, role mapping, grantless-user rejection, verified-claims role source all confirmed in production (see validation matrix in doc 01); logout round-trip and member-role login unverified but descoped — platform-manager is internal staff-only |
| Satellites — federated SSO & multi-tenancy | Stage 1 implemented in hr.advws.com and first production SSO login validated 2026-12-06; **Stage 2 validated 2026-12-08** — multi-tenant picker/deep-link/cross-tenant isolation matrix passed (doc 02 §6.1), `verifyFixture` 58/58, IDP lazy linking live; **Stage 3 validated 2026-12-09** — tenants-page provisioning automation end-to-end incl. deprovisioning (doc 02 §6.2, plan 06 validation record); remaining: portal launchpad, password-login cutover decision; **Stage 4a second satellite validated 2026-12-09** — crm.advws.com federated SSO live incl. deprovisioning round-trip (plan 07 validation record); Stage 4 complete save the portal launchpad — picker validated, logout chaining live, scoped IAM_ORG_MANAGER credential in production, back-channel logout decided not-built (bootstrap re-validation is the enforcement layer; see plan 07 addendum) |
| Tenant create/edit UI modernization | implemented 2026-12-08 — tenant create/edit UI modernized per doc 03; backend routes, POST fields, and sync/provisioning behavior unchanged |
| Notification Hub test publisher | implemented 2026-12-10 — sysadmin tool publishes fully-resolved manual `notify.inbound` envelopes to RabbitMQ (PhpAmqpLib with PECL AMQP fallback), with tenant/system/recipient resolution, template/category selection, and verification SQL output; end-to-end ingestion into the Hub verified same day; idempotency key now regenerates after each successful publish so re-tests are not silently deduplicated |

## Architectural framing (confirmed 2026-12-05)

- **platform-manager.advws.com = internal control plane**, staff-only. Its SSO is
  convenience; its strategic role is tenant lifecycle + Zitadel provisioning
  automation (`tenant_system_links` + Management API service).
- **Satellites (hr.advws.com, …) = customer-facing products.** Multi-tenancy,
  migration of existing users, and subscription enforcement all live there. Customer
  users never touch platform-manager — satellite-first entry, no exceptions.

Update this table as phases complete.
