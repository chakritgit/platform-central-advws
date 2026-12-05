# Zitadel Self-Hosted Provisioning

Automated local provisioning of a Zitadel instance for Platform Central,
implementing Phase 0 of `../Plan/01-Implementation-Plan.md`. Read the knowledge
base (`../KnowledgeBase/`) for concepts; this directory is the machinery.

## What you get

| Piece | Detail |
|-------|--------|
| Zitadel v4.16.0 | postgres + zitadel-api + zitadel-login + traefik (architecture vendored from Zitadel's official `deploy/compose`, trimmed) |
| Console | `http://host.docker.internal:8081/ui/console` |
| Org `advws` | owner org for the platform project |
| Project `platform-central` | roles `super-admin`/`admin`/`member`, role assertion ON, authorization check ON |
| OIDC app `platform-central` | production client — `https://platform-manager.advws.com` URIs (override via `PROD_APP_BASE_URL`), dev mode OFF |
| OIDC app `platform-central-dev` | dev client — `localhost:8000` + bare-localhost URIs, dev mode ON (required for `http://` redirects; never enable on prod) |
| Test users | `admin1`/`staff1`/`member1` with verified emails + matching role grants |
| `provisioning-output.env` | ready-to-copy `ZITADEL_*` values for the project `.env` |

## Prerequisites

1. **Docker** — Docker Desktop on Windows (not currently installed on this machine)
   or any Docker host. WSL2 backend recommended.
2. **`host.docker.internal` must resolve in your browser.** Docker Desktop usually
   manages this. Test: open `http://host.docker.internal:8081` after startup —
   if it fails, add to `C:\Windows\System32\drivers\etc\hosts` (as Administrator):
   ```
   127.0.0.1 host.docker.internal
   ```
   This matters because the OIDC issuer URL must be identical for the browser
   *and* the PHP app container — see "Networking model" below.

## Usage

```bash
cd resource/ZitadelIntegration/provision

cp .env.example .env        # dev defaults are fine for local use
docker compose up -d --wait # first boot: postgres init + zitadel schema setup (~1-2 min)

bash provision.sh           # automated org/project/roles/app/users
```

Then copy the values from `provisioning-output.env` into the project root `.env`
and the `app` service environment in the project `docker-compose.yml`.

### Satellite / one-off provisioning

The script defaults to the full Platform Central development setup (production
client, localhost client, and test users). Satellite projects can reuse the same
idempotent machinery with environment overrides. For example, the production-only
`hr` project/client is provisioned without test users as:

```bash
ZITADEL_BASE_URL=https://<instance>.zitadel.cloud \
ZITADEL_PROJECT_NAME=hr \
ZITADEL_PROD_APP_NAME=hr \
PROD_APP_BASE_URL=https://hr.advws.com \
PROVISION_DEV_APP=false \
PROVISION_TEST_USERS=false \
OUTPUT_FILE=./provisioning-output-hr.env \
bash provision.sh
```

Set `ZITADEL_SERVICE_PAT` in the environment or in the git-ignored local `.env`
before running against Zitadel Cloud. Generated `provisioning-output*.env` files
contain client secrets and must never be committed.

### Console login

`zitadel-admin@zitadel.host.docker.internal` — password is `ZITADEL_ADMIN_PASSWORD`
from `.env` (default `Password1!`, dev only).

### Test user logins

`<username>@advws.host.docker.internal` — e.g. `admin1@advws.host.docker.internal`,
password `Password1!`. (Zitadel login names are `username@org-domain`; the org
domain is auto-derived as `<org-name>.<instance-domain>`.)

## Networking model — read this before changing the domain

Zitadel generates all OIDC endpoint URLs (discovery, authorization, token,
userinfo) from `ZITADEL_EXTERNALDOMAIN`. Two parties must reach the *same* URL:

- the **browser** (redirected to the login UI)
- the **PHP app container** (server-side token exchange, userinfo, discovery)

`host.docker.internal` satisfies both: the host resolves it to 127.0.0.1 and
containers resolve it to the host gateway. Using plain `localhost` breaks the
app container (`localhost` inside a container is the container itself) — the same
latent flaw the current Keycloak dev setup has.

Port `8081` is used to avoid collision with Keycloak (`8080`) and the app (`8000`)
during parallel-provider migration.

## Re-provisioning / teardown

- `bash provision.sh` is idempotent — re-running finds resources by name.
- Full reset: `docker compose down -v` (drops the postgres volume), then up again.
  Note: `bootstrap/machine.pat` is regenerated on re-init; delete stale
  `provisioning-output.env` before re-running the script.
- The bootstrap machine PAT grants `IAM_OWNER` — the `bootstrap/` directory is
  git-ignored; treat it as a secret store.

## Production notes (not implemented here)

This is a development-grade stack: insecure defaults, no TLS, everything on one
host. For production follow Zitadel's self-hosting docs — external-TLS or
LetsEncrypt compose modes, real secrets, a proper domain, and instance-level
machine users instead of PAT files on disk. `ZITADEL_*` env vars in the
application config stay the same — only values change.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | zitadel stack (vendored + bootstrap additions) |
| `.env.example` | dev defaults — copy to `.env` |
| `provision.sh` | idempotent org/project/roles/app/users provisioning |
| `bootstrap/` | generated at runtime — PAT secrets (git-ignored) |
| `provisioning-output.env` | generated — app config values (git-ignored) |
