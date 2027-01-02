-- Use the installed Liquid Glass material, window rules and Super + O toggle.
local base = os.getenv("HOME") .. "/.local/share/desktop-themes/liquid-glass/config/hypr/appearance.lua"
local gaps, toggle = dofile(base)
hl.config({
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
  local function button(icon, width, color, dispatch)
    hl.plugin.hyprbars.add_button({
      icon = icon, size = width, bg_color = color, fg_color = "rgb(ffffff)",
      action = "hyprctl dispatch '" .. dispatch .. "'",
    })
  end
  button("✕", 43, "rgb(c6412b)", [[hl.dsp.window.close({window="@WINDOW@"})]])
  button("□", 28, "rgb(5589b2)", [[hl.dsp.window.fullscreen({window="@WINDOW@",mode="maximized",action="toggle"})]])
  button("━", 28, "rgb(5589b2)", [[hl.dsp.window.move({window="@WINDOW@",workspace="special:aero-minimized",silent=true})]])
end

hl.on("window.active", function(w)
  if w and w.floating then hl.dispatch(hl.dsp.window.bring_to_top()) end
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
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = monitor.active_workspace.id, silent = true }))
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
