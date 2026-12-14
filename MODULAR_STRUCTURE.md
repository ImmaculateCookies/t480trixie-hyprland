# Modular Repository Layout

This repository places the ThinkPad T480 Hyprland installer, docs, standalone config files, helper scripts, and section installers directly at the repo root so you can edit or extract individual files cleanly without nested subfolders. It retires the old monolithic `rice-setup-custom.sh` in favor of `install.sh` + section scripts.

For a clear component-by-component breakdown for future maintainers, see [`COMPONENTS.md`](./COMPONENTS.md).

## Directory Tree

```text
install.sh                   # Entry point (fetches from GitHub or uses local clone)
lib/
  common.sh                  # Shared fetch, backup, install, and prompt helpers
modules/
  01-hyprland.sh             # Hyprland Lua config, idle, lock screen, Alt+Tab shim
  02-greeter.sh              # greetd + cage + unified GTK4 login configs
  03-waybar.sh               # Waybar rounded/flush style, border toggle, tray popup
  04-desktop-apps.sh         # Mako notifications, Kitty, Thunar terminal action, Fuzzel
  05-scripts.sh              # Unified sysmenu daemon, systemd watchdog, helper scripts
  06-theming.sh              # GTK 3/4, Qt6 (qt6ct), and Qt5 (qt5ct) palette
  07-system.sh               # Package check, optional HyprMod, Plymouth, firewall
config/
  hypr/                      # hyprland.lua, hypridle.conf, hyprlock.conf
  xdg-desktop-portal/        # hyprland-portals.conf (FileChooser=gtk + hyprland)
  greetd/                    # t480-greeter, greeter.css, gtkgreet.css, config.toml, launch-*
  waybar/
    rounded/                 # config.jsonc, style.css, tray-popup.jsonc (default)
    flush/                   # config.jsonc, style.css, tray-popup.jsonc
    tray-popup.css           # Shared tray drawer stylesheet
  systemd/user/              # sysmenu.service (auto-restart watchdog unit)
  fuzzel/                    # fuzzel.ini (optional Catppuccin dmenu fallback config)
  mako/                      # config (notification & OSD daemon)
  kitty/                     # kitty.conf
  Thunar/                    # uca.xml (Open Terminal Here -> kitty)
  xfce4/                     # helpers.rc (TerminalEmulator=kitty)
  gtk/                       # settings.ini, gtk-3.0.css, gtk-4.0.css (Thunar + popup/dialog CSS)
  qt6ct/                     # qt6ct.conf + colors/catppuccin-mocha.conf
  qt5ct/                     # qt5ct.conf + colors/catppuccin-mocha.conf
bin/                         # sysmenu, sysmenu-daemon, shims & helpers (~/.local/bin/)
screenshots/                 # Hardware verification screenshots (full zip)
*.md                         # README, COMPONENTS, MODULAR_STRUCTURE, GUARDRAILS, CHANGELOG, KEYBINDS, guide
```

## Unified System Menus Architecture (`sysmenu`)

All interactive overlays stay preloaded in one shared 0%-idle-CPU GTK4 + `gtk4-layer-shell` daemon (`sysmenu-daemon`), completely isolated from your running Hyprland application windows:

```text
+-----------------------------------------------------------------------------+
|  TRIGGERS & SUPERVISION                                                     |
|                                                                             |
|  hyprland.lua keybinds            Waybar Modules            Supervision     |
|   - Super + D       (apps)         - "..." click             - systemd      |
|   - Super + V       (clipboard)    - WIFI  click               sysmenu.svc  |
|   - Super + / / F1  (keys)           -> nm-connection-editor - or shell     |
|   - Super + S       (shot)                                     watchdog     |
|   - Super + X       (power)        bin/clipboard                            |
|   - Alt + Tab       (mru)           -> cliphist decode|wl-copy (fallback)  |
|   - Super+Ctrl+Sh+M (reset)                                                 |
+-------+-----------------------------------+------------------------+--------+
        |                                   |                        |
        v                                   v                        |
+---------------------------------+  +--------------------+          |
| CLIENT SHIMS (~/.local/bin/)    |  | tray-drawer-toggle |          |
| clipboard, power-menu, keybinds,|  | - state file       |          |
| screenshot menu, alttab,        |  | - SIGUSR1 popup    |          |
| sysmenu open <panel>            |  | - SIGRTMIN+9 bar   |          |
+-------+-------------------------+  +------+-------------+          |
        |                                   |                        |
        +---- write ~1ms command -----------+                        |
              to $XDG_RUNTIME_DIR/sysmenu.fifo                       |
              (auto-starts daemon if absent)                         |
                      |                                              |
                      v                                              v
+-----------------------------------------------------------------------------+
|  sysmenu-daemon  (Single Preloaded GTK4 + gtk4-layer-shell Process)          |
|                                                                             |
|  +---------------------------+    +--------------------------------------+  |
|  | SysMenuCoordinator        |    | 6 Compact Menus + 2 Backdrops        |  |
|  | - active_panel exclusion  |--->| 1. LauncherPanel   (Super + D)       |  |
|  | - safe_call auto-recovery |    | 2. ClipboardPanel  (Super + V)       |  |
|  | - DesktopCache + row pool |    | 3. KeybindsPanel   (Super + / / F1)  |  |
|  | - Hyprland .socket2.sock  |    | 4. ScreenshotPanel (Super + S)       |  |
|  |   (auto-dismisses tray on |    | 5. PowerPanel      (Super + X)       |  |
|  |    workspace/focus shift) |    | 6. AltTabPanel     (Alt + Tab)       |  |
|  |                           |    | + MenuBackdrop (unblurred dim scrim) |  |
|  |                           |    | + TrayBackdrop (0.01 alpha catch)    |  |
|  +---------------------------+    +--+------------------+----------------+  |
+--------------------------------------|------------------|-------------------+
                                       |                  |
            +--------------------------+                  v
            v                                   +-----------------------------+
+-----------------------------+                 | Companion Daemons           |
| Detached Worker Commands    |                 | (lifecycle managed by sysmenu)|
| - App exec (Gio / kitty -e) |                 | - mako (separate notifs/OSD;|
| - screenshot -> grim/slurp  |                 |   Super+N calls makoctl)    |
| - loginctl / systemctl      |                 | - waybar tray-popup.jsonc   |
| - hl.dsp.focus + submap     |                 |   (udiskie, blueman,        |
|   ("reset") via hyprctl     |                 |    opensnitch-ui; no X btn, |
+-----------------------------+                 |    click outside dismisses) |
                                                +-----------------------------+
```

> **Note on notifications:** `sysmenu-daemon` does not render notifications itself—`mako` runs as its own separate daemon (`Super + N` / `Super + Shift + N` call `makoctl`), while the **`sysmenu`** controller (`bin/sysmenu`) handles its lifecycle (`start` ensures `mako` is running, `restart` resets `mako` cleanly, and `status` checks its PID/RAM).

```bash
sysmenu status        # Check PID, menu style, supervisor, and FIFO health
sysmenu style glass   # Switch live between glass (blur), tinted (half-clear blur), solid (full opaque), or original (bordered)
sysmenu restart       # Safely reset sysmenu-daemon, mako, tray popup, and submap
sysmenu restart-ui    # Restart only sysmenu-daemon (leaves mako & tray untouched)
sysmenu reload-apps   # Re-scan .desktop entries immediately
sysmenu logs          # View systemd journal and daemon log
```

You can also press `Super + Ctrl + Shift + M` anytime in Hyprland to run `sysmenu restart --notify`.

## Usage

Run directly from GitHub (`Fenringo/t480trixie-hyprland`, branch `development`) without cloning:

```bash
curl -fsSL https://raw.githubusercontent.com/Fenringo/t480trixie-hyprland/development/install.sh | bash
```

Or download and run interactively (prompts for Waybar style `rounded`/`flush`, outer border, system menu style `glass`/`tinted`/`solid`/`original`, greeter, firewall, and Plymouth splash):

```bash
curl -fsSLO https://raw.githubusercontent.com/Fenringo/t480trixie-hyprland/development/install.sh
bash install.sh
```

Update or install only specific sections or individual components anytime:

```bash
bash install.sh --select
bash install.sh --only waybar
bash install.sh --only waybar,sysmenu,mako
bash install.sh --skip greeter,system
bash install.sh --list
```

Override repository, branch, or optional subdirectory:

```bash
bash install.sh --repo Fenringo/t480trixie-hyprland --branch development --remote
```

When run inside a local `git clone` containing `lib/`, `config/`, and `bin/`, `install.sh` automatically copies local files so you can test edits offline before pushing. Pass `--remote` (or `RICE_REMOTE=1`) to force fetching from GitHub instead.
