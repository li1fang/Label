#!/usr/bin/env bash

set -euo pipefail

VCOMPOSE_DIR="/home/whipz/VCompose"
VFCTL="$VCOMPOSE_DIR/bin/vfctl"
CONFIG="$VCOMPOSE_DIR/configs/vcompose.yaml"
PORT_FORWARD_UNIT="cvat-vcompose-port-forward.service"
GUARDIAN_UNIT="cvat-vcompose-guardian.service"

cd "$VCOMPOSE_DIR"

echo "Stopping CVAT guardian..."
systemctl --user stop "$GUARDIAN_UNIT" || true

queue_json="$($VFCTL --config "$CONFIG" queue ls)"
job_ids="$(printf '%s\n' "$queue_json" | jq -r '.[] | select(.name == "cvat-resident" and (.state == "RUNNING" or .state == "PREFLIGHTING" or .state == "QUEUED")) | .id')"

if [[ -n "$job_ids" ]]; then
  while IFS= read -r job_id; do
    [[ -n "$job_id" ]] || continue
    echo "Canceling CVAT resident job: $job_id"
    $VFCTL --config "$CONFIG" cancel --job "$job_id" >/dev/null || true
  done <<< "$job_ids"
else
  echo "No active CVAT resident job found."
fi

echo "Stopping localhost port-forward..."
systemctl --user stop "$PORT_FORWARD_UNIT" || true

echo "CVAT stop request sent."
