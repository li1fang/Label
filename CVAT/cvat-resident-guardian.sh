#!/usr/bin/env bash

set -euo pipefail

VCOMPOSE_DIR="/home/whipz/VCompose"
VFCTL="$VCOMPOSE_DIR/bin/vfctl"
CONFIG="$VCOMPOSE_DIR/configs/vcompose.yaml"
START_SCRIPT="/home/whipz/projects/Label/CVAT/start-cvat.sh"
ENSURE_E2E_SCRIPT="/home/whipz/projects/Label/CVAT/ensure-cvat-e2e-deps.sh"
E2E_DIR="${HOME:-/home/whipz}/.local/share/cvat-e2e"
BROWSER_CHECK="$E2E_DIR/browser-check.mjs"
URL="http://127.0.0.1:18080/"
HEALTH_URL="${URL}api/server/health/?format=json&org="
CHECK_INTERVAL_SECONDS="${CHECK_INTERVAL_SECONDS:-10}"
FAILURE_BUDGET="${FAILURE_BUDGET:-3}"

log() {
  printf '[%s] %s\n' "$(date '+%F %T')" "$*"
}

has_active_job() {
  local queue_json
  queue_json="$($VFCTL --config "$CONFIG" queue ls)"
  printf '%s\n' "$queue_json" | jq -e 'any(.[]; .name == "cvat-resident" and (.state == "RUNNING" or .state == "PREFLIGHTING" or .state == "QUEUED"))' >/dev/null
}

health_ok() {
  local body_file status body
  body_file="$(mktemp)"
  status="$(curl -sS -o "$body_file" -w '%{http_code}' --max-time 10 "$HEALTH_URL" || true)"
  body="$(cat "$body_file")"
  rm -f "$body_file"
  [[ "$status" == "200" ]] || return 1
  grep -Fq '"OPAHealthCheck": "working"' <<<"$body"
}

browser_ok() {
  CVAT_URL="$URL" node "$BROWSER_CHECK" >/dev/null 2>&1
}

reconcile() {
  log 'reconciling cvat resident state'
  if "$START_SCRIPT" >/dev/null 2>&1; then
    log 'reconciliation succeeded'
    return 0
  fi
  log 'reconciliation failed'
  return 1
}

cd "$VCOMPOSE_DIR"
"$ENSURE_E2E_SCRIPT"

consecutive_failures=0
while true; do
  if ! has_active_job; then
    log 'no active resident job detected'
    reconcile || true
    consecutive_failures=0
    sleep "$CHECK_INTERVAL_SECONDS"
    continue
  fi

  if health_ok && browser_ok; then
    consecutive_failures=0
    sleep "$CHECK_INTERVAL_SECONDS"
    continue
  fi

  consecutive_failures=$((consecutive_failures + 1))
  log "health/browser probe failed (${consecutive_failures}/${FAILURE_BUDGET})"

  if (( consecutive_failures >= FAILURE_BUDGET )); then
    reconcile || true
    consecutive_failures=0
  fi

  sleep "$CHECK_INTERVAL_SECONDS"
done
