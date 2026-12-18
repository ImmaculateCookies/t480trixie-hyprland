#!/usr/bin/env bash
# Modular Hyprland rice installer for Lenovo ThinkPad T480 (Debian 13 Trixie)
# Fetches config and helper files from GitHub, or uses local files when run inside a clone.
# Usage: bash install.sh [--only target[,target...]] [--skip section[,...]] [--select] [--list] [--remote]
set -euo pipefail

DEFAULT_REPO="Fenringo/t480trixie-hyprland"
DEFAULT_BRANCH="development"
DEFAULT_SUBDIR=""
DEFAULT_WAYBAR_STYLE="rounded"
DEFAULT_WAYBAR_BORDER="0"
DEFAULT_MENU_STYLE="glass"
DEFAULT_PLYMOUTH_STYLE="ring"

RICE_REPO="${RICE_REPO:-$DEFAULT_REPO}"
RICE_BRANCH="${RICE_BRANCH:-$DEFAULT_BRANCH}"
RICE_SUBDIR="${RICE_SUBDIR:-$DEFAULT_SUBDIR}"
RICE_REMOTE="${RICE_REMOTE:-0}"
SELECT_INTERACTIVE="0"
HAS_ONLY_FLAG="0"
SELECTED_TARGETS=()
SKIPPED_SECTIONS=()

ALL_SECTIONS=(
    "hyprland:01-hyprland.sh:Hyprland config, idle, lock screen, and Alt+Tab shim"
    "greeter:02-greeter.sh:Catppuccin Mocha greetd + cage + unified GTK4 login screen"
    "waybar:03-waybar.sh:Minimal Waybar (rounded/flush), outer border, and tray popup"
    "desktop:04-desktop-apps.sh:Mako notifications, Kitty terminal, Thunar actions, and optional Fuzzel"
    "scripts:05-scripts.sh:Unified sysmenu daemon, systemd watchdog, and helper scripts"
    "theming:06-theming.sh:GTK 3/4, Qt6 (qt6ct), and Qt5 (qt5ct) Catppuccin Mocha palette"
    "system:07-system.sh:Package check, optional HyprMod, Plymouth splash, and firewall"
)

ALL_COMPONENTS=(
    "sysmenu:Unified sysmenu-daemon, systemd unit, and menu client shims"
    "helpers:Hardware OSD, battery-notify, screen recorder toggle, and theme switcher"
    "mako:Notification & OSD daemon config (~/.config/mako/config)"
    "kitty:Translucent Catppuccin Mocha terminal config"
    "thunar:Thunar Open Terminal Here custom action + XFCE kitty helper"
    "fuzzel:Optional Catppuccin Mocha dmenu fallback config"
    "gtk:GTK 3/4 settings, Catppuccin popup/dialog CSS + apply-theme"
    "qt:Qt5 (qt5ct) and Qt6 (qt6ct) Catppuccin Mocha color palettes"
    "greeter-apply:Install and apply unified t480-greeter + cage login screen to /etc/greetd"
    "bootsplash:Install and run Catppuccin Mocha Plymouth boot splash (Takkun)"
    "firewall:Install and configure ufw + gufw-wayland + OpenSnitch firewall"
    "sync-appimages:Install AppImage desktop & .DirIcon sync helper to ~/.local/bin"
)

usage() {
    cat <<EOF
Usage: bash install.sh [options]

Options:
  --only <list>       Install only selected sections or components (comma-separated or repeated)
  --skip <list>       Skip listed sections during full install (comma-separated or repeated)
  -s, --select        Interactively choose specific sections or components to install
  --list              Show all available sections and granular components and exit
  --remote            Fetch files from GitHub even when running inside a local clone
  --repo <owner/name> Override GitHub repository (default: $DEFAULT_REPO)
  --branch <branch>   Override GitHub branch or tag (default: $DEFAULT_BRANCH)
  --subdir <path>     Optional repository subfolder containing install.sh
  -h, --help          Show this help message

Environment overrides:
  RICE_REPO           GitHub repo (default: $DEFAULT_REPO)
  RICE_BRANCH         GitHub branch/tag (default: $DEFAULT_BRANCH)
  RICE_SUBDIR         Optional subfolder inside repo (default: repo root)
  RICE_REMOTE=1       Force remote fetch from GitHub
  WAYBAR_STYLE        rounded | flush (default: $DEFAULT_WAYBAR_STYLE)
  WAYBAR_BORDER       0 | 1 outer border line (default: $DEFAULT_WAYBAR_BORDER)
  MENU_STYLE          glass | tinted | solid | original (default: $DEFAULT_MENU_STYLE)
  INSTALL_HYPRMOD=1   Also install HyprMod GTK settings app via pipx

Examples:
  bash install.sh
  bash install.sh --select
  bash install.sh --only waybar,sysmenu
  bash install.sh --only mako,kitty,fuzzel
  bash install.sh --skip greeter,system
  curl -fsSL https://raw.githubusercontent.com/$DEFAULT_REPO/$DEFAULT_BRANCH/install.sh | bash
EOF
}

list_sections() {
    local entry name script desc
    printf "Sections (run as full groups):\n"
    for entry in "${ALL_SECTIONS[@]}"; do
        IFS=':' read -r name script desc <<< "$entry"
        printf "  %-14s (%-18s) %s\n" "$name" "modules/$script" "$desc"
    done
    printf "\nIndividual components (usable with --only or --select):\n"
    for entry in "${ALL_COMPONENTS[@]}"; do
        IFS=':' read -r name desc <<< "$entry"
        printf "  %-14s %s\n" "$name" "$desc"
    done
}

is_known_section() {
    local target="$1" entry name
    for entry in "${ALL_SECTIONS[@]}"; do
        IFS=':' read -r name _ _ <<< "$entry"
        [ "$name" = "$target" ] && return 0
    done
    return 1
}

is_known_component() {
    local target="$1" entry name
    for entry in "${ALL_COMPONENTS[@]}"; do
        IFS=':' read -r name _ <<< "$entry"
        [ "$name" = "$target" ] && return 0
    done
    return 1
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --only)
            [ "$#" -ge 2 ] || { echo "Missing argument for --only" >&2; exit 1; }
            HAS_ONLY_FLAG="1"
            IFS=',' read -r -a _parts <<< "$2"
            SELECTED_TARGETS+=(${_parts[@]+"${_parts[@]}"})
            shift 2
            ;;
        --only=*)
            HAS_ONLY_FLAG="1"
            IFS=',' read -r -a _parts <<< "${1#--only=}"
            SELECTED_TARGETS+=(${_parts[@]+"${_parts[@]}"})
            shift
            ;;
        --skip)
            [ "$#" -ge 2 ] || { echo "Missing argument for --skip" >&2; exit 1; }
            IFS=',' read -r -a _parts <<< "$2"
            SKIPPED_SECTIONS+=(${_parts[@]+"${_parts[@]}"})
            shift 2
            ;;
        --skip=*)
            IFS=',' read -r -a _parts <<< "${1#--skip=}"
            SKIPPED_SECTIONS+=(${_parts[@]+"${_parts[@]}"})
            shift
            ;;
        -s|--select|--interactive)
            SELECT_INTERACTIVE="1"
            shift
            ;;
        --list)
            list_sections
            exit 0
            ;;
        --remote)
            RICE_REMOTE="1"
            shift
            ;;
        --repo)
            [ "$#" -ge 2 ] || { echo "Missing argument for --repo" >&2; exit 1; }
            RICE_REPO="$2"
            shift 2
            ;;
        --repo=*)
            RICE_REPO="${1#--repo=}"
            shift
            ;;
        --branch)
            [ "$#" -ge 2 ] || { echo "Missing argument for --branch" >&2; exit 1; }
            RICE_BRANCH="$2"
            shift 2
            ;;
        --branch=*)
            RICE_BRANCH="${1#--branch=}"
            shift
            ;;
        --subdir)
            [ "$#" -ge 2 ] || { echo "Missing argument for --subdir" >&2; exit 1; }
            RICE_SUBDIR="$2"
            shift 2
            ;;
        --subdir=*)
            RICE_SUBDIR="${1#--subdir=}"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1 (try --help)" >&2
            exit 1
            ;;
    esac
done

# Reject root execution after handling --help / --list
[ "$(id -u)" -ne 0 ] || { echo "Run without sudo." >&2; exit 1; }

# Validate repository slug, branch name, and optional subdir
case "$RICE_REPO" in
    *..*|/*|*/) echo "Invalid RICE_REPO='$RICE_REPO'." >&2; exit 1 ;;
esac
if ! [[ "$RICE_REPO" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]]; then
    echo "Invalid RICE_REPO='$RICE_REPO' (expected owner/repo)." >&2
    exit 1
fi
case "$RICE_BRANCH" in
    *..*|/*|*/) echo "Invalid RICE_BRANCH='$RICE_BRANCH'." >&2; exit 1 ;;
esac
if ! [[ "$RICE_BRANCH" =~ ^[A-Za-z0-9._/-]+$ ]]; then
    echo "Invalid RICE_BRANCH='$RICE_BRANCH'." >&2
    exit 1
fi
RICE_SUBDIR="${RICE_SUBDIR#/}"
RICE_SUBDIR="${RICE_SUBDIR%/}"
case "$RICE_SUBDIR" in
    *..*) echo "Invalid RICE_SUBDIR='$RICE_SUBDIR'." >&2; exit 1 ;;
esac

# Interactive selection menu when --select is passed
if [ "$SELECT_INTERACTIVE" = "1" ]; then
    if [ ! -t 0 ]; then
        echo "--select requires an interactive terminal (use --only <targets> when piping)." >&2
        exit 1
    fi
    PICK_KEYS=()
    idx=1
    printf "\nSelect sections or components to install:\n\n"
    printf "  [Sections]\n"
    for entry in "${ALL_SECTIONS[@]}"; do
        IFS=':' read -r name _ desc <<< "$entry"
        printf "  %2d) %-14s %s\n" "$idx" "$name" "$desc"
        PICK_KEYS+=("$name")
        idx=$((idx + 1))
    done
    printf "\n  [Individual Components]\n"
    for entry in "${ALL_COMPONENTS[@]}"; do
        IFS=':' read -r name desc <<< "$entry"
        printf "  %2d) %-14s %s\n" "$idx" "$name" "$desc"
        PICK_KEYS+=("$name")
        idx=$((idx + 1))
    done
    printf "\nEnter numbers or names separated by spaces/commas (or 'all') [all]: "
    read -r pick_line || true
    pick_line="${pick_line//,/ }"
    if [ -n "${pick_line// }" ] && [ "${pick_line// }" != "all" ]; then
        SELECTED_TARGETS=()
        for tok in $pick_line; do
            if [[ "$tok" =~ ^[0-9]+$ ]]; then
                n=$((tok - 1))
                if [ "$n" -ge 0 ] && [ "$n" -lt "${#PICK_KEYS[@]}" ]; then
                    SELECTED_TARGETS+=("${PICK_KEYS[$n]}")
                else
                    echo "Selection out of range: $tok" >&2
                    exit 1
                fi
            else
                SELECTED_TARGETS+=("$tok")
            fi
        done
    fi
fi

# Detect local clone when invoked from disk (safe when piped via curl | bash)
RICE_LOCAL_DIR=""
SCRIPT_PATH="${BASH_SOURCE[0]:-}"
if [ "$RICE_REMOTE" != "1" ] && [ -n "$SCRIPT_PATH" ] && [ -f "$SCRIPT_PATH" ]; then
    _candidate="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
    if [ -f "$_candidate/lib/common.sh" ] && [ -d "$_candidate/config" ] && [ -d "$_candidate/bin" ]; then
        RICE_LOCAL_DIR="$_candidate"
    fi
fi

if [ -n "$RICE_SUBDIR" ]; then
    RICE_RAW_BASE="https://raw.githubusercontent.com/${RICE_REPO}/${RICE_BRANCH}/${RICE_SUBDIR}"
else
    RICE_RAW_BASE="https://raw.githubusercontent.com/${RICE_REPO}/${RICE_BRANCH}"
fi
RICE_TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/t480-rice.XXXXXX")"
trap 'rm -rf "$RICE_TMP_DIR"' EXIT

bootstrap_fetch() {
    local rel="$1" dest="$2"
    if [ -n "$RICE_LOCAL_DIR" ]; then
        cp "$RICE_LOCAL_DIR/$rel" "$dest"
        return 0
    fi
    local url="${RICE_RAW_BASE}/${rel}"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest" || {
            echo "Failed to download: $url" >&2
            echo "Make sure the modular folders (lib/, modules/, config/, bin/) are pushed to ${RICE_REPO} (${RICE_BRANCH})." >&2
            exit 1
        }
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url" || {
            echo "Failed to download: $url" >&2
            echo "Make sure the modular folders (lib/, modules/, config/, bin/) are pushed to ${RICE_REPO} (${RICE_BRANCH})." >&2
            exit 1
        }
    else
        echo "Missing curl or wget. Install curl first: sudo apt install -y curl" >&2
        exit 1
    fi
}

C="$HOME/.config"
STAMP="$(date +%s)"
export C STAMP RICE_REPO RICE_BRANCH RICE_SUBDIR RICE_RAW_BASE RICE_LOCAL_DIR RICE_TMP_DIR DEFAULT_PLYMOUTH_STYLE

bootstrap_fetch "lib/common.sh" "$RICE_TMP_DIR/common.sh"
# shellcheck source=lib/common.sh
source "$RICE_TMP_DIR/common.sh"

# Validate --skip targets
for sk in ${SKIPPED_SECTIONS[@]+"${SKIPPED_SECTIONS[@]}"}; do
    [ -n "$sk" ] || continue
    if ! is_known_section "$sk" && ! is_known_component "$sk"; then
        echo "Unknown skip target: '$sk'. Run with --list to see valid options." >&2
        exit 1
    fi
done

is_skipped() {
    local candidate="$1" sk
    for sk in ${SKIPPED_SECTIONS[@]+"${SKIPPED_SECTIONS[@]}"}; do
        [ "$candidate" = "$sk" ] && return 0
    done
    return 1
}

# Resolve selected targets (deduplicated)
RUN_LIST=()
add_unique_target() {
    local candidate="$1" existing
    is_skipped "$candidate" && return 0
    for existing in ${RUN_LIST[@]+"${RUN_LIST[@]}"}; do
        [ "$existing" = "$candidate" ] && return 0
    done
    RUN_LIST+=("$candidate")
}

if [ "${#SELECTED_TARGETS[@]}" -eq 0 ]; then
    if [ "$HAS_ONLY_FLAG" = "1" ]; then
        echo "--only requires at least one section or component name. Run with --list to see valid options." >&2
        exit 1
    fi
    for entry in "${ALL_SECTIONS[@]}"; do
        IFS=':' read -r name _ _ <<< "$entry"
        add_unique_target "$name"
    done
else
    non_empty_targets="0"
    for req in "${SELECTED_TARGETS[@]}"; do
        [ -n "$req" ] || continue
        non_empty_targets="1"
        if is_known_section "$req" || is_known_component "$req"; then
            add_unique_target "$req"
        else
            echo "Unknown section or component: '$req'. Run with --list to see valid options." >&2
            exit 1
        fi
    done
    if [ "$HAS_ONLY_FLAG" = "1" ] && [ "$non_empty_targets" = "0" ]; then
        echo "--only requires at least one section or component name. Run with --list to see valid options." >&2
        exit 1
    fi
fi

if [ "${#RUN_LIST[@]}" -eq 0 ]; then
    echo "Nothing left to install after --skip filter."
    exit 0
fi

needs_waybar_prompts="0"
needs_menu_prompts="0"
for s in "${RUN_LIST[@]}"; do
    if [ "$s" = "waybar" ] || [ "$s" = "hyprland" ]; then
        needs_waybar_prompts="1"
    fi
    if [ "$s" = "hyprland" ] || [ "$s" = "scripts" ] || [ "$s" = "sysmenu" ] || [ "$s" = "greeter" ] || [ "$s" = "greeter-apply" ] || [ "$s" = "system" ]; then
        needs_menu_prompts="1"
    fi
done

if [ "$needs_waybar_prompts" = "1" ]; then
    prompt_waybar_options "$DEFAULT_WAYBAR_STYLE" "$DEFAULT_WAYBAR_BORDER"
fi

if [ "$needs_menu_prompts" = "1" ]; then
    prompt_menu_options "$DEFAULT_MENU_STYLE"
fi

if [ -n "$RICE_LOCAL_DIR" ]; then
    log_step "Source: local directory ($RICE_LOCAL_DIR)"
else
    log_step "Source: GitHub ($RICE_REPO @ $RICE_BRANCH)"
fi

for target in "${RUN_LIST[@]}"; do
    if is_known_section "$target"; then
        for entry in "${ALL_SECTIONS[@]}"; do
            IFS=':' read -r name script desc <<< "$entry"
            if [ "$name" = "$target" ]; then
                log_step "Section: $name ($desc)"
                mod_file="$RICE_TMP_DIR/$script"
                fetch_repo_file "modules/$script" "$mod_file"
                # shellcheck disable=SC1090
                source "$mod_file"
                break
            fi
        done
    else
        for entry in "${ALL_COMPONENTS[@]}"; do
            IFS=':' read -r name desc <<< "$entry"
            if [ "$name" = "$target" ]; then
                log_step "Component: $name ($desc)"
                run_component "$name"
                break
            fi
        done
    fi
done

if [ "${#SELECTED_TARGETS[@]}" -eq 0 ] && [ "${#SKIPPED_SECTIONS[@]}" -eq 0 ]; then
    echo "Done. Now reboot: sudo reboot"
else
    echo "Done. Installed: ${RUN_LIST[*]}"
fi
