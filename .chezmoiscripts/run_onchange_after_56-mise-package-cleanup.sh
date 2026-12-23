#!/bin/sh
# One-shot cleanup after moving tools from mise to system packages: the Craft
# apps (AUR), Gortex (AUR), agent-browser (repo), .NET SDK (repo) and Google
# Workspace CLI (AUR). Removes legacy Craft symlinks and uninstalls the old
# mise tools. Safe to run repeatedly.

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
    github:storytold/deckcraft \
    github:zzet/gortex \
    github:vercel-labs/agent-browser \
    dotnet \
    npm:@googleworkspace/cli
do
    mise uninstall --all "$tool" >/dev/null 2>&1 || true
done
mise reshim >/dev/null 2>&1 || true

rm -f "$HOME/.local/libexec/agent-browser-skills-sync"
if [ -x /usr/bin/dotnet ]; then
    rm -rf "$HOME/.local/share/mise/dotnet-root"
fi

# Drop the older bun-global gws that would otherwise shadow /usr/bin/gws.
if [ -x /usr/bin/gws ] && [ -L "$HOME/.bun/bin/gws" ]; then
    if command -v bun >/dev/null 2>&1; then
        bun remove -g @googleworkspace/cli >/dev/null 2>&1 || true
    fi
    [ -L "$HOME/.bun/bin/gws" ] && rm -f "$HOME/.bun/bin/gws"
fi

update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
update-mime-database "$HOME/.local/share/mime" >/dev/null 2>&1 || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
