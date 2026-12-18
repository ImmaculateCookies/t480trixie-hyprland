#!/usr/bin/env bash
# Section 03: Minimal unified Waybar (rounded or flush), outer border, and tray popup drawer.

mkdir -p "$C/waybar" "$HOME/.local/bin"

wb_style="${WAYBAR_STYLE:-rounded}"
wb_border="${WAYBAR_BORDER:-0}"

install_cfg "config/waybar/${wb_style}/config.jsonc" "$C/waybar/config.jsonc"
install_cfg "config/waybar/${wb_style}/style.css" "$C/waybar/style.css"

if [ "$wb_border" = "1" ]; then
    if [ "$wb_style" = "flush" ]; then
        printf '\nwindow#waybar {\n  border-bottom: 1px solid #313244;\n}\n' >> "$C/waybar/style.css"
    else
        printf '\nwindow#waybar > box {\n  border: 1px solid #313244;\n}\n' >> "$C/waybar/style.css"
    fi
fi

install_cfg "config/waybar/${wb_style}/tray-popup.jsonc" "$C/waybar/tray-popup.jsonc"
install_cfg "config/waybar/tray-popup.css" "$C/waybar/tray-popup.css"

if [ "$wb_style" = "flush" ]; then
    sed -i \
        -e '/\.modules-right {/,/}/ s/border-radius: [0-9]\+px;/border-radius: 0px;/' \
        -e '/#tray > button {/,/}/ s/border-radius: [0-9]\+px;/border-radius: 0px;/' \
        -e '/#tray menu {/,/}/ s/border-radius: [0-9]\+px;/border-radius: 0px;/' \
        -e '/tooltip > box {/,/}/ s/border-radius: [0-9]\+px;/border-radius: 0px;/' \
        "$C/waybar/tray-popup.css"
fi

install_bin "bin/tray-drawer-toggle"
install_bin "bin/waybar-open"
install_bin "bin/rice-tray-start"
install_bin "bin/rice-health"
install_bin "bin/rice-health-ui"
rm -f "$HOME/.local/bin/tray-backdrop"

if [ -f "$C/hypr/hyprland.lua" ]; then
    if [ "$wb_style" = "flush" ]; then
        sed -i -E 's/(move = \{ "monitor_w - window_w - 14", )[0-9]+ \}/\146 }/' "$C/hypr/hyprland.lua"
    else
        sed -i -E 's/(move = \{ "monitor_w - window_w - 14", )[0-9]+ \}/\152 }/' "$C/hypr/hyprland.lua"
    fi
fi

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v waybar >/dev/null 2>&1; then
    wb_user="$(id -un)"
    wb_runtime="${XDG_RUNTIME_DIR:-/tmp/sysmenu-$(id -u)}"
    mkdir -p "$wb_runtime" && chmod 700 "$wb_runtime" 2>/dev/null || true

    # Close any open sysmenu overlay BEFORE stopping Waybar (non-blocking; never spawn daemon just to close)
    if [ -x "$HOME/.local/bin/sysmenu" ]; then
        "$HOME/.local/bin/sysmenu" close >/dev/null 2>&1 || true
    fi
    if command -v hyprctl >/dev/null 2>&1; then
        hyprctl reload >/dev/null 2>&1 || true
    fi

    pkill -u "$wb_user" -f '[l]ocal/bin/tray-backdrop' 2>/dev/null || true
    pkill -u "$wb_user" -x nm-applet 2>/dev/null || true
    pkill -u "$wb_user" -x waybar 2>/dev/null || true
    for _ in $(seq 1 20); do
        if ! pgrep -u "$wb_user" -x waybar >/dev/null && ! pgrep -u "$wb_user" -f '[l]ocal/bin/tray-backdrop' >/dev/null; then
            break
        fi
        sleep 0.05
    done
    if pgrep -u "$wb_user" -x waybar >/dev/null 2>&1; then
        pkill -u "$wb_user" -KILL -x waybar 2>/dev/null || true
        sleep 0.05
    fi

    rm -f "$wb_runtime/waybar-tray-backdrop.pid" "$wb_runtime/waybar-tray-backdrop.fifo"
    printf '0\n' > "$wb_runtime/waybar-tray-open"

    nohup setsid waybar >/dev/null 2>&1 </dev/null &
    wb_main_pid=$!
    nohup setsid waybar -c "$C/waybar/tray-popup.jsonc" -s "$C/waybar/tray-popup.css" >/dev/null 2>&1 </dev/null &
    wb_popup_pid=$!

    # Confirm both Waybar instances stay alive after launch
    sleep 0.25
    if ! kill -0 "$wb_main_pid" 2>/dev/null && ! pgrep -u "$wb_user" -x waybar >/dev/null 2>&1; then
        echo "Warning: main Waybar exited during restart; try launching 'waybar' in a terminal to inspect." >&2
    fi
    if ! kill -0 "$wb_popup_pid" 2>/dev/null; then
        echo "Warning: Waybar tray popup exited during restart." >&2
    fi

    if [ -x "$HOME/.local/bin/sysmenu" ]; then
        "$HOME/.local/bin/sysmenu" start >/dev/null 2>&1 || true
    fi
    if [ -x "$HOME/.local/bin/rice-tray-start" ]; then
        nohup setsid "$HOME/.local/bin/rice-tray-start" >/dev/null 2>&1 </dev/null &
    fi
    if [ -x "$HOME/.local/bin/rice-health" ]; then
        "$HOME/.local/bin/rice-health" --signal >/dev/null 2>&1 || true
    fi
fi
