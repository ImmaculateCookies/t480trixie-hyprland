#!/usr/bin/env bash
# Section 04: Desktop app configs (Fuzzel launcher, Mako notifications, Kitty terminal, Thunar terminal action).

mkdir -p "$C/fuzzel" "$C/mako" "$C/kitty" "$C/Thunar" "$C/xfce4"

install_cfg "config/fuzzel/fuzzel.ini" "$C/fuzzel/fuzzel.ini"
install_cfg "config/mako/config" "$C/mako/config"
install_cfg "config/kitty/kitty.conf" "$C/kitty/kitty.conf"
install_cfg "config/Thunar/uca.xml" "$C/Thunar/uca.xml"
install_cfg "config/xfce4/helpers.rc" "$C/xfce4/helpers.rc"

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v makoctl >/dev/null 2>&1; then
    makoctl reload >/dev/null 2>&1 || true
fi
