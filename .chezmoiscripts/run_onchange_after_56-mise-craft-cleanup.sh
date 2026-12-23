#!/bin/sh
# One-shot cleanup after moving Storytold/ArtCraft Craft apps from mise to AUR.
# Removes symlinks previously created by mise-craft-integrate and uninstalls the
# old mise tools. Safe to run repeatedly.

set -eu

python3 - <<'PY'
import json
import os
from pathlib import Path

home = Path.home()
state_dir = Path(os.environ.get('XDG_STATE_HOME', home / '.local/state')) / 'mise-craft'
state = state_dir / 'links.json'
removed = 0

if state.exists():
    try:
        links = json.loads(state.read_text())
    except (OSError, ValueError):
        links = {}
    for dest, target in links.items():
        path = Path(dest)
        if path.is_symlink() and os.readlink(path) == target:
            path.unlink()
            removed += 1
    state.unlink()
    if state_dir.exists() and not any(state_dir.iterdir()):
        state_dir.rmdir()

# Fallback for links pointing into old mise Storytold installs.
roots = (
    home / '.local/bin',
    home / '.local/share/applications',
    home / '.local/share/metainfo',
    home / '.local/share/mime/packages',
    home / '.local/share/icons',
    home / '.local/share/doc',
)
needle = '/mise/installs/github-storytold-'
for root in roots:
    if not root.exists():
        continue
    for path in root.rglob('*'):
        if not path.is_symlink():
            continue
        try:
            target = os.readlink(path)
        except OSError:
            continue
        if needle in target:
            path.unlink()
            removed += 1

for app in ('gridcraft', 'pdfcraft', 'wordcraft', 'photocraft', 'deckcraft'):
    doc = home / '.local/share/doc' / app
    if not doc.is_dir():
        continue
    for path in sorted(doc.rglob('*'), key=lambda p: len(p.parts), reverse=True):
        if path.is_dir() and not any(path.iterdir()):
            path.rmdir()
    if not any(doc.iterdir()):
        doc.rmdir()

print(f'Removed {removed} legacy mise Craft symlinks')
PY

for tool in \
    github:storytold/gridcraft \
    github:storytold/pdfcraft \
    github:storytold/photocraft \
    github:storytold/wordcraft \
    github:storytold/deckcraft
do
    mise uninstall --all "$tool" >/dev/null 2>&1 || true
done
mise reshim >/dev/null 2>&1 || true

update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
update-mime-database "$HOME/.local/share/mime" >/dev/null 2>&1 || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
