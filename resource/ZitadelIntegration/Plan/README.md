# Zitadel Integration — Implementation Plan

This folder contains the implementation plan for integrating Zitadel as the identity
provider for Platform Central. It is written against the knowledge base in
`../KnowledgeBase/` — read those docs for protocol details; this plan only covers
**what changes, in what order, and how we verify**.

## Documents

| File | Purpose |
|------|---------|
| `01-Implementation-Plan.md` | Full phased plan: decisions, file-by-file changes, verification, rollback |

## Status tracker

| Phase | State |
|-------|-------|
| 0 — Pre-decisions & Zitadel provisioning | in progress — decisions taken (self-hosted, parallel providers, Option A tenancy); provisioning automation built in `../provision/`, awaiting a Docker host to execute |
| 1 — Codebase integration (login/logout) | pending |
| 2 — Data prep & user migration | pending |
| 3 — Provisioning automation (Management API) | partially delivered — `../provision/provision.sh` automates initial setup; runtime provisioning service still pending |
| 4 — Cutover & validation | pending |

Update this table as phases complete.
