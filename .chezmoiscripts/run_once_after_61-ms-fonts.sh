#!/bin/sh
# Provision Microsoft Windows 11 fonts from quantavil/windows-11-fonts.
# Existing installs are never overwritten. No root required.

dest="$HOME/.local/share/fonts/ms-fonts"

if [ -d "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
    exit 0
fi

if ! command -v git >/dev/null 2>&1 || ! command -v fc-cache >/dev/null 2>&1; then
    echo "ms-fonts: skipped (git or fc-cache not found)" >&2
    exit 0
fi

tmp=$(mktemp -d) || exit 0
trap 'rm -rf "$tmp"' EXIT

if git clone --depth 1 -q https://github.com/quantavil/windows-11-fonts.git "$tmp/src" 2>/dev/null; then
    mkdir -p "$dest"
    count=0
    find "$tmp/src" -type f \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' \) -print0 |
        while IFS= read -r -d '' font; do
            name=$(basename "$font")
            if [ ! -f "$dest/$name" ]; then
                cp "$font" "$dest/"
                count=$((count + 1))
            fi
        done
    fc-cache -f >/dev/null 2>&1 || true
    echo "ms-fonts: installed to $dest"
else
    echo "ms-fonts: skipped (clone failed); rerun: chezmoi state delete-bucket --bucket=scriptState" >&2
fi
exit 0
