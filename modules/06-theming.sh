#!/usr/bin/env bash
# Section 06: GTK 3/4, Qt6 (qt6ct), and Qt5 (qt5ct) Catppuccin Mocha theming.

mkdir -p "$C/gtk-3.0" "$C/gtk-4.0" "$C/qt6ct/colors" "$C/qt5ct/colors" "$HOME/.local/bin"

install_cfg "config/gtk/settings.ini" "$C/gtk-3.0/settings.ini"
install_cfg "config/gtk/settings.ini" "$C/gtk-4.0/settings.ini"
install_cfg "config/gtk/gtk-3.0.css" "$C/gtk-3.0/gtk.css"
install_cfg "config/gtk/gtk-4.0.css" "$C/gtk-4.0/gtk.css"
install_bin "bin/apply-theme"

if [ -x "$HOME/.local/bin/apply-theme" ]; then
    "$HOME/.local/bin/apply-theme" >/dev/null 2>&1 || true
fi

install_cfg "config/qt6ct/qt6ct.conf" "$C/qt6ct/qt6ct.conf"
install_cfg "config/qt6ct/colors/catppuccin-mocha.conf" "$C/qt6ct/colors/catppuccin-mocha.conf"

# Qt5 (qt5ct) for OpenSnitch UI on Debian 13 (21 palette roles vs Qt6's 22)
install_cfg "config/qt5ct/qt5ct.conf" "$C/qt5ct/qt5ct.conf"
install_cfg "config/qt5ct/colors/catppuccin-mocha.conf" "$C/qt5ct/colors/catppuccin-mocha.conf"

sed -i "s|__HOME__|$HOME|g" "$C/qt6ct/qt6ct.conf" "$C/qt5ct/qt5ct.conf"
