-- Use the installed Liquid Glass material, window rules and Super + O toggle.
local base = os.getenv("HOME") .. "/.local/share/desktop-themes/liquid-glass/config/hypr/appearance.lua"
local gaps, toggle = dofile(base)
hl.config({
  cursor = { no_warps = true, warp_on_change_workspace = false, warp_on_toggle_special = false },
  input = { follow_mouse = 0, swallow_focus_click = false },
  general = {
    resize_on_border = true,
    extend_border_grab_area = 5,
    border_size = 3,
    col = {
      active_border = "rgba(a7dafaed)",
      inactive_border = "rgba(7897aaa0)",
    },
  },
  decoration = {
    rounding = 7,
    blur = { enabled = true },
    shadow = { enabled = true, range = 24, render_power = 3 },
  },
})

local minimizedSpace = "special:aero-minimized"

hl.animation({ leaf = "windowsMove", enabled = true, speed = 1.6, bezier = "glide" })

local function minimize_window(w)
  if w.fullscreen == 1 then
    hl.dispatch(hl.dsp.window.tag({ window = w, tag = "+aero-maximized" }))
    hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = "maximized", action = "unset" }))
  end
  hl.dispatch(hl.dsp.window.move({ window = w, workspace = minimizedSpace, follow = false }))
end

local function restore_window(w)
  local workspace = hl.get_active_workspace()
  if not workspace or not workspace.id then return end
  hl.dispatch(hl.dsp.window.move({ window = w, workspace = workspace.id, follow = false }))
  hl.dispatch(hl.dsp.focus({ window = w }))
  for _, tag in ipairs(w.tags or {}) do
    if tag == "aero-maximized" then
      hl.dispatch(hl.dsp.window.tag({ window = w, tag = "-aero-maximized" }))
      hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = "maximized", action = "set" }))
      break
    end
  end
end

function aero_task(selector, action)
  local w = hl.get_window(selector)
  if not w or not w.mapped or not w.workspace then return end
  local minimized = w.workspace.name == minimizedSpace
  if not minimized and (w.workspace.id or 0) <= 0 then return end
  if action == "close" then
    hl.dispatch(hl.dsp.window.close({ window = w }))
  elseif action == "minimize" then
    if not minimized then minimize_window(w) end
  elseif action == "maximize" then
    hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = "maximized", action = "toggle" }))
  elseif minimized then
    restore_window(w)
  elseif action == "toggle" and w.active then
    minimize_window(w)
  else
    hl.dispatch(hl.dsp.focus({ window = w }))
  end
end

-- Resolve the group at click time, including windows missing from Wayland's
-- task list. Only the three fixed pins can start a new process.
local commands = {
  ["org.gnome.nautilus"] = "nautilus",
  firefox = "firefox",
  ["com.mitchellh.ghostty"] = "ghostty",
}
function aero_app(key, cycle)
  local sample = key:match("^address:") and hl.get_window(key)
  if not sample and not commands[key] then return end
  local app = sample and sample.class:lower() or key
  local target
  for _, w in ipairs(hl.get_windows()) do
    if w.mapped and w.workspace and ((w.workspace.id or 0) > 0 or w.workspace.name == minimizedSpace)
        and w.class:lower() == app and (app ~= "" or w.address == sample.address) then
      if w.active and not cycle then
        target = w
        break
      end
      if not target or (cycle and w.focus_history_id > target.focus_history_id)
          or (not cycle and w.focus_history_id < target.focus_history_id) then
        target = w
      end
    end
  end
  if target then
    aero_task("address:" .. target.address, cycle and "focus" or "toggle")
  elseif commands[key] and not cycle then
    hl.exec_cmd(commands[key])
  end
end

-- Some clients draw their own minimize button alongside the Aero caption.
hl.on("window.minimize", function(w, requested)
  if not w or not w.mapped or not w.workspace then return end
  if requested and (w.workspace.id or 0) > 0 then
    minimize_window(w)
  elseif requested == false and w.workspace.name == minimizedSpace then
    restore_window(w)
  end
end)

local hiddenByDesktop = {}
function aero_desktop()
  if next(hiddenByDesktop) then
    for _, selector in ipairs(hiddenByDesktop) do
      local w = hl.get_window(selector)
      if w and w.workspace and w.workspace.name == minimizedSpace then
        aero_task(selector, "focus")
      end
    end
    hiddenByDesktop = {}
    return
  end
  for _, w in ipairs(hl.get_windows()) do
    if w.mapped and w.workspace and w.workspace.id == hl.get_active_workspace().id then
      local selector = "address:" .. w.address
      table.insert(hiddenByDesktop, selector)
      aero_task(selector, "minimize")
    end
  end
end

-- Compositor decorations follow the client through stacking and resizing.
-- A running session may still use the previous compositor ABI after an upgrade.
local library = os.getenv("XDG_RUNTIME_DIR") .. "/hypr/" ..
  os.getenv("HYPRLAND_INSTANCE_SIGNATURE") .. "/aero-bars.so"
local plugin = io.open(library, "rb")
if not plugin then
  library = os.getenv("HOME") .. "/.local/lib/desktop/aero-bars.so"
  plugin = io.open(library, "rb")
end
if plugin then
  plugin:close()
  hl.plugin.load(library)
end
if hl.plugin.hyprbars then
  local maximize = [[hyprctl dispatch 'hl.dsp.window.fullscreen({mode="maximized",action="toggle"})']]
  hl.config({ plugin = { hyprbars = {
    enabled = true, bar_height = 29, bar_color = "rgba(b4d9f1dc)",
    bar_blur = true, bar_part_of_window = true, bar_precedence_over_border = true,
    bar_text_font = "Adwaita Sans", bar_text_size = 13, bar_text_align = "left",
    col = { text = "rgb(102538)" }, bar_button_padding = 0, bar_padding = 6,
    inactive_button_color = "rgba(7697abb8)", on_double_click = maximize,
  } } })
  local function button(action, width, color)
    hl.plugin.hyprbars.add_button({
      icon = "", size = width, bg_color = color, fg_color = "rgb(ffffff)",
      action = [[hyprctl eval 'aero_task("@WINDOW@","]] .. action .. [[")']],
    })
  end
  button("close", 46, "rgb(b42f18)")
  button("maximize", 27, "rgb(427ba2)")
  button("minimize", 28, "rgb(427ba2)")
end

hl.on("window.active", function(w)
  if w and w.floating and w.workspace and not w.workspace.special then
    hl.dispatch(hl.dsp.window.bring_to_top())
  end
end)

for _, layer in ipairs({ "desktop-aero-taskbar", "desktop-aero-tray", "desktop-aero-calendar" }) do
  hl.layer_rule({
    name = layer,
    match = { namespace = "^" .. layer .. "$" },
    blur = true,
    ignore_alpha = 0.05,
  })
  if layer ~= "desktop-aero-taskbar" and hl.plugin.hyprglass then
    hl.plugin.hyprglass.layer(layer, {
      preset = "desktop-bar-glass",
      mask_mode = "contour",
      mask_threshold = 0.05,
      mask_feather = 0.03,
    })
  end
end
-- Keep native dialogs at their requested size. Mark only windows that
-- were tiled so leaving Aero can restore their normal layout.
local function float_window(w)
  if not w or not w.mapped or not w.workspace or (w.workspace.id or 0) <= 0 then return end
  local monitor = w.monitor
  if not monitor or not monitor.active_workspace then return end
  if w.workspace.id ~= monitor.active_workspace.id then
    local saved = false
    for _, tag in ipairs(w.tags) do
      if tag:match("^aero%-desktop%-") then saved = true end
    end
    if not saved then hl.dispatch(hl.dsp.window.tag({ window = w, tag = "+aero-desktop-" .. w.workspace.id })) end
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = monitor.active_workspace.id, follow = false }))
  end
  if w.floating then return end
  if w.fullscreen == 1 then
    hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = "maximized", action = "unset" }))
  elseif (w.fullscreen or 0) ~= 0 then
    return
  end
  hl.dispatch(hl.dsp.window.tag({ window = w, tag = "+aero-managed" }))
  hl.dispatch(hl.dsp.window.float({ window = w, action = "toggle" }))
  local width = math.floor(monitor.width / monitor.scale * 0.72)
  local height = math.floor(monitor.height / monitor.scale * 0.72)
  hl.dispatch(hl.dsp.window.resize({ window = w, x = width, y = height, relative = false }))
end

hl.on("config.reloaded", function()
  for _, w in ipairs(hl.get_windows()) do float_window(w) end
end)
hl.on("window.open", float_window)
hl.on("window.move_to_workspace", function(w)
  if w.class == "com.mitchellh.ghostty" and not w.floating then float_window(w) end
end)
return gaps, toggle, true
