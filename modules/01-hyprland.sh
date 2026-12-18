#!/usr/bin/env bash
# Section 01: Hyprland core configs, idle/lock, and Alt+Tab client shim.

mkdir -p "$C/hypr" "$C/xdg-desktop-portal" "$HOME/.local/bin" "$HOME/Pictures/Screenshots"

install_cfg "config/hypr/hyprland.lua" "$C/hypr/hyprland.lua"
install_cfg "config/hypr/hypridle.conf" "$C/hypr/hypridle.conf"
install_cfg "config/hypr/hyprlock.conf" "$C/hypr/hyprlock.conf"
install_cfg "config/xdg-desktop-portal/hyprland-portals.conf" "$C/xdg-desktop-portal/hyprland-portals.conf"

if [ "${WAYBAR_STYLE:-rounded}" = "flush" ]; then
    sed -i 's/\(move = { "monitor_w - window_w - 14", \)52 }/\146 }/' "$C/hypr/hyprland.lua"
fi

if [ "${MENU_STYLE:-glass}" != "glass" ] && [ "${MENU_STYLE:-glass}" != "tinted" ]; then
    sed -i 's/, blur = true, ignore_alpha = 0\.45//g' "$C/hypr/hyprland.lua"
fi

mkdir -p "$C/sysmenu"
printf '%s\n' "${MENU_STYLE:-glass}" > "$C/sysmenu/style"

# Window screenshots need jq
command -v jq >/dev/null || echo "Warning: jq is missing. Run: sudo apt install -y jq"
install_bin "bin/alttab"
install_bin "bin/apply-theme"
install_bin "bin/rice-tray-start"
install_bin "bin/rice-health"
install_bin "bin/rice-health-ui"
"$HOME/.local/bin/apply-theme" >/dev/null 2>&1 || true

# Remove deprecated standalone binaries when upgrading from older installs
rm -f "$HOME/.local/bin/window-switcher" "$HOME/.local/bin/alttab-daemon"

# Copy bundled wallpaper if present in a local repo checkout
if [ -n "${RICE_LOCAL_DIR:-}" ] && [ ! -f "$HOME/Pictures/wall.png" ]; then
    if [ -f "$RICE_LOCAL_DIR/wall.png" ]; then
        cp "$RICE_LOCAL_DIR/wall.png" "$HOME/Pictures/wall.png"
    elif [ -f "$RICE_LOCAL_DIR/public/wall.png" ]; then
        cp "$RICE_LOCAL_DIR/public/wall.png" "$HOME/Pictures/wall.png"
    fi
fi

# Live reload when running inside an active Hyprland session
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    pkill -f '[l]ocal/bin/alttab-daemon' 2>/dev/null || true
    if [ -x "$HOME/.local/bin/sysmenu" ]; then
        "$HOME/.local/bin/sysmenu" start >/dev/null 2>&1 || true
    fi

    if [ -x "$HOME/.local/bin/battery-notify" ]; then
        pkill -u "$(id -un)" -f '[l]ocal/bin/battery-notify' 2>/dev/null || true
        setsid "$HOME/.local/bin/battery-notify" >/dev/null 2>&1 </dev/null &
    fi

    pkill -u "$(id -un)" -x swaybg 2>/dev/null || true
    if command -v swaybg >/dev/null 2>&1; then
        nohup setsid sh -c 'if [ -f ~/Pictures/wall.png ]; then exec swaybg -i ~/Pictures/wall.png -m fit -c "#1e1e2e"; elif [ -f ~/Pictures/wall.jpg ]; then exec swaybg -i ~/Pictures/wall.jpg -m fill -c "#1e1e2e"; elif [ -f ~/Pictures/wall.jpeg ]; then exec swaybg -i ~/Pictures/wall.jpeg -m fill -c "#1e1e2e"; elif [ -f ~/Pictures/wall.webp ]; then exec swaybg -i ~/Pictures/wall.webp -m fill -c "#1e1e2e"; else exec swaybg -c "#1e1e2e"; fi' >/dev/null 2>&1 </dev/null &
    fi
    hyprctl reload >/dev/null 2>&1 || true
fi
