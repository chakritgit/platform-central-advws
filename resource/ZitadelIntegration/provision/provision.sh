#!/usr/bin/env bash
#
# provision.sh — automated Zitadel setup for Platform Central.
#
# Creates (idempotently, by search-before-create):
#   - org "advws"
#   - project "platform-central" with role assertion + authorization check ON
#   - project roles: super-admin, admin, member
#   - TWO OIDC web apps (CODE flow, client secret):
#       "platform-central"     — production URIs, dev mode OFF
#       "platform-central-dev" — localhost URIs, dev mode ON
#   - test users (one per role) with verified emails + project grants
#
# Writes results to provisioning-output.env — copy those into the project root
# .env / docker-compose environment.
#
# Prerequisites:
#   - docker compose up -d --wait  (stack healthy)
#   - bootstrap/machine.pat exists (written by zitadel-api on first init)
#   - curl available; run in Git Bash / WSL / Linux
#
# Re-running is safe: existing resources are found by name and reused.
# Deleting provisioning-output.env does NOT cause duplicates — search-by-name
# is the idempotency mechanism, not the output file.

set -euo pipefail
cd "$(dirname "$0")"

# ---------------------------------------------------------------------------
# Config (override via environment)
# ---------------------------------------------------------------------------
source .env 2>/dev/null || true
ZITADEL_DOMAIN="${ZITADEL_DOMAIN:-host.docker.internal}"
ZITADEL_EXTERNALPORT="${ZITADEL_EXTERNALPORT:-8081}"

# BASE resolution — ZITADEL_DOMAIN is accepted in two forms:
#   bare host  ("host.docker.internal")  → http://<host>:<port>  (local compose)
#   full URL   ("https://….zitadel.cloud") → used as-is, no port (cloud/remote)
# ZITADEL_BASE_URL always wins when set explicitly. Note the collision this
# resolves: the application deployment also exports ZITADEL_DOMAIN as a full
# URL, so inside the app pod the script must not treat it as a bare host.
if [ -n "${ZITADEL_BASE_URL:-}" ]; then
  BASE="${ZITADEL_BASE_URL%/}"
elif [[ "${ZITADEL_DOMAIN}" == *"://"* ]]; then
  BASE="${ZITADEL_DOMAIN%/}"
else
  BASE="http://${ZITADEL_DOMAIN}:${ZITADEL_EXTERNALPORT}"
fi

ORG_NAME="${ZITADEL_ORG_NAME:-advws}"
PROJECT_NAME="${ZITADEL_PROJECT_NAME:-platform-central}"

# Two applications — one per environment. The base URL determines both the
# redirect URI (<base>/sso/callback) and the post-logout URI (<base>/), which
# must match SsoController::callbackAction and LoginController::logoutAction
# exactly (trailing slashes are significant in OIDC).
PROD_APP_NAME="${ZITADEL_PROD_APP_NAME:-platform-central}"
PROD_APP_BASE_URL="${PROD_APP_BASE_URL:-https://platform-manager.advws.com}"
DEV_APP_NAME="${ZITADEL_DEV_APP_NAME:-platform-central-dev}"
DEV_APP_BASE_URL="${DEV_APP_BASE_URL:-http://localhost:8000}"

PAT_FILE="${PAT_FILE:-./bootstrap/machine.pat}"
OUTPUT_FILE="${OUTPUT_FILE:-./provisioning-output.env}"
PROVISION_PROD_APP="${PROVISION_PROD_APP:-true}"
PROVISION_DEV_APP="${PROVISION_DEV_APP:-true}"
PROVISION_TEST_USERS="${PROVISION_TEST_USERS:-true}"

# Test users: "username:email:password:role" — dev only, change/remove freely.
TEST_USERS=(
  "admin1:admin1@advws.example.com:Password1!:super-admin"
  "staff1:staff1@advws.example.com:Password1!:admin"
  "member1:member1@advws.example.com:Password1!:member"
)

log()  { printf '\033[1;34m[provision]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# Extract first top-level scalar string value for a flat JSON key.
# Dev-grade parsing (no jq dependency): fine for Zitadel's flat create responses.
# The trailing "|| true" is LOAD-BEARING: grep exits 1 on no match, and under
# pipefail that failure propagates through the command substitution, making
# set -e kill the script silently whenever a search correctly finds nothing.
json_str() { # json_str <key>   — reads stdin
  grep -o "\"$1\":\"[^\"]*\"" | head -1 | sed "s/\"$1\":\"//;s/\"$//" || true
}

api() { # api <method> <path> <json-body-or-empty> [extra curl args...]
  local method="$1" path="$2" body="${3:-}"
  local args=(-sS --connect-timeout 10 --max-time 30 -X "$method" "${BASE}${path}"
    -H "Authorization: Bearer ${PAT}"
    -H "Content-Type: application/json"
    -H "x-zitadel-orgid: ${ORG_ID:-}")
  [ -n "$body" ] && args+=(-d "$body")
  curl "${args[@]}"
}

api_admin() { # instance-level Admin API (no org context)
  local method="$1" path="$2" body="${3:-}"
  local args=(-sS --connect-timeout 10 --max-time 30 -X "$method" "${BASE}${path}"
    -H "Authorization: Bearer ${PAT}"
    -H "Content-Type: application/json")
  [ -n "$body" ] && args+=(-d "$body")
  curl "${args[@]}"
}

has_error() { grep -q '"code"'; } # zitadel errors carry a numeric/grpc code field

# ---------------------------------------------------------------------------
# 0. Wait for Zitadel + read PAT
# ---------------------------------------------------------------------------
log "waiting for Zitadel at ${BASE} ..."
for i in $(seq 1 60); do
  if curl -sS --connect-timeout 10 --max-time 15 -o /dev/null -w '%{http_code}' "${BASE}/.well-known/openid-configuration" 2>/dev/null | grep -q 200; then
    break
  fi
  [ "$i" = 60 ] && die "Zitadel not reachable at ${BASE} — for local compose: docker compose up -d --wait; for cloud/remote: check ZITADEL_BASE_URL"
  sleep 2
done
log "Zitadel is up"

# PAT resolution order: ZITADEL_SERVICE_PAT env var (cloud/remote — create the
# machine user + PAT manually in the Console, see KB doc 06) first, then the
# bootstrap file written on first boot of a self-hosted instance.
PAT="${ZITADEL_SERVICE_PAT:-}"
if [ -z "$PAT" ]; then
  [ -f "$PAT_FILE" ] || die "no PAT: set ZITADEL_SERVICE_PAT or provide ${PAT_FILE} (self-hosted first boot writes it — check 'docker compose logs zitadel-api | grep -i pat')"
  PAT="$(tr -d '[:space:]' < "$PAT_FILE")"
fi
[ -n "$PAT" ] || die "PAT is empty"

# Fail fast on Zitadel error responses. Without this, json_str happily extracts
# the "id" field of an error detail (e.g. "AUTHZ-cdgFk") and the script marches
# on with a garbage resource id — every subsequent org-scoped call then fails
# with "Organisation doesn't exist".
assert_ok() { # assert_ok <context> <response>
  if printf '%s' "$2" | has_error; then
    die "$1: $2"
  fi
}

# ---------------------------------------------------------------------------
# 1. Organization
# ---------------------------------------------------------------------------
log "resolving org '${ORG_NAME}' ..."
ORG_SEARCH="$(api_admin POST /admin/v1/orgs/_search "{\"query\":{\"offset\":\"0\",\"limit\":5,\"asc\":true},\"queries\":[{\"nameQuery\":{\"name\":\"${ORG_NAME}\",\"method\":\"TEXT_QUERY_METHOD_EQUALS\"}}]}")"
assert_ok "org search failed — does the machine user have the IAM_OWNER manager role at INSTANCE level (not just org)?" "$ORG_SEARCH"
ORG_ID="$(printf '%s' "$ORG_SEARCH" | json_str id)"

if [ -z "$ORG_ID" ]; then
  log "creating org '${ORG_NAME}' ..."
  ORG_RESP="$(api POST /management/v1/orgs "{\"name\":\"${ORG_NAME}\"}")"
  assert_ok "org creation failed" "$ORG_RESP"
  ORG_ID="$(printf '%s' "$ORG_RESP" | json_str id)"
  [ -n "$ORG_ID" ] || die "org creation returned no id: ${ORG_RESP}"
fi
log "org id: ${ORG_ID}"

# ---------------------------------------------------------------------------
# 2. Project (+ settings)
# ---------------------------------------------------------------------------
log "resolving project '${PROJECT_NAME}' ..."
PROJ_SEARCH="$(api POST /management/v1/projects/_search "{\"query\":{\"offset\":\"0\",\"limit\":5,\"asc\":true},\"queries\":[{\"nameQuery\":{\"name\":\"${PROJECT_NAME}\",\"method\":\"TEXT_QUERY_METHOD_EQUALS\"}}]}")"
assert_ok "project search failed" "$PROJ_SEARCH"
PROJECT_ID="$(printf '%s' "$PROJ_SEARCH" | json_str id)"

if [ -z "$PROJECT_ID" ]; then
  log "creating project '${PROJECT_NAME}' ..."
  # projectRoleAssertion: roles in tokens/userinfo ("Return user roles during authentication")
  # projectRoleCheck: deny users without any role grant ("Only authorized users can authenticate")
  # hasProjectCheck: org must hold a project grant — OFF for Option A (single org)
  PROJ_RESP="$(api POST /management/v1/projects "{\"name\":\"${PROJECT_NAME}\",\"projectRoleAssertion\":true,\"projectRoleCheck\":true,\"hasProjectCheck\":false,\"privateLabelingSetting\":\"PRIVATE_LABELING_SETTING_UNSPECIFIED\"}")"
  assert_ok "project creation failed" "$PROJ_RESP"
  PROJECT_ID="$(printf '%s' "$PROJ_RESP" | json_str id)"
  [ -n "$PROJECT_ID" ] || die "project creation returned no id: ${PROJ_RESP}"
else
  log "project exists — ensuring settings ..."
  PUT_RESP="$(api PUT "/management/v1/projects/${PROJECT_ID}" "{\"name\":\"${PROJECT_NAME}\",\"projectRoleAssertion\":true,\"projectRoleCheck\":true,\"hasProjectCheck\":false,\"privateLabelingSetting\":\"PRIVATE_LABELING_SETTING_UNSPECIFIED\"}")"
  assert_ok "project settings update failed" "$PUT_RESP"
fi
log "project id: ${PROJECT_ID}"

# ---------------------------------------------------------------------------
# 3. Project roles (tolerate already-exists)
# ---------------------------------------------------------------------------
for role in super-admin admin member; do
  display="$(printf '%s' "$role" | sed 's/-/ /g')"
  RESP="$(api POST "/management/v1/projects/${PROJECT_ID}/roles" "{\"roleKey\":\"${role}\",\"displayName\":\"${display}\",\"group\":\"\"}")"
  if printf '%s' "$RESP" | has_error; then
    warn "role '${role}' — ${RESP} (probably exists; continuing)"
  else
    log "role '${role}' created"
  fi
done

# ---------------------------------------------------------------------------
# 4. OIDC web applications (production + dev)
# ---------------------------------------------------------------------------
# ensure_oidc_app <name> <redirectUris-json-array> <postLogoutUris-json-array> <devMode:true|false>
# Idempotent by name-search; regenerates the client secret when the app already
# exists (secrets are write-only in Zitadel). Sets globals APP_ID/CLIENT_ID/CLIENT_SECRET.
#
# Token settings mirror decision D5: roles are asserted into the ID token
# (idTokenRoleAssertion) and the access token stays an opaque Bearer — the app
# must read roles from getVerifiedClaims(), never from the access token payload.
ensure_oidc_app() {
  local name="$1" redirects="$2" postlogouts="$3" devmode="$4"
  log "resolving app '${name}' ..."
  local search
  search="$(api POST "/management/v1/projects/${PROJECT_ID}/apps/_search" "{\"query\":{\"offset\":\"0\",\"limit\":5,\"asc\":true},\"queries\":[{\"nameQuery\":{\"name\":\"${name}\",\"method\":\"TEXT_QUERY_METHOD_EQUALS\"}}]}")"
  assert_ok "app search failed for '${name}'" "$search"
  APP_ID="$(printf '%s' "$search" | json_str appId)"
  [ -z "$APP_ID" ] && APP_ID="$(printf '%s' "$search" | json_str id)"

  CLIENT_ID="" CLIENT_SECRET=""
  if [ -z "$APP_ID" ]; then
    log "creating OIDC app '${name}' ..."
    local resp
    resp="$(api POST "/management/v1/projects/${PROJECT_ID}/apps/oidc" "{
      \"name\":\"${name}\",
      \"redirectUris\":${redirects},
      \"responseTypes\":[\"OIDC_RESPONSE_TYPE_CODE\"],
      \"grantTypes\":[\"OIDC_GRANT_TYPE_AUTHORIZATION_CODE\",\"OIDC_GRANT_TYPE_REFRESH_TOKEN\"],
      \"appType\":\"OIDC_APP_TYPE_WEB\",
      \"authMethodType\":\"OIDC_AUTH_METHOD_TYPE_BASIC\",
      \"postLogoutRedirectUris\":${postlogouts},
      \"devMode\":${devmode},
      \"accessTokenType\":\"OIDC_TOKEN_TYPE_BEARER\",
      \"accessTokenRoleAssertion\":false,
      \"idTokenRoleAssertion\":true,
      \"idTokenUserinfoAssertion\":false,
      \"clockSkew\":\"0s\"
    }")"
    assert_ok "app creation failed for '${name}'" "$resp"
    APP_ID="$(printf '%s' "$resp" | json_str appId)"
    CLIENT_ID="$(printf '%s' "$resp" | json_str clientId)"
    CLIENT_SECRET="$(printf '%s' "$resp" | json_str clientSecret)"
    [ -n "$APP_ID" ] && [ -n "$CLIENT_ID" ] || die "app creation failed for '${name}': ${resp}"
    log "app '${name}' created — client id: ${CLIENT_ID}"
  else
    log "app '${name}' exists (id: ${APP_ID}) — regenerating client secret ..."
    local secret_resp=""
    secret_resp="$(api POST "/management/v1/projects/${PROJECT_ID}/apps/${APP_ID}/oidc_config/_generate_client_secret" "")" || secret_resp=""
    if printf '%s' "$secret_resp" | grep -q clientSecret; then
      CLIENT_SECRET="$(printf '%s' "$secret_resp" | json_str clientSecret)"
      warn "client secret for '${name}' REGENERATED — update the deployed .env"
    else
      warn "could not regenerate secret for '${name}': ${secret_resp:-<empty>}"
      warn "existing app reused; if you lost the secret, regenerate it in the Console"
    fi
    local cfg
    cfg="$(api GET "/management/v1/projects/${PROJECT_ID}/apps/${APP_ID}" "")"
    CLIENT_ID="$(printf '%s' "$cfg" | json_str clientId)"
  fi
}

PROD_APP_ID="" PROD_CLIENT_ID="" PROD_CLIENT_SECRET=""
DEV_APP_ID="" DEV_CLIENT_ID="" DEV_CLIENT_SECRET=""

if [ "$PROVISION_PROD_APP" = "true" ]; then
  # Production application — https URIs only, dev mode OFF.
  # PROD_APP_BASE_URL must be the real vhost of the production deployment.
  ensure_oidc_app "${PROD_APP_NAME}" \
    "[\"${PROD_APP_BASE_URL}/sso/callback\"]" \
    "[\"${PROD_APP_BASE_URL}/\"]" \
    false
  PROD_APP_ID="$APP_ID" PROD_CLIENT_ID="$CLIENT_ID" PROD_CLIENT_SECRET="$CLIENT_SECRET"
fi

if [ "$PROVISION_DEV_APP" = "true" ]; then
  # Dev application — localhost URIs, dev mode ON (required for http:// redirect
  # URIs; never enable dev mode on the production client). Bare-localhost variants
  # cover dev servers running on port 80.
  ensure_oidc_app "${DEV_APP_NAME}" \
    "[\"${DEV_APP_BASE_URL}/sso/callback\",\"http://localhost/sso/callback\"]" \
    "[\"${DEV_APP_BASE_URL}/\",\"http://localhost/\"]" \
    true
  DEV_APP_ID="$APP_ID" DEV_CLIENT_ID="$CLIENT_ID" DEV_CLIENT_SECRET="$CLIENT_SECRET"
fi

# ---------------------------------------------------------------------------
# 5. Test users + grants
# ---------------------------------------------------------------------------
declare -a USER_ROWS=()
if [ "$PROVISION_TEST_USERS" = "true" ]; then
for entry in "${TEST_USERS[@]}"; do
  IFS=':' read -r uname email pw rolekey <<< "$entry"

  USEARCH="$(api POST /management/v1/users/_search "{\"query\":{\"offset\":\"0\",\"limit\":5,\"asc\":true},\"queries\":[{\"emailQuery\":{\"emailAddress\":\"${email}\",\"method\":\"TEXT_QUERY_METHOD_EQUALS\"}}]}")"
  assert_ok "user search failed for '${email}'" "$USEARCH"
  USER_ID="$(printf '%s' "$USEARCH" | json_str userId)"
  [ -z "$USER_ID" ] && USER_ID="$(printf '%s' "$USEARCH" | json_str id)"

  if [ -z "$USER_ID" ]; then
    log "creating user '${uname}' (${email}) ..."
    # POST /v2/users/human is deprecated upstream in favor of /v2/users/new but
    # remains the documented admin-provisioning endpoint in v4.x (user.write).
    # Org context is passed explicitly in the body.
    URESP="$(api POST /v2/users/human "{
      \"username\":\"${uname}\",
      \"organization\":{\"orgId\":\"${ORG_ID}\"},
      \"profile\":{\"givenName\":\"${uname}\",\"familyName\":\"User\"},
      \"email\":{\"email\":\"${email}\",\"isVerified\":true},
      \"password\":{\"password\":\"${pw}\",\"changeRequired\":false}
    }")"
    USER_ID="$(printf '%s' "$URESP" | json_str userId)"
    [ -z "$USER_ID" ] && USER_ID="$(printf '%s' "$URESP" | json_str id)"
    [ -n "$USER_ID" ] || { warn "user creation failed for ${email}: ${URESP}"; continue; }
  else
    log "user '${uname}' exists (id: ${USER_ID})"
  fi

  GRESP="$(api POST "/management/v1/users/${USER_ID}/grants" "{\"projectId\":\"${PROJECT_ID}\",\"roleKeys\":[\"${rolekey}\"]}")"
  if printf '%s' "$GRESP" | has_error; then
    warn "grant for '${uname}' — already exists or error: $(printf '%s' "$GRESP" | head -c 200)"
  else
    log "granted role '${rolekey}' to '${uname}'"
  fi
  USER_ROWS+=("${uname}:${email}:${rolekey}:${USER_ID}")
done
fi

# ---------------------------------------------------------------------------
# 6. Output
# ---------------------------------------------------------------------------
cat > "$OUTPUT_FILE" <<EOF
# Generated by provision.sh on $(date -u +%Y-%m-%dT%H:%M:%SZ)
# Project '${PROJECT_NAME}' in org '${ORG_NAME}'. Copy the correct block into
# the target environment's .env. Never use a dev-mode client for production traffic.

# --- shared ---
ZITADEL_ENABLED=true
ZITADEL_DOMAIN=${BASE}
ZITADEL_PROJECT_ID=${PROJECT_ID}

EOF

if [ "$PROVISION_DEV_APP" = "true" ]; then
cat >> "$OUTPUT_FILE" <<EOF
# --- dev workstations (app '${DEV_APP_NAME}') — active values ---
ZITADEL_CLIENT_ID=${DEV_CLIENT_ID}
ZITADEL_CLIENT_SECRET=${DEV_CLIENT_SECRET}
ZITADEL_REDIRECT_URI=${DEV_APP_BASE_URL}/sso/callback

EOF
fi

if [ "$PROVISION_PROD_APP" = "true" ]; then
  if [ "$PROVISION_DEV_APP" = "true" ]; then
cat >> "$OUTPUT_FILE" <<EOF
# --- production server (app '${PROD_APP_NAME}') — copy to the prod .env ---
# ZITADEL_CLIENT_ID=${PROD_CLIENT_ID}
# ZITADEL_CLIENT_SECRET=${PROD_CLIENT_SECRET}
# ZITADEL_REDIRECT_URI=${PROD_APP_BASE_URL}/sso/callback

EOF
  else
cat >> "$OUTPUT_FILE" <<EOF
# --- production server (app '${PROD_APP_NAME}') — active values ---
ZITADEL_CLIENT_ID=${PROD_CLIENT_ID}
ZITADEL_CLIENT_SECRET=${PROD_CLIENT_SECRET}
ZITADEL_REDIRECT_URI=${PROD_APP_BASE_URL}/sso/callback

EOF
  fi
fi

cat >> "$OUTPUT_FILE" <<EOF
# Management API automation — do not commit PATs or generated client secrets
# ZITADEL_SERVICE_PAT=<machine PAT>

# IDs (reference)
ZITADEL_ORG_ID=${ORG_ID}
ZITADEL_DEV_APP_ID=${DEV_APP_ID}
ZITADEL_PROD_APP_ID=${PROD_APP_ID}
EOF

log "done — wrote ${OUTPUT_FILE}"
echo
DISPLAY_DOMAIN="${ZITADEL_DOMAIN##*://}" # strip scheme for login-name display
echo "  Console:   ${BASE}/ui/console"
echo "  Admin:     self-hosted: zitadel-admin@zitadel.${DISPLAY_DOMAIN} — cloud: your Zitadel Cloud account"
if [ "${#USER_ROWS[@]}" -gt 0 ]; then
  echo
  echo "  Test users (password: Password1!):"
  for row in "${USER_ROWS[@]}"; do
    IFS=':' read -r u e r _id <<< "$row"
    echo "    ${u}@${ORG_NAME}.${DISPLAY_DOMAIN}  (${e}, role: ${r})"
  done
fi
echo
echo "  Next: copy ${OUTPUT_FILE} values into the target project's environment."
