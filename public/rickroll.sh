#!/bin/sh
# Rickroll your coworker's desktop wallpaper (the original comes back on uninstall)
set -eu

PRANK_DIR="$HOME/.pranks"
BACKUP="$PRANK_DIR/wallpaper.backup"
IMAGE_URL="https://pranks.codybarr.dev/rickroll.jpg"

# Wallpapers are read and set through System Events, so macOS asks once for
# permission for the terminal to control it.

if [ "${1:-}" = "--uninstall" ]; then
  if [ "$#" -ne 1 ]; then
    echo "Usage: $0 [--uninstall]" >&2
    exit 2
  fi

  if [ -f "$BACKUP" ]; then
    # The backup holds one wallpaper path per line, one line per desktop.
    osascript \
      -e 'on run argv' \
      -e 'set saved to paragraphs of (read POSIX file (item 1 of argv) as «class utf8»)' \
      -e 'tell application "System Events"' \
      -e 'repeat with i from 1 to (count of desktops)' \
      -e 'if i ≤ (count of saved) and item i of saved is not "" then set picture of desktop i to item i of saved' \
      -e 'end repeat' \
      -e 'end tell' \
      -e 'end run' \
      "$BACKUP"
  fi
  rm -f "$BACKUP" "$PRANK_DIR"/rickroll-*.jpg
  rmdir "$PRANK_DIR" 2>/dev/null || true
  echo "Rickroll wallpaper uninstalled."
  exit 0
fi

if [ "$#" -ne 0 ]; then
  echo "Usage: $0 [--uninstall]" >&2
  exit 2
fi

mkdir -p "$PRANK_DIR"

# Keep the first backup so running the installer twice never saves the rickroll as the "original".
if [ ! -f "$BACKUP" ]; then
  osascript \
    -e 'set saved to ""' \
    -e 'tell application "System Events"' \
    -e 'repeat with d in desktops' \
    -e 'set saved to saved & (picture of d) & linefeed' \
    -e 'end repeat' \
    -e 'end tell' \
    -e 'return saved' > "$BACKUP"
fi

# A new file name each time stops macOS from showing a cached copy.
rm -f "$PRANK_DIR"/rickroll-*.jpg
image="$PRANK_DIR/rickroll-$(date +%s).jpg"
curl -fsSL "$IMAGE_URL" -o "$image"
osascript \
  -e 'on run argv' \
  -e 'tell application "System Events" to set picture of every desktop to (item 1 of argv)' \
  -e 'end run' \
  "$image"
echo "Never gonna give you up."
