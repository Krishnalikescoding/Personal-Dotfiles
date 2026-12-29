-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
-- HYPRLAND CONFIG (merged)
-- Base: reference workstation config (Lua / hl.* API, Hyprland 0.56+)
-- Preserved: ALL original keybinds/actions from hypr/hyprland.conf
-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --

------------------
---- MONITORS ----
------------------
-- Preserved from existing system (verify with `hyprctl monitors` before changing).
hl.monitor({
    output   = "eDP-1",
    mode     = "2560x1600",
    position = "0x0",
    scale    = 1.25,
})

---------------------
---- MY PROGRAMS ----
---------------------
local terminal    = "/home/sabi/.local/bin/wezterm"                     -- preserved
local fileManager = "/home/sabi/.local/bin/wezterm start -- yazi"       -- preserved (yazi in wezterm)
local menu        = "/home/sabi/.local/bin/rofi -show drun"             -- preserved
local browser     = "flatpak run app.zen_browser.zen" -- preserved primary browser

local scriptDir = os.getenv("HOME") .. "/.config/hypr/scripts"
local rofiDir   = os.getenv("HOME") .. "/.config/rofi"
local home      = os.getenv("HOME")

-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function ()
    -- Single notification daemon (mako, from reference) — no dunst/swaync duplication.
    hl.exec_cmd("waybar")
    hl.exec_cmd("mako")
    hl.exec_cmd("wl-paste --watch cliphist store")

    -- Wallpaper daemon + restore (swww is installed; script handles fallback).
    hl.exec_cmd("sh -c 'for d in swww-daemon awww-daemon; do command -v \"$d\" >/dev/null 2>&1 && exec \"$d\"; done'")
    hl.exec_cmd(home .. "/.config/hypr/swww-rofi-preview.sh --restore")

    -- hypridle may not be installed yet; guarded to be a no-op until installed.
    hl.exec_cmd("sh -c 'command -v hypridle >/dev/null 2>&1 && exec hypridle'")

    -- hyprpm plugins (e.g. hyprscrolling) if available.
    hl.exec_cmd("sh -c 'command -v hyprpm >/dev/null 2>&1 && hyprpm reload -n'")

    -- Captive portal watcher (opens sign-in page + notifies; guarded).
    hl.exec_cmd("sh -c 'command -v nmcli >/dev/null 2>&1 && exec " .. scriptDir .. "/captive-portal.sh --watch'")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-----------------------
---- LOOK AND FEEL ----
-----------------------
-- Reference "subtle dark workstation" look.
hl.config({
    general = {
        gaps_in  = 6,
        gaps_out = 14,
        border_size = 2,

        col = {
            active_border   = { colors = {"rgba(5e7a99ee)", "rgba(2e3136ee)"}, angle = 45 },
            inactive_border = "rgba(3a3d42aa)",
        },

        resize_on_border = true,
        extend_border_grab_area = 15,
        hover_icon_on_border = true,
        resize_corner = 0,
        allow_tearing = false,
        layout = "dwindle", -- default; layout switching preserved via SUPER+S script
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,
        active_opacity   = 0.96,
        inactive_opacity = 0.90,

        shadow = {
            enabled      = true,
            range        = 15,
            render_power = 3,
            color        = 0xc0000000,
            offset       = "0 3",
            scale        = 0.96,
        },

        blur = {
            enabled   = true,
            size      = 6,
            passes    = 3,
            new_optimizations = true,
            ignore_opacity = true,
            vibrancy  = 0.15,
            noise     = 0.02,
            contrast  = 1.0,
            brightness = 1.0,
        },
    },

    animations = { enabled = true },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.animation({ leaf = "global",        enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 5,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2,  bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 2,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 2,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,  bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 4,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2,  bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 2,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4,  bezier = "easeOutQuint", style = "slidevert" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,  bezier = "quick" })

hl.config({
    dwindle = { preserve_split = true },
    master  = { new_status = "master" },
    misc    = { force_default_wallpaper = 0, disable_hyprland_logo = true, disable_hyprland_guiutils_check = true, focus_on_activate = true },
})

-- hyprscrolling plugin (used by your layout switcher; requires hyprpm plugin installed)
plugin = plugin or {}
plugin.hyprscrolling = {
    column_width = 0.75,
    fullscreen_on_one_column = true,
    direction = "right",
}

---------------
---- INPUT ----
---------------
hl.config({
    input = {
        kb_layout  = "us",
        kb_options = "caps:swapescape", -- preserved
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = { natural_scroll = false },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------
---- KEYBINDINGS ----
---------------------
-- Original binds preserved where not explicitly overridden by user request.
-- User-requested overrides: SUPER+Q closes window; SUPER+SHIFT+<num> moves window to workspace (follow).
local mainMod = "SUPER"

-- ===== Original binds (preserved) =====
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("/home/sabi/.local/bin/rofi -show drun"))
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("flatpak run app.zen_browser.zen"))
hl.bind(mainMod .. " + SHIFT + A", hl.dsp.exec_cmd("firefox --private-window"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("/home/sabi/.local/bin/wezterm start -- yazi"))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd(rofiDir .. "/hyprlayout.sh"))

hl.bind(mainMod .. " + Q", hl.dsp.window.close())                 -- requested: exit window/terminal
hl.bind(mainMod .. " + X", hl.dsp.window.close())                 -- kept (original)
hl.bind(mainMod .. " + M", hl.dsp.exit())                         -- exit Hyprland session (logout)
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.window.pseudo())

hl.bind(mainMod .. " + ALT + Q", hl.dsp.exec_cmd(rofiDir .. "/powermenu.sh")) -- moved (was SUPER+Q)
hl.bind("PRINT", hl.dsp.exec_cmd(rofiDir .. "/screenshot.sh"))

hl.bind(mainMod .. " + Up",   hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"))
hl.bind(mainMod .. " + Down", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd(scriptDir .. "/brightness.sh up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd(scriptDir .. "/brightness.sh down"), { locked = true, repeating = true })
hl.bind("F6", hl.dsp.exec_cmd(scriptDir .. "/brightness.sh up"),   { locked = true, repeating = true })
hl.bind("F5", hl.dsp.exec_cmd(scriptDir .. "/brightness.sh down"), { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

hl.bind(mainMod .. " + SHIFT + Up",   hl.dsp.exec_cmd("brightnessctl set +5%"))
hl.bind(mainMod .. " + SHIFT + Down", hl.dsp.exec_cmd("brightnessctl set 5%-"))

hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(home .. "/.config/hypr/swww-rofi-preview.sh"))
hl.bind(mainMod .. " + Period", hl.dsp.exec_cmd("/home/sabi/.local/bin/rofimoji"))
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("hyprpicker -a"))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("hyprctl reload"))

hl.bind(mainMod .. " + grave",       hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:scratch" }))

hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.layout("swapsplit"))
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = true }))
end

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- ===== Reference extras (non-conflicting additions) =====
hl.bind(mainMod .. " + SPACE",  hl.dsp.exec_cmd(menu))                  -- extra launcher
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd("firefox"))                      -- firefox browser
hl.bind(mainMod .. " + T",      hl.dsp.exec_cmd(terminal))              -- extra terminal
hl.bind(mainMod .. " + V",      hl.dsp.exec_cmd(scriptDir .. "/clipboard.sh"))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd("python3 " .. scriptDir .. "/wifi-panel.py"))      -- Wi-Fi panel
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("python3 " .. scriptDir .. "/bluetooth-panel.py")) -- Bluetooth panel
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd(scriptDir .. "/power-menu.sh"))
hl.bind("CTRL + SHIFT + F", hl.dsp.exec_cmd(scriptDir .. "/focus-mode.sh"))
hl.bind(mainMod .. " + CTRL + T",  hl.dsp.exec_cmd(terminal .. " start --class btop-float -- btop"))
hl.bind(mainMod .. " + ALT + L",   hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + TAB",       hl.dsp.exec_cmd("hyprctl dispatch cyclenext"))
hl.bind(mainMod .. " + SHIFT + TAB", hl.dsp.exec_cmd("hyprctl dispatch cyclenext prev"))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Extra screenshot modes (reference scripts; Print still uses your rofi screenshot menu)
hl.bind(mainMod .. " + PRINT",       hl.dsp.exec_cmd(scriptDir .. "/screenshot.sh area"))
hl.bind(mainMod .. " + SHIFT + PRINT", hl.dsp.exec_cmd(scriptDir .. "/screenshot.sh window"))

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({ name = "float-dialogs", match = { title = "^(Open File|Save File|Save As|File Upload|Confirm|Preferences|Settings)$" }, float = true, center = true })
hl.window_rule({ name = "float-btop", match = { class = "^(btop-float)$" }, float = true, center = true, size = "55% 60%" })
hl.window_rule({ name = "float-impala-menu", match = { title = "^(impala)$", class = "^(com.sabi.impala)$" }, float = true, center = true, size = "420 260" })
hl.window_rule({ name = "float-wifi-panel", match = { title = "^(Wi-Fi)$", class = "^(com.sabi.wifipanel)$" }, float = true, center = true, size = "560 680" })
hl.window_rule({ name = "float-bt-panel", match = { title = "^(Bluetooth)$", class = "^(com.sabi.btpanel)$" }, float = true, center = true, size = "560 680" })
hl.window_rule({ name = "float-rofi", match = { class = "^(Rofi|rofi)$" }, float = true, animation = "popin 87%", stay_focused = true })
hl.window_rule({ name = "noanim-slurp", match = { class = "^(slurp)$" }, no_anim = true, no_shadow = true })

-- Layer rules (reference: keep animations sensible)
hl.layer_rule({ name = "noanim-waybar", match = { namespace = "waybar" }, no_anim = true })
hl.layer_rule({ name = "noanim-selection", match = { namespace = "selection" }, no_anim = true })
hl.layer_rule({ name = "noanim-hyprshot", match = { namespace = "hyprshot" }, no_anim = true })
