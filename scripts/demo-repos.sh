#!/usr/bin/env bash
# Creates the two private demo repositories from this kit, publishes them, and runs and resets the demo.
#   create   the two private repositories; the application repository's OIDC subject goes to the azd environment
#            (run before `azd provision`, which federates the deployer identity with it)
#   publish  the modules (platform names from azd, tag v1.0.0, tag ruleset) and the application (GitHub variables,
#            the module-reader app's key), from working clones in .demo/; needs MODULES_APP_CLIENT_ID and
#            MODULES_APP_PRIVATE_KEY_FILE
#   plan     terraform plan of the application from this machine (act 2), with your az and gh sign-ins
#   reset    back to the start of the demo: release v1.1.0 removed, application on v1.0.0 without lock
# Needs gh (signed in), git, python3 and azd with the demo environment selected.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

KIT_DIR="$PWD"
OWNER="${GITHUB_OWNER:-$(gh api user --jq .login)}"
MODULES_REPO="contoso-terraform-modules"
APP_REPO="contoso-app-billing"
WORK_DIR="$KIT_DIR/.demo"
TAG_RULESET="protect-release-tags"

log() { echo "== $*"; }
azd_value() { azd env get-value "$1"; }

repo_exists() { gh repo view "$OWNER/$1" --json name >/dev/null 2>&1; }

create_repositories() {
  for repo in "$MODULES_REPO" "$APP_REPO"; do
    if repo_exists "$repo"; then
      log "$OWNER/$repo exists"
    else
      log "Creating $OWNER/$repo (private)"
      gh repo create "$OWNER/$repo" --private --description "Contoso demo: Azure Verified Modules with Terraform" >/dev/null
    fi
  done
  # Newer repositories put immutable owner and repository IDs in the OIDC subject: read it, don't guess it.
  local prefix
  prefix="$(gh api "repos/$OWNER/$APP_REPO/actions/oidc/customization/sub" --jq .sub_claim_prefix)"
  if [[ -z "$prefix" || "$prefix" == "null" ]]; then prefix="repo:$OWNER/$APP_REPO"; fi
  azd env set APP_REPO_OIDC_SUBJECT_PREFIX "$prefix"
  log "OIDC subject prefix set in the azd environment; now run: azd provision --preview, then azd provision"
}

# A working clone of a demo repository in .demo/, created empty when the repository has no commit yet.
working_clone() {
  local repo="$1" dir="$WORK_DIR/$1"
  if [[ ! -d "$dir/.git" ]]; then
    mkdir -p "$dir"
    git -C "$dir" init -q -b main
    git -C "$dir" remote add origin "git@github.com:$OWNER/$repo.git"
  fi
  # SSH: pushing workflow files over HTTPS needs a token with the workflow scope.
  git -C "$dir" remote set-url origin "git@github.com:$OWNER/$repo.git"
  if git -C "$dir" ls-remote --exit-code --heads origin main >/dev/null 2>&1; then
    git -C "$dir" fetch -q origin
    git -C "$dir" checkout -q main
    git -C "$dir" reset -q --hard origin/main
  fi
  echo "$dir"
}

# The kit's committed copy of a folder (modules-repo/ or app-repo/) into a working clone.
copy_from_kit() {
  local folder="$1" dir="$2"
  git -C "$KIT_DIR" archive HEAD "$folder" | tar -x --strip-components=1 -C "$dir"
}

commit_and_push() {
  local dir="$1" message="$2"
  git -C "$dir" add -A
  if ! git -C "$dir" diff --cached --quiet; then
    git -C "$dir" commit -q -m "$message"
  fi
  # Always push: a commit left by an earlier, failed push goes out too (nothing happens when up to date).
  git -C "$dir" push -q -u origin main
}

write_platform_settings() {
  local file="$1/modules/conventions/settings.tf"
  sed -i \
    -e "s|resource_group          = \".*\"|resource_group          = \"$(azd_value AZURE_RESOURCE_GROUP)\"|" \
    -e "s|virtual_network         = \".*\"|virtual_network         = \"$(azd_value PLATFORM_VIRTUAL_NETWORK_NAME)\"|" \
    -e "s|private_endpoint_subnet = \".*\"|private_endpoint_subnet = \"$(azd_value PLATFORM_PRIVATE_ENDPOINT_SUBNET_NAME)\"|" \
    -e "s|log_analytics_workspace = \".*\"|log_analytics_workspace = \"$(azd_value PLATFORM_LOG_ANALYTICS_WORKSPACE_NAME)\"|" \
    "$file"
}

protect_release_tags() {
  if gh api "repos/$OWNER/$MODULES_REPO/rulesets" --jq '.[].name' 2>/dev/null | grep -qx "$TAG_RULESET"; then return 0; fi
  local body
  body='{"name": "TAG_RULESET", "target": "tag", "enforcement": "active",
    "conditions": {"ref_name": {"include": ["refs/tags/v*"], "exclude": []}},
    "rules": [{"type": "update"}, {"type": "deletion"}, {"type": "non_fast_forward"}]}'
  body="${body/TAG_RULESET/$TAG_RULESET}"
  if ! gh api -X POST "repos/$OWNER/$MODULES_REPO/rulesets" --input - <<<"$body" >/dev/null 2>&1; then
    log "WARNING: could not create the tag ruleset (rulesets on private repositories may need a paid plan)"
  fi
}

publish_modules() {
  local dir
  dir="$(working_clone "$MODULES_REPO")"
  copy_from_kit modules-repo "$dir"
  write_platform_settings "$dir"
  commit_and_push "$dir" "feat: company modules on Azure Verified Modules"
  if ! git -C "$dir" ls-remote --exit-code --tags origin v1.0.0 >/dev/null 2>&1; then
    git -C "$dir" tag -f v1.0.0 >/dev/null
    git -C "$dir" push -q origin v1.0.0
    log "Tagged v1.0.0: module-ci publishes the release"
  fi
  protect_release_tags
}

# "key=value,key=value" (RESOURCE_TAGS) as a JSON map, for the application's extra_tags.
tags_as_json() {
  local tags
  tags="$(azd env get-value RESOURCE_TAGS 2>/dev/null || true)"
  python3 -c '
import json, sys
pairs = [pair.split("=", 1) for pair in sys.argv[1].split(",") if "=" in pair]
print(json.dumps({key.strip(): value.strip() for key, value in pairs}))
' "$tags"
}

configure_app_repository() {
  : "${MODULES_APP_CLIENT_ID:?Set MODULES_APP_CLIENT_ID to the client ID of the module-reader GitHub App}"
  : "${MODULES_APP_PRIVATE_KEY_FILE:?Set MODULES_APP_PRIVATE_KEY_FILE to the private key file (.pem) of that app}"
  local repo="$OWNER/$APP_REPO"
  gh variable set AZURE_CLIENT_ID --repo "$repo" --body "$(azd_value APP_DEPLOYER_CLIENT_ID)"
  gh variable set AZURE_TENANT_ID --repo "$repo" --body "$(azd_value AZURE_TENANT_ID)"
  gh variable set AZURE_SUBSCRIPTION_ID --repo "$repo" --body "$(azd_value AZURE_SUBSCRIPTION_ID)"
  gh variable set APP_RESOURCE_GROUP_ID --repo "$repo" --body "$(azd_value APP_RESOURCE_GROUP_ID)"
  gh variable set TFSTATE_RESOURCE_GROUP --repo "$repo" --body "$(azd_value APP_STATE_RESOURCE_GROUP)"
  gh variable set TFSTATE_STORAGE_ACCOUNT --repo "$repo" --body "$(azd_value APP_STATE_STORAGE_ACCOUNT)"
  gh variable set TFSTATE_CONTAINER --repo "$repo" --body "$(azd_value APP_STATE_CONTAINER)"
  gh variable set EXTRA_TAGS_JSON --repo "$repo" --body "$(tags_as_json)"
  gh variable set MODULES_APP_CLIENT_ID --repo "$repo" --body "$MODULES_APP_CLIENT_ID"
  gh secret set MODULES_APP_PRIVATE_KEY --repo "$repo" <"$MODULES_APP_PRIVATE_KEY_FILE"
}

publish_app() {
  configure_app_repository
  local dir
  dir="$(working_clone "$APP_REPO")"
  copy_from_kit app-repo "$dir"
  sed -i "s/__GITHUB_OWNER__/$OWNER/g" "$dir/main.tf" "$dir/README.md"
  commit_and_push "$dir" "feat: the billing application's Azure resources"
  log "Pushed $APP_REPO: its workflow plans and applies (the first apply takes a while: private endpoints)"
}

# Act 2 from this machine: your Azure CLI sign-in, and your gh token to read the private module repository.
plan_locally() {
  local dir="$WORK_DIR/$APP_REPO"
  [[ -d "$dir" ]] || { echo "Run publish first"; exit 1; }
  export ARM_SUBSCRIPTION_ID TF_VAR_resource_group_id TF_VAR_extra_tags
  ARM_SUBSCRIPTION_ID="$(azd_value AZURE_SUBSCRIPTION_ID)"
  TF_VAR_resource_group_id="$(azd_value APP_RESOURCE_GROUP_ID)"
  TF_VAR_extra_tags="$(tags_as_json)"
  local token
  token="$(gh auth token)"
  export GIT_CONFIG_COUNT=1
  export GIT_CONFIG_KEY_0="url.https://x-access-token:$token@github.com/$OWNER/.insteadOf"
  export GIT_CONFIG_VALUE_0="https://github.com/$OWNER/"
  terraform -chdir="$dir" init -input=false -upgrade \
    -backend-config="resource_group_name=$(azd_value APP_STATE_RESOURCE_GROUP)" \
    -backend-config="storage_account_name=$(azd_value APP_STATE_STORAGE_ACCOUNT)" \
    -backend-config="container_name=$(azd_value APP_STATE_CONTAINER)" >/dev/null
  terraform -chdir="$dir" plan -input=false -lock=false
}

set_ruleset_enforcement() {
  local id
  id="$(gh api "repos/$OWNER/$MODULES_REPO/rulesets" --jq ".[] | select(.name == \"$TAG_RULESET\") | .id" 2>/dev/null || true)"
  # No ruleset (or no plan for rulesets): gh prints the error body instead of an ID.
  [[ "$id" =~ ^[0-9]+$ ]] || return 0
  gh api -X PUT "repos/$OWNER/$MODULES_REPO/rulesets/$id" -f enforcement="$1" >/dev/null
}

reset_demo() {
  log "Modules: remove release v1.1.0, main back to v1.0.0"
  set_ruleset_enforcement disabled
  gh release delete v1.1.0 --repo "$OWNER/$MODULES_REPO" --cleanup-tag --yes 2>/dev/null || true
  git -C "$WORK_DIR/$MODULES_REPO" push -q --delete origin v1.1.0 2>/dev/null || true
  set_ruleset_enforcement active
  local modules_dir
  modules_dir="$(working_clone "$MODULES_REPO")"
  git -C "$modules_dir" tag -d v1.1.0 >/dev/null 2>&1 || true
  git -C "$modules_dir" push -q --force origin "v1.0.0^{commit}:refs/heads/main"
  log "Application: back on v1.0.0, without lock (its workflow applies the change)"
  local app_dir
  app_dir="$(working_clone "$APP_REPO")"
  copy_from_kit app-repo "$app_dir"
  sed -i "s/__GITHUB_OWNER__/$OWNER/g" "$app_dir/main.tf" "$app_dir/README.md"
  commit_and_push "$app_dir" "chore: reset the demo to v1.0.0"
  gh pr list --repo "$OWNER/$APP_REPO" --state open --json number --jq '.[].number' |
    xargs -r -I{} gh pr close {} --repo "$OWNER/$APP_REPO" --delete-branch
}

case "${1:-}" in
  create) create_repositories ;;
  publish)
    publish_modules
    publish_app
    ;;
  plan) plan_locally ;;
  reset) reset_demo ;;
  *)
    echo "usage: scripts/demo-repos.sh <create|publish|plan|reset>" >&2
    exit 2
    ;;
esac
