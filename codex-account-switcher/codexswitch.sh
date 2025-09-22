#!/usr/bin/env bash

# Codex/OpenAI Account Switcher
# Manage multiple API profiles and run Codex CLI under a chosen profile

set -euo pipefail

# --- Constants & Paths ---
readonly STORE_DIR="$HOME/.codex-switcher"
readonly PROFILES_FILE="$STORE_DIR/profiles.json"
readonly CREDS_DIR="$STORE_DIR/credentials"
readonly OAUTH_DIR="$STORE_DIR/oauth"
readonly OAUTH_FILE="$STORE_DIR/oauth_profiles.json"
readonly CODEX_HOME_DIR="$HOME/.codex"

# --- Helpers ---
detect_platform() {
  case "$(uname -s)" in
    Darwin) echo macos;;
    Linux)
      if [[ -n "${WSL_DISTRO_NAME:-}" ]]; then echo wsl; else echo linux; fi;;
    *) echo unknown;;
  esac
}

ensure_store() {
  mkdir -p "$STORE_DIR" "$CREDS_DIR" "$OAUTH_DIR"
  chmod 700 "$STORE_DIR" "$CREDS_DIR"
  if [[ ! -f "$PROFILES_FILE" ]]; then
    printf '%s\n' '{"active": null, "profiles": {}}' > "$PROFILES_FILE"
    chmod 600 "$PROFILES_FILE"
  fi
  if [[ ! -f "$OAUTH_FILE" ]]; then
    printf '%s\n' '{"active": null, "profiles": {}}' > "$OAUTH_FILE"
    chmod 600 "$OAUTH_FILE"
  fi
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "Error: missing dependency '$1'"; exit 1; }
}

now_iso() { date -u +%Y-%m-%dT%H:%M:%SZ; }

json_print() { jq . <<<"$1" >/dev/null 2>&1; }

write_json() {
  local file="$1"; shift
  local content="$*"
  if ! json_print "$content"; then echo "Error: invalid JSON"; exit 1; fi
  umask 177
  printf '%s' "$content" > "$file"
}

# --- Credentials (macOS Keychain or file) ---
creds_key() { echo "Codex-Profile-$1"; }

creds_store() {
  local name="$1"; local json="$2"; local platform; platform=$(detect_platform)
  case "$platform" in
    macos)
      security add-generic-password -U -s "$(creds_key "$name")" -a "$USER" -w "$json" >/dev/null 2>&1 || true;;
    linux|wsl)
      umask 177; printf '%s' "$json" > "$CREDS_DIR/$name.json";;
    *) umask 177; printf '%s' "$json" > "$CREDS_DIR/$name.json";;
  esac
}

creds_load() {
  local name="$1"; local platform; platform=$(detect_platform)
  case "$platform" in
    macos)
      security find-generic-password -s "$(creds_key "$name")" -w 2>/dev/null || true;;
    linux|wsl|*)
      [[ -f "$CREDS_DIR/$name.json" ]] && cat "$CREDS_DIR/$name.json" || true;;
  esac
}

creds_remove() {
  local name="$1"; local platform; platform=$(detect_platform)
  case "$platform" in
    macos) security delete-generic-password -s "$(creds_key "$name")" >/dev/null 2>&1 || true;;
    linux|wsl|*) rm -f "$CREDS_DIR/$name.json" || true;;
  esac
}

# --- Profiles JSON manipulation ---
profiles_json() { cat "$PROFILES_FILE"; }

profile_exists() { jq -e --arg n "$1" '.profiles[$n]' "$PROFILES_FILE" >/dev/null 2>&1; }

active_profile() { jq -r '.active // empty' "$PROFILES_FILE"; }

set_active_profile() {
  local name="$1"; local now; now=$(now_iso)
  write_json "$PROFILES_FILE" "$(jq --arg n "$name" --arg now "$now" '.active = $n | .updated = $now' "$PROFILES_FILE")"
}

save_profile_meta() {
  local name="$1"; local meta_json="$2"; local now; now=$(now_iso)
  write_json "$PROFILES_FILE" "$(jq --arg n "$name" --argjson m "$meta_json" --arg now "$now" '.profiles[$n]=$m | .updated=$now' "$PROFILES_FILE")"
}

remove_profile_meta() {
  local name="$1"; local now; now=$(now_iso)
  write_json "$PROFILES_FILE" "$(jq --arg n "$name" --arg now "$now" 'del(.profiles[$n]) | if .active==$n then .active=null else . end | .updated=$now' "$PROFILES_FILE")"
}

rename_profile_meta() {
  local old="$1"; local new="$2"; local now; now=$(now_iso)
  write_json "$PROFILES_FILE" "$(jq --arg o "$old" --arg n "$new" --arg now "$now" '
    .profiles[$n] = .profiles[$o] | del(.profiles[$o]) | if .active==$o then .active=$n else . end | .updated=$now
  ' "$PROFILES_FILE")"
}

# --- OAuth profile store ---
oauth_profiles_json() { cat "$OAUTH_FILE"; }
oauth_exists() { jq -e --arg n "$1" '.profiles[$n]' "$OAUTH_FILE" >/dev/null 2>&1; }
oauth_active() { jq -r '.active // empty' "$OAUTH_FILE"; }
oauth_set_active() { local n="$1"; local now; now=$(now_iso); write_json "$OAUTH_FILE" "$(jq --arg n "$n" --arg now "$now" '.active=$n | .updated=$now' "$OAUTH_FILE")"; }
oauth_save_meta() { local n="$1"; local m="$2"; local now; now=$(now_iso); write_json "$OAUTH_FILE" "$(jq --arg n "$n" --argjson m "$m" --arg now "$now" '.profiles[$n]=$m | .updated=$now' "$OAUTH_FILE")"; }
oauth_remove_meta() { local n="$1"; local now; now=$(now_iso); write_json "$OAUTH_FILE" "$(jq --arg n "$n" --arg now "$now" 'del(.profiles[$n]) | if .active==$n then .active=null else . end | .updated=$now' "$OAUTH_FILE")"; }

# Process detection (avoid switching while Codex running)
is_codex_running() {
  ps -eo pid,comm,args | awk '$2=="codex" || $3=="codex" {found=1} END {exit found?0:1}'
}
wait_codex_close() {
  if ! is_codex_running; then return 0; fi
  echo "Codex appears to be running. Please close it before switching." >&2
  echo -n "Waiting for Codex to exit" >&2
  while is_codex_running; do sleep 1; echo -n "." >&2; done
  echo "" >&2
}

# --- OAuth snapshot/restore ---
oauth_snapshot() {
  local name="$1"
  [[ -d "$CODEX_HOME_DIR" ]] || { echo "Error: $CODEX_HOME_DIR not found. Run 'codex login' first."; return 1; }
  local tarball="$OAUTH_DIR/$name.tgz"
  # Exclude logs to keep it small, keep config/auth by default
  tar -C "$HOME" -czf "$tarball" .codex --exclude='.codex/log/*'
  local size; size=$(stat -c%s "$tarball" 2>/dev/null || stat -f%z "$tarball")
  local meta; meta=$(jq -n --arg created "$(now_iso)" --arg tar "$tarball" --argjson size "$size" '{kind:"oauth", archive:$tar, size:$size, created:$created, updated:$created}')
  oauth_save_meta "$name" "$meta"
}

oauth_restore() {
  local name="$1"; wait_codex_close
  oauth_exists "$name" || { echo "No such oauth profile: $name"; return 1; }
  local tarball; tarball=$(jq -r --arg n "$name" '.profiles[$n].archive' "$OAUTH_FILE")
  [[ -f "$tarball" ]] || { echo "Archive missing: $tarball"; return 1; }
  # Backup current .codex just in case
  if [[ -d "$CODEX_HOME_DIR" ]]; then
    local bkp="$STORE_DIR/backup-$(date +%Y%m%d%H%M%S)-codex.tar.gz"
    tar -C "$HOME" -czf "$bkp" .codex --exclude='.codex/log/*' || true
  fi
  rm -rf "$CODEX_HOME_DIR"
  umask 077
  tar -C "$HOME" -xzf "$tarball"
  oauth_set_active "$name"
}

# --- Command Implementations ---
cmd_help() {
  cat <<'EOF'
Codex Account Switcher

Usage:
  codexswitch add                      Add a new profile (interactive)
  codexswitch list                     List profiles
  codexswitch use <name>               Set active profile
  codexswitch current                  Show active profile
  codexswitch env [<name>]             Print export lines for profile
  codexswitch exec <name> -- <cmd..>   Run command with profile env
  codexswitch codex <name> -- <args..> Run Codex CLI with profile
  codexswitch remove <name>            Remove profile
  codexswitch rename <old> <new>       Rename profile
  codexswitch rotate                   Switch to next profile
  
  # OAuth-based Codex login profiles
  codexswitch oauth-add <name>         Snapshot current ~/.codex as OAuth profile
  codexswitch oauth-list               List OAuth profiles
  codexswitch oauth-use <name>         Restore OAuth profile to ~/.codex
  codexswitch oauth-current            Show active OAuth profile
  codexswitch oauth-remove <name>      Remove OAuth profile
  codexswitch oauth-rename <old> <new> Rename OAuth profile
  codexswitch oauth-rotate             Rotate to next OAuth profile
  codexswitch oauth-codex <name> -- <args..>  Restore profile, then run Codex
  codexswitch help                     Show help
EOF
}

prompt() { local label="$1"; local def="${2:-}"; local out
  if [[ -n "$def" ]]; then read -r -p "$label [$def]: " out || exit 1; echo "${out:-$def}"; else read -r -p "$label: " out || exit 1; echo "$out"; fi
}

cmd_add() {
  ensure_store; need_cmd jq

  local name provider base_url org project key extras_json
  name=$(prompt "Profile name")
  [[ -z "$name" ]] && { echo "Name required"; exit 1; }
  if profile_exists "$name"; then echo "Profile '$name' already exists"; exit 1; fi

  provider=$(prompt "Provider (openai/openrouter/azure/custom)" "openai")
  case "$provider" in openai|openrouter|azure|custom) ;; *) echo "Invalid provider"; exit 1;; esac

  case "$provider" in
    openai) base_url=$(prompt "OPENAI_BASE_URL" "https://api.openai.com/v1");;
    openrouter) base_url=$(prompt "OPENAI_BASE_URL" "https://openrouter.ai/api/v1");;
    azure) base_url=$(prompt "OPENAI_BASE_URL (Azure endpoint)" "https://YOUR-RESOURCE.openai.azure.com/openai/deployments/YOUR-DEPLOYMENT");;
    custom) base_url=$(prompt "OPENAI_BASE_URL" "https://api.openai.com/v1");;
  esac

  org=$(prompt "OPENAI_ORG_ID (optional)" "")
  project=$(prompt "OPENAI_PROJECT (optional)" "")
  key=$(prompt "OPENAI_API_KEY (input hidden)" "")
  if [[ -z "$key" ]]; then
    # Try hidden input if available
    read -s -p "OPENAI_API_KEY: " key; echo
  fi
  [[ -z "$key" ]] && { echo "OPENAI_API_KEY required"; exit 1; }

  extras_json='{}'
  # Allow custom extras JSON
  read -r -p "Add extra env as JSON? (y/N): " yn || true
  if [[ "$yn" == "y" || "$yn" == "Y" ]]; then
    read -r -p "Extras JSON: " extras_json
    json_print "$extras_json" || { echo "Invalid JSON"; exit 1; }
  fi

  creds_store "$name" "$(jq -n --arg key "$key" '{OPENAI_API_KEY:$key}')"

  local meta
  meta=$(jq -n --arg p "$provider" --arg u "$base_url" --arg o "$org" --arg pr "$project" --argjson e "$extras_json" --arg now "$(now_iso)" '{provider:$p, base_url:$u, org_id:$o, project:$pr, extras:$e, created:$now, updated:$now}')
  save_profile_meta "$name" "$meta"
  [[ -z "$(active_profile)" ]] && set_active_profile "$name"
  echo "Added profile '$name'"
}

cmd_list() {
  ensure_store; need_cmd jq
  local active; active=$(active_profile)
  jq -r --arg a "$active" '
    .profiles | to_entries | sort_by(.key) | .[] | 
    if .key == $a then "* \(.key) (active) -> \(.value.base_url)"
    else "  \(.key) -> \(.value.base_url)" end
  ' "$PROFILES_FILE"
}

cmd_oauth_list() {
  ensure_store; need_cmd jq
  local active; active=$(oauth_active)
  jq -r --arg a "$active" '
    .profiles | to_entries | sort_by(.key) | .[] |
    if .key == $a then "* \(.key) (active)"
    else "  \(.key)" end
  ' "$OAUTH_FILE"
}

cmd_use() {
  ensure_store; [[ $# -lt 1 ]] && { echo "Usage: codexswitch use <name>"; exit 1; }
  profile_exists "$1" || { echo "No such profile: $1"; exit 1; }
  set_active_profile "$1"
  echo "Active profile set to '$1'"
}

cmd_current() { ensure_store; echo "$(active_profile)"; }

cmd_oauth_current() { ensure_store; echo "$(oauth_active)"; }

emit_env_for() {
  local name="$1"; need_cmd jq
  profile_exists "$name" || { echo "No such profile: $name"; exit 1; }
  local meta creds key base_url org project extras
  meta=$(jq -r --arg n "$name" '.profiles[$n]' "$PROFILES_FILE")
  creds=$(creds_load "$name")
  key=$(jq -r '.OPENAI_API_KEY // empty' <<<"$creds")
  base_url=$(jq -r '.base_url' <<<"$meta")
  org=$(jq -r '.org_id // empty' <<<"$meta")
  project=$(jq -r '.project // empty' <<<"$meta")
  extras=$(jq -c '.extras // {}' <<<"$meta")

  [[ -z "$key" ]] && { echo "# Warning: missing OPENAI_API_KEY for '$name'"; }

  echo "export OPENAI_API_KEY=$(printf %q "$key")"
  echo "export OPENAI_BASE_URL=$(printf %q "$base_url")"
  if [[ -n "$org" ]]; then echo "export OPENAI_ORG_ID=$(printf %q "$org")"; else echo "unset OPENAI_ORG_ID"; fi
  if [[ -n "$project" ]]; then echo "export OPENAI_PROJECT=$(printf %q "$project")"; else echo "unset OPENAI_PROJECT"; fi

  # Extras
  if [[ "$extras" != "{}" ]]; then
    jq -r 'to_entries[] | "export \(.key)=\(.value|@sh)"' <<<"$extras"
  fi
}

cmd_env() {
  ensure_store
  local name="${1:-}"; [[ -z "$name" ]] && name="$(active_profile)"
  [[ -z "$name" ]] && { echo "# No active profile"; exit 0; }
  emit_env_for "$name"
}

cmd_exec() {
  ensure_store; [[ $# -lt 3 ]] && { echo "Usage: codexswitch exec <name> -- <cmd..>"; exit 1; }
  local name="$1"; shift; [[ "$1" != "--" ]] && { echo "Missing -- separator"; exit 1; } ; shift
  profile_exists "$name" || { echo "No such profile: $name"; exit 1; }
  # shellcheck disable=SC2046
  eval "$(emit_env_for "$name")"; exec "$@"
}

cmd_codex() {
  ensure_store; [[ $# -lt 3 ]] && { echo "Usage: codexswitch codex <name> -- <args..>"; exit 1; }
  local name="$1"; shift; [[ "$1" != "--" ]] && { echo "Missing --"; exit 1; }; shift
  need_cmd codex || { echo "Codex CLI not found in PATH"; exit 1; }
  # shellcheck disable=SC2046
  eval "$(emit_env_for "$name")"; exec codex "$@"
}

cmd_oauth_add() {
  ensure_store; need_cmd tar; need_cmd jq
  local name="${1:-}"; [[ -z "$name" ]] && { echo "Usage: codexswitch oauth-add <name>"; exit 1; }
  oauth_exists "$name" && { echo "OAuth profile '$name' exists"; exit 1; }
  oauth_snapshot "$name" || exit 1
  [[ -z "$(oauth_active)" ]] && oauth_set_active "$name"
  echo "Added OAuth profile '$name'"
}

cmd_oauth_use() {
  ensure_store; local name="${1:-}"; [[ -z "$name" ]] && { echo "Usage: codexswitch oauth-use <name>"; exit 1; }
  oauth_restore "$name" || exit 1
  echo "Active OAuth profile: '$name'"
}

cmd_oauth_remove() {
  ensure_store; local name="${1:-}"; [[ -z "$name" ]] && { echo "Usage: codexswitch oauth-remove <name>"; exit 1; }
  oauth_exists "$name" || { echo "No such OAuth profile: $name"; exit 1; }
  local tarball; tarball=$(jq -r --arg n "$name" '.profiles[$n].archive' "$OAUTH_FILE")
  rm -f "$tarball" 2>/dev/null || true
  oauth_remove_meta "$name"
  echo "Removed OAuth profile '$name'"
}

cmd_oauth_rename() {
  ensure_store; local old="$1"; local new="$2"; [[ -z "$old" || -z "$new" ]] && { echo "Usage: codexswitch oauth-rename <old> <new>"; exit 1; }
  oauth_exists "$old" || { echo "No such OAuth profile: $old"; exit 1; }
  oauth_exists "$new" && { echo "OAuth profile '$new' exists"; exit 1; }
  local tarball_old tarball_new
  tarball_old=$(jq -r --arg n "$old" '.profiles[$n].archive' "$OAUTH_FILE")
  tarball_new="$OAUTH_DIR/$new.tgz"
  mv "$tarball_old" "$tarball_new"
  local meta; meta=$(jq --arg n "$old" --arg t "$tarball_new" '.profiles[$n].archive=$t' "$OAUTH_FILE")
  write_json "$OAUTH_FILE" "$meta"
  write_json "$OAUTH_FILE" "$(jq --arg o "$old" --arg n "$new" '.profiles[$n]=.profiles[$o] | del(.profiles[$o]) | (.active = (.active==$o ? $n : .active))' "$OAUTH_FILE")"
  echo "Renamed OAuth profile '$old' -> '$new'"
}

cmd_oauth_rotate() {
  ensure_store; need_cmd jq
  mapfile -t names < <(jq -r '.profiles | keys[]' "$OAUTH_FILE")
  [[ ${#names[@]} -eq 0 ]] && { echo "No OAuth profiles"; exit 1; }
  local active; active=$(oauth_active)
  if [[ -z "$active" ]]; then oauth_set_active "${names[0]}"; echo "Active OAuth: ${names[0]}"; exit 0; fi
  local next; for i in "${!names[@]}"; do
    if [[ "${names[$i]}" == "$active" ]]; then next_index=$(( (i+1) % ${#names[@]} )); next="${names[$next_index]}"; oauth_restore "$next"; echo "Active OAuth: $next"; return; fi
  done
}

cmd_oauth_codex() {
  ensure_store; [[ $# -lt 3 ]] && { echo "Usage: codexswitch oauth-codex <name> -- <args..>"; exit 1; }
  local name="$1"; shift; [[ "$1" != "--" ]] && { echo "Missing --"; exit 1; }; shift
  need_cmd codex || { echo "Codex CLI not found in PATH"; exit 1; }
  oauth_restore "$name" || exit 1
  exec codex "$@"
}

cmd_remove() {
  ensure_store; [[ $# -lt 1 ]] && { echo "Usage: codexswitch remove <name>"; exit 1; }
  profile_exists "$1" || { echo "No such profile: $1"; exit 1; }
  creds_remove "$1"; remove_profile_meta "$1"; echo "Removed '$1'"
}

cmd_rename() {
  ensure_store; [[ $# -lt 2 ]] && { echo "Usage: codexswitch rename <old> <new>"; exit 1; }
  profile_exists "$1" || { echo "No such profile: $1"; exit 1; }
  profile_exists "$2" && { echo "Profile '$2' already exists"; exit 1; }
  # Move creds
  local c; c=$(creds_load "$1")
  creds_store "$2" "$c"; creds_remove "$1"
  rename_profile_meta "$1" "$2"; echo "Renamed '$1' -> '$2'"
}

cmd_rotate() {
  ensure_store; need_cmd jq
  local names active next
  names=($(jq -r '.profiles | keys[]' "$PROFILES_FILE"))
  [[ ${#names[@]} -eq 0 ]] && { echo "No profiles"; exit 1; }
  active=$(active_profile)
  if [[ -z "$active" ]]; then set_active_profile "${names[0]}"; echo "Active: ${names[0]}"; exit 0; fi
  for i in "${!names[@]}"; do
    if [[ "${names[$i]}" == "$active" ]]; then
      next_index=$(( (i + 1) % ${#names[@]} ))
      next="${names[$next_index]}"; set_active_profile "$next"; echo "Active: $next"; return
    fi
  done
}

main() {
  ensure_store
  case "${1:-}" in
    add) shift; cmd_add "$@";;
    list) shift; cmd_list "$@";;
    use) shift; cmd_use "$@";;
    current) shift; cmd_current "$@";;
    env) shift; cmd_env "$@";;
    exec) shift; cmd_exec "$@";;
    codex) shift; cmd_codex "$@";;
    remove) shift; cmd_remove "$@";;
    rename) shift; cmd_rename "$@";;
    rotate) shift; cmd_rotate "$@";;
    oauth-add) shift; cmd_oauth_add "$@";;
    oauth-list) shift; cmd_oauth_list "$@";;
    oauth-use) shift; cmd_oauth_use "$@";;
    oauth-current) shift; cmd_oauth_current "$@";;
    oauth-remove) shift; cmd_oauth_remove "$@";;
    oauth-rename) shift; cmd_oauth_rename "$@";;
    oauth-rotate) shift; cmd_oauth_rotate "$@";;
    oauth-codex) shift; cmd_oauth_codex "$@";;
    help|-h|--help|*) cmd_help; [[ -z "${1:-}" || "$1" == help || "$1" == -h || "$1" == --help ]] && exit 0 || exit 1;;
  esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
