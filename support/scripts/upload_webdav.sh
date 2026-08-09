#!/usr/bin/env bash
# WebDAV upload script for LocalSend build artifacts
# Usage:
#   export WEBDAV_URL="https://dav.jianguoyun.com/dav/rLocalSend/"
#   export WEBDAV_USER="3538359051@qq.com"
#   export WEBDAV_PASS="ahftipyyy6eu63u2"
#   ./support/scripts/upload_webdav.sh [file1] [file2] [dir/] ...
#
# If no files are given, it looks for common build outputs.
# Environment variables:
#   WEBDAV_URL    - Full WebDAV base URL (with trailing slash)
#   WEBDAV_USER   - WebDAV username
#   WEBDAV_PASS   - WebDAV password
#   WEBDAV_SUBDIR - Optional subdirectory name (default: build_<timestamp>)
#   TARGET_DIR    - Scan this directory for artifacts when none listed (default: app/dist, target/release, app/build)

set -euo pipefail

log() { echo "[$(date +'%H:%M:%S')] $*"; }
err() { echo "[$(date +'%H:%M:%S')] ERROR: $*" >&2; }

# --- Auth ---
if [[ -z "${WEBDAV_URL:-}" ]]; then
  err "WEBDAV_URL is not set. Example: https://dav.jianguoyun.com/dav/rLocalSend/"
  exit 1
fi
if [[ -z "${WEBDAV_USER:-}" ]]; then
  err "WEBDAV_USER is not set."
  exit 1
fi
if [[ -z "${WEBDAV_PASS:-}" ]]; then
  err "WEBDAV_PASS is not set."
  exit 1
fi

# Ensure base URL ends with /
WEBDAV_URL="${WEBDAV_URL%/}/"

# --- Subdir ---
TIMESTAMP="$(date -u +"%Y%m%d_%H%M%S")"
if [[ -n "${WEBDAV_SUBDIR:-}" ]]; then
  TARGET="${WEBDAV_URL}${WEBDAV_SUBDIR%/}/"
else
  TARGET="${WEBDAV_URL}build_${TIMESTAMP}/"
fi

AUTH="${WEBDAV_USER}:${WEBDAV_PASS}"

# --- Collect files ---
declare -a FILES=()

collect_candidates() {
  # Well-known artifact paths
  local -a candidates=(
    "target/release/localsend-cli"
    "target/release/server"
  )
  # Flutter APKs
  local apk_dir="app/build/app/outputs/flutter-apk"
  if [[ -d "$apk_dir" ]]; then
    while IFS= read -r -d '' f; do candidates+=("$f"); done < <(find "$apk_dir" -name "*.apk" -print0)
  fi
  # Flutter distributor (deb, rpm, etc.)
  if [[ -d "app/dist" ]]; then
    while IFS= read -r -d '' f; do candidates+=("$f"); done < <(find "app/dist" -maxdepth 3 -type f \( -name "*.deb" -o -name "*.rpm" -o -name "*.AppImage" -o -name "*.zip" -o -name "*.exe" -o -name "*.msix" \) -print0)
  fi
  # Linux bundle tarballs
  for plat in x64 arm64; do
    local b="app/build/linux/${plat}/release/bundle"
    if [[ -d "$b" ]]; then
      local tgz="/tmp/LocalSend-linux-${plat}-${TIMESTAMP}.tar.gz"
      ( cd "$b/.." && tar -czf "$tgz" bundle ) && candidates+=("$tgz")
    fi
  done
  # Windows zip
  local wr="app/build/windows/x64/runner/Release"
  if [[ -d "$wr" ]]; then
    local wzip="/tmp/LocalSend-windows-x86-64-${TIMESTAMP}.zip"
    ( cd "$wr" && zip -qr "$wzip" . ) && candidates+=("$wzip")
  fi
  for c in "${candidates[@]}"; do
    [[ -f "$c" ]] && FILES+=("$c")
  done
}

if [[ "$#" -eq 0 ]]; then
  log "No files given, scanning for build artifacts..."
  collect_candidates
else
  for arg in "$@"; do
    if [[ -d "$arg" ]]; then
      while IFS= read -r -d '' f; do FILES+=("$f"); done < <(find "$arg" -type f -print0)
    elif [[ -f "$arg" ]]; then
      FILES+=("$arg")
    else
      err "Not found: $arg"
    fi
  done
fi

if [[ "${#FILES[@]}" -eq 0 ]]; then
  err "No files to upload. Provide file paths or run a build first."
  exit 1
fi

log "=== Target: ${TARGET} ==="
log "Found ${#FILES[@]} file(s) to upload."

# Create remote directory (idempotent)
HTTP=$(curl -sS -u "$AUTH" -X MKCOL "$TARGET" -o /dev/null -w "%{http_code}")
if [[ "$HTTP" == "201" || "$HTTP" == "301" || "$HTTP" == "405" ]]; then
  log "Remote directory ready (HTTP $HTTP)."
else
  err "MKCOL failed with HTTP $HTTP"
  exit 1
fi

# Upload each file
SUCCESS=0
FAIL=0
for src in "${FILES[@]}"; do
  name="$(basename "$src")"
  dest="${TARGET}${name}"
  size=$(stat -c '%s' "$src" 2>/dev/null || wc -c < "$src")
  size_h=$(numfmt --to=iec --suffix=B "$size" 2>/dev/null || echo "${size}B")
  log "↑ ${name}  (${size_h})"
  if HTTP=$(curl -sS -u "$AUTH" -T "$src" "$dest" -o /dev/null -w "%{http_code}"); then
    if [[ "$HTTP" == "201" || "$HTTP" == "200" || "$HTTP" == "204" ]]; then
      log "  ✓ OK (HTTP $HTTP)"
      ((SUCCESS++))
    else
      err "  ✗ FAILED (HTTP $HTTP)"
      ((FAIL++))
    fi
  else
    err "  ✗ curl error for $name"
    ((FAIL++))
  fi
done

echo
log "=== Done. ${SUCCESS} uploaded, ${FAIL} failed. ==="
log "Remote URL: ${TARGET}"
[[ "${FAIL}" -eq 0 ]] || exit 1
