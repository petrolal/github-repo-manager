#!/usr/bin/env bash
set -euo pipefail

HCP_API_BASE="${HCP_API_BASE:-https://app.terraform.io/api/v2}"
HCP_ORG="${HCP_ORG:-petrolal-org}"
HCP_WORKSPACE="${HCP_WORKSPACE:-github-publish-maven}"

MODE="interactive"
SET_EXEC_MODE=""

usage() {
  cat <<'EOF'
Usage: scripts/sync_hcp_vars.sh [OPTIONS]

Securely inspect or sync the Terraform variables consumed by this project into
the HCP Terraform workspace, so no plaintext terraform.tfvars file is needed on
disk.

Variables synced: github_token (sensitive), github_owner.

Options:
  --list, --check              List variables currently configured in HCP Terraform
                               and show which required variables are set or missing.
  --set-mode <remote|local>    Switch the HCP Terraform workspace execution mode.
  --org <name>                 HCP Terraform organization (default: petrolal-org)
  --workspace <name>           HCP Terraform workspace (default: github-publish-maven)
  -h, --help                   Show this help message

Authentication:
  Uses TF_TOKEN_app_terraform_io if set, otherwise reads the token created by
  `terraform login` from ~/.terraform.d/credentials.tfrc.json.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list|--check)
      MODE="list"
      shift
      ;;
    --set-mode)
      SET_EXEC_MODE="$2"
      if [[ "$SET_EXEC_MODE" != "remote" && "$SET_EXEC_MODE" != "local" ]]; then
        echo "Error: --set-mode must be 'remote' or 'local'." >&2
        exit 1
      fi
      shift 2
      ;;
    --org)
      HCP_ORG="$2"
      shift 2
      ;;
    --workspace)
      HCP_WORKSPACE="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown option '$1'" >&2
      usage >&2
      exit 1
      ;;
  esac
done

for cmd in curl jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command '$cmd' not found in PATH." >&2
    exit 1
  fi
done

resolve_token() {
  if [[ -n "${TF_TOKEN_app_terraform_io:-}" ]]; then
    printf '%s' "$TF_TOKEN_app_terraform_io"
    return 0
  fi

  local creds_file="${TF_CLI_CREDENTIALS_FILE:-$HOME/.terraform.d/credentials.tfrc.json}"
  if [[ -f "$creds_file" ]]; then
    local token
    token="$(jq -r '.credentials["app.terraform.io"].token // empty' "$creds_file" 2>/dev/null || true)"
    if [[ -n "$token" ]]; then
      printf '%s' "$token"
      return 0
    fi
  fi

  echo "Error: HCP Terraform token not found." >&2
  echo "Run 'terraform login' or export TF_TOKEN_app_terraform_io, then retry." >&2
  exit 1
}

HCP_TOKEN="$(resolve_token)"

hcp_api() {
  local method="$1"
  local path="$2"
  local body="${3:-}"
  local response http_code payload

  if [[ -n "$body" ]]; then
    response="$(printf '%s' "$body" | curl -sS -w '\n%{http_code}' \
      -X "$method" \
      -K <(printf 'header = "Authorization: Bearer %s"\n' "$HCP_TOKEN") \
      -H "Content-Type: application/vnd.api+json" \
      --data-binary @- \
      "${HCP_API_BASE}${path}")"
  else
    response="$(curl -sS -w '\n%{http_code}' \
      -X "$method" \
      -K <(printf 'header = "Authorization: Bearer %s"\n' "$HCP_TOKEN") \
      -H "Content-Type: application/vnd.api+json" \
      "${HCP_API_BASE}${path}")"
  fi

  http_code="${response##*$'\n'}"
  payload="${response%$'\n'*}"

  if [[ "$http_code" -lt 200 || "$http_code" -ge 300 ]]; then
    echo "Error: HCP Terraform API ${method} ${path} failed (HTTP ${http_code})." >&2
    printf '%s\n' "$payload" | jq -r '.errors[]? | "- \(.title // "Error"): \(.detail // "No details")"' >&2 2>/dev/null || printf '%s\n' "$payload" >&2
    exit 1
  fi

  printf '%s' "$payload"
}

echo "Connecting to HCP Terraform workspace: ${HCP_ORG}/${HCP_WORKSPACE}..."
WS_JSON="$(hcp_api GET "/organizations/${HCP_ORG}/workspaces/${HCP_WORKSPACE}")"
WS_ID="$(printf '%s' "$WS_JSON" | jq -r '.data.id')"
EXEC_MODE="$(printf '%s' "$WS_JSON" | jq -r '.data.attributes["execution-mode"] // "unknown"')"
echo "Workspace ID: ${WS_ID} (execution mode: ${EXEC_MODE})"

VARS_JSON="$(hcp_api GET "/workspaces/${WS_ID}/vars?page%5Bsize%5D=100")"

# The Terraform variables this project actually consumes.
REQUIRED_VARS=("github_token" "github_owner")

get_var_id() {
  local key="$1"
  printf '%s' "$VARS_JSON" | jq -r --arg key "$key" \
    '.data[] | select(.attributes.category == "terraform" and .attributes.key == $key) | .id' | head -n 1
}

upsert_var() {
  local key="$1"
  local value="$2"
  local sensitive="$3"
  local description="$4"
  local existing_id payload

  existing_id="$(get_var_id "$key")"

  if [[ -n "$existing_id" ]]; then
    payload="$(jq -n \
      --arg id "$existing_id" \
      --arg key "$key" \
      --arg value "$value" \
      --arg desc "$description" \
      --argjson sensitive "$sensitive" \
      '{
        data: {
          id: $id,
          type: "vars",
          attributes: {
            key: $key,
            value: $value,
            description: $desc,
            category: "terraform",
            hcl: false,
            sensitive: $sensitive
          }
        }
      }')"
    hcp_api PATCH "/workspaces/${WS_ID}/vars/${existing_id}" "$payload" >/dev/null
    echo "  [updated] ${key} (sensitive=${sensitive})"
  else
    payload="$(jq -n \
      --arg key "$key" \
      --arg value "$value" \
      --arg desc "$description" \
      --argjson sensitive "$sensitive" \
      '{
        data: {
          type: "vars",
          attributes: {
            key: $key,
            value: $value,
            description: $desc,
            category: "terraform",
            hcl: false,
            sensitive: $sensitive
          }
        }
      }')"
    hcp_api POST "/workspaces/${WS_ID}/vars" "$payload" >/dev/null
    echo "  [created] ${key} (sensitive=${sensitive})"
  fi
}

print_status() {
  echo ""
  echo "Configured Terraform variables in ${HCP_ORG}/${HCP_WORKSPACE}:"
  for key in "${REQUIRED_VARS[@]}"; do
    local id sens
    id="$(get_var_id "$key")"
    if [[ -n "$id" ]]; then
      sens="$(printf '%s' "$VARS_JSON" | jq -r --arg id "$id" '.data[] | select(.id == $id) | .attributes.sensitive')"
      printf '  [set]     %-24s (sensitive=%s)\n' "$key" "$sens"
    else
      printf '  [missing] %-24s\n' "$key"
    fi
  done
}

if [[ -n "$SET_EXEC_MODE" ]]; then
  mode_payload="$(jq -n --arg mode "$SET_EXEC_MODE" '{
    data: {
      type: "workspaces",
      attributes: {
        "execution-mode": $mode
      }
    }
  }')"
  hcp_api PATCH "/workspaces/${WS_ID}" "$mode_payload" >/dev/null
  EXEC_MODE="$SET_EXEC_MODE"
  echo "Updated workspace execution mode to: ${EXEC_MODE}"
  if [[ "$MODE" != "list" ]]; then
    exit 0
  fi
fi

if [[ "$MODE" == "list" ]]; then
  print_status
  exit 0
fi

print_status
echo ""
echo "Enter new values below. Press Enter to skip/keep an existing variable unchanged."
echo ""

prompt_and_upsert() {
  local key="$1"
  local sensitive="$2"
  local description="$3"
  local default_hint="${4:-}"
  local existing_id status_label val

  existing_id="$(get_var_id "$key")"
  if [[ -n "$existing_id" ]]; then
    status_label="currently set; Enter to keep"
  elif [[ -n "$default_hint" ]]; then
    status_label="default: ${default_hint}"
  else
    status_label="not set"
  fi

  if [[ "$sensitive" == "true" ]]; then
    read -r -s -p "${key} (${status_label}): " val
    echo ""
  else
    read -r -p "${key} (${status_label}): " val
  fi

  if [[ -z "$val" && -z "$existing_id" && -n "$default_hint" ]]; then
    val="$default_hint"
  fi

  if [[ -n "$val" ]]; then
    upsert_var "$key" "$val" "$sensitive" "$description"
  else
    echo "  [skipped] ${key}"
  fi
}

prompt_and_upsert "github_owner" false "GitHub user or organization name" "petrolal"
prompt_and_upsert "github_token" true "GitHub PAT with repository administration permissions"

echo ""
echo "Done. You can now run: terraform init && terraform plan"
