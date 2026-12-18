-- ~/.config/hypr/hyprland.lua  (Catppuccin Mocha, ThinkPad T480)
local mod      = "SUPER"
local terminal = "kitty"
local menu     = "sh -c '$HOME/.local/bin/sysmenu open launcher'"
local files    = "thunar"
local browser  = "firefox-esr"

-- Screen: use scale 1.5 on the WQHD panel
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.25 })

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'rt=\"${XDG_RUNTIME_DIR:-/tmp/sysmenu-$(id -u)}\"; mkdir -p \"$rt/rice-logs\"; date +%s > \"$rt/rice-session-start\"; printf \"init\\n\" > \"$rt/rice-tray-starting\"; printf \"0\\n\" > \"$rt/waybar-tray-open\"'")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS DISPLAY && dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS DISPLAY && systemctl --user start hyprpolkitagent")
    hl.exec_cmd("waybar")
    hl.exec_cmd("sh -c 'exec \"$HOME/.local/bin/sysmenu\" start'")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("sh -c 'exec \"$HOME/.local/bin/rice-tray-start\"'")
    hl.exec_cmd("sh -c '$HOME/.local/bin/apply-theme'")
    hl.exec_cmd("sh -c '$HOME/.local/bin/battery-notify'")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("sh -c 'if [ -f ~/Pictures/wall.png ]; then exec swaybg -i ~/Pictures/wall.png -m fit -c \"#1e1e2e\"; elif [ -f ~/Pictures/wall.jpg ]; then exec swaybg -i ~/Pictures/wall.jpg -m fill -c \"#1e1e2e\"; elif [ -f ~/Pictures/wall.jpeg ]; then exec swaybg -i ~/Pictures/wall.jpeg -m fill -c \"#1e1e2e\"; elif [ -f ~/Pictures/wall.webp ]; then exec swaybg -i ~/Pictures/wall.webp -m fill -c \"#1e1e2e\"; else exec swaybg -c \"#1e1e2e\"; fi'")
end)

hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 10,
        border_size = 2,
        col = {
            active_border = { colors = { "rgba(cba6f7ff)", "rgba(89b4faff)" }, angle = 45 },
            inactive_border = "rgba(313244ff)",
        },
        layout = "dwindle",
    },
    decoration = {
        rounding = 10,
        inactive_opacity = 0.95,
        shadow = { enabled = false },
        blur = { enabled = true, size = 5, passes = 2 },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        touchpad = { natural_scroll = true },
    },
    xwayland = { force_zero_scaling = true },
})

hl.curve("smooth", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "smooth", style = "popin 85%" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "smooth" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "smooth", style = "slide" })

hl.layer_rule({ match = { namespace = "sysmenu-backdrop" }, no_anim = true })
hl.layer_rule({ match = { namespace = "sysmenu-power" }, no_anim = true, blur = true, ignore_alpha = 0.45 })
hl.layer_rule({ match = { namespace = "sysmenu-launcher" }, no_anim = true, blur = true, ignore_alpha = 0.45 })
hl.layer_rule({ match = { namespace = "sysmenu-keybinds" }, no_anim = true, blur = true, ignore_alpha = 0.45 })
hl.layer_rule({ match = { namespace = "sysmenu-screenshot" }, no_anim = true, blur = true, ignore_alpha = 0.45 })
hl.layer_rule({ match = { namespace = "sysmenu-alttab" }, no_anim = true, blur = true, ignore_alpha = 0.45 })
hl.layer_rule({ match = { namespace = "sysmenu-clipboard" }, no_anim = true, blur = true, ignore_alpha = 0.45 })
hl.layer_rule({ match = { namespace = "sysmenu-tray-backdrop" }, no_anim = true })
hl.layer_rule({ match = { namespace = "rice-health-backdrop" }, no_anim = true })
hl.layer_rule({ match = { namespace = "rice-health-ui" }, no_anim = true })
hl.layer_rule({ match = { namespace = "selection" }, no_anim = true })
hl.layer_rule({ match = { namespace = "waybar" }, no_anim = true })

-- Interactive popup handling:
-- 1) Anchored in-app menus/popovers/bubbles (e.g. Brave's 3-bar menu, extension bubbles):
--    float in place (center = false, natural size) so dwindle never tiles them oversized,
--    and never pull them into the middle of the screen.
-- 2) Separate interactive dialog windows (modals, dialog xdg_tags, portals, polkit/pinentry,
--    and explicit dialog titles): float, clamp <= 1080x740, and center.
hl.window_rule({
    name = "xdg-tag-inapp-popups-float",
    match = { xdg_tag = "^(.*([Pp]opup|[Mm]enu|[Pp]opover|[Bb]ubble|[Tt]ooltip).*)$" },
    float = true,
    center = false,
})
hl.window_rule({
    name = "chromium-extension-popups-float",
    match = {
        class = "^(.*[Bb]rave.*|.*[Cc]hromium.*|.*[Gg]oogle-[Cc]hrome.*|.*[Vv]ivaldi.*|.*[Mm]icrosoft-[Ee]dge.*|.*[Oo]pera.*)$",
        title = "^(Extension: .*)$",
    },
    float = true,
    center = false,
})
hl.window_rule({
    name = "browser-untitled-popups-float",
    match = {
        class = "^([Bb]rave(-browser.*)?|com\\.brave\\.Browser|[Cc]hromium(-browser)?|[Gg]oogle-[Cc]hrome.*|[Vv]ivaldi.*|[Mm]icrosoft-edge.*|[Oo]pera)$",
        title = "^(|[Uu]ntitled|[Bb]rave|[Bb]rave [Bb]rowser|[Cc]hromium|[Gg]oogle [Cc]hrome|[Vv]ivaldi|[Mm]icrosoft [Ee]dge|[Oo]pera|[Aa]pp ?[Mm]enu|[Mm]enu|[Cc]ustomize and control .*)$",
    },
    float = true,
    center = false,
})
hl.window_rule({
    name = "modal-popups-center",
    match = { modal = true },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "xdg-tag-dialogs-center",
    match = { xdg_tag = "^(.*([Dd]ialog|[Mm]odal|[Aa]lert|[Cc]hooser|[Pp]icker|[Pp]rompt).*)$" },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "portal-popups-center",
    match = { class = "^([Xx]dg-desktop-portal.*|hyprland-share-picker|org\\.freedesktop\\.impl\\.portal\\..*)$" },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "polkit-popups-center",
    match = {
        class = "^(hyprpolkitagent|polkit-.*|org\\.kde\\.polkit-.*|lxqt-policykit-agent|gcr-prompter|pinentry.*|org\\.gnupg\\.pinentry.*|.*ssh-askpass.*|zenity|yad|kdialog|[Xx]dialog|gxmessage|xmessage)$",
    },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "thunar-popups-center",
    match = {
        class = "^([Tt]hunar)$",
        title = "^(File Operation Progress|Confirm to replace files|Rename .*|Create New Folder|Create Document|Properties|Preferences|Configure .*|Open With.*|Attention|Error|Question)$",
    },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "firefox-popups-center",
    match = {
        class = "^(firefox.*|[Ll]ibrewolf.*|[Ww]aterfox.*|[Tt]hunderbird.*)$",
        title = "^(Library|About ((Mozilla )?Firefox|LibreWolf|Waterfox|Thunderbird)( ESR)?|Page Info|Clear Recent History|File Upload|Open File|Open Files|Save As|Save Image|Save Link As|Print|Enter name of file to save to.*|Picture-in-Picture|Add-ons Manager)$",
    },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "chromium-popups-center",
    match = {
        class = "^(.*[Bb]rave.*|.*[Cc]hromium.*|.*[Gg]oogle-[Cc]hrome.*|.*[Vv]ivaldi.*|.*[Mm]icrosoft-[Ee]dge.*|.*[Oo]pera.*)$",
        title = "^(Save File|Save As|Save Image|Save Page|Open File|Open Files|Open Folder|Select Folder|Select File|All Files|Print|Clear browsing data|Task Manager|About (Brave|Chromium|Google Chrome|Vivaldi|Microsoft Edge|Opera))$",
    },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "file-roller-popups-center",
    match = {
        class = "^(org\\.gnome\\.FileRoller|file-roller)$",
        title = "^(Extract|Compress|Password.*|Copying.*|Moving.*|Deleting.*|Adding.*)$",
    },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({
    name = "dialog-titles-center",
    match = {
        title = "^((Open|Save|Select|Choose|Browse|Pick|Attach|Import|Export|Upload|Download|Extract|Compress) ((a |an )?(File|Files|Folder|Directory|Image|Location|Workspace|Archive|Project|Document))?( As)?(\\.\\.\\.|…)?|All Files|File Upload|Enter name of file to save.*|Print( Preview| Setup|\\.\\.\\.|…)?|Page Setup|Page Info|Authentication Required|Authorization Required|Password Required|Passphrase Required|PIN Required|Enter (Password|Passphrase|PIN)|Unlock .*(Keyring|Vault|Database|Wallet)|Confirm(ation)?( to [Rr]eplace| [Dd]elete| [Rr]emove| [Oo]verwrite| [Cc]lose| [Ee]xit| [Qq]uit| [Cc]hanges)?|Properties|Keyboard Shortcuts|Create New Folder|Create Document|Rename .*|File Operation Progress|Clear Recent History|Clear browsing data)$",
    },
    float = true,
    center = true,
    max_size = { 1080, 740 },
})
hl.window_rule({ name = "gufw-float", match = { class = "^(gufw(\\.py)?|Gufw)$" }, float = true, center = true, max_size = { 1080, 740 } })
hl.window_rule({ name = "nm-editor-float", match = { class = "^(nm-connection-editor)$" }, float = true, center = true, max_size = { 1080, 740 } })
hl.window_rule({ name = "pavucontrol-float", match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol)$" }, float = true, center = true, max_size = { 1080, 740 } })
hl.window_rule({ name = "blueman-float", match = { class = "^(\\.?blueman-(manager|adapters|services|assistant|sendto)(-wrapped)?)$" }, float = true, center = true, max_size = { 1080, 740 } })
hl.window_rule({ name = "udiskie-float", match = { class = "^(udiskie)$" }, float = true, center = true, max_size = { 1080, 740 } })
hl.window_rule({ name = "qtct-float", match = { class = "^(qt5ct|qt6ct)$" }, float = true, center = true, max_size = { 1080, 740 } })
hl.window_rule({ name = "rice-health-float", match = { class = "^(org\\.t480rice\\.HealthViewer)$" }, float = true, center = true, max_size = { 1080, 740 } })

-- OpenSnitch (Qt5 UI, class "opensnitch_ui" or "opensnitch-ui"): placed AFTER generic modal rules
-- so explicit center = false + top-right move overrides center = true cleanly.
hl.window_rule({ name = "opensnitch-float", match = { class = "^(opensnitch[_-]ui)$" }, float = true, center = true, max_size = { 1080, 740 } })
-- The connection prompt (title "OpenSnitch"): keep its own compact size, park it
-- top-right under waybar and show it on every workspace. The stats window
-- ("OpenSnitch Network Statistics") does not match and just floats normally.
-- Fallback if the corner placement misbehaves: replace `move = ...` with `center = true`.
hl.window_rule({
    name = "opensnitch-prompt",
    match = { class = "^(opensnitch[_-]ui)$", title = "^OpenSnitch( v[0-9.]+)?$" },
    float = true,
    pin = true,
    center = false,
    move = { "monitor_w - window_w - 14", 52 },
})

-- Dynamic popup hooks:
-- * Separate dialog windows whose title updates *after* mapping (e.g. Save File / Open File /
--   auth prompts) are floated, clamped <= 1080x740, and centered.
-- * Anchored in-app browser menus/bubbles (e.g. Brave's 3-bar menu) are kept floating in place
--   (never tiled oversized and never centered); real new browser windows (Ctrl+N) automatically
--   un-float back into tiling as soon as their document tab title appears.
local handled_popups = {}
local auto_floated_menus = {}
local browser_tile_watch = {}

local function normalize_address(addr)
    if addr == nil then return nil end
    local s = tostring(addr)
    if s == "" then return nil end
    if not s:match("^0x") then
        s = "0x" .. s
    end
    return s
end

local function is_true(v)
    return (v == true) or (type(v) == "number" and v ~= 0)
end

local function is_fullscreen_window(w)
    return is_true(w.fullscreen)
end

local function is_skipped_popup_class(cls)
    local c = cls:lower()
    if c == "" then return false end
    if c:match("^opensnitch[_%-]ui$") or c == "waybar" or c:match("^sysmenu") or c == "mako" then
        return true
    end
    return false
end

local function is_terminal_class(cls)
    local c = cls:lower()
    return c == "kitty" or c == "alacritty" or c == "foot" or c:match("wezterm") ~= nil
        or c:match("terminal") ~= nil or c == "konsole" or c == "terminator"
        or c == "urxvt" or c == "st"
end

local function is_portal_or_dialog_class(cls)
    local c = cls:lower()
    return c:match("xdg%-desktop%-portal") ~= nil
        or c:match("^org%.freedesktop%.impl%.portal%.") ~= nil
        or c == "hyprland-share-picker"
        or c:match("polkit") ~= nil
        or c:match("pinentry") ~= nil
        or c == "gcr-prompter"
        or c == "zenity" or c == "yad" or c == "kdialog"
end

-- Firefox/LibreWolf/Waterfox under MOZ_ENABLE_WAYLAND=1 use native xdg_popup surfaces for
-- menus; only Chromium-family browsers spawn top-level windows for anchored menus/bubbles.
local function is_gecko_browser_class(cls)
    local c = cls:lower()
    return c:match("firefox") ~= nil or c:match("librewolf") ~= nil or c:match("waterfox") ~= nil
end

local function is_chromium_browser_class(cls)
    local c = cls:lower()
    return c:match("brave") ~= nil or c:match("chromium") ~= nil or c:match("google%-chrome") ~= nil
        or c:match("vivaldi") ~= nil or c:match("microsoft%-edge") ~= nil or c:match("opera") ~= nil
end

local function is_browser_class(cls)
    return is_gecko_browser_class(cls) or is_chromium_browser_class(cls)
end

local function has_existing_pid_window(w)
    if not w or not w.pid or w.pid <= 0 or type(hl.get_windows) ~= "function" then
        return false
    end
    local self_addr = normalize_address(w.address)
    local ok, wins = pcall(hl.get_windows)
    if not ok or type(wins) ~= "table" then
        return false
    end
    for _, win in ipairs(wins) do
        local win_addr = normalize_address(win and win.address)
        if win and win.pid == w.pid and win_addr and win_addr ~= self_addr then
            return true
        end
    end
    return false
end

local DOCUMENT_TAB_SUFFIXES = {
    "Mozilla Firefox Private Browsing",
    "Mozilla Firefox ESR",
    "Mozilla Firefox",
    "Firefox ESR",
    "Firefox Developer Edition",
    "Firefox",
    "LibreWolf",
    "Waterfox",
    "Brave",
    "Chromium",
    "Google Chrome",
    "Vivaldi",
    "Microsoft Edge",
    "Opera",
    "Visual Studio Code",
    "VSCodium",
    "Obsidian",
    "Thunar",
    "Dolphin",
    "Mozilla Thunderbird",
    "GIMP",
    "Inkscape",
}

local DOCUMENT_TAB_SEPARATORS = { " — ", " – ", " - " }

local function ends_with(s, suffix)
    return #s >= #suffix and s:sub(-#suffix) == suffix
end

local function is_document_tab_title(title)
    if title == "" then return false end
    if title == "Mozilla Firefox Private Browsing" then return true end
    for _, sep in ipairs(DOCUMENT_TAB_SEPARATORS) do
        for _, app in ipairs(DOCUMENT_TAB_SUFFIXES) do
            if ends_with(title, sep .. app) then
                return true
            end
        end
        if title:find(sep .. "LibreOffice", 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function is_generic_initial_title(title)
    if title == "" then return true end
    local t = title:lower()
    return t == "untitled" or t == "about:blank" or t == "loading..."
        or t == "new tab" or t == "firefox" or t == "mozilla firefox" or t == "firefox esr"
        or t == "brave" or t == "brave browser" or t == "chromium"
        or t == "google chrome" or t == "vivaldi" or t == "microsoft edge" or t == "opera"
        or t == "menu" or t == "app menu" or t:match("^customize and control ") ~= nil
        or t == "electron" or t == "java" or t == "gtkfilechooserdialog" or t == "thunar"
end

local DYNAMIC_EXACT_TITLES = {
    ["Save File"] = true, ["Save As"] = true, ["Save Image"] = true,
    ["Save Link As"] = true, ["Save Page"] = true,
    ["Open File"] = true, ["Open Files"] = true, ["Open Folder"] = true,
    ["Select Folder"] = true, ["Select File"] = true, ["Select Files"] = true,
    ["Choose File"] = true, ["Choose Folder"] = true, ["Choose Application"] = true,
    ["All Files"] = true, ["File Upload"] = true,
    ["Page Setup"] = true, ["Page Info"] = true, ["Library"] = true,
    ["Properties"] = true, ["Keyboard Shortcuts"] = true, ["Task Manager"] = true,
    ["Print"] = true, ["Print Preview"] = true, ["Print Setup"] = true,
    ["Print..."] = true, ["Print…"] = true,
    ["Authentication Required"] = true, ["Authorization Required"] = true,
    ["Password Required"] = true, ["Passphrase Required"] = true, ["PIN Required"] = true,
    ["Clear Recent History"] = true, ["Clear browsing data"] = true,
    ["Create New Folder"] = true, ["Create Document"] = true,
    ["File Operation Progress"] = true, ["Check for Updates"] = true, ["Software Update"] = true,
}

local DYNAMIC_ACTION_VERBS = {
    "Open", "Save", "Select", "Choose", "Browse", "Pick", "Attach",
    "Import", "Export", "Upload", "Download", "Extract", "Compress", "Create", "Rename",
}

local DYNAMIC_ACTION_NOUNS = {
    "File", "Files", "Folder", "Folders", "Directory", "Directories",
    "Image", "Location", "Workspace", "Archive", "Project", "Document",
    "Audio", "Video", "New Folder",
}

local DYNAMIC_AUTH_VERBS = { "Enter", "Unlock", "Change", "Confirm" }
local DYNAMIC_AUTH_NOUNS = {
    "Password", "Passphrase", "Keyring", "Vault", "Database", "Wallet", "PIN", "Credentials",
}
local DYNAMIC_ALERT_PREFIXES = {
    "Confirm", "Confirmation", "Overwrite", "Replace", "Warning", "Error", "Alert", "Attention", "Question",
}
local DYNAMIC_ABOUT_APPS = {
    ["About Brave"] = true, ["About Chromium"] = true, ["About Google Chrome"] = true,
    ["About Mozilla Firefox"] = true, ["About Firefox"] = true, ["About Firefox ESR"] = true,
    ["About Mozilla Firefox ESR"] = true, ["About LibreWolf"] = true, ["About Waterfox"] = true,
    ["About Vivaldi"] = true, ["About Microsoft Edge"] = true, ["About Opera"] = true,
    ["About Thunar"] = true, ["About LibreOffice"] = true, ["About GIMP"] = true,
    ["About Inkscape"] = true, ["About VLC"] = true,
}

local function is_dynamic_popup_title(title)
    if title == "" or is_document_tab_title(title) then return false end
    if DYNAMIC_EXACT_TITLES[title] or DYNAMIC_ABOUT_APPS[title] then return true end
    if title:match("^Enter name of file to save") then return true end

    for _, verb in ipairs(DYNAMIC_ACTION_VERBS) do
        local rest = title:match("^" .. verb .. "%s+(.+)$")
        if rest then
            rest = rest:gsub("^[aA]n?%s+", "", 1)
            for _, noun in ipairs(DYNAMIC_ACTION_NOUNS) do
                if rest == noun or rest:match("^" .. noun .. "[%s%.:]") or rest:match("^" .. noun .. "…") then
                    return true
                end
            end
        end
    end

    for _, verb in ipairs(DYNAMIC_AUTH_VERBS) do
        local rest = title:match("^" .. verb .. "%s+(.+)$")
        if rest then
            for _, noun in ipairs(DYNAMIC_AUTH_NOUNS) do
                if rest:find(noun, 1, true) ~= nil then
                    return true
                end
            end
        end
    end

    for _, prefix in ipairs(DYNAMIC_ALERT_PREFIXES) do
        if title == prefix or title:match("^" .. prefix .. "[%s:]") then
            return true
        end
    end

    return false
end

local FIREFOX_AUX_EXACT_TITLES = {
    ["Library"] = true,
    ["Page Info"] = true,
    ["Add-ons Manager"] = true,
    ["Picture-in-Picture"] = true,
    ["Clear Recent History"] = true,
    ["File Upload"] = true,
}

local function is_firefox_aux_title(title)
    if title == "" then return false end
    if FIREFOX_AUX_EXACT_TITLES[title] or DYNAMIC_ABOUT_APPS[title] then return true end
    if title:match("^Extension: ") ~= nil then return true end
    return is_dynamic_popup_title(title)
end

local POPUP_MAX_W = 1080
local POPUP_MAX_H = 740
local POPUP_CLAMP_W = 1000
local POPUP_CLAMP_H = 680

local function float_and_center_popup(w)
    local addr = normalize_address(w and w.address)
    if w == nil or not addr or handled_popups[addr] then return end
    if is_fullscreen_window(w) then return end
    local cls = tostring(w.class or w.initial_class or "")
    if is_skipped_popup_class(cls) then return end
    if is_terminal_class(cls) and not is_true(w.modal) then return end

    handled_popups[addr] = true
    browser_tile_watch[addr] = nil
    local target = "address:" .. addr
    local was_floating = is_true(w.floating)
    if not was_floating then
        hl.dispatch(hl.dsp.window.float({ action = "set", window = target }))
    end
    local sx = w.size and (w.size.x or w.size.width or w.size[1]) or 0
    local sy = w.size and (w.size.y or w.size.height or w.size[2]) or 0
    if sx > POPUP_MAX_W or sy > POPUP_MAX_H then
        local nx = (sx > POPUP_MAX_W) and POPUP_CLAMP_W or sx
        local ny = (sy > POPUP_MAX_H) and POPUP_CLAMP_H or sy
        if nx > 0 and ny > 0 then
            hl.dispatch(hl.dsp.window.resize({ x = nx, y = ny, relative = false, window = target }))
        end
    elseif (not was_floating) and (sx <= 0 or sy <= 0) then
        hl.dispatch(hl.dsp.window.resize({ x = POPUP_CLAMP_W, y = POPUP_CLAMP_H, relative = false, window = target }))
    end
    hl.dispatch(hl.dsp.window.center({ window = target }))
end

local function evaluate_popup_window(w, from_title_event)
    local addr = normalize_address(w and w.address)
    if w == nil or not addr or handled_popups[addr] then return end
    if is_fullscreen_window(w) then return end
    local cls = tostring(w.class or w.initial_class or "")
    if is_skipped_popup_class(cls) then return end

    local title = tostring(w.title or w.initial_title or "")
    local init_t = tostring(w.initial_title or "")
    local target = "address:" .. addr
    local is_modal = is_true(w.modal)
    local is_floating = is_true(w.floating)

    if not from_title_event and is_gecko_browser_class(cls) then
        if not is_modal and not is_firefox_aux_title(title) then
            browser_tile_watch[addr] = true
            if is_floating then
                hl.dispatch(hl.dsp.window.float({ action = "unset", window = target }))
            end
        end
    end

    -- Never keep browser tabs or DevTools floating: if a static untitled-popup rule, transient
    -- parent hint, or dynamic menu guard floated a newly opened Ctrl+N / Super+B window, restore tiling.
    if is_document_tab_title(title) or title:match("^DevTools") or title:match("^Developer Tools") then
        if auto_floated_menus[addr] or browser_tile_watch[addr] or (is_floating and is_browser_class(cls) and is_generic_initial_title(init_t)) then
            auto_floated_menus[addr] = nil
            browser_tile_watch[addr] = nil
            if is_floating then
                hl.dispatch(hl.dsp.window.float({ action = "unset", window = target }))
            end
        else
            browser_tile_watch[addr] = nil
        end
        return
    end

    if from_title_event and browser_tile_watch[addr] then
        if is_modal or is_portal_or_dialog_class(cls) or is_firefox_aux_title(title) then
            browser_tile_watch[addr] = nil
        elseif is_generic_initial_title(title) and is_floating then
            hl.dispatch(hl.dsp.window.float({ action = "unset", window = target }))
            return
        end
    end

    if from_title_event and auto_floated_menus[addr] then
        if is_modal or is_portal_or_dialog_class(cls) or is_dynamic_popup_title(title) then
            auto_floated_menus[addr] = nil
            float_and_center_popup(w)
        end
        return
    end

    if from_title_event and not is_generic_initial_title(init_t) and init_t ~= title then
        if not is_dynamic_popup_title(title) then return end
    end

    -- Genuine separate dialog windows: float, clamp <= 1080x740, and center.
    if is_modal or is_portal_or_dialog_class(cls) or is_dynamic_popup_title(title) then
        auto_floated_menus[addr] = nil
        float_and_center_popup(w)
        return
    end

    -- Anchored in-app menus/bubbles (e.g. Chromium/Brave's 3-bar menu): float in place without
    -- centering or resizing so Hyprland's dwindle layout never tiles them oversized on the side.
    if not from_title_event and is_chromium_browser_class(cls) and (is_generic_initial_title(title) or title:match("^Extension: ") ~= nil) then
        if is_floating then
            auto_floated_menus[addr] = true
        elseif has_existing_pid_window(w) then
            auto_floated_menus[addr] = true
            hl.dispatch(hl.dsp.window.float({ action = "set", window = target }))
        end
    end
end

hl.on("window.open", function(w)
    evaluate_popup_window(w, false)
end)

hl.on("window.title", function(w)
    evaluate_popup_window(w, true)
end)

hl.on("window.destroy", function(w)
    local addr = normalize_address(w and w.address)
    if addr then
        handled_popups[addr] = nil
        auto_floated_menus[addr] = nil
        browser_tile_watch[addr] = nil
    end
end)

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Apps and session
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(files))
hl.bind(mod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mod .. " + SHIFT + space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(mod .. " + X", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/power-menu'"))
hl.bind(mod .. " + CTRL + SHIFT + M", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/sysmenu restart --notify'"))
hl.bind(mod .. " + SHIFT + Escape", hl.dsp.exec_cmd("systemctl suspend"))
hl.bind(mod .. " + CTRL + SHIFT + Escape", hl.dsp.exec_cmd("systemctl poweroff"))
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/rec-toggle'"))
hl.bind(mod .. " + CTRL + R", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/rec-toggle full'"))
hl.bind(mod .. " + V", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/clipboard'"))
hl.bind(mod .. " + slash", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/keybinds'"))
hl.bind(mod .. " + SHIFT + slash", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/keybinds'"))
hl.bind(mod .. " + F1", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/keybinds'"))
hl.bind(mod .. " + S", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/screenshot menu'"))
hl.bind("Print", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/screenshot full'"))
hl.bind(mod .. " + CTRL + S", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/screenshot full'"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/screenshot region-copy'"))

-- Focus and move: H J K L
for key, dir in pairs({ H = "left", J = "down", K = "up", L = "right" }) do
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
end

-- Workspaces 1-10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Window tools
hl.bind(mod .. " + C", hl.dsp.window.center())
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + Y", hl.dsp.window.pin())
hl.bind(mod .. " + T", hl.dsp.layout("togglesplit"))

-- Alt + Tab like Windows: hold Alt, tap Tab to move through windows (MRU first)
local function at(cmd) return hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/alttab " .. cmd .. "'") end
hl.bind("ALT + Tab", function()
    hl.dispatch(at("next"))
    hl.dispatch(hl.dsp.submap("alttab"))
end)
hl.bind("ALT + SHIFT + Tab", function()
    hl.dispatch(at("prev"))
    hl.dispatch(hl.dsp.submap("alttab"))
end)
hl.define_submap("alttab", function()
    hl.bind("ALT + Tab", at("next"), { repeating = true })
    hl.bind("ALT + SHIFT + Tab", at("prev"), { repeating = true })
    hl.bind("Tab", at("next"), { repeating = true })
    hl.bind("SHIFT + Tab", at("prev"), { repeating = true })
    local function commit()
        hl.dispatch(at("commit"))
        hl.dispatch(hl.dsp.submap("reset"))
    end
    for _, mods in ipairs({ "", "ALT + ", "ALT + SHIFT + ", "SHIFT + " }) do
        hl.bind(mods .. "Alt_L", commit, { release = true, transparent = true })
        hl.bind(mods .. "Alt_R", commit, { release = true, transparent = true })
    end
    for _, esc in ipairs({ "Escape", "ALT + Escape", "ALT + SHIFT + Escape" }) do
        hl.bind(esc, function()
            hl.dispatch(at("cancel"))
            hl.dispatch(hl.dsp.submap("reset"))
        end)
    end
end)

-- Cycle windows on current workspace
hl.bind(mod .. " + W", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end)

-- Resize with keys: Super + Ctrl + H J K L
for key, d in pairs({ H = { -40, 0 }, J = { 0, 40 }, K = { 0, -40 }, L = { 40, 0 } }) do
    hl.bind(mod .. " + CTRL + " .. key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
end

-- Groups (tabs)
hl.bind(mod .. " + G", hl.dsp.group.toggle())
hl.bind(mod .. " + SHIFT + G", hl.dsp.group.next())

-- Scratchpad (special workspace)
hl.bind(mod .. " + minus", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = "special:magic" }))

-- Workspace navigation
hl.bind(mod .. " + Tab", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + bracketright", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + bracketleft", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Notifications
hl.bind(mod .. " + N", hl.dsp.exec_cmd("makoctl dismiss"))
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl restore"))

-- More screenshots
hl.bind(mod .. " + Print", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/screenshot full-copy'"))
hl.bind(mod .. " + ALT + S", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/screenshot region'"))

-- Media (playerctl)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- ThinkPad media keys
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/osd volume up'"), held)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/osd volume down'"), held)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/osd volume mute'"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/osd mic mute'"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/osd brightness up'"), held)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c '$HOME/.local/bin/osd brightness down'"), held)
