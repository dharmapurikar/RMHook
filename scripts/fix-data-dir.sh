#!/usr/bin/env bash
# Make ~/Library/Application Support/remarkable a real folder, not a symlink
# into the App Store app's sandbox container.
#
# Why: after inject.sh re-signs the app ad hoc, it is no longer the App Store
# app that owns ~/Library/Containers/com.remarkable.desktop. macOS protects
# that container, so the patched app gets "Operation not permitted" reading
# its library through a symlink. It shows an empty "My files" and
# "Cannot access library directory" / "unable to sync". The patched app only
# seems to work when launched from a terminal, because it then borrows the
# terminal's permissions.
#
# Safe to run repeatedly.

set -euo pipefail

STD="$HOME/Library/Application Support/remarkable"
CONTAINER="$HOME/Library/Containers/com.remarkable.desktop/Data/Library/Application Support/remarkable"

if pgrep -x reMarkable >/dev/null 2>&1; then
    echo "[ERROR] reMarkable is running. Quit it first, then re-run this script."
    exit 1
fi

# 1. Remove the symlink an older auto-install.sh created.
if [ -L "$STD" ]; then
    echo "[INFO] Removing symlink $STD -> $(readlink "$STD")"
    rm "$STD"
fi

# 2. An older `ln -sf` run against an existing real folder creates a stray
#    link inside it (remarkable/remarkable). Remove that too.
if [ -L "$STD/remarkable" ]; then
    echo "[INFO] Removing stray symlink $STD/remarkable"
    rm "$STD/remarkable"
fi

# 3. Put the data in the standard location.
if [ -d "$STD" ]; then
    echo "[INFO] $STD is already a real folder."
    if [ -d "$CONTAINER" ] && [ -n "$(ls -A "$CONTAINER" 2>/dev/null)" ]; then
        echo "[WARN] A copy also exists in the container and was left untouched:"
        echo "       $CONTAINER"
        echo "       The patched app uses $STD. Delete the container copy once you have checked nothing is missing."
    fi
elif [ -d "$CONTAINER" ]; then
    echo "[INFO] Moving library out of the sandbox container..."
    if ! mv "$CONTAINER" "$STD"; then
        echo "[ERROR] Could not move $CONTAINER."
        echo "        macOS may be blocking your terminal from other apps' data. Allow it in"
        echo "        System Settings > Privacy & Security > App Management (or Full Disk Access),"
        echo "        then re-run this script."
        exit 1
    fi
    echo "[INFO] Moved to $STD"
else
    echo "[INFO] No existing library found; creating $STD"
    mkdir -p "$STD"
fi

echo "[INFO] Data folder OK: $STD"
