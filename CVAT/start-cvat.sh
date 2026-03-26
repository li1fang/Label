#!/usr/bin/env bash

set -euo pipefail

VCOMPOSE_DIR="/home/whipz/VCompose"
VFCTL="$VCOMPOSE_DIR/bin/vfctl"
CONFIG="$VCOMPOSE_DIR/configs/vcompose.yaml"
JOB_FILE="$VCOMPOSE_DIR/examples/job-cvat-resident.yaml"
PORT_FORWARD_UNIT="cvat-vcompose-port-forward.service"
ENSURE_E2E_SCRIPT="/home/whipz/projects/Label/CVAT/ensure-cvat-e2e-deps.sh"
E2E_DIR="${HOME:-/home/whipz}/.local/share/cvat-e2e"
BROWSER_CHECK="$E2E_DIR/browser-check.mjs"
URL="http://127.0.0.1:18080/"
HEALTH_URL="${URL}api/server/health/?format=json&org="
MAX_WAIT_SECONDS=240
RUN_VERIFY=false
SERVICE_MANIFESTS=(
  "$VCOMPOSE_DIR/examples/k8s/cvat-resident-service.yaml"
  "$VCOMPOSE_DIR/examples/k8s/cvat-opa-service.yaml"
)
KUBECTL=(sudo -n env KUBECONFIG=/etc/rancher/k3s/k3s.yaml kubectl)

if [[ "${1:-}" == "--verify" ]]; then
  RUN_VERIFY=true
fi

check_health() {
  local body_file status body

  body_file="$(mktemp)"
  status="$(curl -sS -o "$body_file" -w '%{http_code}' --max-time 10 "$HEALTH_URL" || true)"
  body="$(cat "$body_file")"
  rm -f "$body_file"

  [[ "$status" == "200" ]] || return 1
  grep -Fq '"OPAHealthCheck": "working"' <<<"$body"
}

check_browser() {
  CVAT_URL="$URL" node "$BROWSER_CHECK" >/dev/null
}

ensure_services() {
  local manifest
  for manifest in "${SERVICE_MANIFESTS[@]}"; do
    "${KUBECTL[@]}" apply -f "$manifest" >/dev/null
  done
}

cd "$VCOMPOSE_DIR"

"$ENSURE_E2E_SCRIPT"
ensure_services

queue_json="$($VFCTL --config "$CONFIG" queue ls)"
job_id="$(printf '%s
' "$queue_json" | jq -r '[.[] | select(.name == "cvat-resident" and (.state == "RUNNING" or .state == "PREFLIGHTING" or .state == "QUEUED"))] | sort_by(.submitTime) | last | .id // empty')"

if [[ -z "$job_id" ]]; then
  echo "No active CVAT resident job found. Submitting a new one..."
  submit_json="$($VFCTL --config "$CONFIG" submit -f "$JOB_FILE")"
  job_id="$(printf '%s
' "$submit_json" | jq -r '.jobId')"
else
  echo "Reusing CVAT resident job: $job_id"
fi

echo "Ensuring localhost services and port-forward are running..."
ensure_services
systemctl --user restart "$PORT_FORWARD_UNIT"

start_ts="$(date +%s)"
while true; do
  if check_health && check_browser; then
    echo
    echo "CVAT is ready."
    echo "Job: $job_id"
    echo "URL: $URL"
    if [[ "$RUN_VERIFY" == "true" ]]; then
      echo
      echo "Running browser-level stability verification..."
      exec /home/whipz/projects/Label/CVAT/verify-cvat-stability.sh
    fi
    exit 0
  fi

  now_ts="$(date +%s)"
  elapsed="$((now_ts - start_ts))"
  if (( elapsed >= MAX_WAIT_SECONDS )); then
    echo
    echo "Timed out waiting for CVAT to become ready."
    $VFCTL --config "$CONFIG" status --job "$job_id" || true
    systemctl --user status "$PORT_FORWARD_UNIT" --no-pager -l || true
    exit 1
  fi

  sleep 2
done
