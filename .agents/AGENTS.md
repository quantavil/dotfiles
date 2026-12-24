# AGENTS.md

Guidance for AI agents operating on CachyOS (Niri + DankMaterialShell), managed via chezmoi (`quantavil/dotfiles`) across two mirrored machines: Desktop and Laptop.

`~/AGENTS.md` symlinks to `.agents/AGENTS.md` in the chezmoi source (`~/.local/share/chezmoi`). Commit changes here.

---

## 1. Core Operating Principles

- **100% Mirroring**: both machines share configs, keybinds, themes, rules, tools and scripts. Never delete or unmanage a tool because it is inactive on this machine.
- **Pre-Sync**: `git pull --rebase` or `chezmoi update` before any dotfile edit.
- **Templates Over Deletion**: machine differences go in `.tmpl` files. `.role` is allowed only for `networkPreference` and the battery widget in `dot_config/dms/settings.json.tmpl`; gate anything else on presence (`stat`). `.role` is `[data] role` in the untracked `chezmoi.toml`, detected from hardware, never hostname.
- **Package Sync**: `pkglist-*.txt` are the source of truth. Install → add to the matching list. Uninstall → delete from its list **and** add to `pkglist-removed.txt` (tombstones, the only names ever removed). Commit and push in the same task. `chezmoi update` applies them; preview with `pkg-sync --dry-run`, check drift with `pkg-sync --audit`. Never auto-generate lists. Prune tombstones once both machines applied them.
- **Runtime Drift**: never commit or alter app-generated state (`kdeglobals`, `shelly/settings.json`, DMS JSON other than `settings.json.tmpl`). Check `chezmoi diff` before applying: DMS rewrites `settings.json` at runtime.

---

## 2. Hardware Exceptions (Only Permitted Differences)

| Component | Desktop | Laptop | Handling |
|---|---|---|---|
| **GPU** | Nvidia RTX 4060 (`nvidia-open`, `nvidia-utils`, `opencl-nvidia`) | Intel UHD (`mesa`, `intel-media-driver` for VAAPI) | `pkg-sync` picks the Nvidia/iGPU list from `lspci`; `pkglist-pacman.txt` is shared |
| **Display** | External LG 1080p@144Hz on `HDMI-A-2`, no sysfs backlight | Built-in `eDP-1` with `/sys/class/backlight` | DMS auto-generates `dms/outputs.kdl` |
| **Power/Network** | AC only, `networkPreference: wired`, no battery widget | Battery, `networkPreference: wifi`, battery widget | Templated in `settings.json.tmpl` |

---

## 3. Desktop Session (Niri + DMS)

- **Compositor**: Niri (`~/.config/niri/config.kdl`). `niri/dms/` is generated, never hand-edit; put overrides at the bottom of `config.kdl`.
- **Window Rules**: opaque by default; translucency only for the apps listed in `config.kdl`.
- **Login**: `greetd` + `dux-greeter-bin` (`dms-greeter`) on Niri (`/etc/greetd/config.toml`, `/etc/greetd/niri/`). Sync with `sudo -u <user> env HOME=/home/<user> dms-greeter sync`, never via `pkexec`. Lock via DMS (PAM `/etc/pam.d/dankshell`).
- **Keybinds**: in `config.kdl`; check there and `niri/dms/binds.kdl` before adding one.

---

## 4. System Defaults

- **Shell/Terminal**: Fish, Rio.
- **Apps**: Zen browser; Micro is `EDITOR`/`VISUAL`; Dux Files and Dux Edit for folders and text; RSCode for code projects and notebooks. MIME defaults live in `run_onchange_after_50-mime-defaults.sh.tmpl`. `nautilus` stays installed but hidden: `xdg-desktop-portal-gnome` needs it.
- **Theme**: env only in `~/.config/environment.d/90-dms.conf` (no Niri `environment` block; relogin required). Icons, colors and `qt6ct.conf` are set by DMS.

---

## 5. Development Tools & Runtimes

- **Mise** (`~/.config/mise/config.toml`): `flutter`, `node`, `pnpm`, `github:openai/codex`, `pipx:cloakbrowser`, `github:aklkbqx/agy-swap`. Updates daily via `mise-upgrade.timer`. Gortex (`gortex-bin`), Google Workspace CLI (`googleworkspace-cli-bin`), agent-browser and the .NET SDK are system packages.
- **Browser Automation**: agents drive browsers only through `agent-browser`; never start a browser binary by hand or pass your own `--user-data-dir`. Tell subagents the same; they report failure instead of switching browsers. Run `agent-browser close` when finished. (Project test suites such as Playwright use their own Chromium.) Headed or headless is the agent's call.
  - **Chromium** (default, `~/.agent-browser/config.json`): your own apps, localhost, screenshots, public pages. Clean temporary profile, no logins, headless unless `--headed`.
  - **CloakBrowser** (`agent-browser --config ~/.agent-browser/cloak.json ...`): logged-in sites and sites that block bots. Saved profile in `~/.local/share/agent-browser/profile`. The free Pro tier has **1 concurrent seat** shared by both machines (a leaked seat clears in ~4 min). Its extensions force a window; for headless add `--args "--fingerprint-platform=windows,--headless=new"`. To sign in by hand: launch **CloakBrowser (sign in)** from the app launcher (same profile), then close it with `agent-browser --session signin close`. If signed out or unavailable, tell the user; do not retry in Chromium.
  - **Save/restore logins**: `browser-profile save [file]` writes a passphrase-encrypted archive of the profile and extensions; on a new machine, install CloakBrowser (`cloakbrowser login`, `cloakbrowser install`), then `browser-profile restore <file>` and `chezmoi apply ~/.agent-browser`. Keep the archive out of git. Unpacked Bitwarden, Violentmonkey and uBlock Origin Lite live in `~/.local/share/cloak-extensions/`; do not move or rename them, their saved data is keyed to the path.
- **Android**: SDK at `~/Android/Sdk` (`adb` in `/usr/bin`, `emulator` in `~/.local/bin`, `sdkmanager` wrapper). `DITTO_GPU=auto` on both machines. Run with `systemd-run --user --collect --unit=ditto-emulator -- emulator -avd <name> ...`.
- **ICEGATE Signing** (`icegate-sign`): repo `~/Documents/icegate-sign`, installed via `uv tool install ~/Documents/icegate-sign`. Signs BE, SB, TXT, XML, and PDF with the HYP2003 token (`2ccf:080a`) and vendor lib `libcastle_v2.so.1.0.0` in `~/.local/lib/hyp2003/`. `run_once_after_60-hyp2003-driver.sh` verifies `SHA256SUMS` and copies it only if absent; the vendor binary is never committed.
- **ICEGATE Client & Mail Monitor**: `~/Documents/icegate-client` (`icerun` in `~/.local/bin`) uploads signed files. `~/Documents/mailmon` runs from its source tree on the `mailmon.timer` user timer and only drafts replies. Enable that timer on one machine only, or the same mail is filed twice.
- **ICEGATE Drafts**: Apps Script in `~/Documents/icegate-drafts` (`quantavil/icegate-drafts`, MIT). Trigger `checkIcegate` scans SB/BoE LEO/eGatepass mail every minute, 11:00–22:00 Asia/Kolkata, and prepares Gmail reply drafts on the latest non-draft message; skips files already sent, never sends. No credentials in dotfiles.
- **Antigravity Accounts (`agy-swap`)**: `~/.local/bin/agy-swap` (upstream `github.com/aklkbqx/agy-swap`, v3.x, installed and updated daily by mise as `github:aklkbqx/agy-swap`; the `~/.local/bin` copy is the installer's own, kept because the `agy` wrapper hardcodes that path) replaces the retired `agy-switch`. Accounts and OAuth tokens live in `~/.gemini/agy-swap/vault.json` (mode 0600, per machine, never committed). Add with `agy-swap add` (browser) or `jq -c . token.json | agy-swap add --token -` (whole token.json, not just the refresh token). Check with `agy-swap list --refresh` and `agy-swap doctor`. On a new machine: `agy-swap install-agy`, then import accounts (the vault is per machine). Only Google accounts for Antigravity are supported, not Claude or ChatGPT subscriptions.
- **MCPs & Skills**: MCPs from `~/Documents/my-mcps/mcp-servers.json`, deployed with `./run.sh deploy`. Every enabled server loads directly in all agents; never pin versions (`pkg@latest`). Gortex (code graph, `gortex` from `gortex-bin`): in large repos, search with it before reading files; `gortex track <repo>` once per project; never run `gortex install`/`init`. Skills from `~/Documents/my-skills/bundles.json`: each entry is a whole upstream repo (never a subset) or a local skill in `skills/`. `./run.sh sync && ./run.sh deploy` (`vendor/` is per machine, untracked). `tier: core` links into every agent; `tier: gateway` only through `find-skill`, so check it before saying no skill exists.

---

## 6. Critical Pitfalls

- **Privilege Elevation**: `pkexec` with full binary paths for short interactive actions; mode-700 `SUDO_ASKPASS` under `/tmp/opencode` for long headless pacman runs. Never NOPASSWD or weaker Polkit.
- **Dux Greeter**: never `pkexec dms-greeter` (`$HOME` resolves to `/root` and breaks the cache).
- **No Network Symlinks in `$HOME`**: no symlinks to CIFS/NFS mounts in `~` (e.g. `~/Windows-E`); use `smb://` in GVfs/Dux Files, or sleeping hosts freeze the kernel.
- **IPv6**: Airtel IPv6 drops packets to PyPI/curl; keep IPv4 precedence in `/etc/gai.conf` (`precedence ::ffff:0:0/96 100`).
- **Ozone Warning**: `'--ozone-platform=wayland' is not compatible with Vulkan` on Nvidia is harmless; GL fallback is normal.

---

## 7. Validation

After any system or config change:

```bash
niri validate -c ~/.config/niri/config.kdl
dms doctor -j
systemctl --user status <affected-service>
```
