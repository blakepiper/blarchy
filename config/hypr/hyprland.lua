local home = os.getenv("HOME") or ""
local exec = hl.dsp.exec_cmd

local normalGaps, toggle_opacity, singleDesktop = dofile(home .. "/.config/hypr/appearance.lua")

-- Undo only the layout changes made by Aero. Tags belong to the window,
-- so closed clients and reused process IDs need no separate bookkeeping.
if not singleDesktop then
  hl.on("config.reloaded", function()
    for _, w in ipairs(hl.get_windows()) do
      local tiled, original = false, nil
      for _, tag in ipairs(w.tags) do
        if tag == "aero-managed" then tiled = true end
        original = tonumber(tag:match("^aero%-desktop%-(%d+)$")) or original
      end
      local minimized = w.workspace and w.workspace.name == "special:aero-minimized"
      if tiled and (w.fullscreen or 0) ~= 0 then
        local mode = w.fullscreen == 1 and "maximized" or "fullscreen"
        hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = mode, action = "unset" }))
      end
      if minimized then
        hl.dispatch(hl.dsp.window.tag({ window = w, tag = "-aero-maximized" }))
      end
      if original or minimized then
        local dest = original or (w.monitor and w.monitor.active_workspace or hl.get_active_workspace()).id
        hl.dispatch(hl.dsp.window.move({ window = w, workspace = dest, silent = true }))
        if original then hl.dispatch(hl.dsp.window.tag({ window = w, tag = "-aero-desktop-" .. original })) end
      end
      if tiled then
        if w.floating then hl.dispatch(hl.dsp.window.float({ window = w, action = "toggle" })) end
        hl.dispatch(hl.dsp.window.tag({ window = w, tag = "-aero-managed" }))
      end
    end
  end)
end

hl.config({
  -- Composite the pointer into each frame so docks cannot retain a stale cursor plane.
  cursor = { no_hardware_cursors = 1, enable_hyprcursor = false },
  general = { layout = "dwindle" },
  dwindle = { force_split = 2, preserve_split = true },
  input = {
    kb_options = "altwin:swap_lalt_lwin",
    natural_scroll = true,
    touchpad = { natural_scroll = true },
    repeat_delay = 250,
    repeat_rate = 45,
  },
})

hl.layer_rule({
  name = "wallpaper-daemon",
  match = { namespace = "^awww-daemon$" },
  no_anim = true,
})
dofile(home .. "/.config/hypr/monitors.lua")

hl.window_rule({
  name = "opaque-firefox-video",
  match = { class = "^firefox$", title = "^\\[firefox-video\\] " },
  opacity = "1.0 override 1.0 override 1.0 override",
})
hl.window_rule({
  name = "opaque-youtube",
  match = { class = "^chrome-www[.]youtube[.]com__-.*$" },
  opacity = "1.0 override 1.0 override 1.0 override",
})
hl.window_rule({
  name = "opaque-steam-games",
  match = { class = "^steam_app_.*$" },
  opacity = "1.0 override 1.0 override 1.0 override",
})

hl.bind("SUPER + O", toggle_opacity, { description = "Toggle full opacity for windows and the top bar" })

local launcher = "qs ipc call desktop launcher"
local compact = false
local function sync_bar()
  hl.exec_cmd("qs ipc call bar setHidden " .. tostring(compact))
end

-- A config reload restores normal gaps while Quickshell may still be running.
sync_bar()
function toggle_compact()
  compact = not compact
  hl.config({ general = compact and { gaps_in = 0, gaps_out = 0 } or normalGaps })
  sync_bar()
end
hl.bind("SUPER + T", toggle_compact, { description = "Toggle bar and window gaps" })

-- A separate process lets Hyprland apply the silent rule to exactly this
-- window. A D-Bus new-window request is handled by an unrelated process.
local terminal_workspace = "special:ready-terminal"
local terminal_pending
local function ready_terminal()
  for _, window in ipairs(hl.get_workspace_windows(terminal_workspace)) do
    if window.mapped and window.class == "com.mitchellh.ghostty" then
      return window
    end
  end
end

local function prepare_terminal()
  if terminal_pending or ready_terminal() then return end
  local request = {}
  terminal_pending = request
  hl.exec_cmd("exec ghostty --gtk-single-instance=false --quit-after-last-window-closed=true --linux-cgroup=always",
    { workspace = terminal_workspace .. " silent" })
  -- Permit a retry on the next shortcut if Ghostty failed before mapping.
  hl.timer(function()
    if terminal_pending == request then terminal_pending = nil end
  end, { timeout = 10000, type = "oneshot" })
end

local function open_terminal()
  local window = ready_terminal()
  local target = hl.get_active_workspace()
  if window and target and not hl.get_active_special_workspace() then
    terminal_pending = nil
    hl.dispatch(hl.dsp.window.move({ window = window, workspace = target.id, silent = true }))
    hl.dispatch(hl.dsp.focus({ window = window }))
  else
    hl.exec_cmd("gapplication action com.mitchellh.ghostty new-window || exec ghostty")
  end
  prepare_terminal()
end

hl.on("hyprland.start", prepare_terminal)
hl.bind("SUPER + Return", open_terminal, { description = "Open Ghostty" })

hl.bind("SUPER + Space", exec(launcher), { description = "Search applications" })
hl.bind("SUPER + D", exec("qs ipc call desktop themes"), { description = "Open theme picker" })
hl.bind("SUPER + SHIFT + Space", exec(home .. "/.local/bin/control-menu"), { description = "Open session controls" })
hl.bind("SUPER + S", exec(home .. "/.local/bin/desktop-settings"),
  { description = "Open Desktop Settings" })
hl.bind("SUPER + W", exec("qs ipc call desktop wallpaper"),
  { description = "Open wallpaper picker" })
hl.bind("SUPER + F", exec("gapplication action org.gnome.Nautilus new-window || exec nautilus"), { description = "Open Nautilus" })
hl.bind("SUPER + B", exec("firefox"), { description = "Open Firefox" })
hl.bind("SUPER + SHIFT + B", exec("firefox --private-window"), { description = "Open a private Firefox window" })
hl.bind("SUPER + Y", exec("chromium --app=https://www.youtube.com/"), { description = "Open YouTube" })
hl.bind("SUPER + X", exec("chromium --app=https://x.com/"), { description = "Open X" })
hl.bind("SUPER + C", exec("chromium --app=https://chatgpt.com/"), { description = "Open ChatGPT" })
hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "Close focused window" })
-- Give an overlapping workspace move priority over the physical Q key.
local pending_tty
hl.bind("SUPER + SHIFT + code:24", function()
  if not hl.is_key_down(24) then return end
  for code = 10, 19 do
    if hl.is_key_down(code) then return end
  end
  local request = {}
  pending_tty = request
  hl.timer(function()
    if pending_tty ~= request then return end
    pending_tty = nil
    hl.exec_cmd(home .. "/.local/bin/control-menu tty")
  end, { timeout = 180, type = "oneshot" })
end, { description = "Switch to TTY6" })
hl.bind("SUPER + P", hl.dsp.window.float(), { description = "Toggle floating window" })
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen(), { description = "Toggle fullscreen" })
if not singleDesktop then
  hl.bind("SUPER + Tab", hl.dsp.focus({ workspace = "e-1" }), { description = "Switch to previous workspace" })
end
hl.bind("SUPER + N", exec(home .. "/.local/bin/session-controls nightlight-cycle"), { description = "Cycle night light" })
hl.bind("SUPER + L", exec(home .. "/.local/bin/control-menu lock"), { description = "Lock screen" })
hl.bind("switch:on:Lid Switch", exec("loginctl lock-session"), { description = "Lock when lid closes" })
hl.bind("SUPER + SHIFT + S", exec(home .. "/.local/bin/screenshot"), { description = "Capture region" })
hl.bind("Print", exec(home .. "/.local/bin/screenshot --full"), { description = "Capture screen" })

local function tile_focused(axis, first)
  local window = hl.get_active_window()
  if not window or window.floating or window.fullscreen ~= 0 then return end

  local others = {}
  for _, other in ipairs(hl.get_windows()) do
    if other ~= window and other.mapped and not other.hidden and not other.floating
        and other.workspace.id == window.workspace.id then
      table.insert(others, other)
    end
  end
  if #others == 0 then return end

  -- A root tile spans either the full width or the full height.
  local left, right, above, below = false, false, false, false
  local at, size = window.at, window.size
  for _, other in ipairs(others) do
    left = left or other.at.x < at.x
    right = right or other.at.x + other.size.x > at.x + size.x
    above = above or other.at.y < at.y
    below = below or other.at.y + other.size.y > at.y + size.y
  end
  if (left or right) and (above or below) then
    hl.dispatch(hl.dsp.layout("movetoroot"))
  end

  -- Matching starts on the requested axis mean the split needs rotating.
  local other_start = math.huge
  for _, other in ipairs(others) do
    other_start = math.min(other_start, other.at[axis])
  end
  if window.at[axis] == other_start then
    hl.dispatch(hl.dsp.layout("togglesplit"))
  end
  if (window.at[axis] < others[1].at[axis]) ~= first then
    hl.dispatch(hl.dsp.layout("swapsplit"))
  end
end

for _, binding in ipairs({
  { "Left", "x", true }, { "Right", "x", false },
  { "Up", "y", true }, { "Down", "y", false },
}) do
  local key, axis, first = table.unpack(binding)
  hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = key:lower() }), { description = "Focus window" .. " " .. key:lower() })
  hl.bind("SUPER + SHIFT + " .. key, function() tile_focused(axis, first) end, { description = "Tile focused window" .. " " .. key:lower() })
end
for _, pair in ipairs({ { "Left", "-1" }, { "Right", "+1" } }) do
  hl.bind("SUPER + CTRL + " .. pair[1], hl.dsp.focus({ monitor = pair[2] }), { description = "Focus monitor" .. " " .. pair[1]:lower() })
  hl.bind("SUPER + CTRL + SHIFT + " .. pair[1], hl.dsp.window.move({ monitor = pair[2] }), { description = "Move window to monitor" .. " " .. pair[1]:lower() })
end
-- XKB codes 10–19 are the number row (1–9, 0), independent of Shift.
for i = 1, 10 do
  if singleDesktop then break end
  local key = "code:" .. (9 + i)
  hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }), { description = "Switch to workspace " .. i })
  hl.bind("SUPER + SHIFT + " .. key, function()
    pending_tty = nil
    hl.dispatch(hl.dsp.window.move({ workspace = i }))
  end, { description = "Move focused window to workspace " .. i })
end

local function resize_focused(step)
  local window = hl.get_active_window()
  if not window or (window.fullscreen or 0) ~= 0 then return end
  local function resize(x, y)
    hl.dispatch(hl.dsp.window.resize({ x = x, y = y, relative = true }))
  end
  if window.floating then
    resize(step, step)
    return
  end

  -- Dwindle moves split boundaries. Probe their directions before committing
  -- the rest of the step, since either axis can be on the far side of a split.
  local before = window.size
  resize(1, 1)
  local after = window.size
  local function remaining(delta)
    if delta < 0 then return -step - 1 end
    if delta > 0 then return step - 1 end
    return 0
  end
  resize(remaining(after.x - before.x), remaining(after.y - before.y))
end

-- The main plus key is unshifted equal. Reserve Shift for application zoom.
for _, binding in ipairs({
  { "equal", 48, "equal" }, { "minus", -48, "minus" },
  { "KP_Add", 48, "equal" }, { "KP_Subtract", -48, "minus" },
}) do
  local key, step, zoom = table.unpack(binding)
  hl.bind("SUPER + " .. key, function() resize_focused(step) end,
    { repeating = true, description = step > 0 and "Grow focused window" or "Shrink focused window" })
  hl.bind("SUPER + SHIFT + " .. key, hl.dsp.send_shortcut({ mods = "CTRL", key = zoom }),
    { description = step > 0 and "Zoom in" or "Zoom out" })
end

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window" })
hl.bind("XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
  { repeating = true, locked = true, description = "Raise volume" })
hl.bind("XF86AudioLowerVolume", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
  { repeating = true, locked = true, description = "Lower volume" })
hl.bind("XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, description = "Toggle mute" })
hl.bind("XF86AudioMicMute", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, description = "Toggle microphone" })
hl.bind("XF86AudioPlay", exec("playerctl play-pause"), { locked = true, description = "Play or pause" })
hl.bind("XF86AudioNext", exec("playerctl next"), { locked = true, description = "Next track" })
hl.bind("XF86AudioPrev", exec("playerctl previous"), { locked = true, description = "Previous track" })
hl.bind("XF86MonBrightnessUp", exec("brightnessctl --class=backlight set 5%+"),
  { repeating = true, locked = true, description = "Increase brightness" })
hl.bind("XF86MonBrightnessDown", exec("brightnessctl --class=backlight set 5%-"),
  { repeating = true, locked = true, description = "Decrease brightness" })

hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd XCURSOR_THEME XCURSOR_SIZE DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_CLASS && systemctl --user start desktop-session.service desktop-settings.service desktop-settings-idle.service hyprsunset.service")
  hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
end)

hl.on("hyprland.shutdown", function()
  os.execute("systemctl --user stop desktop-session.service desktop-settings.service desktop-settings-idle.service hyprsunset.service")
end)
