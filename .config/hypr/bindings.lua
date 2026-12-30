local bind, dsp = hl.bind, hl.dsp
local win, group, run = dsp.window, dsp.group, dsp.exec_cmd

-- Walker in dmenu mode uses the existing cliphist text and image history.
hl.on("hyprland.start", function()
    hl.exec_cmd("wl-paste --watch cliphist store")
end)

bind("SUPER + D", run("fuzzel"))
bind("SUPER + V", run([[
    choice=$(cliphist list | walker --dmenu --placeholder "Search clipboard…")
    [ -n "$choice" ] && printf '%s\n' "$choice" | cliphist decode | wl-copy
]]))
bind("SUPER + Return", run("kitty"))
bind("SUPER + CTRL + Return", run("kitty -e zellij"))
bind("SUPER + B", run("dolphin"))
bind("SUPER + SHIFT + F", run("xdg-open ."))
bind("SUPER + SHIFT + N", run("emacs"))
bind("SUPER + SHIFT + Return", run("zen-browser"))
bind("SUPER + SHIFT + ALT + B", run("zen-browser --private-window"))
bind("SUPER + L", run("hyprlock --grace 0"))
bind("SUPER + Escape", run("python3 ~/.config/waybar/mango.py power"))

local region = [[region=$(slurp) && grim -g "$region" - | wl-copy --type image/png]]
bind("Print", run(region))
bind("SUPER + SHIFT + S", run(region))
bind("SHIFT + Print", run("grim - | wl-copy --type image/png"))

bind("SUPER + comma", run("makoctl dismiss"))
bind("SUPER + SHIFT + comma", run("makoctl dismiss --all"))
bind("SUPER + ALT + comma", run("makoctl invoke"))
bind("SUPER + CTRL + comma", run("makoctl mode -t do-not-disturb"))
bind("SUPER + SHIFT + space", run("pkill -USR1 -x waybar || waybar"))
bind("SUPER + space", run("hyprctl switchxkblayout all next"))
bind("SUPER + SHIFT + R", dsp.reload_config())

bind("ALT + Tab", win.cycle_next())
bind("ALT + SHIFT + Tab", win.cycle_next({ next = false }))
bind("CTRL + ALT + Tab", dsp.focus({ monitor = "+1" }))
bind("CTRL + ALT + SHIFT + Tab", dsp.focus({ monitor = "-1" }))
bind("SUPER + Q", win.close())
bind("SUPER + F", win.fullscreen({ mode = "maximized" }))
bind("SUPER + T", win.float({ action = "toggle" }))
bind("SUPER + J", dsp.layout("togglesplit"))
bind("SUPER + mouse:272", win.drag(), { mouse = true })
bind("SUPER + mouse:273", win.resize(), { mouse = true })

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    bind("SUPER + " .. dir, dsp.focus({ direction = dir }))
    bind("SUPER + SHIFT + " .. dir, win.swap({ direction = dir }))
    bind("SUPER + ALT + " .. dir, win.move({ into_or_create_group = dir }))
end
bind("SUPER + mouse_down", dsp.focus({ direction = "right" }))
bind("SUPER + mouse_up", dsp.focus({ direction = "left" }))
bind("SUPER + ALT + G", win.move({ out_of_group = true }))
for _, keys in ipairs({ "ALT + Tab", "CTRL + right", "ALT + mouse_down" }) do
    bind("SUPER + " .. keys, group.next())
end
for _, keys in ipairs({ "ALT + SHIFT + Tab", "CTRL + left", "ALT + mouse_up" }) do
    bind("SUPER + " .. keys, group.prev())
end

-- Physical number row, including 0 for workspace 10.
for i = 1, 10 do
    local key = "code:" .. (9 + i)
    bind("SUPER + " .. key, dsp.focus({ workspace = i }))
    bind("SUPER + SHIFT + " .. key, win.move({ workspace = i }))
    bind("SUPER + SHIFT + ALT + " .. key, win.move({ workspace = i, follow = false }))
end
local function stepWorkspace(delta)
    return function()
        local ws = hl.get_active_workspace()
        if ws then hl.dispatch(dsp.focus({ workspace = (ws.id - 1 + delta) % 10 + 1 })) end
    end
end
bind("SUPER + Tab", stepWorkspace(1))
bind("SUPER + SHIFT + Tab", stepWorkspace(-1))
bind("SUPER + CTRL + Tab", dsp.focus({ workspace = "previous" }))
bind("SUPER + S", dsp.workspace.toggle_special("magic"))
bind("SUPER + ALT + S", win.move({ workspace = "special:magic", follow = false }))

-- Minus/equal adjust width; Shift adjusts height.
for mod, step in pairs({ [""] = 100, ["ALT + "] = 25, ["CTRL + "] = 300 }) do
    for code, delta in pairs({ [20] = -step, [21] = step }) do
        local key = mod .. "code:" .. code
        bind("SUPER + " .. key, win.resize({ x = delta, y = 0, relative = true }), { repeating = true })
        bind("SUPER + SHIFT + " .. key, win.resize({ x = 0, y = delta, relative = true }), { repeating = true })
    end
end

local layouts = { dwindle = "scrolling", scrolling = "master", master = "dwindle" }
local rules = {}
bind("SUPER + SHIFT + L", function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local layout = layouts[ws.tiled_layout] or "dwindle"
    rules[ws.id] = rules[ws.id] or {}
    local choices = rules[ws.id]
    if choices.active then choices.active:set_enabled(false) end
    if choices[layout] then
        choices[layout]:set_enabled(true)
    else
        choices[layout] = hl.workspace_rule({ workspace = tostring(ws.id), layout = layout })
    end
    choices.active = choices[layout]
end)
local noGaps = hl.workspace_rule({ workspace = "r[1-10]", gaps_in = 0, gaps_out = 0, enabled = false })
bind("SUPER + SHIFT + BackSpace", function()
    noGaps:set_enabled(not noGaps:is_enabled())
end)

local touchpadEnabled = true
bind("XF86TouchpadToggle", function()
    touchpadEnabled = not touchpadEnabled
    hl.device({ name = "gxtp7300:00-27c6:01e0-touchpad", enabled = touchpadEnabled })
end, { locked = true })
for mod, step in pairs({ [""] = "5%", ["ALT + "] = "1%" }) do
    bind(mod .. "XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ " .. step .. "+"), { locked = true, repeating = true })
    bind(mod .. "XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. step .. "-"), { locked = true, repeating = true })
end
bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
