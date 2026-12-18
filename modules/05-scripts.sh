#!/usr/bin/env bash
# Section 05: Unified system menus daemon (sysmenu), systemd watchdog unit, and user helper scripts.

mkdir -p "$HOME/.local/bin" "$HOME/Videos" "$C/systemd/user" "$C/sysmenu"

install_cfg "config/systemd/user/sysmenu.service" "$C/systemd/user/sysmenu.service"
printf '%s\n' "${MENU_STYLE:-glass}" > "$C/sysmenu/style"

for script_name in \
    sysmenu-daemon \
    sysmenu \
    osd \
    battery-notify \
    rec-toggle \
    screenshot \
    clipboard \
    keybinds \
    power-menu \
    alttab \
    tray-drawer-toggle \
    waybar-open \
    rice-tray-start \
    rice-health \
    rice-health-ui \
    apply-theme \
    sync-appimages; do
    install_bin "bin/$script_name"
done

# Clean up deprecated standalone daemons and removed window-switcher on upgrade
rm -f \
    "$HOME/.local/bin/power-menu-daemon" \
    "$HOME/.local/bin/alttab-daemon" \
    "$HOME/.local/bin/tray-backdrop" \
    "$HOME/.local/bin/window-switcher"

if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    systemctl --user daemon-reload >/dev/null 2>&1 || true
fi

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    pkill -u "$(id -un)" -f '[l]ocal/bin/battery-notify' 2>/dev/null || true
    setsid "$HOME/.local/bin/battery-notify" >/dev/null 2>&1 </dev/null &

    "$HOME/.local/bin/apply-theme" >/dev/null 2>&1 || true

    "$HOME/.local/bin/sysmenu" style "${MENU_STYLE:-glass}" >/dev/null 2>&1 || true
    if ! "$HOME/.local/bin/sysmenu" restart; then
        echo "Warning: sysmenu-daemon failed to start. Run: sysmenu logs"
    fi
else
    "$HOME/.local/bin/sysmenu" style "${MENU_STYLE:-glass}" >/dev/null 2>&1 || true
fi
