# shellcheck shell=bash
# Shared helpers for ff-launcher scripts.
# Source this file: . "$(dirname "$0")/ff-launcher-lib.sh"

set -euo pipefail

# Print an error and exit. The popup closes along with the launcher, so
# wait for a key there, or the message would never be seen.
die() {
  if [[ -t 0 && -t 2 ]]; then
    read -rsn1 -p "$1 (press any key to close)" || true
    echo >&2
  else
    echo "$1" >&2
  fi
  exit 1
}

require() {
  for cmd in "$@"; do
    command -v "$cmd" >/dev/null || die "$cmd is required"
  done
}

is_macos() { [[ $OSTYPE == darwin* ]]; }

# Directory holding profiles.ini: the legacy Linux location, the XDG one
# of newer Firefox, then macOS.
ff_root_dir() {
  local dir
  for dir in "$HOME/.mozilla/firefox" \
    "${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox" \
    "$HOME/Library/Application Support/Firefox"; do
    [[ -f "$dir/profiles.ini" ]] && { echo "$dir"; return; }
  done
  die "Firefox profiles.ini not found"
}

# Resolve the default Firefox profile directory: the default of the
# installation, else the profile flagged as default, else the only one.
ff_profile_dir() {
  local ff_dir
  ff_dir=$(ff_root_dir) || exit 1
  local profile
  profile=$(awk '
    /^\[/ { install = /^\[Install/; path = ""; flag = 0 }
    install && sub(/^Default=/, "") { found = $0; exit }
    !install && /^Default=1$/ { flag = 1 }
    sub(/^Path=/, "") { path = only = $0; count++ }
    flag && path != "" { flagged = path }
    END {
      if (found == "") found = flagged
      if (found == "" && count == 1) found = only
      print found
    }
  ' "$ff_dir/profiles.ini")
  [[ -n "$profile" ]] || die "No default profile found"
  # Profiles kept outside of the Firefox directory have a full path.
  [[ "$profile" == /* ]] || profile="$ff_dir/$profile"
  echo "$profile"
}

# Run a query on places.sqlite and set PLACES_ROWS to the file holding
# the result. Firefox locks the database while it runs, and its latest
# changes are in the write-ahead log, so query a copy of both. The log
# goes first: whatever Firefox moves from it to the database in between
# is then in both copies, not in neither.
places_query() {
  local places dir
  places="$(ff_profile_dir)/places.sqlite"
  [[ -f "$places" ]] || die "Firefox places database not found"
  dir=$(mktemp -d)
  # shellcheck disable=SC2064 # dir is local, expand it now
  trap "rm -rf '$dir'" EXIT
  if [[ -f "$places-wal" ]]; then
    cp "$places-wal" "$dir/places.sqlite-wal"
  fi
  cp "$places" "$dir/places.sqlite"
  sqlite3 "$dir/places.sqlite" "$1" > "$dir/rows" \
    || die "Could not read the Firefox places database"
  rm -f "$dir"/places.sqlite*
  PLACES_ROWS="$dir/rows"
}

# Open a URL in Firefox, detached from the launcher window, which
# closes as soon as the launcher exits.
ff_open() {
  if is_macos; then
    open -a Firefox "$1"
  else
    setsid -f firefox "$1" >/dev/null 2>&1
  fi
}

# FZF keybindings, colors, and base options.
FZF_BIND="ctrl-left:backward-word"
FZF_BIND+=",ctrl-right:forward-word"
FZF_BIND+=",ctrl-bs:backward-kill-word"
FZF_BIND+=",home:first,end:last"

FZF_COLORS="bg:#c0c0c0,fg:#000000"
FZF_COLORS+=",bg+:#000080,fg+:#ffffff"
FZF_COLORS+=",hl:#000080:bold,hl+:#d4aa00"
FZF_COLORS+=",pointer:#000000,prompt:#000000"
FZF_COLORS+=",info:#000000,gutter:#c0c0c0"
FZF_COLORS+=",query:#000000"

FZF_OPTS=(
  --reverse --wrap --tiebreak=index
  --pointer='' --prompt='' --highlight-line
  --no-separator --no-scrollbar
  --info=inline-right
  --color="$FZF_COLORS"
  --bind="$FZF_BIND"
)

# Run fzf with the base options, plus the ones given. Print nothing when
# it is closed without a choice, only a real failure is an error.
ff_pick() {
  local rc=0
  fzf "${FZF_OPTS[@]}" "$@" || rc=$?
  # 1 is no match, 130 is Escape or Ctrl-C
  case $rc in
    0 | 1 | 130) ;;
    *) die "fzf failed" ;;
  esac
}
