# ThinkPad T480 - Debian 13 (Trixie) & Hyprland

A clean, modular Catppuccin Mocha desktop setup and installer (`install.sh`) for running **Debian 13 "trixie"** with **Hyprland 0.55** (via `trixie-backports`) on a **Lenovo ThinkPad T480**.

> **Note:** The legacy monolithic `rice-setup-custom.sh` script is superseded by the modular `install.sh` + section scripts (`modules/01-hyprland.sh` through `modules/07-system.sh`).

---

## Previews

![Clean desktop with floating rounded Catppuccin Mocha Waybar on ThinkPad T480](screenshots/2026-12-09_09-05-09.png)
*Clean desktop on ThinkPad T480 (1920x1080 at `1.25` scaling) with floating rounded Waybar, expandable `...` system tray drawer, clickable `WIFI` network editor trigger, and dual batteries (`B0`/`B1`).*

| App Launcher (`Super + D`) | Keybind Cheatsheet (`Super + /`) |
| :---: | :---: |
| ![GTK4 sysmenu app launcher over Thunar](screenshots/2026-12-09_09-11-33.png) | ![GTK4 searchable Keybind Cheatsheet overlay](screenshots/2026-12-09_09-10-23.png) |
| *Preloaded GTK4 launcher (early capture — now uses minimal `>` prompt & single-line rows)* | *Instant searchable cheatsheet listing all 50 bindings across 9 categories (now minimal `>` prompt)* |

| Screenshot Menu (`Super + S`) | Compact Switcher (`Alt + Tab`) |
| :---: | :---: |
| ![GTK4 Screenshot action card](screenshots/2026-12-09_09-11-41.png) | ![Compact GTK4 Alt+Tab window switcher over kitty panes](screenshots/2026-12-07_15-25-56.png) |
| *Single-keystroke screenshot captures (`f`, `c`, `r`, `s`, `w`, `3`, `5`; now minimal single-line rows)* | *MRU window switcher (`hyprland.lua` `alttab` submap + GTK4 layer-shell)* |

---

## Architecture (`sysmenu-daemon`)

All desktop menus stay preloaded inside one 0%-idle-CPU GTK4 + `gtk4-layer-shell` daemon (`~/.local/bin/sysmenu-daemon`) so opening any overlay takes milliseconds and resetting the UI (`Super + Ctrl + Shift + M` or `sysmenu restart`) never disturbs open apps. Notifications (`mako`) and Waybar's SNI tray run as separate daemons, with the `sysmenu` CLI managing their startup, restarts, and health checks (`sysmenu start|restart|status`) while `Super + N` / `Super + Shift + N` talk to `makoctl` directly.

```text
+-----------------------------------------------------------------------------+
|  hyprland.lua binds  |  Waybar ("..." / WIFI)  |  systemd user / watchdog   |
+-----------+----------+-----------+--------------+-------------+-------------+
            |                      |                            |
            v                      v                            |
     [Client Shims]       [tray-drawer-toggle]                  |
     clipboard, power-menu, toggles state + SIGUSR1             |
     alttab, keybinds, shot popup bar + SIGRTMIN+9              |
            |                      |                            |
            +---- writes ~1ms -----+                            |
                  to $XDG_RUNTIME_DIR/sysmenu.fifo              |
                           |                                    |
                           v                                    v
+-----------------------------------------------------------------------------+
|  sysmenu-daemon (GTK4 + gtk4-layer-shell)                                   |
|                                                                             |
|  SysMenuCoordinator                    6 Compact Menus + 2 Backdrops        |
|   - Single active panel lock            1. LauncherPanel   (Super + D)      |
|   - safe_call auto-recovery             2. ClipboardPanel  (Super + V)      |
|   - DesktopCache (.desktop + icons)     3. KeybindsPanel   (Super + /)      |
|   - Hyprland .socket2.sock watcher      4. ScreenshotPanel (Super + S)      |
|     (auto-closes tray on focus change)  5. PowerPanel      (Super + X)      |
|                                         6. AltTabPanel     (Alt + Tab)      |
|                                         + MenuBackdrop + TrayBackdrop       |
+--------------------------+--------------------------------------------------+
                           |
         +-----------------+-----------------+
         v                                   v
  [Detached Workers]                [Companion Daemons]
  grim/slurp, Gio app launch,       mako (notifications/OSD)
  systemctl, hl.dsp.submap("reset") waybar -c tray-popup.jsonc (SNI icons)
```

---

## Features

- **Minimal Debian 13 Base:** Installed from the Debian 13 `amd64` netinst ISO using clean official packages (`trixie-backports` for Hyprland `0.55.x`).
- **Modern Lua Config:** Uses Hyprland 0.55's native `hyprland.lua` format (`hl.bind`, `hl.define_submap`, `hl.dsp.*`).
- **ThinkPad T480 Tuned:** Dual-battery (`BAT0` & `BAT1`) thresholds (`75%`–`80%`) via `tlp` + `thermald`, dual-battery Waybar readout, low-battery alerts (`15%` / `5%`), Intel KMS + audio firmware, and `fwupd`.
- **Unified GTK4 Menus (`sysmenu-daemon`):** Instant preloaded App Launcher (`Super + D`), Clipboard History (`Super + V`), Keybind Cheatsheet (`Super + /`), Screenshot card (`Super + S`), 5-tile Power Dock (`Super + X`), MRU `Alt + Tab`, and click-anywhere tray backdrop (`glass` clear blur default, `tinted` half-clear blur, `solid` full opaque borderless, or `original` bordered mode).
- **Minimal Floating Waybar (`rounded`):** Top workspaces (`1` `2`), centered date/time, click-to-configure `WIFI` (`nm-connection-editor`), hardware/battery readouts, and an expandable `...` drawer holding `udiskie`, `blueman-applet`, and `opensnitch-ui` (no close `X` button—click anywhere on the screen to dismiss).
- **Boot & Login:** Optional Catppuccin Mocha Plymouth splash (`apply-bootsplash` with `LOGO=takkun` default + LUKS passphrase support) and unified `greetd` + `cage` + `t480-greeter` card (`gtkgreet` fallback), matching `MENU_STYLE` (`glass`, `tinted`, `solid`, or `original`).
- **Firewall Stack (`apply-firewall`):** `ufw` + Wayland-ready `gufw` (`gufw-wayland`) + `OpenSnitch` outbound prompts with Catppuccin Mocha Qt5 styling.
- **Safety & Reset:** `.bak-<timestamp>` backups before overwriting configs, `Super + Ctrl + Shift + M` (`sysmenu restart --notify`), `sysmenu status`, and `apply-bootsplash --uninstall`.

> **New feature scope:** Existing style combinations remain supported, while upcoming new features are built and verified first for the primary **Flush Waybar + outer border On + Solid menu/login** style (`WAYBAR_STYLE=flush`, `WAYBAR_BORDER=1`, `MENU_STYLE=solid`) to keep maintenance focused.

---

## Repository Contents

| Path | Description |
| --- | --- |
| `install.sh` | Modular installer entry point (`--only`, `--skip`, `--select`, `--list`, `--remote`) |
| `modules/*.sh` | Split installers (`01-hyprland` through `07-system`) |
| `config/*` | Hyprland Lua, Waybar (`rounded`/`flush` + tray popup), `greetd`, `mako`, `kitty`, optional `fuzzel`, GTK/Qt themes, systemd unit |
| `bin/*` | `sysmenu-daemon`, `sysmenu`, shims (`clipboard`, `power-menu`, `keybinds`, `alttab`), `screenshot`, `tray-drawer-toggle`, `apply-bootsplash`, `apply-firewall`, `sync-appimages` |
| `MODULAR_STRUCTURE.md` | Full modular file map and `sysmenu` architecture diagram |
| `COMPONENTS.md` | Plain-language maintainer handbook explaining every component |
| `GUARDRAILS.md` | Core invariants and appendable mistake log for AI sessions & maintainers |
| `CHANGELOG.md` | History of additions, removals, and bug fixes |
| `Debian_13_and_Hyprland_on_ThinkPad_T480.md` | Full step-by-step Debian 13, BIOS, firmware, package, and troubleshooting guide |
| `KEYBINDS.md` | Complete 50-binding cheatsheet matching `hyprland.lua` & `Super + /` |

---

## Quick Start

1. Follow sections **1–4** of [Debian_13_and_Hyprland_on_ThinkPad_T480.md](./Debian_13_and_Hyprland_on_ThinkPad_T480.md) to install Debian 13, firmware/power tuning, and Hyprland + `greetd`.
2. Run the modular installer directly (or clone and run locally):

   ```bash
   curl -fsSL https://raw.githubusercontent.com/Fenringo/t480trixie-hyprland/development/install.sh | bash
   ```

   Or from a local clone:

   ```bash
   cd ~/t480trixie-hyprland
   bash install.sh
   ```

   Install or update only specific sections/components anytime:

   ```bash
   bash install.sh --select
   bash install.sh --only waybar,sysmenu
   bash install.sh --skip greeter,system
   bash install.sh --list
   ```

3. *(Optional)* Save a wallpaper to `~/Pictures/wall.png` (or `.jpg`), switch system menu styles live with `sysmenu style [glass|tinted|solid|original]`, and run `sysmenu status` to verify `sysmenu-daemon`, `mako`, and the Waybar tray popup.
