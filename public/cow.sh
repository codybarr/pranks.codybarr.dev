#!/bin/sh
# Greet your coworker's new terminals with an encouraging cow
set -eu

ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
START_MARKER="# >>> pranks:cow >>>"
END_MARKER="# <<< pranks:cow <<<"

remove_block() {
  [ -f "$ZSHRC" ] || return 0
  temp_file=$(mktemp "${TMPDIR:-/tmp}/cow.XXXXXX")
  awk -v s="$START_MARKER" -v e="$END_MARKER" \
    '$0 == s { skip = 1; next } $0 == e { skip = 0; next } !skip' \
    "$ZSHRC" > "$temp_file"
  # cat keeps a symlinked .zshrc (dotfiles repos) pointing at the same file.
  cat "$temp_file" > "$ZSHRC"
  rm -f "$temp_file"
}

if [ "${1:-}" = "--uninstall" ]; then
  if [ "$#" -ne 1 ]; then
    echo "Usage: $0 [--uninstall]" >&2
    exit 2
  fi

  remove_block
  echo "Cow prank uninstalled. Open a new terminal to see the change."
  exit 0
fi

if [ "$#" -ne 0 ]; then
  echo "Usage: $0 [--uninstall]" >&2
  exit 2
fi

remove_block
{
  printf '%s\n' "$START_MARKER"
  cat <<'EOF'
_prank_cow() {
  add-zsh-hook -d precmd _prank_cow
  local -a messages=(
    "You are doing great. Moo."
    "That bug is scared of you."
    "Your code compiles in my heart."
    "Hydrate. You deserve it."
    "Ship it. I believe in you."
    "Every expert was once a beginner."
    "You are the cream of the crop."
    "Tests pass when you look at them."
    "Today is a good day to refactor."
    "I am so proud of you. Moo."
    "Your commit messages are poetry."
    "Take a break. The cows insist."
  )
  local msg=${messages[RANDOM % ${#messages} + 1]}
  local line=${(l:$(( ${#msg} + 2 ))::-:)}
  print -r -- " ${line//-/_}"
  print -r -- "< ${msg} >"
  print -r -- " ${line}"
  print -r -- '        \   ^__^'
  print -r -- '         \  (oo)\_______'
  print -r -- '            (__)\       )\/\'
  print -r -- '                ||----w |'
  print -r -- '                ||     ||'
}
if [[ -o interactive ]]; then
  autoload -Uz add-zsh-hook
  # Print at the first prompt instead of during startup, so instant prompts don't complain.
  add-zsh-hook precmd _prank_cow
fi
EOF
  printf '%s\n' "$END_MARKER"
} >> "$ZSHRC"
echo "Cow prank installed. It shows up in the next terminal they open."
