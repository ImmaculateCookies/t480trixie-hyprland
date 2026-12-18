# AI & Maintainer Guardrails

Read this file at the start of any new maintenance or coding session before editing scripts, Waybar configs, Hyprland rules, or `sysmenu`. When a bug or regression is discovered, **append it to the Mistake Log at the bottom** so future sessions do not repeat it.

---

## Non-Negotiable Codebase Rules

> **Target Display Hardware:** This ThinkPad T480 has a **12-inch 1080p (`1920x1080`) panel** (~183 DPI), which is why Hyprland defaults to `scale = 1.25` (`1536x864` logical pixels) and why unscaled `1.0x` surfaces like `t480-greeter` inside `cage` need explicit readable sizing.

### 1. Waybar Signals & Restarts
- **Never send `SIGRTMIN+9` or `SIGUSR1` blindly to `waybar`.**
  On Linux, both signals have a default action of **Terminate** until `waybar` finishes GTK initialization and registers its signal handlers.
  - Always check `/proc/<pid>/status` (`SigCgt` hex mask via `sig_caught`) before sending `SIGRTMIN+9` or `SIGUSR1`.
  - When restarting Waybar (`modules/03-waybar.sh`), close open overlays *before* stopping old Waybar instances, pre-seed `waybar-tray-open` to `0`, escalate to `SIGKILL` if old `waybar` hangs past 1s, and launch both bars with `nohup setsid`.
- **Never match `tray-popup` with bare `pkill -f`.**
  Match `pgrep -u "$ME" -x waybar` first (process `comm == waybar`) and filter `/proc/<pid>/cmdline` for `tray-popup.jsonc`. Unanchored `pkill -f` strings can accidentally kill parent shells (`bash -c`, `install.sh`) whose command line references `waybar/tray-popup.jsonc`.
- **Use bracketed `pkill -f` patterns for background helpers.**
  Always match `[l]ocal/bin/battery-notify` with `-u "$(id -un)"` so `pkill -f` never hits the invoking shell.

### 2. Daemon Separation (`sysmenu-daemon` vs `mako` vs `tray-popup`)
- **`bin/sysmenu-daemon`** manages the **6 compact `OVERLAY` menus + 2 unblurred `TOP`-layer backdrops** in one preloaded GTK4 + `gtk4-layer-shell` process:
  1. `LauncherPanel` (`Super + D`)
  2. `ClipboardPanel` (`Super + V`)
  3. `KeybindsPanel` (`Super + /`, `?`, `F1`)
  4. `ScreenshotPanel` (`Super + S`)
  5. `PowerPanel` (`Super + X`)
  6. `AltTabPanel` (`Alt + Tab`)
  7. `MenuBackdropPanel` (`sysmenu-backdrop`, multi-monitor unblurred `0.22–0.36`-alpha dim per `MENU_STYLE` + click-outside dismissal behind compact cards)
  8. `TrayBackdropPanel` (`sysmenu-tray-backdrop`, fullscreen `0.01`-alpha click-to-dismiss backdrop behind the tray drawer)
- **Notifications and hardware OSDs are rendered by `mako`**, not `sysmenu-daemon`.
  Desktop binds (`Super + N`, `Super + Shift + N`) call `makoctl` directly, and `bin/osd` uses `notify-send`.
- **`bin/sysmenu`** is the supervisor CLI (`start`, `stop`, `restart`, `restart-ui`, `status`, `logs`) managing `sysmenu-daemon`, `mako`, and Waybar's `tray-popup` together cleanly without disturbing user app windows.

### 3. Hyprland 0.55 Native Lua Syntax
- `config/hypr/hyprland.lua` uses Hyprland 0.55 native Lua (`hl.config`, `hl.bind`, `hl.define_submap`, `hl.dsp.*`).
- Any shell script calling `hyprctl dispatch` (such as `bin/sysmenu` `reset_submap()`) must also use Lua syntax: `hyprctl dispatch 'hl.dsp.submap("reset")'`. Never reintroduce legacy `hyprland.conf` dispatcher strings.

### 4. Modular Installer & Bash Safety
- `rice-setup-custom.sh` is **retired**. All installation changes go into `install.sh`, `lib/common.sh`, `modules/01–07*.sh`, `config/*`, and `bin/*`. Do not re-add redundant monolithic fallbacks or bloat.
- Every script uses `set -euo pipefail`. Guard empty array expansions cleanly (`${arr[@]+"${arr[@]}"}`) and keep `$XDG_RUNTIME_DIR` fallback paths consistent (`${XDG_RUNTIME_DIR:-/tmp/sysmenu-$(id -u)}`).

### 5. Intentional Desktop UX Choices (Do Not "Fix" These)
- Default Waybar style is floating **`rounded`** (`flush` is optional via prompt or `WAYBAR_STYLE=flush`).
- NetworkManager UI is attached to the **`WIFI` text readout** (`nm-connection-editor`); do not add `nm-applet` back to the tray.
- The `...` tray popup intentionally has **no close (`X`) button**. Dismissing happens by clicking anywhere outside via `TrayBackdropPanel`, clicking `...` again, or switching workspace/window focus (`.socket2.sock`).
- **System menus (`sysmenu-daemon`) support `glass` (default), `tinted`, `solid`, and `original` via `MENU_STYLE` / `~/.config/sysmenu/style` (`sysmenu style`).** Keep `glass` clear frosted translucent (`border: none`, `~0.52–0.55` alpha + Hyprland `blur = true, ignore_alpha = 0.45`), keep `tinted` adjusted half-clear dark tint (`CSS_TINTED_OVERRIDES`, `border: none`, `~0.78–0.82` alpha + blur enabled), keep `solid` 100% opaque `#181825` & borderless (`CSS_SOLID_OVERRIDES` with `border: none`, no blur), and layer `CSS_BORDER_OVERRIDES` (`2px solid #cba6f7`) on top only for `original`. Note that `MENU_STYLE` affects **only `sysmenu` and the boot login greeter (`t480-greeter` / `gtkgreet`)**—never Waybar, `mako`, `kitty`, or app borders. Across all four styles, keep `sysmenu` overlays minimal: icon-aligned `>` transparent prompt inputs with right-side item counts (`X apps`, `X entries`, `X binds`) and no title headers/input borders, single-line rows without pill/selection borders, no clipboard row `#id` numbers, and no footer clutter.

### 6. Boot Login Greeter (`t480-greeter` + `cage` + `gtkgreet` Fallback)
- **`config/greetd/t480-greeter`** provides the unified `User` + `Password` + `Session` card via `greetd-ipc` (`GREETD_SOCK`). Do **not** revert `launch-greeter` back to bare `gtkgreet` alone—upstream `gtkgreet` forces sequential `User` -> `Password` prompts across two separate screens and renders tiny under `cage` at `1.0x` on 1080p unless CSS/layout compensates.
- Always preserve the `gtkgreet` fallback branch in `config/greetd/launch-greeter` (only triggered on non-zero exit or missing GTK4) so a Python/GTK regression can never lock out VT1 boot login.
- Size greeter cards explicitly for **`1920x1080` at `1.0x` scale on a 12-inch panel** (`cage` does not apply Hyprland's `1.25` monitor scale): keep card width `>= 520px`, clock `>= 64px`, and inputs `>= 42px` tall.
- **`cage` has no blur shader & Debian 13 GTK 4.18 lacks CSS `backdrop-filter: blur()`.** Keep `FrostedCardGlass` (`Gsk` `push_blur(24.0)` + `push_rounded_clip` behind `box.greeter-card` inside `card_shell` with `set_measure_overlay(card, True)`) enabled for both `glass` (`0.52`) and `tinted` (`0.82` via `TINTED_CSS_OVERRIDES`), skipped for `solid` (full opaque `#181825` borderless card via `SOLID_CSS_OVERRIDES`) and `original` (`SOLID_CSS_OVERRIDES` + `BORDER_CSS_OVERRIDES`), with `MENU_STYLE` synced to `/etc/greetd/style` and `gtkgreet.css` via `apply-greeter`, and keep the bottom gray caption removed.

### 7. New Feature Target (`flush` + Border `on` + `solid` First)
- **Build new features only for the active daily-driver style (`WAYBAR_STYLE=flush`, `WAYBAR_BORDER=1` / `on`, `MENU_STYLE=solid`) first.** Existing `rounded`, border-`off`, `glass`, `tinted`, and `original` styles remain intact, so do not duplicate upcoming features across every style permutation up front unless explicitly requested.

### 8. System Styling Boundary (In-Scope vs Third-Party Dark-Only)
Keep styling changes strictly inside the defined boundary so future sessions never overreach into unrelated third-party app interiors:
- **Core System Shell (Always In Scope):** Hyprland (`hyprland.lua`, `hypridle`, `hyprlock`), Waybar + tray drawer, `sysmenu-daemon` overlays, boot splash (`apply-bootsplash`), login greeter (`t480-greeter` / `gtkgreet`), automatic/sudden system notifications & OSDs (`mako`, `osd`, `battery-notify`), `kitty`, and optional `fuzzel`.
- **Expanded System Regions (Now In Scope — Customize under `flush` + border `on` + `solid` first):**
  1. **File manager (`Thunar`):** Treated as part of the desktop system rather than untouched third-party GTK3 chrome (eligible for Catppuccin Mocha GTK3 styling, spacing/sidebar/pathbar tweaks, and `thunar` defaults).
  2. **Browser (`Firefox ESR`):** Now in scope for Firefox chrome/UI customization (`userChrome.css`, `userContent.css` for internal browser pages, and profile prefs — not external web pages).
  3. **Interactive app-triggered popups (distinct from sudden/automatic popups):** Separate interactive dialog windows spawned **after** a user interacts with an app—such as GTK/portal file choosers (`Save File`, `Open File`, `Select Folder`), save/delete/overwrite/auth confirmations, `file-roller` dialogs, `nm-connection-editor`, `pavucontrol`, `blueman-manager`, `gufw-wayland`, and polkit/pinentry prompts—float, clamp `<= 1080x740` (file open/save dialogs use a compact `720x480` instead), and center via Hyprland rules (`modal = true`, `xdg-tag-dialogs-center`, explicit separate dialog titles, and late-title Lua hooks) + shared GTK3/GTK4/Qt stylesheets. Meanwhile, anchored in-app menus/bubbles/popovers (such as Brave's 3-bar hamburger menu or toolbar extension bubbles) **must float in place (`float = true, center = false`, no forced resize)**—with `window.title` un-floating restored for real `Ctrl+N` browser tabs—so Hyprland's `dwindle` layout never tiles them oversized on the side and never pulls them to screen center. **Never** use a blanket `match = { float = true }, center = true` rule or center `[Pp]opup` `xdg_tag` surfaces.
     - *Current testing & leave-as-is status:* Verified on real hardware primarily with **Brave** (anchored 3-bar menu floating in place at natural size vs `Save File` separate dialog centered) and **Firefox ESR** (clean separate-window popups and anchored 3-bar menu). How every other third-party app behaves is not yet exhaustively tested; keep the current popup rules **as-is** until specific real-world popup issues are observed.
  4. **OpenSnitch popup (`opensnitch-ui` prompt dialog):** Treated as a **sudden/automatic popup** (appears unprompted when an app tries to connect outbound, like `mako` alerts rather than user-triggered app dialogs), now explicitly in scope for Hyprland placement/border rules and Qt5/QSS Catppuccin Mocha styling.
- **Outside Boundary (Dark Theme Only):** All other external applications, AppImages, and websites receive only the baseline dark palette (`Adwaita-dark` / `prefer-dark` + `qt5ct`/`qt6ct` Catppuccin Mocha colors) rather than custom layout or component overrides.

### 9. Bug Audit Prioritization & 3-2-1 Scale Standard
After every revision or feature change, meticulously review the touched and surrounding code before finishing so it runs cleanly on the first try. Prioritize fixes strictly from biggest to smallest impact:
1. **Tier 1 — Big Bugs:** Visual bugs and crashes.
2. **Tier 2 — Small Bugs:** Optimization and lag reduction.
3. **Tier 3 — Smaller Bugs:** Niche edge cases.

Apply the **3-2-1 Scale Standard** per revision pass: hunt for and resolve at least **3 Big bugs**, **2 Small optimization/lag bugs**, and **1 Smaller edge-case bug**, fixing Tier 1 items first. Never fabricate issues to pad counts.

---

## Mistake Log (Append New Lessons Here)

Add an entry whenever a subtle bug or regression happens so future sessions can spot it immediately.

### 2026-12-09 — Signaling `waybar` Too Early Kills Newly Launched Bars
- **What happened:** Running the modular installer (`modules/03-waybar.sh` / `modules/05-scripts.sh`) or `sysmenu restart` caused main `waybar` and/or `tray-popup` to exit immediately.
- **Root cause:** `sysmenu close` (`tray-drawer-toggle close-quiet`) and `restart_tray_popup` executed `pkill -u "$ME" -RTMIN+9 -x waybar` milliseconds after launching `waybar` in the background. Before Waybar finishes initializing GTK and registering `"signal": 9`, `SIGRTMIN+9` terminates the process.
- **Rule added:** Always check `SigCgt` via `/proc/<pid>/status` before sending `SIGRTMIN+9` or `SIGUSR1`, and close overlays *before* restarting Waybar.

### 2026-12-09 — Unanchored `pkill -f` Killed Calling Shell Subprocesses
- **What happened:** Using `pkill -f 'waybar/tray-popup\.jsonc'` inside a test/subshell whose command line referenced that path terminated the calling shell (`exit 143`).
- **Root cause:** `pkill -f` matches against the full command string of all processes owned by the user, including parent shells running inline scripts.
- **Rule added:** Always restrict lookups with `pgrep -u "$ME" -x waybar` first and verify `tray-popup.jsonc` inside `/proc/<pid>/cmdline`.

### 2026-12-09 — Empty Bash Arrays & Runtime Fallback Path Drift
- **What happened:** Iterating unguarded empty arrays (`"${SKIPPED_SECTIONS[@]}"`, `"${RUN_LIST[@]}"`) risks `unbound variable` under `set -u` in older Bash builds, and `hyprland.lua` used `${XDG_RUNTIME_DIR:-/tmp}` while scripts used `${XDG_RUNTIME_DIR:-/tmp/sysmenu-$(id -u)}`.
- **Rule added:** Guard empty array expansions (`${arr[@]+"${arr[@]}"}`) and use identical runtime directory fallback paths everywhere.

### 2026-12-09 — `gtkgreet` Sequential Prompts & `1.0x` `cage` Scaling on 1080p
- **What happened:** On real `1920x1080` hardware under `cage`, `gtkgreet` rendered a small card (`360px`, `13px` font), pushed slightly off-center, and split `User` + `Password` across two separate sequential screens instead of matching the unified preview card.
- **Root cause:** Upstream `gtkgreet` C code only creates one `#input-field` and swaps it mid-PAM (`User:` -> `Password:`), while `cage` renders at `1.0x` scale rather than Hyprland's `1.25x` monitor scale.
- **Rule added:** Use the GTK4 `t480-greeter` IPC client inside a centered `Gtk.Overlay` sized for `1920x1080` (`540px` card, `68px` clock, `44px` controls) with `gtkgreet` kept purely as a safe fallback.

### 2026-12-09 — Missing `blur = true` on `gtk4-layer-shell` Rules
- **What happened:** Lowering `sysmenu-daemon` card alpha alone didn't blur behind system menus, and enabling layer blur without `ignore_alpha` blurs the entire fullscreen `.sm-backdrop` dim layer.
- **Root cause:** Hyprland skips blur on `layer_rule` surfaces unless `blur = true` is explicitly set per namespace, and `ignore_alpha` must sit between `.sm-backdrop` (`0.22`) and the card (`0.52–0.55`).
- **Rule added:** Always pair translucent `sysmenu-*` cards (`~0.52–0.55`) with `blur = true, ignore_alpha = 0.45` in `hyprland.lua` (never blur `sysmenu-tray-backdrop`).

### 2026-12-09 — `cage` Has No Layer Blur & GTK 4.18 Lacks CSS `backdrop-filter`
- **What happened:** Lowering `box.greeter-card` CSS opacity in `greeter.css` alone would leave a sharp dark tint under `cage` without frosted blur because `cage` is a minimal kiosk compositor and GTK 4.18 does not support `backdrop-filter: blur(...)`. Also, placing a custom widget directly in `Gtk.Overlay.add_overlay` without `set_measure_overlay(card, True)` can collapse card sizing.
- **Root cause:** Compositor-side blur is Hyprland-only (`layer_rule`), not available in `cage`, whereas GTK4 `Gtk.Snapshot.push_blur` renders GPU blur natively inside the widget tree.
- **Rule added:** Use `FrostedCardGlass(Gtk.Widget)` as the measured child behind `card` (`card_shell.set_measure_overlay(card, True)`) using `compute_bounds(root_overlay)` + `push_rounded_clip()` + `push_blur(28.0)` over the loaded wallpaper `Gdk.Texture`.

### 2026-12-09 — `sysmenu` Style Regex & `Gtk.PropagationPhase.CAPTURE` Key Handling
- **What happened / avoided:** Adding a new visible `sysmenu-*` overlay (`ClipboardPanel` / `sysmenu-clipboard`) requires updating BOTH `hyprland.lua` layer rules and `bin/sysmenu`'s `set_menu_style()` namespace regex (`sysmenu-(power|launcher|clipboard|keybinds|screenshot|alttab)`), otherwise `sysmenu style original|glass` misses the new panel's blur flag. Also, `_SearchPanelBase` attaches key handling at `Gtk.PropagationPhase.CAPTURE`, so trapping bare `Delete` unconditionally would block forward-delete while editing inside the search `Gtk.Entry`.
- **Rule added:** Keep `set_menu_style()` regex in `bin/sysmenu` synced with every `sysmenu-*` namespace in `hyprland.lua`, and gate `Delete` in `_SearchPanelBase` subclasses on `Ctrl` (or cursor at end of text).

### 2026-12-09 — Logout `StartLimitBurst` Lockup, `Type=simple` Silent No-Op & Watchdog `set -u` Crash
- **What happened:** After logging out (`Super + X` -> `Log out` or `hl.dsp.exit()`), returning via `greetd` left `sysmenu` unresponsive or dead on re-login.
- **Root cause:** (1) Exiting Hyprland without tearing down `systemd --user`'s `graphical-session.target` closed the Wayland display out from under GTK4 before `PowerPanel`'s delayed exit ran, crashing `sysmenu-daemon` non-zero and leaving stale runtime files while `Restart=on-failure` rapidly hit `StartLimitBurst=5` (`start-limit-hit`) at `greetd`; (2) `bin/sysmenu`'s `start_daemon_only()` trusted `systemctl --user start sysmenu.service && return 0` on a `Type=simple` unit without checking `sysmenu.session` or `wait_for_fifo` (so the watchdog fallback was dead code and stale-session units passed silently); (3) concurrent `sysmenu start` calls from `hyprland.lua`, `tray-drawer-toggle`, and rapid keybinds could kill each other mid-startup; and (4) `run_watchdog()` expanded empty `kept=()` under `set -euo pipefail`.
- **Rule added:** Always guard `sysmenu.service` with a Wayland socket `ExecCondition=`, shut down FIFO/session cleanly (`exit 0`) on logout or `.socket2.sock` EOF, serialize startup with `sysmenu-start.lock`, verify `$XDG_RUNTIME_DIR/sysmenu.session` (`WAYLAND_DISPLAY` + `HYPRLAND_INSTANCE_SIGNATURE`) in both `bin/sysmenu` and every client shim (`clipboard`, `power-menu`, `keybinds`, `alttab`, `screenshot`, `tray-drawer-toggle`), use `systemctl --user reset-failed` + `restart` + `wait_for_fifo`, and guard every Bash array expansion with `${arr[@]+"${arr[@]}"}`.

### 2026-12-10 — Fullscreen Blurred Surfaces, CSS Transitions & Per-Row Controllers Causing Hover/Scroll Lag
- **What happened:** Hovering or scrolling inside `sysmenu` overlays in `glass` mode felt noticeably laggy on ThinkPad T480 (Intel UHD 620 @ 1080p `1.25x`), and `close_active_modal()` also risked passing positional `True` into `PowerPanel.hide(cmd=None, ...)`.
- **Root cause:** (1) All 5 modal overlays anchored all 4 screen edges (`1920x1080` fullscreen layer swapchains) even though only `.sm-backdrop` covered the outside area, forcing Hyprland to run `size = 7, passes = 3` dual-Kawase fragment passes + `ignore_alpha` alpha checks across the entire `1.25x`-scaled screen on every hover/scroll damage region; (2) GTK4 CSS `transition:` rules and large GSK Gaussian `box-shadow` spreads fired multi-frame repaints on row/entry hover; (3) per-row `Gtk.EventControllerMotion` controllers (60–80 GObjects) and scroll-triggered `enter` signals mutated `.selected` CSS classes every scroll wheel tick while destroying/recreating row widgets repeatedly; and (4) `PowerPanel.hide()`'s 16ms Python opacity loop crossed Hyprland's `ignore_alpha = 0.45` threshold mid-fade.
- **Rule added:** Always separate the unblurred `MenuBackdropPanel` (`sysmenu-backdrop`, `TOP` layer) from compact centered `OVERLAY` card windows (`set_resizable(False)` with all 4 edge anchors `False`), keep Kawase blur at `size = 5, passes = 2`, ban CSS `transition:` / heavy `box-shadow` spreads on blurred GTK4 surfaces, use one scroll-debounced `EventControllerMotion` on `ScrolledWindow` with pooled/reused rows, never pass positional args when coordinator calls `panel.hide()`, and hide `PowerPanel` instantaneously.

### 2026-12-10 — `solid` Style Alias Collision, `01-hyprland.sh` Blur Check & `gtkgreet.css` Diff False Positive
- **What happened:** While promoting `solid` (opaque + borderless) to a distinct third mode alongside `glass` and `original`, we caught three traps: (1) `solid` was previously aliased to `original` across 6 scripts (`bin/sysmenu`, `bin/sysmenu-daemon`, `lib/common.sh`, `t480-greeter`, `apply-greeter`, `07-system.sh`); (2) `modules/01-hyprland.sh` checked `= "original"` instead of `!= "glass"`, which would have left compositor blur enabled in `solid` mode; and (3) `apply-greeter` runs `sed -i` on `/etc/greetd/gtkgreet.css` for `.jpg`/missing wallpaper and style overrides, causing `cmp -s "$C/greetd/gtkgreet.css" /etc/greetd/gtkgreet.css` in `modules/07-system.sh` to report a false mismatch on subsequent runs.
- **Root cause:** Adding a third style exposed binary `= original` / `!= glass` assumptions and raw file comparisons against `sed`-patched `/etc/greetd` assets.
- **Rule added:** Always guard compositor/`FrostedCardGlass` blur with blurred-mode checks (`glass` or `tinted`, never binary `= glass` or `!= original`), keep `tinted` (blurred `0.78–0.82`) distinct from true full-opaque `solid` (`#181825` / `1.0`) and `original`, and normalize `[0-9.]+` alpha in `/etc/greetd/gtkgreet.css` through `gtkgreet_norm()` in `modules/07-system.sh`.

### 2026-12-11 — Greeter Hover Pseudo-State Specificity in Style Overrides
- **What happened:** In `t480-greeter`, `TINTED_CSS_OVERRIDES` and `SOLID_CSS_OVERRIDES` themed the resting state of `dropdown.greeter-session > button` and `button.greeter-cancel`, but `greeter.css` defined `:hover`, `:focus`, `:checked`, and `:active` rules on those same selectors with `rgba(...)` backgrounds.
- **Root cause:** GTK CSS gives a base selector with a pseudo-class (`selector:hover`) higher specificity than the override selector without one (`selector`), so hovering or opening the Session/Cancel controls in `tinted`, `solid`, or `original` fell back to translucent dark glass fills.
- **Rule added:** Whenever `TINTED_CSS_OVERRIDES` or `SOLID_CSS_OVERRIDES` overrides a styled control in `t480-greeter` (or `sysmenu-daemon`), explicitly override all interactive pseudo-states (`:hover`, `:focus`, `:checked`, `:active`) defined in the base stylesheet.

### 2026-12-11 — Interactive App Popups Misplaced / Unstyled & `opensnitch-prompt` Rule Order
- **What happened / fixed:** Interactive app popups (`modal` dialogs, auto-floated transient popups, `xdg-desktop-portal-gtk` file choosers, polkit/pinentry prompts, and non-modal/late-title dialogs across browsers, Electron, GTK, and Qt) either tiled or appeared off-center/drifted under `1.25x` scaling and rendered in raw gray `Adwaita-dark` with GNOME blue highlights (`gtk-3.0`/`gtk-4.0` had only `settings.ini` and no `gtk.css`, and static `hl.window_rule` alone misses popups whose titles update *after* mapping).
- **Root cause:** `hyprland.lua` lacked `MOZ_ENABLE_WAYLAND=1`, `QT_QPA_PLATFORM=wayland;xcb`, `ELECTRON_OZONE_PLATFORM_HINT=auto`, `xwayland.force_zero_scaling`, `xdg-desktop-portal/hyprland-portals.conf`, universal static rules, and `hl.on("window.open" | "window.title")` fallback hooks, while `modules/06-theming.sh` omitted `gtk.css`. Additionally, placing generic `modal = true` or `float = true` rules *after* `opensnitch-prompt` (or omitting `center = false` / `opensnitch[_-]ui` exclusions) would override OpenSnitch's `move = { "monitor_w - window_w - 14", ... }` top-right placement.
- **Rule added:** Keep `opensnitch-prompt` *after* all universal popup rules with explicit `center = false` and skip `opensnitch[_-]ui`, `waybar`, `sysmenu*`, and terminals/browser document tabs in dynamic `hl.on("window.open" | "window.title")` hooks; keep `config/xdg-desktop-portal/hyprland-portals.conf` (`FileChooser=gtk`); export `XDG_CURRENT_DESKTOP=Hyprland`, Wayland-native env vars, and `xwayland.force_zero_scaling`; and register `sysmenu-daemon` and `t480-greeter` CSS providers at `Gtk.STYLE_PROVIDER_PRIORITY_USER + 1` so `~/.config/gtk-4.0/gtk.css` never collides with system overlays.

### 2026-12-12 — Blanket Centering vs Un-Floated Tiling & XWayland Double-Scaling on Brave's 3-Bar Menu
- **What happened:** On real hardware (`12-inch 1080p` @ `1.25x`), Firefox ESR's anchored 3-bar menu worked normally while its separate dialog popups centered, **but Brave's 3-bar hamburger menu first jumped to the middle of the screen**, and after fixing centering it stayed anchored on the side **but rendered ~1.5x oversized** (giant fonts/rows extending down to the bottom scroll arrow while Brave's main toolbar stayed small at `1.0x`).
- **Root cause:** (1) Under Wayland (`MOZ_ENABLE_WAYLAND=1`), Firefox uses native `xdg_popup` surfaces, whereas Brave ignored `ELECTRON_OZONE_PLATFORM_HINT=auto` and fell back to **XWayland**. With `xwayland = { force_zero_scaling = true }`, Hyprland kept Brave's main X11 window at `1.0x` (fixing blurry/pixelated text) while XWayland/Hyprland double-scaled Brave's popup menu window at `1.25x` (`~1.56x` vs toolbar); (2) earlier blanket `floating-popups-center` / `[Pp]opup` `xdg_tag` rules also pulled non-modal child windows to center, whereas removing `float = true` altogether risks `dwindle` tiling non-`xdg_popup` popups oversized.
- **Rule added:** Keep `xwayland = { force_zero_scaling = true }` for crisp legacy X11 apps, **AND** have `bin/apply-theme` configure Chromium-family browsers (`brave-browser`, `chromium`, `google-chrome`, `vivaldi`, `edge`, `opera`) natively on Wayland (see 2026-12-13 follow-up for `--disable-features=WaylandPerSurfaceScale`). Keep anchored menus `float = true, center = false` and separate dialogs `<= 1080x740` centered (`modal`, portals, polkit, explicit dialog titles). Keep current popup rules as-is until specific popup issues are observed in other apps.

### 2026-12-13 — Nested `modularbestsave` Zip Layout, GTK3 Thunar Contrast/Rubberband, `Save` Button Shadow & `WaylandPerSurfaceScale`
- **What happened:** Four polish regressions showed up together on hardware & downloads: (1) keeping modular dotfiles inside `t480trixie-hyprland-modularbestsave/` split `.zip` extractions into two folders and hid `install.sh` inside a subfolder; (2) in `Thunar`, the location/address bar remained gray (`window.thunar entry`, `toolbar button`, `.path-bar` wrapper unstyled), selected text washed out (`@theme_selected_bg_color #cba6f7` paired with `*:selected { color: #cdd6f4 }`), and mouse-drag multi-select rendered a solid black rubberband box (`Adwaita-dark`/GTK3 `iconview` `.rubberband` specificity + `background-image`); (3) Brave's `Save` button showed double-thick black text (`Adwaita-dark`'s dark `text-shadow: 0 -1px` stacked behind `#11111b` bold text on `#cba6f7`); and (4) Brave's 3-bar menu still rendered oversized under `1.25x` Wayland scaling because `--ozone-platform-hint=auto` left Chromium's `WaylandPerSurfaceScale` popup fractional-scaling bug active (and Debian `.deb` Brave ignores `~/.config/brave-flags.conf` unless overridden in `.desktop`/`~/.local/bin` wrappers and restarted).
- **Rule added:** Keep all modular installer files (`install.sh`, `lib/`, `modules/`, `config/`, `bin/`, `COMPONENTS.md`, `MODULAR_STRUCTURE.md`) directly at repo root and zip root (never inside a nested `modularbestsave` folder); always pair Catppuccin GTK3 selection fills (`#3c3857`) with legible `#cdd6f4` text in both `@theme_selected_*` and `.view:selected`, cover `window.thunar .standard-view .view rubberband` with `background-image: none`, and strip `text-shadow: none; -gtk-icon-shadow: none;` on GTK3/GTK4 buttons; pass `--ozone-platform=wayland --disable-features=WaylandPerSurfaceScale` (falling back to `--ozone-platform-hint=auto` outside Wayland) via `bin/apply-theme` across `*-flags.conf`, `~/.local/share/applications/*.desktop`, and `~/.local/bin/*` wrappers.

### 2026-12-13 — `pipefail` `SIGPIPE` (`fc-list | grep -q`), Invalid GTK4 `-gtk-icon-shadow`, & `reload-apps` Stall
- **What happened / fixed:** Under `set -euo pipefail`, `fc-list | grep -qi "JetBrains Mono"` in `bin/apply-greeter` triggered `SIGPIPE` (`141`) as soon as `grep -q` exited on the first matching line—inverting `!` and forcing repeated `apt-get` runs even when the font was installed. Additionally, `config/gtk/gtk-4.0.css` included `-gtk-icon-shadow: none;` (a GTK3-only property rejected by GTK 4.18), and `bin/apply-theme` / `bin/sync-appimages` called `sysmenu reload-apps`, which invoked `start_daemon_only` and stalled up to ~4s whenever `sysmenu-daemon` wasn't running yet.
- **Rule added:** Never pipe large outputs into `grep -q` or `head -n1` without draining or guarding (`>/dev/null` without `-q`, or `|| true` on bounded helpers); keep `-gtk-icon-shadow` strictly in GTK3 (`gtk-3.0.css`, never GTK4); and use `sysmenu reload-apps --if-running` (or a direct non-blocking FIFO+lock+session check) from background/theming helpers so they never block trying to spawn `sysmenu-daemon`.

### 2026-12-13 — `python3 -m py_compile` on Root-Owned `/etc/greetd` & Partial `--only` Style Drift
- **What happened:** Running `apply-greeter` crashed with `PermissionError: [Errno 13] Permission denied: '/etc/greetd/__pycache__'`, aborting before GTK CSS validation, `systemctl enable greetd`, and `07-system.sh`'s sync flow, while `--only system`, `--only greeter`, `--only greeter-apply`, and `--only hyprland` could drop or desync `~/.config/sysmenu/style` vs `/etc/greetd/style`.
- **Root cause:** `/etc/greetd` is `root:root` (`0755`), so unprivileged `/usr/bin/python3 -m py_compile /etc/greetd/t480-greeter` cannot create `/etc/greetd/__pycache__`; meanwhile `install.sh` and partial component runners did not consistently prompt/persist `MENU_STYLE` into `~/.config/sysmenu/style` or normalize `/etc/greetd/{environments,config.toml}` diffs cleanly.
- **Rule added:** Always run syntax/import checks on system files with `/usr/bin/python3 -B` writing compiled bytecode only to a cleaned `mktemp` file (`cfile="$tmp_pyc"`); keep `MENU_STYLE` prompted for `system` and persisted to `~/.config/sysmenu/style` across `greeter`, `greeter-apply`, `hyprland`, and `system` components; and never check git/install trees containing `__pycache__`.

### 2026-12-13 — Thunar Rubberband Corner/Outline Dots & Firefox Multi-Window IPC Auto-Float
- **What happened:** (1) Drag-selecting in Thunar (`ExoIconView`/`ExoTreeView`) left scattered dots trailing the cursor instead of a clean selection rectangle; (2) opening multiple Firefox windows via `Super + B` tiled only Window #1 fullscreen, left Window #2 floating at half-screen width, and opened Window #3 as a small centered popup inside Window #2; (3) `is_document_tab_title()` and `is_dynamic_popup_title()` in `hyprland.lua` used PCRE `|`/`(...)?` and multi-byte UTF-8 `[—%-]` inside Lua `string:match()`, causing document tabs with em-dashes and late-title dialogs (`Save File`, `Print`, auth prompts) to miss Lua hook checks.
- **Root cause:** (1) `config/gtk/gtk-3.0.css` set `background-color: #1e1e2e` on `window.thunar .standard-view .view` `(0,1,3)`, while rubberband selectors only targeted `.rubberband` `(0,0,1)` and descendant `.view .rubberband` (with a space). Because `ExoIconView` attaches `.rubberband` directly onto `.view` (`window.thunar .standard-view .view.rubberband`, no space), `#1e1e2e` overwrote the translucent mauve fill, leaving only `1px` border fragments and Adwaita dashed focus `outline` dots during drag motion; (2) `config/hypr/hyprland.lua`'s `is_browser_class()` mixed Gecko browsers with Chromium, so Firefox's 2nd/3rd IPC windows hit `has_existing_pid_window(w)` and forced floating despite Firefox using native Wayland `xdg_popup`s, while raw `if w.modal` / `w.floating == true` checks risked numeric `0`/`1` Lua truthiness bugs; (3) Lua `string:match` uses Lua patterns (not RE2/PCRE), so `|`, `(...)?`, and multi-byte `[—]` inside `[...]` do not alternate or match UTF-8 codepoints.
- **Rule added:** Always include attached `.view.rubberband` selectors (no space) alongside child `rubberband` nodes at higher specificity than `window.thunar .standard-view .view`, keep `rubberband` square (`border-radius: 0px; border-image: none; background-clip: padding-box; outline: none;`), and strip `outline` across `.standard-view *` / `.view.cell`; normalize Lua boolean/number window properties (`is_true`), split `is_chromium_browser_class` from `is_gecko_browser_class` (`browser_tile_watch` un-floating non-modal Gecko main windows on open/title settlement), keep `firefox-popups-center` / `chromium-popups-center` `About` patterns scoped, and use pure Lua suffix/table/pattern checks inside Lua functions.

### 2026-12-13 — GTK3/GTK4 FileChooser `#pathbarbox`/`.linked` Specificity & Global `entry:focus` Border Bleed
- **What happened / avoided:** In GTK3/GTK4 `Save File` dialogs under `Adwaita-dark`, three CSS pitfalls interact: (1) `GtkFileChooserWidget` wraps its breadcrumb `pathbar` inside `#pathbarbox` (`(1, 0, 1)`) and applies `.linked` onto `pathbar` (`(0, 1, 1)`/`(0, 2, 1)`), which both outrank `filechooser > box` `(0, 0, 2)` and `filechooser pathbar button` `(0, 0, 3)`; (2) `GtkFileChooserDialog` places `Cancel`/`Save` inside `dialog headerbar`/`.dialog-action-box` outside `filechooser`, so `dialog button:hover` must dim alongside `filechooser button:hover`; and (3) a global `entry:focus` rule or Adwaita `.linked > entry:focus` `(0, 2, 2)` re-adds borders/inset shadows onto `filechooser entry` unless overridden with explicit `border-width: 0; border-image: none; box-shadow: none; outline-width: 0;` at equal or higher specificity, while `filechooser popover scrolledwindow` must reset `filechooser scrolledwindow` borders.
- **Rule added:** Style `filechooser #pathbarbox`, `filechooser pathbar.linked > button`, `filechooser .linked > entry`, and `dialog filechooser entry` explicitly; dim button/selected-row hover states (`#cba6f7` -> `#a682df`, `#262838` -> `#1e1f2d`, `#2a2c3d` -> `#222333`) rather than brightening them; reset `filechooser popover scrolledwindow`; and keep Thunar's `uca.xml` command safe with a `$HOME` fallback when `%f` is empty or non-local.

### 2026-12-14 — Alert-Word Title Prefixes Floated Ordinary Windows
- **What happened:** `Error log.txt - Mousepad`, `Warning Shot (2018).mkv - mpv`, and `Replace battery.jpg` were floated and centered.
- **Root cause:** `is_dynamic_popup_title()` accepted any title *starting* with an alert word such as `Error`, `Warning`, or `Replace`.
- **Rule added:** Match alert words only as the whole title; rely on `modal`, dialog classes, and static rules for longer dialog titles.

### 2026-12-14 — Label Fill Over Accent Buttons, Frame Override & Stale Portal CSS
- **What happened:** Hovering `Save` showed a bright rectangle behind its text, the file chooser sidebar was boxed in, and CSS updates did not reach already-running portal dialogs.
- **Root cause:** `button.suggested-action label` (and `destructive-action`) set its own background; `filechooser scrolledwindow` borders overrode the sidebar rules; GTK reads `gtk.css` only at startup.
- **Rule added:** Set only text color on button labels; keep file chooser frames borderless; `try-restart xdg-desktop-portal-gtk` after installing GTK CSS. File dialogs are sized `720x480` by rules placed after the generic popup rules.

### 2026-12-14 — Verified the Wrong File Dialog Layout
- **What happened:** The `Name` field kept its border on real hardware although the test render had none.
- **Root cause:** Real dialogs use a header bar, where the entry is outside the `filechooser` node; only the bottom-button layout was rendered.
- **Rule added:** Render both `use_header_bar=0` and `=1` when changing file chooser CSS.

### 2026-12-18 — Post-Reboot Missing Bluetooth Tray Icon (`StatusNotifierWatcher` Race & Silent SNI Drop)
- **What happened:** `blueman-applet` appeared after running `install.sh` inside a live desktop, yet vanished from Waybar's tray after `sudo reboot`.
- **Root cause:** `hyprland.lua` spawned `blueman-applet` at `t=0ms` in parallel with `sysmenu start` (which blocked waiting on `sysmenu-daemon` before calling `ensure_tray_popup`), while `tray-popup` Waybar—the only instance hosting `tray` / `org.kde.StatusNotifierWatcher`—was not registered on D-Bus yet, and no stdout/stderr logging or D-Bus `RegisteredStatusNotifierItems` check existed to catch silent non-registration or crashes.
- **Rule added:** Start `ensure_tray_popup` & `ensure_mako` *before* `start_daemon_only` in `bin/sysmenu start`; launch tray applets via `bin/rice-tray-start` after `dbus-update-activation-environment`, `org.kde.StatusNotifierWatcher`, and activating `bluetooth.service` settle (single launch with `$XDG_RUNTIME_DIR/rice-logs/*.log`, zero blind restart loops); surface silent/explicit project errors strictly via `custom/tray-health` (`bin/rice-health`, checking `SigCgt` before `SIGRTMIN+10`) + `bin/rice-health-ui`.

<!--
Template for future sessions:
### YYYY-MM-DD — Short Description of Mistake
- **What happened:** ...
- **Root cause:** ...
- **Rule added:** ...
-->
