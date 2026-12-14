#!/usr/bin/env bash
# Section 07: Package verification, optional HyprMod, Plymouth splash, and firewall stack.

mkdir -p "$HOME/.local/bin"

missing=""
for c in jq udiskie file-roller wf-recorder qt6ct gsettings notify-send 7z; do
    command -v "$c" >/dev/null || missing="$missing $c"
done
command -v imv >/dev/null || command -v imv-wayland >/dev/null || command -v imv-x11 >/dev/null || missing="$missing imv"
if [ -x /usr/bin/python3 ]; then
    /usr/bin/python3 -c 'import gi' 2>/dev/null || missing="$missing python3-gi"
    /usr/bin/python3 -c 'import gi; gi.require_version("Gtk","4.0"); from gi.repository import Gtk' 2>/dev/null || missing="$missing gir1.2-gtk-4.0"
    /usr/bin/python3 -c 'import gi; gi.require_version("Gtk4LayerShell","1.0"); from gi.repository import Gtk4LayerShell' 2>/dev/null || missing="$missing gir1.2-gtk4layershell-1.0"
else
    missing="$missing python3"
fi
[ -z "$missing" ] || echo "Missing commands:$missing . Install the extras from section 4 of the guide."

if [ "${INSTALL_HYPRMOD:-0}" = "1" ]; then
    sudo apt install -y pipx git lua5.4 python3-gi python3-cairo gir1.2-adw-1 \
        libcairo2-dev libgirepository-2.0-dev pkg-config python3-dev gcc
    if pipx install --system-site-packages git+https://github.com/BlueManCZ/hyprmod.git; then
        echo "HyprMod installed to ~/.local/bin/hyprmod. Run it from a terminal."
    else
        echo "HyprMod install failed, skipping. Everything else is already set up."
    fi
fi

install_bin "bin/apply-bootsplash"
install_bin "bin/apply-firewall"

if [ -t 0 ] && [ -x "$HOME/.local/bin/apply-greeter" ] && [ -f "$C/greetd/greeter.css" ]; then
    expected_greeter_style="${MENU_STYLE:-}"
    if [ -z "$expected_greeter_style" ] && [ -r "$C/sysmenu/style" ]; then
        expected_greeter_style="$(tr -d '[:space:]' < "$C/sysmenu/style" 2>/dev/null || true)"
    fi
    case "${expected_greeter_style,,}" in
        original|bordered) expected_greeter_style="original" ;;
        solid|opaque|flat) expected_greeter_style="solid" ;;
        tinted|half|half-clear|semi|smoke|smoked|translucent|borderless) expected_greeter_style="tinted" ;;
        *) expected_greeter_style="glass" ;;
    esac
    current_greeter_style=""
    [ -r /etc/greetd/style ] && current_greeter_style="$(tr -d '[:space:]' < /etc/greetd/style 2>/dev/null || true)"

    gtkgreet_norm() {
        sed -E \
            -e 's|, url\("file:///etc/greetd/wall\.[^"]*"\)||g' \
            -e 's|background-size: 100% 100%, cover;|background-size: 100% 100%;|g' \
            -e 's|background-position: center, center;|background-position: center;|g' \
            -e 's|background-repeat: no-repeat, no-repeat;|background-repeat: no-repeat;|g' \
            -e '/^box#body \{/,/^\}/ s|background-color: rgba\(24, 24, 37, [0-9.]+\);|background-color: rgba(24, 24, 37, 0.56);|' \
            -e '/^box#body \{/,/^\}/ s~border: (2px solid #cba6f7|none);~border: none;~' \
            "$1"
    }

    env_norm() {
        grep -vx 'start-hyprland-quiet' "$1" 2>/dev/null || true
    }

    toml_norm() {
        sed -E 's/^([[:space:]]*user[[:space:]]*=[[:space:]]*)"(_greetd|greeter)"/\1"__GREETD_USER__"/' "$1" 2>/dev/null || true
    }

    if ! command -v cage >/dev/null 2>&1 \
        || [ ! -x /etc/greetd/t480-greeter ] || [ ! -f /etc/greetd/greeter.css ] \
        || [ ! -f /etc/greetd/gtkgreet.css ] || [ ! -x /etc/greetd/launch-greeter ] \
        || [ ! -x /etc/greetd/launch-cage ] \
        || [ "$current_greeter_style" != "$expected_greeter_style" ] \
        || ! cmp -s "$C/greetd/t480-greeter" /etc/greetd/t480-greeter \
        || ! cmp -s "$C/greetd/greeter.css" /etc/greetd/greeter.css \
        || ! cmp -s <(env_norm "$C/greetd/environments") <(env_norm /etc/greetd/environments) \
        || ! cmp -s "$C/greetd/launch-greeter" /etc/greetd/launch-greeter \
        || ! cmp -s "$C/greetd/launch-cage" /etc/greetd/launch-cage \
        || ! cmp -s <(toml_norm "$C/greetd/config.toml") <(toml_norm /etc/greetd/config.toml) \
        || ! cmp -s <(gtkgreet_norm "$C/greetd/gtkgreet.css") <(gtkgreet_norm /etc/greetd/gtkgreet.css); then
        printf "Install/update Catppuccin Mocha boot login screen (cage + t480-greeter) into /etc/greetd? [Y/n] "
        read -r ans || true
        case "${ans:-Y}" in
            [Yy]*|"")
                if MENU_STYLE="$expected_greeter_style" "$HOME/.local/bin/apply-greeter"; then
                    mkdir -p "$C/sysmenu"
                    printf '%s\n' "$expected_greeter_style" > "$C/sysmenu/style"
                else
                    echo "Skipped /etc/greetd setup; run ~/.local/bin/apply-greeter anytime."
                fi
                ;;
            *) echo "Skipped /etc/greetd setup; run ~/.local/bin/apply-greeter anytime." ;;
        esac
    fi
elif [ ! -t 0 ]; then
    echo "Run ~/.local/bin/apply-greeter to install the Catppuccin Mocha boot login screen into /etc/greetd."
fi

if [ -t 0 ]; then
    if command -v ufw >/dev/null 2>&1 && command -v gufw >/dev/null 2>&1 \
        && command -v opensnitch-ui >/dev/null 2>&1 && [ -x "$HOME/.local/bin/gufw-wayland" ]; then
        printf "Re-apply/update firewall stack (gufw + OpenSnitch with compact floating prompts)? [y/N] "
        read -r fw_ans || true
        case "${fw_ans:-N}" in
            [Yy]*) "$HOME/.local/bin/apply-firewall" || echo "Firewall setup did not finish; run ~/.local/bin/apply-firewall anytime." ;;
            *) echo "Kept existing firewall setup; run ~/.local/bin/apply-firewall anytime to update." ;;
        esac
    else
        printf "Install firewall stack (gufw + OpenSnitch with compact floating prompts)? [Y/n] "
        read -r fw_ans || true
        case "${fw_ans:-Y}" in
            [Yy]*|"") "$HOME/.local/bin/apply-firewall" || echo "Firewall setup did not finish; run ~/.local/bin/apply-firewall anytime." ;;
            *) echo "Skipped firewall setup; run ~/.local/bin/apply-firewall anytime." ;;
        esac
    fi
else
    echo "Run ~/.local/bin/apply-firewall to install gufw + OpenSnitch."
fi

if [ -t 0 ]; then
    printf "Install optional silent boot & Catppuccin Mocha Plymouth splash (%s)? (edits GRUB/initramfs) [y/N] " "${DEFAULT_PLYMOUTH_STYLE:-ring}"
    read -r bs_ans || true
    case "${bs_ans:-N}" in
        [Yy]*) "$HOME/.local/bin/apply-bootsplash" || echo "Skipped boot splash setup; run ~/.local/bin/apply-bootsplash anytime." ;;
        *) echo "Skipped boot splash setup; run ~/.local/bin/apply-bootsplash anytime (STYLE=ring|dots|bar FADE=black|bgrt|0)." ;;
    esac
else
    echo "Optional: run ~/.local/bin/apply-bootsplash for silent boot + Catppuccin Mocha Plymouth splash."
fi
