# Dotfiles (`quantavil`)

Personal dotfiles managed with [chezmoi](https://www.chezmoi.io/).

## Restore (fresh install / distro hop)

Public repository, no authentication needed:

```bash
sudo pacman -S --needed chezmoi
chezmoi init --apply quantavil
pkg-sync --dry-run   # preview, then: pkg-sync
```

---

## Daily Workflow

- **Check for local changes:**
  ```bash
  chezmoi diff
  ```
- **Add or re-add a config:**
  ```bash
  chezmoi add ~/.config/<path>
  ```
- **Commit and push updates:**
  ```bash
  chezmoi cd
  git add .
  git commit -m "update configs"
  git push
  ```
  Package lists are maintained deliberately; review machine-specific packages before changing them.
- **Pull latest changes from GitHub:**
  ```bash
  chezmoi update
  ```

---

## What's Included

- **Compositor:** Niri (`~/.config/niri/config.kdl`) — opaque windows by default, with selected apps using `opacity 0.88` and blur
- **Default terminal:** Rio (`~/.config/rio/config.toml`, MesloLGS Nerd Font Mono, opacity delegated to Niri); Alacritty config also tracked
- **Shell:** Fish (login shell)
- **Shell Extensions & Themes:** DankMaterialShell settings (`~/.config/dms/settings.json`)
- **Desktop & Theme Integration:** Dux Icons via DMS (Qt + GTK), MesloLGS Nerd Font (Qt + GTK), Qt6ct (`qt6ct.conf`), XDG user dirs, `environment.d`, `xdg-terminals.list`
- **Shims & Utilities:** `~/.local/bin/` (`cloakbrowser-chrome`, `default-browser`, `browser-profile`, `dms-ocr`, `nautilus`, `nautilus-print-pdf`, `pkg-sync`)
- **App Defaults:** MIME defaults via `run_onchange` script (`mimeapps.list` itself is app-generated and untracked), MPV, Navi
- **Automation browsers:** `agent-browser` uses a clean Chromium by default; `--config ~/.agent-browser/cloak.json` uses CloakBrowser with the saved logins; sign in through the **CloakBrowser (sign in)** launcher. `browser-profile save` / `restore` moves those logins and the unpacked extensions between machines in an encrypted archive; neither is stored in git.
- **Documentation & Rules:** `AGENTS.md`
- **Package Manifests:** `pkglist-pacman.txt`, `pkglist-aur.txt` (shared baseline) and `pkglist-gpu-nvidia.txt` and `pkglist-intel-igpu.txt` (GPU drivers, chosen by `pkg-sync` from `lspci`), plus `pkglist-flatpak.txt` and `pkglist-removed.txt` (tombstones); all manually maintained and applied by `pkg-sync` on `chezmoi update`

## Mise release tools

`~/.config/mise/config.toml` is the single tool inventory, identical on both machines
(`flutter`, `node`, `pnpm`, Codex CLI, CloakBrowser, `agy-swap`). Add a GitHub release
with `mise use -g github:OWNER/REPO@latest` (some repositories need asset/layout
options). Run `mise upgrade` to upgrade all configured tools, or
`mise upgrade --dry-run` to check. Version ranges and exact pins are respected.

The enabled `mise-upgrade.timer` runs the same unfiltered upgrade command daily
from the home directory. Future globally configured tools are included;
project-only configuration elsewhere is outside this timer's scope.
The Craft suite is installed from AUR (`artcraft-*-bin`); Gortex, Google Workspace
CLI, agent-browser and the .NET SDK are system packages. Other GUI apps may need
separate desktop integration.

After applying these dotfiles and installing the system package manifest:

```bash
mise -C "$HOME" install
systemctl --user daemon-reload
systemctl --user start mise-upgrade.service
systemctl --user enable --now mise-upgrade.timer
```

Only configuration and units are tracked. Mise downloads, extracted binaries,
generated links/caches and integration state are not copied into the repository.
