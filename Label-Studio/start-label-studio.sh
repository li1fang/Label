#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="/home/whipz/projects/Label/Label-Studio/local-install"
VENV_BIN="$ROOT_DIR/.venv/bin"
DATA_DIR="$ROOT_DIR/data"

mkdir -p "$DATA_DIR"

# The parent shell exports DEBUG=release, but Label Studio expects a boolean.
export DEBUG=0

exec "$VENV_BIN/label-studio" start \
  --no-browser \
  --host 127.0.0.1 \
  --port 8081 \
  --data-dir "$DATA_DIR"
