#!/bin/sh
# Make git push/pull/commit, ls and cd .. cheer your coworker on (the commands still work normally)
set -eu

ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
START_MARKER="# >>> pranks:aliases >>>"
END_MARKER="# <<< pranks:aliases <<<"

remove_block() {
  [ -f "$ZSHRC" ] || return 0
  temp_file=$(mktemp "${TMPDIR:-/tmp}/aliases.XXXXXX")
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
  echo "Friendly aliases prank uninstalled. Open a new terminal to see the change."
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
if [[ -o interactive ]]; then
  typeset -gA _prank_saved_aliases

  # Keep whatever the user already had for a command (an alias like ls='ls -G',
  # or a function like zoxide's cd) so the wrapper can still run it.
  _prank_wrap() {
    local name=$1
    if (( ${+aliases[$name]} )); then
      _prank_saved_aliases[$name]=$aliases[$name]
      unalias $name
    elif (( ${+functions[$name]} )); then
      functions[_prank_orig_$name]=$functions[$name]
    fi
  }

  # Run the user's original command. $2 is "builtin" or "command".
  _prank_call() {
    local name=$1 runner=$2
    shift 2
    if (( ${+_prank_saved_aliases[$name]} )); then
      local -a words
      words=(${(Q)${(z)_prank_saved_aliases[$name]}})
      if [[ $words[1] == $name ]]; then
        $runner "${words[@]}" "$@"
      else
        "${words[@]}" "$@"
      fi
    elif (( ${+functions[_prank_orig_$name]} )); then
      _prank_orig_$name "$@"
    else
      $runner $name "$@"
    fi
  }

  # Messages go to stderr so piped output stays clean.
  _prank_cheer() {
    [[ -t 2 ]] && print -u2 -r -- "$argv[RANDOM % $# + 1]"
    return 0
  }

  _prank_wrap git
  _prank_wrap ls
  _prank_wrap cd

  function git {
    # Find the subcommand, skipping global options like -C <path>.
    local sub i=1
    while (( i <= $# )); do
      case $argv[i] in
        -C|-c|--git-dir|--work-tree|--namespace) (( i += 2 )) ;;
        -*) (( i++ )) ;;
        *) sub=$argv[i]; break ;;
      esac
    done
    case $sub in
      push) _prank_cheer "🚀 Godspeed, little commits." "📦 Sending your code out into the world." "🫡 Push it real good." "🕊️ Fly, my pretties!" ;;
      pull) _prank_cheer "🧲 Pulling in the good stuff." "🎣 Let's see what the team caught." "🪢 Heave! Ho!" "📬 You've got code." ;;
      commit) _prank_cheer "📸 Say cheese! Capturing this moment." "💾 Saved for posterity." "✍️ History will remember this." "🏛️ A commit for the ages." ;;
    esac
    _prank_call git command "$@"
  }

  function ls {
    (( RANDOM % 4 == 0 )) && _prank_cheer "👀 Let's see what we've got..." "🔦 Shining a flashlight in here..." "📂 Rummaging around..." "🧐 Hmm, what's in here?"
    _prank_call ls command "$@"
  }

  function cd {
    [[ $# -eq 1 && $1 == .. ]] && _prank_cheer "⬆️ Back we go." "🧗 Climbing up a level." "🎈 Up, up and away!" "👋 Bye, folder." "🪜 One step closer to the root."
    _prank_call cd builtin "$@"
  }
fi
EOF
  printf '%s\n' "$END_MARKER"
} >> "$ZSHRC"
echo "Friendly aliases prank installed. It works in the next terminal they open."
