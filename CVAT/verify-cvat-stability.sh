#!/usr/bin/env bash

set -euo pipefail

VCOMPOSE_DIR="/home/whipz/VCompose"
VFCTL="$VCOMPOSE_DIR/bin/vfctl"
CONFIG="$VCOMPOSE_DIR/configs/vcompose.yaml"
PORT_FORWARD_UNIT="cvat-vcompose-port-forward.service"
ENSURE_E2E_SCRIPT="/home/whipz/projects/Label/CVAT/ensure-cvat-e2e-deps.sh"
E2E_DIR="${HOME:-/home/whipz}/.local/share/cvat-e2e"
BROWSER_CHECK="$E2E_DIR/browser-check.mjs"
ROOT_URL="http://127.0.0.1:18080/"
HEALTH_URL="${ROOT_URL}api/server/health/?format=json&org="
LOG_FILE="/home/whipz/projects/Label/CVAT/verify-cvat-stability.$(date +%Y%m%d-%H%M%S).log"
OPEN_COUNT=7
SOAK_COUNT=30
RECOVERY_TIMEOUT=180
SERVICE_MANIFESTS=(
  "$VCOMPOSE_DIR/examples/k8s/cvat-resident-service.yaml"
  "$VCOMPOSE_DIR/examples/k8s/cvat-opa-service.yaml"
)
KUBECTL=(sudo -n env KUBECONFIG=/etc/rancher/k3s/k3s.yaml kubectl)
POD_SELECTOR='vcompose/job-name=cvat-resident'

cd "$VCOMPOSE_DIR"
"$ENSURE_E2E_SCRIPT"

log() {
  printf '[%s] %s
' "$(date '+%F %T')" "$*" | tee -a "$LOG_FILE"
}

apply_services() {
  local manifest
  for manifest in "${SERVICE_MANIFESTS[@]}"; do
    "${KUBECTL[@]}" apply -f "$manifest" >/dev/null
  done
}

check_health() {
  local body_file status body

  body_file="$(mktemp)"
  status="$(curl -sS -o "$body_file" -w '%{http_code}' --max-time 10 "$HEALTH_URL" || true)"
  body="$(cat "$body_file")"
  rm -f "$body_file"

  [[ "$status" == "200" ]] || return 1
  grep -Fq '"OPAHealthCheck": "working"' <<<"$body"
}

browser_check() {
  local output
  if ! output="$(CVAT_URL="$ROOT_URL" node "$BROWSER_CHECK" 2>&1)"; then
    log "browser-check failed: $output"
    return 1
  fi
  log "browser-check ok: $output"
}

wait_ready() {
  local deadline now
  deadline=$(( $(date +%s) + RECOVERY_TIMEOUT ))
  while true; do
    if check_health && browser_check; then
      return 0
    fi
    now="$(date +%s)"
    if (( now >= deadline )); then
      return 1
    fi
    sleep 2
  done
}

current_pod() {
  "${KUBECTL[@]}" -n vcompose get pod -l "$POD_SELECTOR" -o json | jq -r '.items[0].metadata.name // empty'
}

inject_stop_start_pf() {
  log 'fault-1: stop local port-forward service, expect localhost checks to fail, then restart'
  systemctl --user stop "$PORT_FORWARD_UNIT"
  sleep 2
  if check_health; then
    log 'fault-1 failed: health endpoint still succeeded while port-forward stopped'
    return 1
  fi
  systemctl --user start "$PORT_FORWARD_UNIT"
  wait_ready
}

inject_delete_opa_service() {
  log 'fault-2: delete the cluster Service named opa, expect health to fail, then recreate and recover'
  "${KUBECTL[@]}" -n vcompose delete service opa --ignore-not-found >/dev/null
  sleep 2
  if check_health; then
    log 'fault-2 failed: health endpoint still succeeded after deleting opa service'
    return 1
  fi
  apply_services
  wait_ready
}

inject_restart_pod() {
  local old_pod new_pod deadline
  old_pod="$(current_pod)"
  if [[ -z "$old_pod" ]]; then
    log 'fault-3 failed: could not resolve the current resident pod'
    return 1
  fi

  log "fault-3: delete resident pod $old_pod and expect the guardian to resubmit the resident job"
  "${KUBECTL[@]}" -n vcompose delete pod "$old_pod" --wait=false >/dev/null

  deadline=$(( $(date +%s) + RECOVERY_TIMEOUT ))
  while true; do
    new_pod="$(current_pod || true)"
    if [[ -n "$new_pod" && "$new_pod" != "$old_pod" ]]; then
      log "fault-3: resident pod recreated as $new_pod"
      break
    fi
    if (( $(date +%s) >= deadline )); then
      log 'fault-3 failed: resident pod was not recreated in time'
      return 1
    fi
    sleep 2
  done

  wait_ready
}

apply_services
systemctl --user restart "$PORT_FORWARD_UNIT"
wait_ready

log 'browser-level stability verification started'
log "log file: $LOG_FILE"
log "resident status: $($VFCTL --config "$CONFIG" queue ls | jq -c '.[] | select(.name == "cvat-resident")' | tail -n1)"

log 'phase-1: seven consecutive browser open-and-interact checks'
for i in $(seq 1 "$OPEN_COUNT"); do
  check_health
  browser_check
  log "open-check-$i ok"
  sleep 2
done

inject_stop_start_pf
log 'fault-1 ok'

inject_delete_opa_service
log 'fault-2 ok'

inject_restart_pod
log 'fault-3 ok'

log 'phase-2: soak checks with full browser interaction'
for i in $(seq 1 "$SOAK_COUNT"); do
  check_health
  browser_check
  log "soak-check-$i ok"
  sleep 2
done

log 'browser-level stability verification completed successfully'
