RustDesk one-click macOS installer script

#!/bin/bash
# RustDesk quick setup for macOS - double-click to download, install and start RustDesk.

APP="/Applications/RustDesk.app"

say_box() { osascript -e "display dialog \"$1\" with title \"RustDesk setup\" buttons {\"OK\"} default button \"OK\"" >/dev/null 2>&1; }
fail() { echo "ERROR: $1"; say_box "RustDesk setup failed: $1"; exit 1; }

if [ ! -d "$APP" ]; then
    # Apple Silicon reports hw.optional.arm64=1 even if Terminal runs under Rosetta
    if [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = "1" ]; then
        ARCH="aarch64"; KIND="Apple Silicon"
    else
        ARCH="x86_64"; KIND="Intel"
    fi
    echo "Detected an $KIND Mac."

    echo "Finding the latest RustDesk release for $ARCH..."
    URL=$(curl -fsSL -H "User-Agent: rustdesk-setup" https://api.github.com/repos/rustdesk/rustdesk/releases/latest \
        | grep -o '"browser_download_url": *"[^"]*"' \
        | sed 's/.*"\(https[^"]*\)"/\1/' \
        | grep -E "/rustdesk-[0-9.]+-${ARCH}\.dmg$" | head -n 1)
    [ -z "$URL" ] && fail "Could not find the Mac download on GitHub."

    TMP=$(mktemp -d)
    DMG="$TMP/rustdesk.dmg"
    echo "Downloading $(basename "$URL")..."
    curl -fL --progress-bar -o "$DMG" "$URL" || fail "Download failed."

    echo "Installing..."
    MNT=$(hdiutil attach -nobrowse -readonly "$DMG" | grep -o '/Volumes/.*' | head -n 1)
    [ -z "$MNT" ] && fail "Could not open the installer."

    if ! cp -R "$MNT/RustDesk.app" /Applications/ 2>/dev/null; then
        echo "Administrator password needed to copy to Applications."
        osascript -e "do shell script \"cp -R '$MNT/RustDesk.app' /Applications/\" with administrator privileges" \
            || { hdiutil detach "$MNT" -quiet; fail "Could not copy RustDesk to Applications."; }
    fi
    hdiutil detach "$MNT" -quiet
    rm -rf "$TMP"
    xattr -dr com.apple.quarantine "$APP" 2>/dev/null
fi

echo "Starting RustDesk..."
open "$APP"
sleep 3

# Open the two privacy panes RustDesk needs
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
sleep 1
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

say_box "RustDesk is installed and running.

1. In System Settings, turn ON RustDesk under Screen Recording and under Accessibility. If RustDesk asks to quit and reopen, click yes.

2. Read the ID and One-time Password from the RustDesk window to your technician."

echo "Done. You can close this window."
