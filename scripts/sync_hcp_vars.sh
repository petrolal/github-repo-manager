#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HCP_API_BASE="${HCP_API_BASE:-https://app.terraform.io/api/v2}"
HCP_ORG="${HCP_ORG:-petrolal-org}"
HCP_WORKSPACE="${HCP_WORKSPACE:-github-publish-maven}"

MODE="interactive"
SYNC_GPG_ONLY=false
SET_EXEC_MODE=""
SIGNING_KEY_FILE=""

usage() {
  cat <<'EOF'
Usage: scripts/sync_hcp_vars.sh [OPTIONS]

Securely inspect or sync Terraform variables (secrets) to the HCP Terraform
workspace so no plaintext terraform.tfvars file is needed on disk.

Options:
  --list, --check              List variables currently configured in HCP Terraform
                               and show which required variables are set or missing.
  --sync-gpg                   Extract the local GPG private key via get_gpg_key.sh
                               and upsert signing_key into HCP Terraform.
  --signing-key-file <path>    Upload an ASCII-armored GPG private key file into
                               the sensitive signing_key workspace variable.
  --set-mode <remote|local>    Switch the HCP Terraform workspace execution mode
                               ('remote' is required to use remote workspace vars).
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
    --sync-gpg)
      SYNC_GPG_ONLY=true
      shift
      ;;
    --signing-key-file)
      SIGNING_KEY_FILE="$2"
      shift 2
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
  local required_vars=(
    "github_token"
    "github_owner"
    "maven_central_username"
    "maven_central_password"
    "signing_password"
    "signing_key"
  )

  for key in "${required_vars[@]}"; do
    local id sens
    id="$(get_var_id "$key")"
    if [[ -n "$id" ]]; then
      sens="$(printf '%s' "$VARS_JSON" | jq -r --arg id "$id" '.data[] | select(.id == $id) | .attributes.sensitive')"
      printf '  [set]     %-24s (sensitive=%s)\n' "$key" "$sens"
    else
      printf '  [missing] %-24s\n' "$key"
    fi
  done

  if [[ "$EXEC_MODE" == "remote" ]] && [[ -z "$(get_var_id "signing_key")" ]]; then
    echo ""
    echo "Note: Workspace execution mode is 'remote', so 'signing_key' should be set"
    echo "in HCP Terraform (remote runners cannot access your local GPG keyring)."
  fi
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
  if [[ "$MODE" != "list" && "$SYNC_GPG_ONLY" == false && -z "$SIGNING_KEY_FILE" ]]; then
    exit 0
  fi
fi

if [[ -n "$SIGNING_KEY_FILE" ]]; then
  if [[ ! -f "$SIGNING_KEY_FILE" ]]; then
    echo "Error: signing key file not found: $SIGNING_KEY_FILE" >&2
    exit 1
  fi
  upsert_var "signing_key" "$(cat "$SIGNING_KEY_FILE")" true "ASCII-armored GPG private key for Maven Central signing"
  if [[ "$MODE" != "list" && "$SYNC_GPG_ONLY" == false ]]; then
    exit 0
  fi
fi

if [[ "$MODE" == "list" ]]; then
  print_status
  exit 0
fi

extract_and_sync_gpg() {
  local passphrase="${1:-}"
  local key_id="${2:-}"

  if ! command -v gpg >/dev/null 2>&1; then
    echo "Error: 'gpg' is not installed; cannot extract local GPG key." >&2
    exit 1
  fi

  local query_json gpg_result exported_key
  query_json="$(jq -n \
    --arg key_id "$key_id" \
    --arg passphrase "$passphrase" \
    '{key_id: $key_id, manual_key: "", passphrase: $passphrase}')"

  gpg_result="$(printf '%s' "$query_json" | bash "${SCRIPT_DIR}/get_gpg_key.sh")"
  exported_key="$(printf '%s' "$gpg_result" | jq -r '.key')"

  if [[ -z "$exported_key" ]]; then
    echo "Error: get_gpg_key.sh returned an empty key." >&2
    exit 1
  fi

  upsert_var "signing_key" "$exported_key" true "ASCII-armored GPG private key for Maven Central signing"
}

if [[ "$SYNC_GPG_ONLY" == true ]]; then
  read -r -p "GPG Key ID (leave empty for default local key): " input_gpg_key_id
  read -r -s -p "GPG passphrase (leave empty if none): " input_signing_password
  echo ""
  extract_and_sync_gpg "$input_signing_password" "$input_gpg_key_id"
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
    if [[ "$key" == "signing_password" ]]; then
      CAPTURED_SIGNING_PASSWORD="$val"
    fi
  else
    echo "  [skipped] ${key}"
  fi
}

CAPTURED_SIGNING_PASSWORD=""

prompt_and_upsert "github_owner" false "GitHub user or organization name" "petrolal"
prompt_and_upsert "github_token" true "GitHub PAT with repo administration and secrets permissions"
prompt_and_upsert "maven_central_username" true "Sonatype / Maven Central Portal token username"
prompt_and_upsert "maven_central_password" true "Sonatype / Maven Central Portal token password"
prompt_and_upsert "signing_password" true "Passphrase for the GPG private key"

echo ""
read -r -p "Extract local GPG private key via scripts/get_gpg_key.sh and upload to 'signing_key'? [y/N]: " sync_gpg_answer
if [[ "${sync_gpg_answer,,}" == "y" || "${sync_gpg_answer,,}" == "yes" ]]; then
  read -r -p "GPG Key ID (leave empty for default local key): " input_gpg_key_id
  if [[ -z "$CAPTURED_SIGNING_PASSWORD" ]]; then
    read -r -s -p "GPG passphrase for export (leave empty if none): " CAPTURED_SIGNING_PASSWORD
    echo ""
  fi
  extract_and_sync_gpg "$CAPTURED_SIGNING_PASSWORD" "$input_gpg_key_id"
else
  echo "  [skipped] signing_key"
fi

echo ""
echo "Done. You can now run: terraform init && terraform plan"
