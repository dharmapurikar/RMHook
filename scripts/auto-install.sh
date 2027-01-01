#!/usr/bin/env bash
set -euo pipefail

# The dylib comes from upstream releases; the helper scripts (universal optool,
# data folder fix) come from this fork. Override either with env vars.
DYLIB_REPO="${DYLIB_REPO:-NohamR/RMHook}"
SCRIPTS_REPO="${SCRIPTS_REPO:-dharmapurikar/RMHook}"
SCRIPTS_REF="${SCRIPTS_REF:-main}"
FILE="rmfakecloud.dylib"
APP_PATH="${APP_PATH:-/Applications/reMarkable.app}"
RAW="https://raw.githubusercontent.com/$SCRIPTS_REPO/refs/heads/$SCRIPTS_REF/scripts"
WORK="$(mktemp -d)"

if pgrep -x reMarkable >/dev/null 2>&1; then
    echo "[ERROR] reMarkable is running. Quit it first, then re-run this script."
    exit 1
fi

echo "[INFO] Downloading $FILE..."
curl -fsSL -o "$WORK/$FILE" "https://github.com/$DYLIB_REPO/releases/latest/download/$FILE"

echo "[INFO] Downloading helper scripts from $SCRIPTS_REPO@$SCRIPTS_REF..."
for f in inject.sh optool fix-data-dir.sh; do
    curl -fsSL -o "$WORK/$f" "$RAW/$f"
done
chmod +x "$WORK/inject.sh" "$WORK/optool" "$WORK/fix-data-dir.sh"

# Move the library out of the sandbox container. A symlink into it does not
# work: macOS blocks the re-signed app from the App Store app's container.
echo "[INFO] Fixing data folder..."
"$WORK/fix-data-dir.sh"

echo "[INFO] Running inject script..."
"$WORK/inject.sh" "$WORK/$FILE" "$APP_PATH"

rm -rf "$WORK"
echo "[INFO] Done. Open reMarkable normally (not from a terminal) to confirm it syncs."
