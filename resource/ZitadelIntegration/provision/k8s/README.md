# Deploying Zitadel v4 on the cdi-advws Kubernetes cluster

This is the Kubernetes counterpart of the local `../docker-compose.yml` setup.
Both share the same architecture — the local compose stack can still be used for
throwaway testing, but the cluster deployment is the instance Platform Central
will actually integrate with.

## Architecture (v4 — not optional)

Zitadel v4 splits into **two services that must share one external domain**:

| Component | Image | Role |
|---|---|---|
| `zitadel` (API) | `dhi.io/zitadel` / `ghcr.io/zitadel/zitadel` | OIDC/OAuth endpoints, Console (`/ui/console`), all APIs — serves h2c (HTTP/2 cleartext) when `--tlsMode external` |
| `zitadel-login` | `ghcr.io/zitadel/zitadel-login` | Next.js login/register/MFA UI under `/ui/v2/login` |

`LoginV2.Required` defaults to `true` in the v4 source — there is **no embedded
login UI fallback**. A v3-style single-deployment YAML produces an IdP nobody
can log in to.

## Prerequisites

1. PostgreSQL reachable at the configured host (`postgres:5432` in the draft —
   adjust). The admin credentials in `zitadel-auto-secrets` must already exist
   on that server with permission to create the `zitadel` database and user;
   `start-from-init` does the rest.
2. An ingress controller (manifests assume ingress-nginx; Traefik notes in
   `zitadel-ingress.yaml`).
3. A TLS certificate secret `zitadel-tls` for the external domain in namespace
   `cdi-advws` (cert-manager or manually created).
4. DNS: the external domain must resolve to the ingress for **both** users'
   browsers **and the Platform Central PHP server (192.168.33.31)**. The OIDC
   issuer string must be identical everywhere.

## Deployment order (matters — there is a bootstrap chicken-and-egg)

```bash
# 0. Fill in secrets — copy the example, replace every change-me
cp zitadel-secrets.example.yaml zitadel-secrets.yaml   # edit, then:
kubectl apply -f zitadel-secrets.yaml

# 1. Replace auth.example.com in all three manifests with the real domain

# 2. Deploy the API first — alone
kubectl apply -f zitadel-api.yaml
kubectl -n cdi-advws rollout status deploy/zitadel

# 3. Extract the two bootstrap PATs (written on FIRST boot only)
kubectl -n cdi-advws exec deploy/zitadel -- cat /zitadel/bootstrap/machine.pat
kubectl -n cdi-advws exec deploy/zitadel -- cat /zitadel/bootstrap/login-client.pat

# 4. Put the login-client PAT into zitadel-login-secrets and re-apply,
#    and store the machine.pat somewhere safe — it is the IAM_OWNER credential
#    used by the provisioning automation (../provision.sh)
kubectl apply -f zitadel-secrets.yaml

# 5. Deploy login UI and ingress
kubectl apply -f zitadel-login.yaml
kubectl apply -f zitadel-ingress.yaml

# 6. Smoke test — issuer must be exactly https://<your-domain>
curl -s https://auth.example.com/.well-known/openid-configuration | head -5
```

Notes on the bootstrap files:

- The PAT files live in an `emptyDir` — they are lost when the pod is deleted.
  Extract them **before** the first pod restart. If lost, you can re-create a
  PAT for the `provisioner` machine user manually in the Console
  (Organization → Managers/Users → machine user → Keys/PAT).
- The `provisioner` PAT expiration is set to 2099 for bootstrap simplicity.
  Treat it as a root-equivalent credential: store it in your secret manager,
  and consider rotating/replacing it after initial provisioning.

## Provisioning the Platform Central project

Once the instance is up, the org/project/roles/test-users setup is the same as
for the local stack — see `../../KnowledgeBase/02-Console-Setup-Guide.md` for the
manual Console path. `../provision.sh` automates it but was written for the
local compose flow; it needs small adaptations for remote use (PAT passed as an
env var instead of reading the bootstrap volume, and the external https domain).
Do this AFTER deciding where the script should run from.

## Differences from the original draft YAML

See the `[ADDED]` / `[CHANGED]` markers in `zitadel-api.yaml`. In short:

1. **Added the `zitadel-login` deployment** — mandatory in v4 (biggest gap).
2. **Added ingress** — `--tlsMode external` + `EXTERNALSECURE=true` is only half
   the story; the ingress terminates TLS and routes `/ui/v2/login` to the login
   service and everything else to the API **over HTTP/2** (`backend-protocol GRPC`).
3. **Added LoginV2 URLs** (`LOGINV2_BASEURI`, `DEFAULTLOGINURLV2`,
   `DEFAULTLOGOUTURLV2`) — without them the API doesn't know where to send browsers.
4. **Added first-instance bootstrap env + writable bootstrap volume** — fixed
   admin password, `provisioner` machine user PAT for automation, `login-client`
   PAT for the login service.
5. **Added explicit `ZITADEL_EXTERNALPORT=443`** — issuer correctness.
6. **Changed strategy to `Recreate`** — overlapping replicas during DB migrations
   can deadlock; irrelevant at replicas: 1 but dangerous the day you scale up.
7. **Pinned the image version** — floating `4-alpine` makes upgrades uncontrolled.
   Verify the exact tag exists in dhi.io before applying; fall back to
   `ghcr.io/zitadel/zitadel:v4.16.0` if needed.

Probes (`/debug/healthz`, `/debug/ready`), `--masterkeyFromEnv`, and the discrete
postgres env vars in the original draft were all verified correct against the v4
source and are unchanged.
