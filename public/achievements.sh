#!/bin/sh
# Award your coworker "Achievement Unlocked" notifications based on how they really use their Mac
set -eu

LABEL="com.pranks.achievements"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
JOB="gui/$(id -u)/$LABEL"
PRANK_DIR="$HOME/.pranks"
SCRIPT="$PRANK_DIR/achievements.sh"
STATE="$PRANK_DIR/achievements.unlocked"

if [ "${1:-}" = "--uninstall" ]; then
  if [ "$#" -ne 1 ]; then
    echo "Usage: $0 [--uninstall]" >&2
    exit 2
  fi

  launchctl bootout "$JOB" 2>/dev/null || true
  rm -f "$PLIST" "$SCRIPT" "$STATE"
  rmdir "$PRANK_DIR" 2>/dev/null || true
  echo "Achievements prank uninstalled."
  exit 0
fi

if [ "$#" -ne 0 ]; then
  echo "Usage: $0 [--uninstall]" >&2
  exit 2
fi

mkdir -p "$PRANK_DIR"
cat > "$SCRIPT" <<'EOF'
#!/bin/bash
# Shows at most one new achievement per run, so they trickle in instead of arriving all at once.
STATE="$HOME/.pranks/achievements.unlocked"
touch "$STATE"

# Only celebrate when someone is at the keyboard (active in the last 5 minutes).
idle=$(ioreg -c IOHIDSystem | awk '/HIDIdleTime/ { print int($NF / 1000000000); exit }')
[ "${idle:-0}" -lt 300 ] || exit 0

today=$(date +%F)

unlock() {
  local key=$1 name=$2 description=$3
  grep -Fqx "$key" "$STATE" && return 0
  printf '%s\n' "$key" >> "$STATE"
  osascript \
    -e 'on run argv' \
    -e 'display notification (item 1 of argv) with title "🏆 Achievement Unlocked" subtitle (item 2 of argv) sound name "Glass"' \
    -e 'end run' \
    "$description" "$name"
  exit 0
}

# Uptime: can be earned again after every restart.
boot=$(sysctl -n kern.boottime | sed -E 's/^\{ sec = ([0-9]+).*/\1/')
uptime_days=$(( ($(date +%s) - boot) / 86400 ))
[ "$uptime_days" -ge 30 ] && unlock "uptime-30-$boot" "Basically a Server" "Up for $uptime_days days straight. Do you even sleep?"
[ "$uptime_days" -ge 14 ] && unlock "uptime-14-$boot" "Uptime Legend" "$uptime_days days without a restart."
[ "$uptime_days" -ge 7 ] && unlock "uptime-7-$boot" "Restart Denier" "A full week without restarting."
[ "$uptime_days" -ge 3 ] && unlock "uptime-3-$boot" "Pending Updates? Never Heard of Them" "Up for $uptime_days days."
[ "$uptime_days" -ge 1 ] && unlock "uptime-1-$boot" "Still Standing" "24 hours without a restart."

# Browser tabs: can be earned again every day. Asking a browser for its tabs
# makes macOS ask once for permission to control it.
count_tabs() {
  pgrep -xq "$1" || { echo 0; return; }
  # The app name has to be literal so AppleScript can load its "tabs" vocabulary.
  osascript \
    -e 'set total to 0' \
    -e "tell application \"$1\"" \
    -e 'repeat with w in windows' \
    -e 'set total to total + (count of tabs of w)' \
    -e 'end repeat' \
    -e 'end tell' \
    -e 'return total' \
    2>/dev/null || echo 0
}
tabs=$(( $(count_tabs "Google Chrome") + $(count_tabs "Brave Browser") ))
[ "$tabs" -ge 200 ] && unlock "tabs-200-$today" "Tab Singularity" "$tabs browser tabs open. Your RAM is begging."
[ "$tabs" -ge 100 ] && unlock "tabs-100-$today" "RAM's Worst Enemy" "$tabs browser tabs open."
[ "$tabs" -ge 50 ] && unlock "tabs-50-$today" "Tab Hoarder" "$tabs browser tabs open. You'll read them later, right?"
[ "$tabs" -ge 25 ] && unlock "tabs-25-$today" "Tab Collector" "$tabs browser tabs open."

# Open apps: can be earned again every day.
apps=$(lsappinfo list | grep -c 'type="Foreground"')
[ "$apps" -ge 25 ] && unlock "apps-25-$today" "The Dock Is Full" "$apps apps open at once."
[ "$apps" -ge 15 ] && unlock "apps-15-$today" "Multitasking Master" "$apps apps open at once."

# Shell history: earned once.
history_file="$HOME/.zsh_history"
if [ -f "$history_file" ]; then
  commands=$(wc -l < "$history_file" | tr -d ' ')
  [ "$commands" -ge 50000 ] && unlock "history-50000" "Keyboard Wizard" "$commands commands in your shell history."
  [ "$commands" -ge 10000 ] && unlock "history-10000" "Terminal Veteran" "$commands commands in your shell history."
  [ "$commands" -ge 1000 ] && unlock "history-1000" "Command Liner" "$commands commands in your shell history."
fi

# Low battery on a laptop: can be earned again every day.
battery=$(pmset -g batt)
percent=$(printf '%s\n' "$battery" | grep -Eo '[0-9]+%' | head -n 1 | tr -d '%')
if [ -n "$percent" ] && printf '%s\n' "$battery" | grep -q 'discharging'; then
  [ "$percent" -le 10 ] && unlock "battery-$today" "Living on the Edge" "Battery at $percent% and still going."
fi

# Late night: can be earned again every day.
hour=$(date +%H)
case "$hour" in
  00|01|02|03|04) unlock "night-owl-$today" "Night Owl" "Still at the keyboard after midnight." ;;
esac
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
    <integer>900</integer>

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
echo "Achievements prank installed. The first one can show up within 15 minutes."
