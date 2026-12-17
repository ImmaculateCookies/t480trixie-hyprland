# Changelog & Maintainer History

A structured log of what was added, changed, removed, and fixed across the **ThinkPad T480 — Debian 13 & Hyprland** codebase.

> **Before editing any code:** Read [`GUARDRAILS.md`](./GUARDRAILS.md) for the non-negotiable architectural rules and the running **Mistake Log** (append new lessons there so future AI sessions do not repeat mistakes).

---

## [2026-12-15] — Confirmation Pop-up Styling

### Changed
- **`config/gtk/gtk-3.0.css`:** Message dialogs (such as Thunar's delete confirmation) use one flat surface, spaced buttons, and a mauve focus edge instead of the dotted ring.

---

## [2026-12-14] — GTK Stylesheet Cleanup (no visual change)

### Changed
- **`config/gtk/gtk-3.0.css`, `gtk-4.0.css`:** Overridden declarations removed and later add-on blocks folded into their original rules where the cascade is unaffected.

---

## [2026-12-14] — Boot Splash Loader Position

### Changed
- **`bin/apply-bootsplash`:** With a logo shown, the loader (ring, dots, or bar) and LUKS prompt sit 75% down the screen instead of just under the logo. The ring is about 35% larger.

---

## [2026-12-14] — Compact, Flat File Dialogs

### Changed
- **`config/hypr/hyprland.lua`:** File open/save dialogs now open centered at `720x480`.
- **`config/gtk/gtk-3.0.css`, `gtk-4.0.css`:** Darker accent hover/pressed shades; flat GTK3 folder bar and name row; no boxed frames.

### Fixed
- Border around the `Name` field in header-bar file dialogs.
- Bright rectangle behind `Save` text on hover; GTK CSS updates not reaching a running file chooser portal.

---

## [2026-12-14] — Popup Catcher False Positives

### Fixed
- **`config/hypr/hyprland.lua`:** Alert words (`Error`, `Warning`, `Replace`, etc.) now count as a dialog only when they are the whole window title, so ordinary windows whose titles start with them stay tiled.

---

## [2026-12-13] — Flat Repo/Zip Root, Thunar GTK3 Polish, Save Button Shadow & Brave Menu Scaling

### Changed
- **Repository & `.zip` structure:** Removed the redundant `t480trixie-hyprland-modularbestsave/` subfolder and duplicate root `sync-appimages` script—moving `install.sh`, `lib/`, `modules/`, `config/`, `bin/`, `COMPONENTS.md`, and `MODULAR_STRUCTURE.md` directly to repository root alongside `screenshots/` and all documentation so both `.zip` downloads extract cleanly into one flat root layout without split folders.

### Fixed
- **`config/gtk/gtk-3.0.css` (`Thunar` minimal Catppuccin Mocha polish):**
  - Styled `window.thunar toolbar#location-toolbar`, `window.thunar toolbar button`, `window.thunar entry`, `window.thunar .path-bar` / `button.path-bar-button`, folder `notebook` tabs, list `treeview.view header button`, and minimal pill scrollbars so the location/address bar is solid Crust/Mantle (`#11111b`/`#181825`) instead of gray Adwaita-dark.
  - Aligned `@theme_selected_bg_color` (`#3c3857`) and `@theme_selected_fg_color` (`#cdd6f4`) with `.view:selected` / `entry selection` rules so selected items and text keep sharp readability instead of washing out.
  - Added full-specificity `.rubberband` / `rubberband` overrides with `background-image: none` for `window.thunar .standard-view .view` and `iconview` so mouse-drag multi-selection draws a translucent Mauve outline (`rgba(203, 166, 247, 0.16)` + `1px solid #cba6f7`) instead of a solid black box.
- **`config/gtk/gtk-3.0.css` & `config/gtk/gtk-4.0.css` (Brave `Save` button):** Stripped Adwaita-dark's `text-shadow` / `-gtk-icon-shadow` and softened `.suggested-action` / `.destructive-action` weight to `600` across dialogs and `filechooser` windows so `Save` button text renders crisp single-weight `#11111b` on `#cba6f7`.
- **`bin/apply-theme` (Brave 3-bar popup scaling & startup stall fix):** Upgraded Chromium/Brave Wayland overrides (`*-flags.conf`, `~/.config/BraveSoftware/Brave-Browser/brave-flags.conf`, `~/.local/share/applications/*.desktop`, and `~/.local/bin/*` wrappers) to launch with `--ozone-platform=wayland --disable-features=WaylandPerSurfaceScale` when Wayland is active, with atomic writes, CRLF normalization, broken-symlink safety, guarded empty wrapper arrays, and a direct non-blocking FIFO+lock+session check instead of stalling `reload-apps` during installer runs or login.
- **`config/gtk/gtk-4.0.css`, `bin/apply-greeter`, `bin/sysmenu`, `bin/sync-appimages`, `bin/tray-drawer-toggle`, `bin/rec-toggle`, & `install.sh` (Crash & `pipefail` audit fixes):** Removed invalid GTK4 `-gtk-icon-shadow: none;` properties from `gtk-4.0.css` (`text-shadow: none;` preserved); fixed `fc-list | grep -qi` `SIGPIPE` (`141`) false failure under `set -euo pipefail` in `bin/apply-greeter`; added `sysmenu reload-apps --if-running` (used by `bin/sync-appimages` so it never spawns `sysmenu-daemon` unexpectedly); guarded `| head -n1` pipelines and `pkill`/`notify-send` in `sysmenu`, `tray-drawer-toggle`, and `rec-toggle`; and guarded `_parts` empty-array expansions in `install.sh` `--only`/`--skip` parsing.

---

## [2026-12-12] — Narrow Popup Centering & Float Anchored In-App Menus in Place

### Fixed
- **`bin/apply-theme`, `modules/{01-hyprland,05-scripts,06-theming}.sh`, `lib/common.sh`:** Fixed Brave's 3-bar menu rendering oversized while keeping crisp non-pixelated text on the 12-inch 1080p `@ 1.25x` screen: `ELECTRON_OZONE_PLATFORM_HINT=auto` does not apply to Chromium browsers, so Brave remained on XWayland where `xwayland.force_zero_scaling = true` kept the main window crisp at `1.0x` while double-scaling X11 popup menus. `apply-theme` now enables `--ozone-platform-hint=auto` for Chromium-family browsers (`brave-browser`, `chromium`, `google-chrome`, `vivaldi`, `microsoft-edge`, `opera`) via `*-flags.conf`, `~/.local/share/applications/*.desktop` overrides, and `~/.local/bin` wrappers so Brave runs natively on Wayland with proportional `1.25x` `xdg_popup` menus matching Firefox ESR.
- **`config/hypr/hyprland.lua`:** Split interactive popup handling cleanly so anchored in-app menus (such as Brave's 3-bar hamburger menu and toolbar extension bubbles) neither jump to the center nor get tiled oversized by `dwindle`:
  - Removed the `floating-popups-center` (`match = { float = true }, center = true`) catch-all rule, removed `[Pp]opup` / `[Ss]ettings` / `[Pp]references` from centering rules, and moved `xdg_tag` `popup|menu|popover|bubble|tooltip` (`xdg-tag-inapp-popups-float`), `Extension: .*` (`chromium-extension-popups-float`), and untitled/generic-title browser popups (`browser-untitled-popups-float` + `has_existing_pid_window` Lua guard) into **`float = true, center = false`** rules with no resize—keeping anchored menus on the side at natural size while automatically un-floating real `Ctrl+N` browser windows once `window.title` updates to a document tab.
  - Preserved floating, `<= 1080x740` dimension clamping (`1000x680` dynamic clamp), and screen centering strictly for genuine separate dialog windows (`modal = true`, `xdg-tag-dialogs-center`, `xdg-desktop-portal*`, `hyprland-share-picker`, polkit/`pinentry`/`gcr-prompter`/`zenity`/`yad`, explicit separate dialogs like `Save File`/`Open File`/`Clear browsing data`/auth/confirm prompts, and late-title separate dialogs via `hl.on("window.open" | "window.title")`) alongside top-right `opensnitch-prompt` (`center = false`).

### Docs (`GUARDRAILS.md`, `COMPONENTS.md`, `Debian_13_and_Hyprland_on_ThinkPad_T480.md`)
- Documented the **separate dialog window (float + clamp + center) vs anchored in-app popup (float in place, `center = false`)** split in `GUARDRAILS.md` (with Mistake Log guidance warning against both blanket centering and leaving browser menus un-floated/tiled).
- Recorded current hardware test coverage and **leave-as-is policy**: verified primarily with **Brave** (plus **Firefox ESR**, where both separate-window popups and the anchored 3-bar menu worked cleanly); broader third-party app popup behavior remains untested and the current rules are kept as-is until specific popup issues appear.

---

## [2026-12-11] — New Feature Scope (`flush` + Border `on` + `solid` First) & Expanded System Boundary

### Changed (Docs)
- **Maintainer & AI style target (`GUARDRAILS.md`, `README.md`, `COMPONENTS.md`, `Debian_13_and_Hyprland_on_ThinkPad_T480.md`):** Documented that upcoming features target only the active **`flush` Waybar + outer border `on` + `solid` menu/login** profile (`WAYBAR_STYLE=flush`, `WAYBAR_BORDER=1`, `MENU_STYLE=solid`) first to keep maintenance focused while preserving existing style options.
- **Expanded system styling boundary (`GUARDRAILS.md`, `COMPONENTS.md`):** Formally added **File manager (`Thunar`)**, **Firefox (`firefox-esr`)**, **interactive popups triggered after app actions** (user-invoked dialogs/pickers/context menus—distinct from sudden popups), and the **OpenSnitch prompt popup** (`opensnitch-ui`, classified as a sudden/automatic popup alongside `mako`) to the in-scope customizable system; other external apps remain dark-theme-only.

### Fixed
- **Interactive app popup detection, centering & styling (`config/hypr/hyprland.lua`, `config/xdg-desktop-portal/hyprland-portals.conf`, `config/gtk/gtk-{3.0,4.0}.css`, `bin/sysmenu-daemon`, `config/greetd/t480-greeter`, `modules/{01-hyprland,06-theming}.sh`, `lib/common.sh`):**
  - Enabled `XDG_CURRENT_DESKTOP=Hyprland`, `XDG_SESSION_TYPE=wayland`, `XDG_SESSION_DESKTOP=Hyprland`, `QT_QPA_PLATFORM="wayland;xcb"`, `MOZ_ENABLE_WAYLAND=1`, `ELECTRON_OZONE_PLATFORM_HINT=auto`, and `xwayland = { force_zero_scaling = true }` in `hyprland.lua`, synced systemd/D-Bus activation env vars at startup, and added `config/xdg-desktop-portal/hyprland-portals.conf` (`default=hyprland;gtk`, `org.freedesktop.impl.portal.FileChooser=gtk`) so Brave, Chrome, Firefox, Electron, and Flatpaks reliably spawn Catppuccin-styled file dialogs without hangs.
  - Added static `hl.window_rule` dialog matchers, `hl.on("window.open" | "window.title" | "window.destroy")` Lua hooks (clamping oversized dialogs `<= 1080x740` and excluding browser tabs, terminals, and shell overlays), and explicit `center = false` on `opensnitch-prompt` so OpenSnitch stays pinned top-right under Waybar (later narrowed in `[2026-12-12]` to exclude anchored in-app menus/bubbles).
  - Added `config/gtk/gtk-3.0.css` and `config/gtk/gtk-4.0.css` (installed via `modules/06-theming.sh` and `run_component gtk`) styling context menus, popovers, dropdowns, tooltips, `Thunar`, GTK3/GTK4 file choosers, switches/checks/progressbars/tabs, and `AdwDialog`/dialogs in `#181825`/`#1e1e2e` with `#313244` borders and `#cba6f7` mauve accents, and raised `sysmenu-daemon` and `t480-greeter` CSS providers to `Gtk.STYLE_PROVIDER_PRIORITY_USER + 1` so user `gtk-4.0/gtk.css` never collides with system overlays.

---

## [2026-12-11] — `tinted` (Half-Clear Blur) & Full `solid` (Opaque) `sysmenu` / Login Styles

### Added & Changed
- **4 selectable menu & boot-login styles (`MENU_STYLE=glass|tinted|solid|original`):**
  - **`glass` (default):** Clear borderless frosted glass (`0.52–0.55` alpha + Hyprland Kawase blur / `FrostedCardGlass` `push_blur(24.0)`).
  - **`tinted`:** Adjusted half-clear dark tint (`0.78–0.82` card alpha, `0.28` backdrop dim, `border: none`) with **blur enabled** (`blur = true, ignore_alpha = 0.45` in Hyprland, `FrostedCardGlass` in `t480-greeter`, `0.82` `gtkgreet.css` fallback) so subtle wallpaper colors diffuse softly behind deep high-contrast cards.
  - **`solid`:** True full solid Catppuccin Mocha (`#181825` 100% opaque, `border: none`, zero blur) across **only `sysmenu` overlays and boot login (`t480-greeter` / `gtkgreet`)**.
  - **`original`:** Full solid `#181825` cards with the classic `2px solid #cba6f7` border and zero blur.
- **`bin/sysmenu-daemon`, `bin/sysmenu`, `config/greetd/t480-greeter`, `bin/apply-greeter`, `lib/common.sh`, `install.sh`, `modules/{01-hyprland,07-system}.sh`:** Factored `CSS_TINTED_OVERRIDES` / `TINTED_CSS_OVERRIDES`, switched `CSS_SOLID_OVERRIDES` / `SOLID_CSS_OVERRIDES` to true `#181825`, kept Hyprland & `FrostedCardGlass` blur enabled for both `glass` and `tinted`, normalized `[0-9.]+` alpha in `gtkgreet_norm()`, and updated `prompt_menu_options()` to 4 choices.
- **`src/components/DesktopSimulator.tsx`, `src/data/repoData.ts`, & docs:** Updated the `Menus:` preview switcher to `Glass | Tinted | Solid | Original` across all 7 overlays, synced `sysmenu status` and app count readouts in the live preview, and synced `COMPONENTS.md`, `MODULAR_STRUCTURE.md`, `GUARDRAILS.md`, `README.md`, and `Debian_13_and_Hyprland_on_ThinkPad_T480.md`.

### Fixed
- **`config/greetd/t480-greeter` & `bin/sysmenu`:** Added explicit `:hover`/`:focus`/`:checked`/`:active` rules for `dropdown.greeter-session > button` and `button.greeter-cancel` in `TINTED_CSS_OVERRIDES` and `SOLID_CSS_OVERRIDES` (preventing fallback to translucent `greeter.css` hover states), and made `set_menu_style()`'s `hyprland.lua` blur-insertion regex tolerant of optional whitespace before `}`.

---

## [2026-12-11] — Minimal `sysmenu` Element & Text Layout Across All Styles

### Changed
- **`bin/sysmenu-daemon` (`glass`, `solid`, & `original`):** Simplified all 6 overlay layouts to match a cohesive minimalist style across every menu theme (`original` retains only its `2px` outer card frame):
  - **Minimal `>` search prompt:** Replaced top title headers (`Apps`, `Clipboard History`, `Keybind Cheatsheet`) and gray-bordered input boxes with an icon-aligned mauve `>` glyph + transparent borderless `Gtk.Entry` (`Apps...`, `Clipboard...`, `Keybinds...`, including `:backdrop` and `entry > text` resets) and inline top-right item counts (`X apps`, `X entries`, `X binds` / `X matches`) having zero background fill or edge borders across hover/focus/active states.
  - **`ClipboardPanel` (`Super + V`):** Removed side `#id` / `img` badges, removed the `"Clipboard History"` header, and removed the bottom divider footer; kept the top-right `X entries` count alongside `[icon] [single-line preview] [trash icon]` and full keyboard shortcuts (`Enter`, `Ctrl+Del`, `Ctrl+Shift+Del`, `Esc`).
  - **`LauncherPanel`, `KeybindsPanel`, `ScreenshotPanel`, `PowerPanel`, & `AltTabPanel`:** Simplified rows to crisp single-line layouts without subtitle clutter, footer bars, pill badge backgrounds, or row/tile border outlines (flat soft fill + `#cba6f7` text highlight on selection, with `Screenshot` header aligned flush to row icons).
- **`src/components/DesktopSimulator.tsx`, `src/data/repoData.ts`, & docs:** Synced all 6 interactive `sysmenu` simulator overlays across `Glass`, `Solid`, and `Original`, fixed clipboard search filtering / trash index clamping / empty Keybinds state / Power hover icon tints, updated `COMPONENTS.md`, `GUARDRAILS.md`, and screenshot/fuzzel notes, and preserved `.savepoints/pre-minimal-sysmenu.tar.gz`.

---

## [2026-12-10] — New `solid` Style (Opaque, Borderless) for `sysmenu` & Boot Greeter

### Added
- **Third selectable menu/login style (`MENU_STYLE=solid`):** Mixes `glass` and `original`—renders opaque solid Catppuccin Mocha cards with **zero outer border and zero blur** across **only `sysmenu` overlays and the boot login greeter** (`t480-greeter` + `gtkgreet` fallback), leaving Waybar, `mako`, `kitty`, window borders, and `OpenSnitch` untouched.
- **`bin/sysmenu-daemon` & `config/greetd/t480-greeter`:** Factored `CSS_SOLID_OVERRIDES` + `CSS_BORDER_OVERRIDES` (`box.sm-card`, `box.pwr-dock`, `box.alttab-card`) and `SOLID_CSS_OVERRIDES` + `BORDER_CSS_OVERRIDES` (`box.greeter-card`), disabling `box-shadow` and `FrostedCardGlass` / Kawase blur cleanly in `solid` mode.
- **`bin/sysmenu`, `bin/apply-greeter`, & `lib/common.sh`:** Added `sysmenu style solid`, separated `solid` from `original` across all style parsers, patched fallback `gtkgreet.css` `box#body` per style, and added `[2] Solid (opaque, no border)` to `prompt_menu_options()`.
- **`src/components/DesktopSimulator.tsx`, `src/data/repoData.ts`, & docs:** Added `Solid` to the interactive `Menus:` preview switcher across all 7 `sysmenu` and `greeter` overlays and synced `COMPONENTS.md`, `MODULAR_STRUCTURE.md`, `README.md`, `Debian_13_and_Hyprland_on_ThinkPad_T480.md`, and `GUARDRAILS.md`.

### Fixed
- **`modules/01-hyprland.sh`:** Fixed `MENU_STYLE` check (`!= "glass"` instead of `= "original"`) so installing with `MENU_STYLE=solid` also strips Kawase blur rules from `hyprland.lua` on first run.
- **`modules/07-system.sh`:** Added `gtkgreet_norm()` before comparing `$C/greetd/gtkgreet.css` against `/etc/greetd/gtkgreet.css` so legitimate `apply-greeter` patches (wallpaper path and `solid`/`original` card styles) no longer trigger false update prompts on repeat runs.

---

## [2026-12-10] — `glass` Hover/Scroll Performance Optimization & Installer Sync Fixes

### Optimized
- **`bin/sysmenu-daemon`:**
  - **Compact `OVERLAY` windows + separate unblurred backdrop (`MenuBackdropPanel` / `sysmenu-backdrop`):** Separated the multi-monitor `0.22`-alpha dim scrim onto an unblurred `TOP`-layer `sysmenu-backdrop` surface so `LauncherPanel`, `ClipboardPanel`, `KeybindsPanel`, `ScreenshotPanel`, and `PowerPanel` allocate compact centered `OVERLAY` surfaces (~8x smaller swapchain and compositor blur region per hover/scroll repaint on Intel UHD 620).
  - **Zero CSS transitions / Gaussian shadow repaints:** Removed all CSS `transition:` rules and GSK `box-shadow` spreads across both `glass` and `original` themes, and switched search-box focus styling to pure CSS `:focus-within` (removing per-widget motion-controller `.hovered` churn).
  - **Single scroll-guarded pointer motion controller & widget pooling:** Replaced 60–80 per-row `Gtk.EventControllerMotion` instances with one pointer-delta (`>= 2px`) + `100ms` post-scroll debounced `EventControllerMotion` on `ScrolledWindow` (`KeybindsPanel` skips hover `.selected` mutation). Added reusable row pooling in `LauncherPanel` (`invalidate_cache()` on refresh), `cliphist` fingerprint caching + 220-char row text cap + scroll-position preservation on delete in `ClipboardPanel`, prebuilt visibility-filtered rows in `KeybindsPanel`, and instant hide in `PowerPanel` (eliminating mid-fade `ignore_alpha` blur pop-off).
- **`config/hypr/hyprland.lua`:** Tuned Kawase blur from `size = 7, passes = 3` to `size = 5, passes = 2` (33% fewer shader passes on UHD 620) and added `hl.layer_rule({ match = { namespace = "sysmenu-backdrop" }, no_anim = true })` without blur above the 6 blurred card rules.
- **`config/greetd/{greeter.css,t480-greeter}`:** Removed CSS `transition:` rules and large `box-shadow` spreads inside `cage`, lowered `FrostedCardGlass` blur radius from `28.0` to `24.0`, and removed unused `preview_timer`.

### Fixed
- **`bin/sysmenu-daemon` (`SysMenuCoordinator.close_active_modal`):** Stopped passing positional `True` to `panel.hide()`, which previously passed `True` as `cmd` into `PowerPanel.hide(self, cmd=None, ...)`.
- **`modules/05-scripts.sh` & `lib/common.sh`:** Automatically synced `hyprland.lua` `sysmenu-*` blur rules via `bin/sysmenu style "${MENU_STYLE:-glass}"` during `scripts` and `--only sysmenu` installs.
- **`modules/07-system.sh`:** Included `/etc/greetd/style` in the greeter diff check so switching `MENU_STYLE` prompts cleanly to re-apply `/etc/greetd`.

### Added
- **`src/components/DesktopSimulator.tsx`:** Added the `1px` `#313244` Waybar outer border line (`border` for `Rounded`, `border-b` for `Flush`, enabled by default) and an interactive `Border: On | Off` switcher in the preview toolbar.

---

## [2026-12-09] — Logout / Re-Login `sysmenu` Lifecycle Audit & Bugfixes

### Fixed
- **`config/systemd/user/sysmenu.service`:** Added `ExecCondition=` verifying a live `WAYLAND_DISPLAY` socket before starting/restarting `sysmenu-daemon` so logging out to `greetd` never triggers `Restart=on-failure` bursts or locks the unit in `start-limit-hit`. Added `KillMode=mixed`, `TimeoutStopSec=3`, and `XDG_CONFIG_HOME`/`XDG_DATA_DIRS`/`PATH` in `PassEnvironment=`.
- **`bin/sysmenu-daemon`:**
  - Added `$XDG_RUNTIME_DIR/sysmenu.session` tracking (`WAYLAND_DISPLAY`, `HYPRLAND_INSTANCE_SIGNATURE`, PID) and `wayland_socket_alive()` (`AF_UNIX` `connect()` probe) to exit `0` immediately when no compositor is listening.
  - Updated `PowerPanel` logout actions (`hyprctl dispatch hl.dsp.exit()` / `loginctl terminate-user`) to shut down FIFO/session files cleanly and quit `0` immediately while spawning exit detached, and updated `start_hypr_socket_watcher()` to trigger a clean `0`-code exit (with a 300ms `os._exit(0)` fallback) if Hyprland exits (`Super + Shift + E` or crash).
- **`bin/sysmenu`:**
  - Added `session_matches()` to `daemon_alive()` so daemons bound to a previous Hyprland session are treated as stale and replaced cleanly.
  - Serialized `start_daemon_only()` with `flock` (`sysmenu-start.lock`) so concurrent `sysmenu start` calls from `hyprland.lua`, `tray-drawer-toggle`, and fast keypresses cannot kill each other mid-boot.
  - Replaced blind `Type=simple` `systemctl --user start && return 0` with `reset-failed` + `restart` + `wait_for_fifo` (3.0s cold-boot budget) so the `sysmenu watchdog` fallback actually triggers if `systemd` fails.
  - Fixed `run_watchdog()` empty-array `unbound variable` crashes under `set -euo pipefail` (`${kept[@]+"${kept[@]}"}`) and added a restart hint (`sysmenu restart` / `Super + Ctrl + Shift + M`) to `sysmenu status` when unhealthy.
- **Client shims & helpers (`bin/{clipboard,power-menu,keybinds,alttab,screenshot,tray-drawer-toggle,battery-notify,rec-toggle}`):**
  - Validated `sysmenu.session` before fast-path FIFO writes in all 6 client shims and `tray-drawer-toggle`, added `set -euo pipefail` to `power-menu` and `alttab`, made `battery-notify` exit cleanly once its Wayland socket disappears on logout, and scoped `rec-toggle` `pgrep`/`pkill` to `-u "$(id -un)"`.

---

## [2026-12-09] — Unified `sysmenu` Clipboard History (`Super + V` / `ClipboardPanel`)

### Added & Changed
- **`bin/sysmenu-daemon` (`ClipboardPanel`, `sysmenu-clipboard`):** Added a 7th preloaded GTK4 + `gtk4-layer-shell` overlay built on `_SearchPanelBase`, supporting both borderless frosted **`glass`** (default) and bordered **`original`** styles. Reads `cliphist list` dynamically on open, supports fuzzy token search, binary `img` vs `#id` badges, `Enter`/click to copy via `cliphist decode | wl-copy`, `Ctrl+Del` / row trash button to remove entries, and `Ctrl+Shift+Del` to wipe history.
- **`bin/clipboard`, `bin/sysmenu`, `config/hypr/hyprland.lua`:** Created `~/.local/bin/clipboard` (`sysmenu` FIFO client shim with optional `fuzzel --dmenu` fallback if daemon isn't running), rebound `Super + V` to `~/.local/bin/clipboard`, added `sysmenu-clipboard` Hyprland Kawase blur layer rule (`blur = true, ignore_alpha = 0.45`), and updated `bin/sysmenu`'s `open` & `set_menu_style()` regex.
- **`modules/05-scripts.sh`, `lib/common.sh`, `install.sh`:** Installed `bin/clipboard` with `sysmenu` / `scripts` and updated installer descriptions to clarify `fuzzel` is now an optional fallback.
- **`src/components/{DesktopSimulator.tsx,InstallGuide.tsx}`, `src/data/repoData.ts`, & docs:** Added an interactive `Super + V (Clipboard)` overlay to the desktop simulator reflecting both `Glass` and `Original` styles and synced `COMPONENTS.md`, `MODULAR_STRUCTURE.md`, `KEYBINDS.md`, `README.md`, `Debian_13_and_Hyprland_on_ThinkPad_T480.md`, and `GUARDRAILS.md`.

---

## [2026-12-09] — Borderless Frosted-Glass Blurred Boot Login (`t480-greeter`)

### Changed & Removed
- **`config/greetd/t480-greeter` & `config/greetd/greeter.css`:** Extended the borderless frosted-glass `glass` look to the boot login card (`background-color: rgba(24, 24, 37, 0.52)`, `border: none`, translucent inputs/buttons). Implemented GPU-native frosted card blur (`FrostedCardGlass` using GTK4 `Gsk.Snapshot.push_blur` + rounded `push_rounded_clip` aligned to `ContentFit.COVER` wallpaper coordinates) because `cage` has no compositor blur shader and Debian 13's GTK 4.18 lacks CSS `backdrop-filter`.
- **`bin/apply-greeter`, `install.sh`, `config/greetd/gtkgreet.css`:** Persisted `MENU_STYLE` (`glass` default vs `original`) to `/etc/greetd/style` (and triggered `MENU_STYLE` prompts for `--only greeter`/`greeter-apply`), updated `gtkgreet.css` fallback to borderless translucent card styling, and removed the bottom gray `"cage + t480-greeter (Mocha Card)"` caption text.
- **`src/components/DesktopSimulator.tsx`, `COMPONENTS.md`, `GUARDRAILS.md`:** Updated the web simulator greeter preview with a translucent twilight scrim, borderless `backdrop-blur-md` card in `Glass` mode, bordered card in `Original` mode, removed the bottom gray caption, and documented the `Gsk` blur pattern.

---

## [2026-12-09] — Selectable `glass` vs `original` System Menu Style Option

### Added
- **Installer option (`MENU_STYLE=glass|original`, default `glass`):** Added interactive prompt (`prompt_menu_options` in `lib/common.sh`) and env override in `install.sh` whenever installing `hyprland`, `scripts`, or `sysmenu`. Persists selection to `~/.config/sysmenu/style` and automatically syncs `sysmenu-*` layer blur rules in `modules/01-hyprland.sh`.
- **Live style switcher (`bin/sysmenu` & `bin/sysmenu-daemon`):** Added `CSS_ORIGINAL_OVERRIDES` plus live `reload-style` FIFO command in `sysmenu-daemon`, and `sysmenu style [glass|original]` (plus style readout in `sysmenu status`) in `bin/sysmenu` to switch themes and sync Hyprland blur rules instantly without rebooting or disturbing open windows.
- **Web simulator toggle (`DesktopSimulator.tsx`):** Added a `Menus: Glass | Original` switcher in the preview toolbar across `Launcher`, `Keybinds`, `Screenshot`, `Alt+Tab`, and `Power` overlays.

---

## [2026-12-09] — Borderless Frosted-Glass System Menus & Layer Blur

### Changed
- **`bin/sysmenu-daemon`:** Removed the pink (`#cba6f7`) outer edge borders from all `sysmenu` overlay cards (`box.sm-card`, `box.pwr-dock`, `box.alttab-card`) to contrast cleanly with bordered normal windows, and dropped panel opacity significantly (`rgba(24, 24, 37, 0.52–0.55)` with `0.22` backdrop dim and translucent inputs/rows) for visible transparency.
- **`config/hypr/hyprland.lua`:** Increased compositor Kawase blur (`size = 7, passes = 3`) and added `blur = true, ignore_alpha = 0.45` to `sysmenu-power`, `sysmenu-launcher`, `sysmenu-keybinds`, `sysmenu-screenshot`, and `sysmenu-alttab` layer rules so only the cards blur cleanly without blurring the fullscreen dim layer.
- **`DesktopSimulator.tsx`, `COMPONENTS.md`, `GUARDRAILS.md`:** Synced the web simulator previews (`backdrop-blur-md`, borderless `55%` cards) and documented the design rule + `ignore_alpha` tuning.

---

## [2026-12-09] — Unified 1080p Boot Login Screen (`t480-greeter`)

### Changed & Added
- **`config/greetd/t480-greeter` & `config/greetd/greeter.css`:** Replaced the two-step sequential `gtkgreet` screen with a unified GTK4 `greetd-ipc` login card inside `cage`, displaying a dead-center clock, pre-filled `User` (from `/etc/greetd/default-user` or `/etc/passwd`), `Password` (auto-focused, single-Enter login), `Session`, `Cancel`, and `Log in` in one centered Catppuccin Mocha card proportioned for `1920x1080` at `1.0x` scale (`540px` card width, `68px` clock, `15px` JetBrains Mono, `44px` tall inputs), matching the web preview.
- **`config/greetd/launch-greeter` & `config/greetd/gtkgreet.css`:** Launches `t480-greeter` with automatic fallback to `GTK_CSD=0 gtkgreet` (also centered and scaled up to `520px` / `68px` clock) if GTK4 is absent or exits non-zero.
- **`bin/apply-greeter`, `modules/02-greeter.sh`, `modules/07-system.sh`, `lib/common.sh`:** Installs `python3-gi` + `gir1.2-gtk-4.0`, writes `/etc/greetd/default-user`, compiles/checks both GTK4 and GTK3 CSS syntax, and tracks `t480-greeter` + `greeter.css` sync state.

---

## [2026-12-09] — Standalone Guardrails & Mistake Log

### Added
- **`GUARDRAILS.md`:** Extracted architectural guardrails into its own top-level document and added a structured **Mistake Log** so future AI sessions and maintainers can read known pitfalls upfront and append new lessons as the project evolves.

### Changed
- **`CHANGELOG.md` & `README.md`:** Focused `CHANGELOG.md` purely on chronological change history and linked `GUARDRAILS.md` from both files.

---

## [2026-12-09] — Waybar Signal-Race Fix & Codebase Audit

### Fixed
- **Waybar dying immediately after running the installer or `sysmenu restart`:**
  - **`modules/03-waybar.sh`:** Moved `sysmenu send close-all` *before* stopping old Waybar instances (previously `sysmenu close` ran right after spawning `waybar`, triggering `pkill -RTMIN+9 -x waybar` and killing both freshly launched bars). Added `SIGKILL` escalation if old Waybar stalls past 1s, pre-seeded `waybar-tray-open` to `0`, launched both bars with `nohup setsid`, and verified both PIDs remain alive.
  - **`bin/sysmenu` (`restart_tray_popup`):** Replaced blind `pkill -RTMIN+9 -x waybar` with `sig_caught()` checking `/proc/<pid>/status` `SigCgt` so newly spawned `tray-popup` and main `waybar` processes only receive `SIGRTMIN+9` once their signal handlers are registered. Added `SIGKILL` escalation for stalled `tray-popup` exits.
  - **`bin/tray-drawer-toggle`:** Replaced the fixed `0.1s` sleep + blind `pkill -USR1` / `pkill -RTMIN+9` with `SigCgt` readiness waits (`wait_sig_caught`, `signal_popup_usr1`, `signal_bars`). Updated `hide_popup_only()` so `signal_bars` still clears main Waybar's `.open` state if `waybar-tray-open` was `1` even when `tray-popup` was no longer running, while avoiding redundant signals when already closed.
- **Unsafe `pkill -f` matching parent shells:**
  - Anchored `tray-popup` detection (`tray_popup_pids` / `popup_pids`) to `pgrep -u "$ME" -x waybar` plus `/proc/<pid>/cmdline` inspection in `bin/sysmenu`, `bin/tray-drawer-toggle`, and `modules/03-waybar.sh`.
  - Updated `battery-notify` restarts in `modules/01-hyprland.sh`, `modules/05-scripts.sh`, and `lib/common.sh` to `pkill -u "$(id -un)" -f '[l]ocal/bin/battery-notify'`.
- **Installer & startup edge cases:**
  - Guarded empty bash array expansions (`SKIPPED_SECTIONS`, `RUN_LIST`) in `install.sh` under `set -euo pipefail`.
  - Aligned `config/hypr/hyprland.lua` startup reset path (`${XDG_RUNTIME_DIR:-/tmp/sysmenu-$(id -u)}/waybar-tray-open`) with `bin/sysmenu` and `bin/tray-drawer-toggle`.

### Added
- **`CHANGELOG.md`:** Documented architectural guardrails and full change history for future maintainers and AI sessions.

---

## [2026-12-09] — Modular Architecture, Selective Installer & Unified `sysmenu-daemon`

### Added
- **Modular repository structure (`t480trixie-hyprland-modularbestsave/`):** Split installer logic into `install.sh`, `lib/common.sh`, `modules/01-hyprland.sh`–`07-system.sh`, standalone `config/*` files, and `bin/*` scripts.
- **Selective section/component installer:** Added `--only`, `--skip`, `--select`, `--list`, `--remote`, `--repo`, `--branch`, and `--subdir` flags in `install.sh` alongside `run_component()` in `lib/common.sh` (`sysmenu`, `helpers`, `mako`, `kitty`, `fuzzel`, `gtk`, `qt`, `greeter-apply`, `bootsplash`, `firewall`, `sync-appimages`).
- **Unified GTK4 system menus daemon (`bin/sysmenu-daemon`):** Consolidated App Launcher (`Super + D`), Keybind Cheatsheet (`Super + /` / `?` / `F1`), Screenshot Menu (`Super + S`), Power Dock (`Super + X`), MRU `Alt + Tab`, and `TrayBackdropPanel` into one 0%-idle-CPU process with `DesktopCache`, `safe_call` error recovery, FIFO IPC, and Hyprland `.socket2.sock` auto-dismissal.
- **Lifecycle controller & shims:** Added `bin/sysmenu` (`start`, `stop`, `restart`, `restart-ui`, `status`, `logs`, `reload-apps`, `watchdog`), `config/systemd/user/sysmenu.service`, and fast FIFO shims (`bin/power-menu`, `bin/keybinds`, `bin/alttab`, `bin/screenshot`).
- **Maintainer & user documentation:** Added `COMPONENTS.md` (plain-language component handbook), `MODULAR_STRUCTURE.md` (directory map + ASCII `sysmenu` architecture diagram), updated `README.md`, and clarified `mako` vs `sysmenu` supervision.
- **AppImage sync helper (`bin/sync-appimages` / `sync-appimages`):** Watches `~/Applications/*.appimage`, validates ELF/Type 2 AppImage signatures, extracts `.desktop` + icons, and triggers `sysmenu reload-apps`.

### Changed
- **Waybar & tray UX:** Moved `nm-connection-editor` onto the `WIFI` readout (`rounded` default style, `flush` optional), separated tray icons (`udiskie`, `blueman-applet`, `opensnitch-ui`) into `tray-popup.jsonc` triggered by `...`, styled Catppuccin Mocha hover/active glows in `tray-popup.css`, and replaced close buttons with click-anywhere backdrop dismissal.
- **Boot & firewall tooling:** Added `bin/apply-bootsplash` (pure-Python Plymouth generator with Takkun logo and LUKS support), `bin/apply-greeter` (`cage` + `gtkgreet`), and `bin/apply-firewall` (`ufw`, `gufw-wayland`, and Catppuccin Qt5 `OpenSnitch` with `ProcMonitorMethod=proc`).
- **Web companion app (`src/`):** Synced desktop previewer to match the single real config (`rounded` Waybar, tray drawer, live overlays), replaced the broken 10 KB proxy download with verified `Blob`/`fflate` `.zip` archives (`t480trixie-hyprland-development.zip` and `t480trixie-hyprland-code-only.zip`), and added an interactive `--only` command builder.

### Removed
- **Monolithic installer:** Retired `rice-setup-custom.sh` in favor of `install.sh` + `modules/*.sh`.
- **Legacy standalone menu processes & fallbacks:** Removed `power-menu-daemon`, `alttab-daemon`, `tray-backdrop`, and `window-switcher` (automatically cleaned from `~/.local/bin` during upgrades) as well as redundant config fallbacks.
