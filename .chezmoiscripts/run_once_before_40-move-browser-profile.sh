#!/bin/sh
# The logged-in browser profile moved out of ~/Documents.
set -eu
old="$HOME/Documents/ALWAYS-USE-PROFILE"
new="$HOME/.local/share/agent-browser/profile"
[ -d "$old" ] && [ ! -e "$new" ] || exit 0
if pgrep -f -- "--user-data-dir=$old" >/dev/null; then
	echo "Close the browser using $old, then run chezmoi apply again." >&2
	exit 1
fi
mkdir -p "${new%/*}"
mv "$old" "$new"
