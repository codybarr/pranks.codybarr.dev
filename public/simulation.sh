#!/bin/sh
# Greet your coworker's new terminals with a "Day N of the simulation" status report
set -eu

ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
START_MARKER="# >>> pranks:simulation >>>"
END_MARKER="# <<< pranks:simulation <<<"

remove_block() {
  [ -f "$ZSHRC" ] || return 0
  temp_file=$(mktemp "${TMPDIR:-/tmp}/simulation.XXXXXX")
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
  echo "Simulation prank uninstalled. Open a new terminal to see the change."
  exit 0
fi

if [ "$#" -ne 0 ]; then
  echo "Usage: $0 [--uninstall]" >&2
  exit 2
fi

# Reinstalling keeps the original start day so the count never goes backwards.
start=$(sed -n 's/^_prank_sim_start=\([0-9][0-9]*\)$/\1/p' "$ZSHRC" 2>/dev/null | head -n 1)
start=${start:-$(date +%s)}

remove_block
{
  printf '%s\n' "$START_MARKER"
  printf '_prank_sim_start=%s\n' "$start"
  cat <<'EOF'
_prank_simulation() {
  add-zsh-hook -d precmd _prank_simulation
  local day=$(( 47 + (EPOCHSECONDS - _prank_sim_start) / 86400 ))
  local -a notes=(
    "All systems nominal."
    "Subject suspects nothing."
    "Reality integrity: 98.7%."
    "Minor glitch detected in the coffee machine. Patching."
    "Render distance increased by 4%."
    "Reminder: do not look directly at the edge of the map."
    "Background characters are behaving within normal limits."
    "Deja vu incidents today: 2 (expected: 1)."
    "Physics engine updated. Please report any floating objects."
    "Subject's coworkers remain convincing."
  )
  print -r -- $'\e[32m[SIMULATION]\e[0m'" Day ${day} of the simulation. ${notes[RANDOM % ${#notes} + 1]}"
}
if [[ -o interactive ]]; then
  zmodload zsh/datetime
  autoload -Uz add-zsh-hook
  # Print at the first prompt instead of during startup, so instant prompts don't complain.
  add-zsh-hook precmd _prank_simulation
fi
EOF
  printf '%s\n' "$END_MARKER"
} >> "$ZSHRC"
echo "Simulation prank installed. It shows up in the next terminal they open."
