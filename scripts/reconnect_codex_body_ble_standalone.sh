#!/bin/zsh
set -euo pipefail

LABEL="com.wangeva.codex-body-ble"
AGENT_PATH="$HOME/Library/LaunchAgents/$LABEL.plist"
STATE_DIR="$HOME/.codex/codex-usage-bridge"
LOG_PATH="$STATE_DIR/launchagent.err.log"

mkdir -p "$STATE_DIR"
touch "$LOG_PATH"

if launchctl print "gui/$(id -u)/$LABEL" >/dev/null 2>&1; then
  launchctl kickstart -k "gui/$(id -u)/$LABEL"
else
  launchctl bootstrap "gui/$(id -u)" "$AGENT_PATH"
  launchctl kickstart -k "gui/$(id -u)/$LABEL"
fi

echo
echo "Codex Body BLE reconnect requested."
echo "Showing recent log output..."
echo
tail -n 40 "$LOG_PATH" || true
echo
echo "Press any key to close."
read -k 1
