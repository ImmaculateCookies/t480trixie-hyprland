# Debian 13 and Hyprland on ThinkPad T480

This guide installs Debian 13 "trixie" over Windows, then sets up **Hyprland 0.55** from the official `trixie-backports` repository alongside the modular **Catppuccin Mocha** desktop (`install.sh`). Do sections 1–2 while Windows still works.

> **Maintainers:** See [`COMPONENTS.md`](./COMPONENTS.md) for a plain-language breakdown of every script, config, and daemon, and [`MODULAR_STRUCTURE.md`](./MODULAR_STRUCTURE.md) for the `sysmenu-daemon` architecture flowchart.

---

## Previews

Real screenshots captured on a ThinkPad T480 (12-inch 1920x1080 panel at `1.25` scaling) running Debian 13 "trixie", Hyprland 0.55, and the Catppuccin Mocha setup.

### Clean desktop & rounded Waybar

![Clean desktop with floating rounded Catppuccin Mocha Waybar on ThinkPad T480](screenshots/2026-12-09_09-05-09.png)

*Empty workspace showing the floating `rounded` Waybar with workspace indicators, centered clock, volume, brightness, clickable `WIFI` (`nm-connection-editor`), CPU, RAM, dual ThinkPad batteries (`B0` and `B1`), and the `...` expandable tray drawer toggle.*

### App launcher (`Super + D`)

![GTK4 sysmenu app launcher over Thunar](screenshots/2026-12-09_09-11-33.png)

*Earlier 2026-12-09 capture of the GTK4 (`gtk4-layer-shell`) `Apps` overlay rendered over Thunar (current `sysmenu-daemon` uses the minimal borderless `>` prompt, top-right count, and single-line rows).*

### Keybind cheatsheet (`Super + /`)

![GTK4 searchable Keybind Cheatsheet overlay](screenshots/2026-12-09_09-10-23.png)

*Earlier 2026-12-09 capture of the searchable GTK4 cheatsheet listing all 50 Hyprland bindings (updated with the minimal `>` prompt and unboxed color-coded category labels).*

### Screenshot menu (`Super + S`)

![GTK4 Screenshot action card with single-key shortcuts](screenshots/2026-12-09_09-11-41.png)

*Earlier 2026-12-09 capture of the centered GTK4 Screenshot card with single-keystroke shortcuts (`f`, `c`, `r`, `s`, `w`, `3`, `5`) spawning detached `grim`/`slurp` captures to `~/Pictures/Screenshots` (updated with minimal single-line rows).*

### Dwindle tiling & compact `Alt + Tab` switcher

![Three-pane dwindle tiling layout with blurred kitty terminals and Firefox ESR](screenshots/2026-12-07_15-26-24.png)
![Compact GTK4 Alt+Tab window switcher over side-by-side split kitty terminals](screenshots/2026-12-07_15-25-56.png)

*Three-pane dwindle layout with blurred `kitty` terminals and Firefox ESR, plus the centered GTK4 (`sysmenu-alttab`) MRU window switcher overlay.*

---

## 1. Before you wipe Windows

### Make the installer USB

1. Download the `amd64` netinst ISO from `debian.org/distrib` (Debian 13.8 "trixie").
2. Verify the download in PowerShell against the `SHA512SUMS` file next to the ISO:

```powershell
certutil -hashfile debian-13.8.0-amd64-netinst.iso SHA512
```

3. Write it with Rufus (choose **DD image mode** when asked) or balenaEtcher on a 2 GB+ USB stick.

---

## 2. BIOS settings and installation

Press **F1** at the Lenovo logo for BIOS setup, and **F12** for the boot menu.

- Back up personal files, browser bookmarks, SSH keys, license keys, and any BitLocker recovery key.
- Run Lenovo Vantage / System Update on AC power to install BIOS and Thunderbolt firmware updates before wiping Windows.
- Note whether your T480 has an optional NVIDIA MX150 and whether your display is 1080p or WQHD.

| BIOS setting | Value |
| --- | --- |
| Startup > UEFI/Legacy Boot | UEFI Only |
| Security > Secure Boot | Can stay enabled (disable only if USB fails to boot) |
| Config > Thunderbolt BIOS Assist Mode (if listed) | Leave at default unless sleep drains battery |

Save with **F10**, plug in AC power, press **F12**, and boot the USB.

### Installer choices (Graphical install)

1. Language, location, and keyboard: your preference.
2. Network: Ethernet or Wi-Fi (both work on T480).
3. Root password: **leave empty** so your normal user gets `sudo`.
4. Partitioning: **Guided - use entire disk** (avoid encrypted LVM unless you want passphrase entry at boot—the included Plymouth splash supports LUKS bullets if you do).
5. Layout: **All files in one partition** (~8 GB swap without hibernation).
6. Mirror: `deb.debian.org`.
7. Software selection: uncheck Debian desktop environment and GNOME; keep only **standard system utilities**.
8. Finish, remove the USB, reboot, and log in at the text console.

---

## 3. First boot and T480 setup

Log in as your user and confirm network connectivity (`ping -c3 debian.org`).

### Add backports and update

```bash
sudo tee /etc/apt/sources.list.d/backports.sources >/dev/null <<'EOF'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie-backports
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
sudo apt update && sudo apt full-upgrade -y
```

### Firmware, graphics, and power (`tlp` + `thermald`)

```bash
sudo apt install -y intel-microcode firmware-iwlwifi firmware-intel-graphics firmware-sof-signed \
  intel-media-va-driver vainfo tlp tlp-rdw thermald
sudo apt install -y -t trixie-backports fwupd
sudo systemctl enable --now tlp thermald
```

Set dual-battery charge thresholds for the T480 (`BAT0` and `BAT1`):

```bash
sudo tee /etc/tlp.d/01-t480.conf >/dev/null <<'EOF'
START_CHARGE_THRESH_BAT0=75
STOP_CHARGE_THRESH_BAT0=80
START_CHARGE_THRESH_BAT1=75
STOP_CHARGE_THRESH_BAT1=80
EOF
sudo tlp start && sudo tlp-stat -b
```

Before a long trip, `sudo tlp fullcharge BAT0` (and `BAT1`) charges to 100% once.

### Firmware updates

```bash
sudo fwupdmgr refresh
sudo fwupdmgr get-updates
sudo fwupdmgr update   # AC power plugged in
```

### Hand networking to NetworkManager

```bash
sudo apt install -y network-manager
sudo nano /etc/network/interfaces   # comment out everything except "lo" and "source" lines
sudo reboot
```

After rebooting, use `nmtui` to join Wi-Fi if needed.

### Known T480 quirks

- **Fingerprint reader (`06cb:009a`):** Not supported by standard Linux drivers; skip initially.
- **CPU throttling under load:** If your unit throttles early under sustained load, look at `throttled`.
- **MX150 dGPU:** Keep Hyprland on the Intel iGPU for simpler power and thermal behavior.

---

## 4. Install Hyprland 0.55 & dependencies

Install from official `trixie-backports` + stable Debian packages (no compiling).

**Why audio & GTK base libraries are in Step 1:** Hyprland from backports pulls newer `pipewire`, `libspa`, `libxkbcommon`, and `libatk` versions. Installing them together from `trixie-backports` avoids `~bpo13+1` version mismatches.

```bash
# Step 1: Hyprland, companions, and shared libraries (trixie-backports)
sudo apt install -y -t trixie-backports hyprland hyprlock hypridle \
  hyprpolkitagent xdg-desktop-portal-hyprland hyprland-guiutils \
  pipewire-audio pipewire-bin pipewire-alsa libspa-0.2-bluetooth \
  libxkbregistry0 gir1.2-atk-1.0

# Step 2: Waybar, clipboard picker, terminal, GTK4 layer-shell & tools (stable)
sudo apt install -y waybar fuzzel mako-notifier libnotify-bin kitty swaybg \
  grim slurp wl-clipboard cliphist brightnessctl playerctl \
  pavucontrol network-manager-gnome blueman \
  thunar xdg-desktop-portal-gtk qt6-wayland xwayland \
  firefox-esr btop fastfetch \
  fonts-jetbrains-mono fonts-noto fonts-noto-color-emoji papirus-icon-theme jq \
  udiskie gvfs gvfs-backends thunar-volman imv file-roller thunar-archive-plugin \
  7zip zip unzip wf-recorder qt6ct gnome-themes-extra adwaita-icon-theme \
  libglib2.0-bin dconf-gsettings-backend \
  python3-gi gir1.2-gtk-4.0 libgtk4-layer-shell0 gir1.2-gtk4layershell-1.0

# Step 3: Login greeter (greetd)
sudo apt install -y greetd tuigreet
sudo sed -i 's|^command = "/usr/sbin/agreety.*|#&|' /etc/greetd/config.toml
```

Open `/etc/greetd/config.toml` and ensure **only one** `command =` line is active under `[default_session]` (keep `user = "_greetd"` intact):

```toml
command = "tuigreet --time --asterisks --cmd start-hyprland"
```

Verify and enable `greetd`:

```bash
grep -n '^command' /etc/greetd/config.toml
sudo systemctl enable greetd
mkdir -p ~/.config/{hypr,waybar,fuzzel,mako,kitty} ~/Pictures/Screenshots
```

---

## 5. Run the modular installer (`install.sh`)

> **Legacy note:** The old single-file `rice-setup-custom.sh` script has been replaced by the modular `install.sh` + `modules/*.sh` layout.

Run the installer **without `sudo`** (it elevates only when configuring optional `/etc/greetd`, firewall, or Plymouth):

```bash
curl -fsSLO https://raw.githubusercontent.com/Fenringo/t480trixie-hyprland/development/install.sh
bash install.sh
sudo reboot
```

Or run from a local clone:

```bash
git clone -b development https://github.com/Fenringo/t480trixie-hyprland.git ~/t480trixie-hyprland
cd ~/t480trixie-hyprland
bash install.sh
```

Install or update only specific sections or individual components anytime:

```bash
bash install.sh --select
bash install.sh --only waybar,sysmenu
bash install.sh --skip greeter,system
bash install.sh --list
```

Every overwritten file is automatically backed up alongside the target as `<filename>.bak-<timestamp>`.

### Installed config & script layout

| Target | Purpose |
| --- | --- |
| `~/.config/hypr/hyprland.lua` | Keys, gaps, borders, blur, animations, touchpad, window rules, autostart |
| `~/.config/hypr/hypridle.conf` | Lock at 5 min, screen off at 5.5 min, suspend at 15 min |
| `~/.config/hypr/hyprlock.conf` | Blurred-screenshot lock screen |
| `~/.config/waybar/{config.jsonc,style.css,tray-popup.*}` | Rounded (default) or flush Waybar, dual batteries, `...` tray drawer |
| `~/.config/systemd/user/sysmenu.service` | Auto-restart systemd unit for `sysmenu-daemon` |
| `~/.config/fuzzel/fuzzel.ini` | Optional dmenu fallback styling (legacy `Super + V` fallback) |
| `~/.config/mako/config` | Notifications and volume/brightness OSD bars |
| `~/.config/kitty/kitty.conf` | Translucent terminal and Catppuccin Mocha palette |
| `~/.config/{gtk-3.0,gtk-4.0,qt5ct,qt6ct}` | Unified Catppuccin Mocha palette + Thunar & interactive popup/dialog CSS + Brave/Chromium Wayland flags |
| `~/.local/bin/sysmenu*` & helpers | Unified GTK4 daemon, controller (`sysmenu`), shims, `screenshot`, `osd`, `apply-*` |

### Make it yours

- **Wallpaper:** Save an image as `~/Pictures/wall.png` (transparent PNGs keep the `#1e1e2e` backdrop) or `~/Pictures/wall.jpg`, then reload (`Super + Ctrl + Shift + M` or log back in).
- **Display scaling:** `hyprland.lua` defaults to `scale = 1.25` for crisp text on the 12-inch 1080p panel; edit it to `1` unscaled or `1.5` for WQHD.
- **Waybar style:** `install.sh` lets you pick **Rounded** (default floating bar) or **Flush** (full-width flat bar) and toggle the subtle outer border line (`WAYBAR_BORDER=1`).
- **Menu & login style:** `MENU_STYLE` (`glass` clear blur, `tinted` half-clear blur, `solid` full opaque borderless, or `original` bordered) styles only `sysmenu` overlays and the boot login greeter (`apply-greeter`); switch live on the desktop with `sysmenu style [glass|tinted|solid|original]`.
- **New feature target:** Upcoming features are added and tested first for **Flush** Waybar (`WAYBAR_STYLE=flush`) with the outer border **On** (`WAYBAR_BORDER=1`) and **Solid** menus/login (`MENU_STYLE=solid`), while all existing style variants remain intact.
- **Keybinds:** See [`KEYBINDS.md`](./KEYBINDS.md) or press `Super + /` anytime on the desktop for the live searchable list of all 50 bindings.

Hyprland 0.55 reloads `hyprland.lua` on save. Run `hyprctl configerrors` if an edit behaves unexpectedly.

---

## 6. Using it day to day

- **System menus (`sysmenu-daemon`):** `Super + D` (Apps), `Super + V` (Clipboard History), `Super + /` (Keybinds), `Super + S` (Screenshot menu), `Super + X` (Power dock), `Alt + Tab` (MRU window switcher), and the tray click catcher all live inside one preloaded 0%-idle-CPU GTK4 daemon (`~/.local/bin/sysmenu-daemon`), supporting borderless `glass` (clear blur default), borderless `tinted` (half-clear blur), full opaque borderless `solid`, and bordered `original` styles via `sysmenu style`.
- **Waybar & tray drawer:** The top bar keeps status readouts clean (`VOL`, `LUX`, `WIFI`, `CPU`, `RAM`, `B0`, `B1`). Click **`WIFI`** to launch `nm-connection-editor`. Click **`...`** on the far right to toggle the floating tray drawer (`udiskie`, `blueman-applet`, `opensnitch-ui`); there is no `X` close button—click anywhere on the screen or press `Esc` to dismiss it.
- **Resetting frozen menus cleanly:** Press **`Super + Ctrl + Shift + M`** or run `sysmenu restart` in a terminal. It resets `sysmenu-daemon`, `mako`, the tray drawer, and Hyprland's submap (`hl.dsp.submap("reset")`) without disturbing any open application windows. Run `sysmenu status` or `sysmenu logs` to inspect health.
- **Screen recording:** `Super + Shift + R` records a `slurp` region; `Super + Ctrl + R` records the full screen; press the same binding again to stop. Videos save to `~/Videos`.
- **Popups & dual battery:** Volume/brightness keys trigger `bin/osd` progress bars via `mako`. `bin/battery-notify` averages `BAT0` + `BAT1` and alerts at 15% and 5% when discharging. Separate interactive dialog windows (such as `Save File` / `Open File` portals, polkit prompts, and modals) automatically float, clamp `<= 1080x740`, and center, while anchored in-app menus (like Brave's or Firefox's 3-bar menu) float in place at their natural size (`apply-theme` also launches Chromium-family browsers natively on Wayland with `--disable-features=WaylandPerSurfaceScale` so 3-bar menus don't oversize at `1.25x`—quit and reopen Brave once after updating); tested so far primarily on Brave and Firefox ESR and kept as-is until specific third-party app popup issues arise.
- **Clipboard history:** `Super + V` opens `ClipboardPanel` (`~/.local/bin/clipboard`) backed by `cliphist` (`Enter`/click copies via `wl-copy`, `Ctrl+Del`/trash removes an entry, `Ctrl+Shift+Del` clears history, `fuzzel --dmenu` preserved only as an emergency fallback).
- **USB drives, images & archives:** `udiskie` auto-mounts removable drives in Thunar; `imv` handles images; File Roller + `7zip` handle archives.
- **Boot splash (`apply-bootsplash`):** Offered at the end of `install.sh` (or run `~/.local/bin/apply-bootsplash`). Defaults to `LOGO=takkun`, `STYLE=ring`, `BG=crust`, `FADE=black`, and supports LUKS passphrase dots. Revert completely anytime with `~/.local/bin/apply-bootsplash --uninstall`.
- **Graphical login (`apply-greeter`):** Upgrades `tuigreet` to the centered Catppuccin Mocha `cage` + `t480-greeter` login card (`greetd`, with `gtkgreet` fallback, styled to match `MENU_STYLE`: `glass`, `tinted`, `solid`, or `original`) using `~/Pictures/wall.*` if present.
- **Firewall (`apply-firewall`):** Installs `ufw` + Wayland-safe `gufw-wayland` (launch from `Super + D`) + `OpenSnitch` configured with `ProcMonitorMethod = "proc"` (required on Debian 13 kernel 6.12) and pinned top-right Qt5 Catppuccin prompts.
- **AppImage integration (`sync-appimages`):** Automatically indexes `~/Applications/*.appimage` binaries with extracted `.DirIcon` icons into `~/.local/share/applications/` so they appear in `Super + D`.

### Keeping Debian 13 updated & freezing backports

Debian 13 stable receives security fixes without breaking changes. Run `sudo apt update && sudo apt full-upgrade` roughly monthly (or enable `unattended-upgrades` for security fixes only).

Once confirmed working, you can freeze `trixie-backports` packages so routine updates don't unexpectedly shift Hyprland:

```bash
apt list --installed 2>/dev/null | grep bpo | cut -d/ -f1 | xargs sudo apt-mark hold
apt-mark showhold
```

When intentionally upgrading Hyprland or `fwupd`, unhold the set together, upgrade, and re-hold:

```bash
apt-mark showhold | xargs sudo apt-mark unhold
sudo apt update && sudo apt full-upgrade
apt list --installed 2>/dev/null | grep bpo | cut -d/ -f1 | xargs sudo apt-mark hold
```

---

## 7. Troubleshooting

Press **Ctrl + Alt + F2** for a text console if a graphical session breaks.

| Problem | Fix |
| --- | --- |
| Menus won't open or `sysmenu` stalls after logout/re-login | Press `Super + Ctrl + Shift + M`, or run `sysmenu restart` (`sysmenu status` / `sysmenu logs` to inspect). |
| Keys stop working after `Alt + Tab` | Stuck in the `alttab` submap. Press `Escape`, or run `hyprctl dispatch 'hl.dsp.submap("reset")'` (or `sysmenu restart`). |
| Need Wi-Fi settings without `nm-applet` | Click `WIFI` on Waybar to open `nm-connection-editor`, or run `nmtui` in terminal. |
| Hyprland warns `hyprland-guiutils is not installed` | Run `sudo apt install -t trixie-backports hyprland-guiutils`, then log out and back in. |
| Plain `login:` prompt instead of greeter | Run `grep -n '^command' /etc/greetd/config.toml` and ensure only one `command =` line is active under `[default_session]`. |
| `Unable to satisfy dependencies` mentioning `~bpo13+1` | Add the named package to the `-t trixie-backports` install command in Section 4, Step 1. |
| Clicking a workspace number in Waybar does nothing | Known Debian Waybar 0.12 limitation with Hyprland 0.55 Lua dispatchers. Use `Super + 1..0`, scroll on numbers, or 3-finger swipe. |
| `gufw` fails to open under Wayland | Launch via `Super + D` (`~/.local/bin/gufw-wayland`), which keeps Wayland/polkit vars and falls back to scoped XWayland if needed. |
| OpenSnitch eBPF fails on kernel 6.12 | `apply-firewall` sets `ProcMonitorMethod = "proc"` in `/etc/opensnitchd/default-config.json` automatically. |

Tested on a Lenovo ThinkPad T480 running Debian 13 "trixie" and Hyprland 0.55.
