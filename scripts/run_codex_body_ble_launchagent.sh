#!/bin/zsh
set -euo pipefail

PYTHON_BIN="/opt/homebrew/opt/python@3.14/bin/python3.14"
PLUGIN_ROOT="/Users/wangeva/.codex/plugins/cache/codex-usage-stick-marketplace/codex-usage-stick/0.4.0"
STATE_DIR="/Users/wangeva/.codex/codex-usage-bridge"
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
