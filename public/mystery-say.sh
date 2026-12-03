#!/bin/sh
# Quietly mutter "hmm" or "interesting" at your coworker about twice an hour
set -eu

LABEL="com.pranks.mystery-say"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
JOB="gui/$(id -u)/$LABEL"
PRANK_DIR="$HOME/.pranks"
SCRIPT="$PRANK_DIR/mystery-say.sh"

if [ "${1:-}" = "--uninstall" ]; then
  if [ "$#" -ne 1 ]; then
    echo "Usage: $0 [--uninstall]" >&2
    exit 2
  fi

  launchctl bootout "$JOB" 2>/dev/null || true
  rm -f "$PLIST" "$SCRIPT"
  rmdir "$PRANK_DIR" 2>/dev/null || true
  echo "Mystery say prank uninstalled."
  exit 0
fi

if [ "$#" -ne 0 ]; then
  echo "Usage: $0 [--uninstall]" >&2
  exit 2
fi

mkdir -p "$PRANK_DIR"
cat > "$SCRIPT" <<'EOF'
#!/bin/bash
# launchd starts this every 30 minutes; wait a random part of that window.
sleep $((RANDOM % 1500))

# Only speak when someone is at the keyboard (active in the last 2 minutes).
idle=$(ioreg -c IOHIDSystem | awk '/HIDIdleTime/ { print int($NF / 1000000000); exit }')
[ "${idle:-0}" -lt 120 ] || exit 0

# Stay quiet during Zoom meetings and FaceTime calls.
if pgrep -xq CptHost || pgrep -xq FaceTime; then
  exit 0
fi

phrases=(
  "hmm"
  "hmmmm"
  "interesting"
  "huh"
  "fascinating"
  "oh"
  "oh no"
  "curious"
  "wait, what"
  "I see"
  "hmm, okay"
  "well well well"
)
phrase=${phrases[RANDOM % ${#phrases[@]}]}

audio=$(mktemp -t mystery-say)
trap 'rm -f "$audio" "$audio.aiff"' EXIT
say -o "$audio.aiff" "$phrase"
afplay -v 0.2 "$audio.aiff"
EOF
chmod +x "$SCRIPT"

mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
  <dict>
    <key>Label</key>
    <string>$LABEL</string>

    <key>ProgramArguments</key>
    <array>
      <string>$SCRIPT</string>
    </array>

    <key>StartInterval</key>
    <integer>1800</integer>

    <key>StandardOutPath</key>
    <string>/dev/null</string>

    <key>StandardErrorPath</key>
    <string>/dev/null</string>
  </dict>
</plist>
EOF
plutil -lint "$PLIST" >/dev/null
# Remove a previously loaded copy so this installer can be run again.
launchctl bootout "$JOB" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Mystery say prank installed."
