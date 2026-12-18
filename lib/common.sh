#!/usr/bin/env bash
# Shared helper library for modular t480trixie-hyprland installer.

log_step() {
    printf '\n==> %s\n' "$1"
}

backup() {
    if [ -e "$1" ]; then
        cp "$1" "$1.bak-$STAMP"
    fi
}

fetch_repo_file() {
    local rel="$1" dest="$2"
    local tmp="${RICE_TMP_DIR}/dl.$(printf '%s' "$rel" | tr '/' '_').$$"

    if [ -n "${RICE_LOCAL_DIR:-}" ]; then
        if [ ! -f "$RICE_LOCAL_DIR/$rel" ]; then
            echo "Missing local file: $RICE_LOCAL_DIR/$rel" >&2
            return 1
        fi
        cp "$RICE_LOCAL_DIR/$rel" "$tmp"
    else
        local url="${RICE_RAW_BASE}/${rel}"
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL "$url" -o "$tmp" || {
                rm -f "$tmp"
                echo "Failed to fetch: $url" >&2
                return 1
            }
        elif command -v wget >/dev/null 2>&1; then
            wget -qO "$tmp" "$url" || {
                rm -f "$tmp"
                echo "Failed to fetch: $url" >&2
                return 1
            }
        else
            echo "Missing curl or wget." >&2
            return 1
        fi
    fi

    mkdir -p "$(dirname "$dest")"
    mv "$tmp" "$dest"
}

install_cfg() {
    local rel="$1" dest="$2" mode="${3:-0644}"
    local staged="${RICE_TMP_DIR}/stage.$(printf '%s' "$rel" | tr '/' '_').$$"
    fetch_repo_file "$rel" "$staged"
    mkdir -p "$(dirname "$dest")"
    backup "$dest"
    mv "$staged" "$dest"
    chmod "$mode" "$dest"
    printf '  [cfg] %s\n' "${dest/#$HOME/\~}"
}

install_bin() {
    local rel="$1" name="${2:-$(basename "$1")}"
    local dest="$HOME/.local/bin/$name"
    install_cfg "$rel" "$dest" 0755
}

prompt_waybar_options() {
    local default_style="${1:-rounded}"
    local default_border="${2:-0}"

    if [ -z "${WAYBAR_STYLE:-}" ]; then
        if [ -t 0 ]; then
            if [ "$default_style" = "flush" ]; then
                printf "Waybar style: [1] Rounded (floating, fitted to gaps)  [2] Flush (full-width, flat) [2]: "
                read -r wb_choice || true
                case "${wb_choice:-2}" in
                    1|rounded|r|R) WAYBAR_STYLE="rounded" ;;
                    *) WAYBAR_STYLE="flush" ;;
                esac
            else
                printf "Waybar style: [1] Rounded (floating, fitted to gaps)  [2] Flush (full-width, flat) [1]: "
                read -r wb_choice || true
                case "${wb_choice:-1}" in
                    2|flush|f|F) WAYBAR_STYLE="flush" ;;
                    *) WAYBAR_STYLE="rounded" ;;
                esac
            fi
        else
            WAYBAR_STYLE="$default_style"
        fi
    fi
    case "$WAYBAR_STYLE" in
        rounded|flush) ;;
        *) echo "Invalid WAYBAR_STYLE='$WAYBAR_STYLE' (use 'rounded' or 'flush')." >&2; exit 1 ;;
    esac
    echo "Waybar style: $WAYBAR_STYLE"

    if [ -z "${WAYBAR_BORDER:-}" ]; then
        if [ -t 0 ]; then
            if [ "$default_border" = "1" ]; then
                printf "Waybar outer border line? [Y/n]: "
                read -r wb_border_ans || true
                case "${wb_border_ans:-Y}" in
                    [Nn]*|0|off|OFF|false) WAYBAR_BORDER="0" ;;
                    *) WAYBAR_BORDER="1" ;;
                esac
            else
                printf "Waybar outer border line? [y/N]: "
                read -r wb_border_ans || true
                case "${wb_border_ans:-N}" in
                    [Yy]*|1|on|ON|true) WAYBAR_BORDER="1" ;;
                    *) WAYBAR_BORDER="0" ;;
                esac
            fi
        else
            WAYBAR_BORDER="$default_border"
        fi
    fi
    case "$WAYBAR_BORDER" in
        1|y|Y|yes|YES|on|ON|true) WAYBAR_BORDER="1" ;;
        0|n|N|no|NO|off|OFF|false) WAYBAR_BORDER="0" ;;
        *) echo "Invalid WAYBAR_BORDER='$WAYBAR_BORDER' (use '0' or '1')." >&2; exit 1 ;;
    esac
    echo "Waybar outer border: $([ "$WAYBAR_BORDER" = "1" ] && echo on || echo off)"

    export WAYBAR_STYLE WAYBAR_BORDER
}

prompt_menu_options() {
    local default_style="${1:-glass}"

    if [ -z "${MENU_STYLE:-}" ] && [ -n "${C:-}" ] && [ -r "$C/sysmenu/style" ]; then
        local saved_style=""
        saved_style="$(tr -d '[:space:]' < "$C/sysmenu/style" 2>/dev/null || true)"
        case "${saved_style,,}" in
            glass|tinted|solid|original) default_style="${saved_style,,}" ;;
        esac
    fi

    if [ -z "${MENU_STYLE:-}" ]; then
        if [ -t 0 ]; then
            local def_num="1"
            case "$default_style" in
                tinted|half|half-clear|semi|smoke|smoked|translucent|borderless) def_num="2" ;;
                solid|opaque|flat) def_num="3" ;;
                original|bordered) def_num="4" ;;
            esac
            printf "System menu & login style: [1] Glass (clear blur)  [2] Tinted (half-clear blur)  [3] Solid (full opaque, no border)  [4] Original (solid + mauve border) [%s]: " "$def_num"
            read -r menu_choice || true
            case "${menu_choice:-$def_num}" in
                1|glass|g|G|frosted|blur) MENU_STYLE="glass" ;;
                2|tinted|t|T|half|half-clear|semi|smoke|smoked|translucent|borderless) MENU_STYLE="tinted" ;;
                3|solid|s|S|opaque|flat) MENU_STYLE="solid" ;;
                4|original|o|O|bordered) MENU_STYLE="original" ;;
                *) MENU_STYLE="$default_style" ;;
            esac
        else
            MENU_STYLE="$default_style"
        fi
    fi
    case "${MENU_STYLE,,}" in
        glass|frosted|blur) MENU_STYLE="glass" ;;
        tinted|half|half-clear|semi|smoke|smoked|translucent|borderless) MENU_STYLE="tinted" ;;
        solid|opaque|flat) MENU_STYLE="solid" ;;
        original|bordered) MENU_STYLE="original" ;;
        *) echo "Invalid MENU_STYLE='$MENU_STYLE' (use 'glass', 'tinted', 'solid', or 'original')." >&2; exit 1 ;;
    esac
    echo "System menu style: $MENU_STYLE"

    export MENU_STYLE
}

run_component() {
    local target="$1"
    case "$target" in
        sysmenu)
            mkdir -p "$HOME/.local/bin" "$C/systemd/user" "$C/sysmenu"
            install_cfg "config/systemd/user/sysmenu.service" "$C/systemd/user/sysmenu.service"
            printf '%s\n' "${MENU_STYLE:-glass}" > "$C/sysmenu/style"
            for script_name in \
                sysmenu-daemon \
                sysmenu \
                screenshot \
                clipboard \
                keybinds \
                power-menu \
                alttab \
                tray-drawer-toggle \
                waybar-open \
                rice-tray-start \
                rice-health \
                rice-health-ui; do
                install_bin "bin/$script_name"
            done
            rm -f \
                "$HOME/.local/bin/power-menu-daemon" \
                "$HOME/.local/bin/alttab-daemon" \
                "$HOME/.local/bin/tray-backdrop" \
                "$HOME/.local/bin/window-switcher"
            if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
                systemctl --user daemon-reload >/dev/null 2>&1 || true
            fi
            "$HOME/.local/bin/sysmenu" style "${MENU_STYLE:-glass}" >/dev/null 2>&1 || true
            if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
                "$HOME/.local/bin/sysmenu" restart || echo "Warning: sysmenu-daemon failed to start. Run: sysmenu logs"
            fi
            ;;
        helpers)
            mkdir -p "$HOME/.local/bin" "$HOME/Videos"
            for script_name in osd battery-notify rec-toggle apply-theme; do
                install_bin "bin/$script_name"
            done
            if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
                pkill -u "$(id -un)" -f '[l]ocal/bin/battery-notify' 2>/dev/null || true
                setsid "$HOME/.local/bin/battery-notify" >/dev/null 2>&1 </dev/null &
            fi
            ;;
        sync-appimages)
            mkdir -p "$HOME/.local/bin" "$HOME/Applications"
            install_bin "bin/sync-appimages"
            ;;
        mako)
            mkdir -p "$C/mako"
            install_cfg "config/mako/config" "$C/mako/config"
            if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v makoctl >/dev/null 2>&1; then
                makoctl reload >/dev/null 2>&1 || true
            fi
            ;;
        kitty)
            mkdir -p "$C/kitty"
            install_cfg "config/kitty/kitty.conf" "$C/kitty/kitty.conf"
            ;;
        thunar)
            mkdir -p "$C/Thunar" "$C/xfce4"
            install_cfg "config/Thunar/uca.xml" "$C/Thunar/uca.xml"
            install_cfg "config/xfce4/helpers.rc" "$C/xfce4/helpers.rc"
            ;;
        fuzzel)
            mkdir -p "$C/fuzzel"
            install_cfg "config/fuzzel/fuzzel.ini" "$C/fuzzel/fuzzel.ini"
            ;;
        gtk)
            mkdir -p "$C/gtk-3.0" "$C/gtk-4.0" "$HOME/.local/bin"
            install_cfg "config/gtk/settings.ini" "$C/gtk-3.0/settings.ini"
            install_cfg "config/gtk/settings.ini" "$C/gtk-4.0/settings.ini"
            install_cfg "config/gtk/gtk-3.0.css" "$C/gtk-3.0/gtk.css"
            install_cfg "config/gtk/gtk-4.0.css" "$C/gtk-4.0/gtk.css"
            install_bin "bin/apply-theme"
            if [ -x "$HOME/.local/bin/apply-theme" ]; then
                "$HOME/.local/bin/apply-theme" >/dev/null 2>&1 || true
            fi
            ;;
        qt)
            mkdir -p "$C/qt6ct/colors" "$C/qt5ct/colors"
            install_cfg "config/qt6ct/qt6ct.conf" "$C/qt6ct/qt6ct.conf"
            install_cfg "config/qt6ct/colors/catppuccin-mocha.conf" "$C/qt6ct/colors/catppuccin-mocha.conf"
            install_cfg "config/qt5ct/qt5ct.conf" "$C/qt5ct/qt5ct.conf"
            install_cfg "config/qt5ct/colors/catppuccin-mocha.conf" "$C/qt5ct/colors/catppuccin-mocha.conf"
            sed -i "s|__HOME__|$HOME|g" "$C/qt6ct/qt6ct.conf" "$C/qt5ct/qt5ct.conf"
            ;;
        greeter-apply)
            mkdir -p "$C/greetd" "$C/sysmenu" "$HOME/.local/bin"
            printf '%s\n' "${MENU_STYLE:-glass}" > "$C/sysmenu/style"
            install_cfg "config/greetd/t480-greeter" "$C/greetd/t480-greeter" 0755
            install_cfg "config/greetd/greeter.css" "$C/greetd/greeter.css"
            install_cfg "config/greetd/gtkgreet.css" "$C/greetd/gtkgreet.css"
            install_cfg "config/greetd/environments" "$C/greetd/environments"
            install_cfg "config/greetd/launch-greeter" "$C/greetd/launch-greeter" 0755
            install_cfg "config/greetd/launch-cage" "$C/greetd/launch-cage" 0755
            install_cfg "config/greetd/config.toml" "$C/greetd/config.toml"
            install_bin "bin/apply-greeter"
            if [ -x "$HOME/.local/bin/sysmenu" ]; then
                "$HOME/.local/bin/sysmenu" style "${MENU_STYLE:-glass}" >/dev/null 2>&1 || true
            fi
            MENU_STYLE="${MENU_STYLE:-glass}" "$HOME/.local/bin/apply-greeter"
            ;;
        bootsplash)
            mkdir -p "$HOME/.local/bin"
            install_bin "bin/apply-bootsplash"
            "$HOME/.local/bin/apply-bootsplash"
            ;;
        firewall)
            mkdir -p "$HOME/.local/bin"
            install_bin "bin/apply-firewall"
            "$HOME/.local/bin/apply-firewall"
            ;;
        *)
            echo "Unknown component: $target" >&2
            return 1
            ;;
    esac
}
