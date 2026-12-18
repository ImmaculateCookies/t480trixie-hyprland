# Maintainer's Component Handbook

A plain-language reference explaining **every component** in this codebase, what files it owns, how it talks to the rest of the desktop, and where to edit or debug it.

> **New Feature Target:** To avoid maintaining every style permutation up front, new features are implemented and verified **only for `WAYBAR_STYLE=flush` + `WAYBAR_BORDER=1` (on) + `MENU_STYLE=solid` first** (existing `rounded`, border-off, `glass`, `tinted`, and `original` styles remain intact unless explicitly requested).
>
> **System Boundary:** Alongside the core desktop shell (Hyprland, Waybar, `sysmenu`, `mako` auto-notifications, `kitty`, boot/greeter), the **in-scope system** now explicitly includes **Thunar (file manager)**, **Firefox ESR**, **interactive app-triggered popups & separate dialogs** (GTK/Qt styling for menus/popovers + Hyprland centering strictly for separate dialog windows such as file choosers/confirmations/tools while leaving anchored in-app menus untouched; tested with Brave + Firefox ESR and intentionally left as-is unless specific app issues appear), and the **OpenSnitch prompt popup** (a sudden/automatic popup alongside `mako`). Other third-party apps stay dark-theme-only.

---

## Quick Map

| Layer | Component | Main Files |
| --- | --- | --- |
| Installer | Entry point, shared helpers & section scripts | `install.sh`, `lib/common.sh`, `modules/01–07*.sh` |
| Compositor | Hyprland Lua config, idle, lock screen & XDG portal prefs | `config/hypr/{hyprland.lua,hypridle.conf,hyprlock.conf}`, `config/xdg-desktop-portal/hyprland-portals.conf` |
| System Menus | Unified GTK4 daemon + coordinator + overlays | `bin/sysmenu-daemon` |
| Menu Control | Controller, systemd watchdog & client shims | `bin/sysmenu`, `config/systemd/user/sysmenu.service`, `bin/{clipboard,power-menu,keybinds,alttab,screenshot}` |
| Status Bar | Floating Waybar + `...` expandable tray drawer + `i` health alert | `config/waybar/{rounded,flush}/*`, `config/waybar/tray-popup.css`, `bin/{tray-drawer-toggle,waybar-open,rice-tray-start,rice-health,rice-health-ui}` |
| Alerts & Media | Notifications, volume/brightness OSD, battery, recording | `config/mako/config`, `bin/{osd,battery-notify,rec-toggle}` |
| Term & Files | Translucent terminal, Thunar Open Terminal Here & dmenu fallback | `config/kitty/kitty.conf`, `config/Thunar/uca.xml`, `config/xfce4/helpers.rc`, `config/fuzzel/fuzzel.ini` |
| Boot & Login | Plymouth Takkun splash & unified Mocha login card | `bin/apply-bootsplash`, `bin/apply-greeter`, `config/greetd/*` |
| Security | Inbound (`ufw`/`gufw`) & outbound (`OpenSnitch`) firewalls | `bin/apply-firewall` |
| Look & Apps | GTK/Qt theming & AppImage desktop sync | `config/{gtk,qt5ct,qt6ct}/*`, `bin/{apply-theme,sync-appimages}` |

---

## 1. Modular Installer & Shared Helpers

- **Files:** `install.sh`, `lib/common.sh`, `modules/01-hyprland.sh` through `modules/07-system.sh`
- **What it does:** Replaces the older single-file `rice-setup-custom.sh` script. Instead of keeping thousands of lines of embedded config heredocs inside one script, each config and binary lives as a real file in `config/` or `bin/` and is installed section by section.
- **How it works:**
  1. `install.sh` parses flags (`--only`, `--skip`, `--select`, `--list`, `--remote`, `--repo`, `--branch`, `--subdir`), detects whether it is running inside a local clone (`RICE_LOCAL_DIR`) or remotely from GitHub (`Fenringo/t480trixie-hyprland`, branch `development`), and prompts only when needed (`WAYBAR_STYLE`, `WAYBAR_BORDER`, `MENU_STYLE`).
  2. `lib/common.sh` provides `fetch_repo_file`, `install_cfg`, `install_bin`, `run_component` (for single-component installs like `sysmenu`, `mako`, `kitty`, `thunar`, `fuzzel`, `gtk`, `qt`, `bootsplash`, `firewall`, `sync-appimages`), and automatic timestamped `.bak-<epoch>` backups before replacing any existing file.
  3. Each `modules/0N-*.sh` script installs only its own configs/scripts and hot-reloads that subsystem if Hyprland is currently running.
- **How to change/debug:** Run `bash install.sh --select` for an interactive picker, `bash install.sh --only <section_or_component>` (for example `waybar,sysmenu` or `mako`), or `bash install.sh --skip greeter,system` to skip root/boot steps.

---

## 2. Hyprland Compositor, Idle & Lock Screen

- **Files:** `config/hypr/hyprland.lua`, `config/hypr/hypridle.conf`, `config/hypr/hyprlock.conf`, `config/xdg-desktop-portal/hyprland-portals.conf`
- **What it does:** Controls window tiling (`dwindle`), monitor scaling (`1.25` default for T480 1080p), Catppuccin Mocha active/inactive borders, window blur/rounding, keybinds, startup services, idle dimming/locking, and the lock screen.
- **Important details:**
  - Uses **Hyprland 0.55 native Lua syntax** (`hl.config`, `hl.bind`, `hl.dsp.*`, `hl.define_submap`), not legacy `hyprland.conf` syntax.
  - External commands calling `hyprctl dispatch` must also pass Lua dispatchers, e.g., `hyprctl dispatch 'hl.dsp.submap("reset")'`.
  - Sets `no_anim = true` layer rules for all `sysmenu-*` namespaces (including `sysmenu-backdrop`), `waybar`, and `selection` (`slurp`) so menus open instantly without compositor fade lag. Enables Kawase `blur = true` (`size = 5`, `passes = 2`, `ignore_alpha = 0.45`) exclusively on the 6 visible card panels (`power`, `launcher`, `clipboard`, `keybinds`, `screenshot`, `alttab`) when `MENU_STYLE` is `glass` or `tinted` (stripped for `solid` and `original`) so borderless cards render with clean backdrop blur while `sysmenu-backdrop` (`TOP` layer dim) and `sysmenu-tray-backdrop` remain unblurred for Intel UHD 620 frame-rate headroom.
  - Separates interactive popups cleanly across static `hl.window_rule` and `hl.on("window.open" | "window.title" | "window.destroy")` Lua hooks: (1) anchored in-app menus/popovers/bubbles (`xdg-tag-inapp-popups-float` for `popup|menu|popover|bubble|tooltip`, `Extension: .*`, and untitled/generic-title browser child windows via `browser-untitled-popups-float` + `has_existing_pid_window`) **float in place (`center = false`, natural size)** so `dwindle` never tiles Brave's 3-bar menu oversized on the side, while automatically un-floating `Ctrl+N` browser windows once their document tab title appears; and (2) genuine **separate dialog windows** (`modal = true`, `xdg-tag-dialogs-center`, `xdg-desktop-portal*`, `hyprland-share-picker`, polkit/`pinentry`/`gcr-prompter`/`zenity`/`yad`, explicit Save/Open/Select/Print/Password/Confirm separate dialogs, plus `Brave`/`Chromium`/`Firefox`/`Thunar`/`file-roller`/`gufw`/`nm-connection-editor`/`pavucontrol`/`blueman-manager`/`qt5ct`/`qt6ct`) float, clamp `<= 1080x740`, and center; file open/save dialogs (`xdg-desktop-portal-gtk` and `Save File`/`Open File`-style titles, via `file-dialogs-*-compact` rules placed after the generic ones) are instead sized to a compact `720x480` card. Alert words such as `Error`/`Warning`/`Replace` only mark a late-title popup when they are the **whole** title, so files like `Error log.txt` stay tiled. **Testing note:** Verified primarily against **Brave** and **Firefox ESR**; other third-party apps are not yet exhaustively tested, so rules are intentionally kept **as-is** unless specific popup issues arise. Exports `XDG_CURRENT_DESKTOP=Hyprland`, `MOZ_ENABLE_WAYLAND=1`, `QT_QPA_PLATFORM=wayland;xcb`, `ELECTRON_OZONE_PLATFORM_HINT=auto`, `xwayland = { force_zero_scaling = true }`, and installs `hyprland-portals.conf` (`FileChooser=gtk`). Places `opensnitch-prompt` *after* all generic dialog rules with explicit `center = false` so it stays parked top-right under Waybar (`y = 52` for rounded, patched to `46` for flush).
  - `hypridle.conf` locks at `300s`, turns off eDP DPMS at `330s`, and suspends at `900s`.
  - `hyprlock.conf` blurs a live desktop screenshot with Mauve date text and a centered password pill.

---

## 3. Unified System Menus Daemon (`sysmenu-daemon`)

- **File:** `bin/sysmenu-daemon` (Python 3 + GTK4 + `gtk4-layer-shell`)
- **Why it exists:** Spawning separate GTK windows or shell scripts per menu creates launch latency. Keeping all overlays pre-built in one hidden process uses **0% idle CPU**, shares one icon/app cache, and renders any menu within milliseconds.
- **Performance architecture (Intel UHD 620 / `1.25x` HiDPI):** Visible modal panels (`LauncherPanel`, `ClipboardPanel`, `KeybindsPanel`, `ScreenshotPanel`, `PowerPanel`) run as **compact centered `OVERLAY` windows** (`set_resizable(False)`, no full-screen anchors) layered above a separate unblurred **`MenuBackdropPanel`** (`TOP` layer, `sysmenu-backdrop`, `0.22` dim), keeping GPU Kawase blur swapchains ~8x smaller than full-screen surfaces. Zero CSS `transition:` animations or GSK Gaussian `box-shadow` spreads are used, a single scroll-debounced `EventControllerMotion` on `ScrolledWindow` drives pointer hover selection cleanly (`KeybindsPanel` skips pointer selection mutation), `LauncherPanel` caches pooled row widgets (`invalidate_cache()` on refresh), `ClipboardPanel` fingerprints `cliphist` history and caps preview text to 220 chars, and `KeybindsPanel` prebuilds all 50 rows once and toggles row visibility.
- **Internal pieces inside `sysmenu-daemon`:**
  - **`SysMenuCoordinator`:** Owns the GTK `Application`, registers its Catppuccin Mocha CSS provider at `STYLE_PROVIDER_PRIORITY_USER + 1` (preventing `~/.config/gtk-4.0/gtk.css` overrides) from `~/.config/sysmenu/style` (`glass` default: clear borderless `0.52–0.55` alpha + blur; `tinted`: half-clear `0.78–0.82` borderless tint + blur; `solid`: full 100% opaque `#181825` cards with zero blur and zero outer border; `original`: classic `2px` `#cba6f7` bordered `#181825` solid cards; live-switchable via `sysmenu style`), manages **`MenuBackdropPanel`** + **mutual exclusion** (opening one panel hides any other active panel), wraps panel callbacks in `safe_call` (auto-hides and resets Hyprland's submap if anything errors), and runs two background listeners:
    1. A non-blocking **FIFO reader thread** on `$XDG_RUNTIME_DIR/sysmenu.fifo` dispatching commands onto the GLib main loop.
    2. A **Hyprland `.socket2.sock` event listener** that auto-closes the Waybar tray drawer when you switch workspaces or focus another window.
  - **`DesktopCache`:** Scans `.desktop` files once at startup (and refreshes asynchronously when directory mtimes change or on `sysmenu reload-apps`), powering both the App Launcher and Alt+Tab window icons.
  - **`MenuBackdropPanel` (`sysmenu-backdrop`):** Multi-monitor unblurred `TOP`-layer dim scrim (`0.22` in `glass`, `0.28` in `tinted`, `0.36` in `solid`/`original`) shown behind active modal cards so click-outside dismissal works across the whole screen without forcing full-screen Kawase blur passes.
  - **`LauncherPanel` (`Super + D`):** Searchable application launcher (`_SearchPanelBase`) using an icon-aligned mauve `>` prompt (`Apps...`, zero input border/fill across all `GtkEntry`/`GtkText` states) with top-right item/match count (`X apps` / `X matches`), single-line `[icon] [App Name]` rows with cached row pooling, fuzzy scoring, keyboard navigation (`Up`/`Down`/`Ctrl+N/P`/`Tab`/`Enter`/`Esc`), and plain muted `tty` tags for terminal apps.
  - **`ClipboardPanel` (`Super + V`):** Minimal searchable `cliphist` picker (`_SearchPanelBase`) with an icon-aligned `>` prompt (`Clipboard...`, no title header or footer bar) and top-right `X entries` / `X matches` counter, history-fingerprint caching, 220-char single-line previews (no row `#id` numbers or pill borders), scroll preservation across single deletes, `Enter`/click to copy via `cliphist decode | wl-copy`, `Ctrl+Del` / row trash button to delete entries, and `Ctrl+Shift+Del` to wipe history.
  - **`KeybindsPanel` (`Super + /`, `?`, `F1`):** Searchable cheatsheet (`>` prompt, `Keybinds...` + top-right `50 binds` / `X / 50 binds` count) prebuilding all 50 `KEYBINDS` entries once with plain color-coded category labels, shortcut, and action columns via instant row-visibility filtering. Passing `--print-keybinds` prints the exact list to stdout without starting GTK (used by `bin/keybinds --print`).
  - **`ScreenshotPanel` (`Super + S`):** Centered 7-action screenshot menu with a flush-aligned `Screenshot` header, single-line `[icon] [action] [key]` rows (no descriptions, keycap boxes, or footer), and single-key shortcuts (`f`, `c`, `r`, `s`, `w`, `3`, `5`). Spawns detached `bin/screenshot` workers after hiding so the menu itself never appears in captures.
  - **`PowerPanel` (`Super + X`):** 5-tile horizontal dock (`Lock`, `Suspend`, `Log out`, `Reboot`, `Shut down`) with single-key triggers and an inline confirmation view for `Reboot` and `Shut down`. Hides instantly (avoiding alpha-threshold blur pop-off), and on `Log out` shuts down FIFO/session files and calls `app.quit()` (`0` exit) while spawning `hyprctl dispatch 'hl.dsp.exit()'` detached so `systemd --user` never trips `StartLimitBurst`.
  - **`AltTabPanel` (`Alt + Tab`):** MRU window switcher queried from `hyprctl clients -j` (ordered by `focusHistoryID`), using Hyprland's `alttab` submap so quick taps swap immediately without flicker (160ms popup delay) and releasing `Alt` commits focus + resets the submap.
  - **`TrayBackdropPanel` (`...` click):** Invisible (`0.01` alpha) fullscreen `TOP`-layer window spawned across active monitors whenever Waybar's tray drawer opens. Because it sits behind the `OVERLAY`-layer tray popup, clicking **anywhere** outside the tray icons (or pressing `Esc`) dismisses the drawer cleanly with no close (`X`) button needed.

---

## 4. Menu Controller, Watchdog & Client Shims

- **Files:** `bin/sysmenu`, `config/systemd/user/sysmenu.service`, `bin/{clipboard,power-menu,keybinds,alttab,screenshot}`
- **What it does:** Keeps `sysmenu-daemon` fast to trigger and easy to reset without touching open user windows.
- **How the pieces fit together:**
  - **Client shims & `tray-drawer-toggle`** validate the `flock` lock, FIFO, and `$XDG_RUNTIME_DIR/sysmenu.session` (`WAYLAND_DISPLAY` + `HYPRLAND_INSTANCE_SIGNATURE`) before writing `1` line (`<panel> <action>\n`) in ~1 ms (`bin/clipboard` also keeps `cliphist | fuzzel --dmenu` as a safety fallback). If the daemon is stopped or belongs to a previous compositor session, they invoke `sysmenu start` (serialized via `sysmenu-start.lock`) and retry once ready.
  - **`bin/sysmenu`** is the management CLI (`status`, `style [glass|tinted|solid|original]`, `start`, `stop`, `restart`, `restart-ui`, `reload-apps`, `logs`, `close`). `sysmenu style` switches `~/.config/sysmenu/style`, syncs the 6 `sysmenu-*` blur rules in `hyprland.lua` (`glass` and `tinted` enable compositor blur; `solid` and `original` strip it) + `hyprctl reload`, and hot-reloads the CSS in `sysmenu-daemon` without disturbing open windows (also invoked automatically during `modules/05-scripts.sh` and `--only sysmenu`). `start_daemon_only()` verifies `sysmenu.session`, cleans stale runtimes, runs `systemctl --user reset-failed` + `restart` + `wait_for_fifo` (falling back cleanly to `sysmenu watchdog` if `systemd` fails), and `sysmenu restart` (**`Super + Ctrl + Shift + M`**) resets Hyprland's submap and restarts `sysmenu-daemon`, `mako`, and `tray-popup` together cleanly without disturbing open apps.
  - **`sysmenu.service`** includes a live Wayland socket `ExecCondition=` so `systemd --user` never spins against `StartLimitBurst=5` while sitting at `greetd` after logout, and `sysmenu-daemon`'s `.socket2.sock` watcher + `wayland_socket_alive()` probe perform a clean `0`-code exit whenever the compositor exits.
  - **`bin/screenshot`** also handles all direct capture modes (`full`, `full-copy`, `region`, `region-copy`, `window`, `delay <secs>`) via `grim`, `slurp`, `jq`, `wl-copy`, and `notify-send`.

---

## 5. Waybar & Expandable Tray Drawer

- **Files:** `config/waybar/{rounded,flush}/config.jsonc`, `config/waybar/{rounded,flush}/style.css`, `config/waybar/{rounded,flush}/tray-popup.jsonc`, `config/waybar/tray-popup.css`, `bin/{tray-drawer-toggle,waybar-open,rice-tray-start,rice-health,rice-health-ui}`
- **What it does:** Renders a single top status bar with minimal visual clutter while still keeping background tray icons accessible and surfacing silent desktop/config/tray failures.
- **How it works:**
  - **Main bar (`rounded` default, or `flush`):** Shows workspaces (`1 2 ...`) + active window title on the left, clock centered, and text readouts (`VOL`, `LUX`, `WIFI`, `CPU`, `RAM`, `B0`, `B1`, `...`) on the right. Clicking `WIFI` opens `nm-connection-editor` (no separate `nm-applet` needed).
  - **Tray drawer (`tray-popup.jsonc`):** Runs as a second hidden Waybar instance (`start_hidden: true`) holding `udiskie`, `blueman-applet`, and `opensnitch-ui`, launched cleanly during `sysmenu start` ahead of blocking on `sysmenu-daemon`.
  - **Ordered tray startup (`bin/rice-tray-start`):** Waits for `dbus-update-activation-environment`, `org.kde.StatusNotifierWatcher`, and activating `bluetooth.service` before starting `blueman-applet`, `udiskie --tray`, and `opensnitch-ui` once (no restart loops that hide crashes), logging stdout/stderr and exit codes to `$XDG_RUNTIME_DIR/rice-logs/`.
  - **Project-scoped `i` health indicator (`custom/tray-health`, `bin/rice-health`, `bin/rice-health-ui`):** Completely hidden (zero-width) when healthy; appears next to `...` only when an active probe catches an error/warning scoped to project configs (`hyprland.lua`, Waybar JSONC, `sysmenu/style`, `qt6ct`), custom daemons (`sysmenu-daemon`, `mako`, `battery-notify`, `cliphist`), or silent tray failures (e.g. `blueman-applet` exited or running without registering in `RegisteredStatusNotifierItems`). Clicking `i` opens the standalone Catppuccin Mocha GTK4 diagnostics & scoped-logs viewer (`rice-health-ui`).
  - **Toggle flow (`bin/tray-drawer-toggle`):** Clicking `...` updates `$XDG_RUNTIME_DIR/waybar-tray-open`, sends `SIGUSR1` to toggle visibility of the `tray-popup` Waybar, asks `sysmenu-daemon` to show/hide `TrayBackdropPanel`, and signals `SIGRTMIN+9` so the `...` button updates its highlight state.

---

## 6. Notifications, Hardware OSD, Battery Monitor & Recording

- **Files:** `config/mako/config`, `bin/osd`, `bin/battery-notify`, `bin/rec-toggle`
- **What each does:**
  - **`mako` (separate from `sysmenu-daemon`):** Runs as its own lightweight Catppuccin Mocha notification & progress-bar OSD daemon (`border-radius=10`, mauve `#cba6f7` border, `default-timeout=5000`). `sysmenu-daemon` does **not** render notifications—desktop binds `Super + N` / `Super + Shift + N` talk directly to `makoctl dismiss` / `makoctl restore`, while `bin/sysmenu` (`start`, `restart`, `status`) starts, resets, and monitors `mako` alongside the GTK4 daemon.
  - **`bin/osd`:** Triggered by ThinkPad volume, mute, mic-mute, and brightness keys. Adjusts PipeWire (`wpctl`) or `brightnessctl` and posts a synchronous `notify-send` bar (`x-canonical-private-synchronous:osd`) so rapid taps replace the same popup smoothly.
  - **`bin/battery-notify`:** Single-instance `flock` loop checking `/sys/class/power_supply/BAT*` every 60s. Averages `BAT0` and `BAT1` on the T480 and notifies once at `<= 15%` and critically at `<= 5%` when discharging.
  - **`bin/rec-toggle`:** Toggles `wf-recorder` (`Super + Shift + R` for `slurp` region, `Super + Ctrl + R` for full screen), saving timestamped MP4 files into `~/Videos`.

---

## 7. Terminal (`kitty`), Thunar Custom Actions & Fallback Picker (`fuzzel`)

- **Files:** `config/kitty/kitty.conf`, `config/Thunar/uca.xml`, `config/xfce4/helpers.rc`, `config/fuzzel/fuzzel.ini`
- **What it does:**
  - **`kitty`:** Configured with `JetBrains Mono` (`11.5pt`), `background_opacity 0.92`, zero close confirmation, and full Catppuccin Mocha 16-color palette.
  - **Thunar (`uca.xml` + `helpers.rc`):** Adds the **Open Terminal Here** context-menu action on folders and directory backgrounds (`kitty --directory` with `$HOME` fallback when `%f` is absent) and registers `TerminalEmulator=kitty` (`TerminalEmulatorDismissed=true`) for XFCE/`exo-open` helpers.
  - **`fuzzel`:** Styled in Catppuccin Mocha and kept purely as an optional emergency dmenu fallback (`bin/clipboard` only invokes `cliphist list | fuzzel --dmenu` if `sysmenu-daemon` fails to start). All 7 main desktop menus—including `Super + V` clipboard history—run natively inside `sysmenu-daemon`.

---

## 8. Boot Splash & Graphical Login

- **Files:** `bin/apply-bootsplash`, `bin/apply-greeter`, `config/greetd/{config.toml,environments,t480-greeter,greeter.css,gtkgreet.css,launch-cage,launch-greeter}`
- **What each does:**
  - **`bin/apply-bootsplash`:** Opt-in script generating a pure-Python stdlib Catppuccin Mocha Plymouth theme (`STYLE=ring|dots|bar`, `BG=crust|mocha|black|wallpaper`, `LOGO=takkun|emblem|none|custom`) with the loader (ring/dots/bar) and LUKS prompt placed 75% down the screen beneath the logo (ring ~46px wide), LUKS passphrase dots, ACPI BGRT fade support, `ShowDelay=0`, quiet GRUB options, and deadlock-free `plymouth-quit-wait` / `greetd` systemd drop-ins. Reversible anytime with `apply-bootsplash --uninstall`.
  - **`bin/apply-greeter` & `config/greetd/*`:** Installs **`t480-greeter`** (a lightweight Python 3 + GTK4 `greetd-ipc` frontend) inside `cage` into `/etc/greetd/`. Unlike upstream `gtkgreet`—which splits `User` and `Password` across two sequential prompts—`t480-greeter` renders the clock, `User` (pre-filled from `/etc/greetd/default-user` or `/etc/passwd`), `Password`, `Session`, `Cancel`, and `Log in` in one centered, 1080p-scaled card without bottom caption text. Because `cage` has no compositor blur shader and GTK 4.18 lacks CSS `backdrop-filter`, `t480-greeter` uses `FrostedCardGlass` (`Gsk` `push_blur(24.0)` + rounded `push_rounded_clip` over the loaded wallpaper texture, with zero CSS transitions/shadows) for both `MENU_STYLE=glass` (`0.52` card) and `MENU_STYLE=tinted` (`0.82` card via `TINTED_CSS_OVERRIDES`), while honoring `MENU_STYLE=solid` (full opaque `#181825` borderless card, no `FrostedCardGlass`) and `MENU_STYLE=original` (`#181825` + `2px` `#cba6f7` bordered card) via `/etc/greetd/style`. `apply-greeter` copies `~/Pictures/wall.*`, patches the fallback `gtkgreet.css` `box#body` to match, validates Python + GTK4/GTK3 CSS, and keeps `modules/07-system.sh` normalized against `/etc/greetd/{style,gtkgreet.css}` diffs on re-runs.

---

## 9. Firewall Stack (`ufw` / `gufw` + `OpenSnitch`)

- **File:** `bin/apply-firewall`
- **What it does:** Sets up both inbound and outbound firewalls tuned for Debian 13 + Wayland:
  - **`ufw` + `gufw-wayland`:** Enables `ufw` (`deny incoming`, `allow outgoing`) and generates `~/.local/bin/gufw-wayland` + a user `.desktop` override so launching **Firewall Configuration** from `Super + D` preserves Wayland/polkit variables (with automatic scoped XWayland retry if GTK3 WebKit fails under Wayland).
  - **`OpenSnitch`:** Seeds `allow-system-essentials.json` (NetworkManager, `systemd-resolved`, `apt`), forces `ProcMonitorMethod = "proc"` in `/etc/opensnitchd/default-config.json` (avoiding kernel 6.12 eBPF verifier rejections), aligns `settings.conf` combo-box indexes safely, and applies `QT_QPA_PLATFORMTHEME=qt5ct` so outbound prompts match Catppuccin Mocha and float top-right under Waybar.

---

## 10. Desktop Theming & AppImage Sync

- **Files:** `config/gtk/{settings.ini,gtk-3.0.css,gtk-4.0.css}`, `config/qt5ct/*`, `config/qt6ct/*`, `bin/apply-theme`, `bin/sync-appimages`
- **What each does:**
  - **`apply-theme` & `config/{gtk,qt5ct,qt6ct}`:** Enforces `Adwaita-dark`, `Papirus-Dark` icons, and `Adwaita` 24px cursor across GTK3, GTK4, `gsettings`, Qt5 (`qt5ct` for OpenSnitch), and Qt6 (`qt6ct`), configures Chromium-family browsers (`brave-browser`, `chromium`, `google-chrome`, `vivaldi`, `microsoft-edge`, `opera`) with native Wayland + `--disable-features=WaylandPerSurfaceScale` (via `*-flags.conf`, `~/.local/share/applications/*.desktop` overrides, and `~/.local/bin` wrappers, skipping redundant rewrites and `update-desktop-database` when unchanged), and installs minimal Catppuccin Mocha `gtk.css` rules into `~/.config/gtk-3.0/` and `~/.config/gtk-4.0/` so context menus, popovers, dropdowns, tooltips, `Thunar` (location/address bar, legible `#3c3857` selections, translucent mauve drag rubberband), GTK3/GTK4 file choosers (`#181825` directory-card `pathbar`/`#pathbarbox`, borderless `#11111b` filename input, dimmed lower-value button/selection hover highlights), checks/switches/tabs, and dialogs use `#181825`/`#1e1e2e` surfaces and `#cba6f7` accents instead of stock gray Adwaita. Header-bar file dialogs get a borderless filename field via `dialog headerbar entry`; message dialogs (e.g. Thunar's delete confirmation) are one flat surface with spaced buttons and a mauve focus edge instead of the dotted ring. Accent buttons style the button only, never its label. Colors stay plain hex (no `@name` references) so editors' CSS checkers keep working. GTK reads `gtk.css` only at startup, so the installer also runs `systemctl --user try-restart xdg-desktop-portal-gtk`; reopen the browser to see changes.
  - **`sync-appimages` (`bin/sync-appimages`):** Watches `~/Applications/*.appimage`, verifies ELF and Type 2 AppImage magic bytes, extracts `.desktop` metadata and `.DirIcon` SVG/PNG assets, writes entries under `~/.local/share/applications/`, removes stale entries for deleted files, updates the desktop database, and sends a `notify-send` alert so AppImages appear in `Super + D`.
