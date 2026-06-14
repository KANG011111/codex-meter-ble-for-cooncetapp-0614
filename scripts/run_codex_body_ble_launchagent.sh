#!/bin/zsh
set -euo pipefail

if [[ -x "/opt/homebrew/opt/python@3.14/bin/python3.14" ]]; then
  PYTHON_BIN="/opt/homebrew/opt/python@3.14/bin/python3.14"
else
  PYTHON_BIN="$(command -v python3)"
fi

PLUGIN_ROOT="${CODEX_USAGE_STICK_PLUGIN_ROOT:-}"
if [[ -z "$PLUGIN_ROOT" ]]; then
  CACHE_ROOT="$HOME/.codex/plugins/cache/codex-usage-stick-marketplace/codex-usage-stick"
  setopt local_options null_glob
  versions=("$CACHE_ROOT"/*(N))
  if (( ${#versions[@]} == 0 )); then
    echo "Codex Usage Stick plugin cache not found at $CACHE_ROOT" >&2
    exit 1
  fi
  PLUGIN_ROOT="${versions[-1]}"
fi

STATE_DIR="$HOME/.codex/codex-usage-bridge"
PID_PATH="$STATE_DIR/bridge.pid"
CONFIG_PATH="$STATE_DIR/config.json"
BRIDGE_PY="$PLUGIN_ROOT/scripts/codex_usage_ble_bridge.py"

mkdir -p "$STATE_DIR"
echo "$$" > "$PID_PATH"

cleanup() {
  if [[ -f "$PID_PATH" && "$(<"$PID_PATH")" == "$$" ]]; then
    rm -f "$PID_PATH"
  fi
}

trap cleanup EXIT INT TERM

exec "$PYTHON_BIN" - "$CONFIG_PATH" "$BRIDGE_PY" <<'PY'
import json
import os
import sys

config_path = sys.argv[1]
bridge_py = sys.argv[2]

cfg = {
    "name": "Codex-",
    "address": None,
    "interval": 5.0,
    "scan_timeout": 8.0,
    "verbose": True,
    "no_approval_proxy": True,
}

try:
    with open(config_path, "r", encoding="utf-8") as fh:
        loaded = json.load(fh)
    if isinstance(loaded, dict):
        cfg.update(loaded)
except FileNotFoundError:
    pass

cmd = [sys.executable, bridge_py]
name = cfg.get("name")
if name:
    cmd.extend(["--name", str(name)])
address = cfg.get("address")
if address:
    cmd.extend(["--address", str(address)])
interval = cfg.get("interval")
if interval is not None:
    cmd.extend(["--interval", str(interval)])
scan_timeout = cfg.get("scan_timeout")
if scan_timeout is not None:
    cmd.extend(["--scan-timeout", str(scan_timeout)])
if cfg.get("verbose", True):
    cmd.append("--verbose")
if cfg.get("no_approval_proxy", True):
    cmd.append("--no-approval-proxy")

os.execv(sys.executable, cmd)
PY
