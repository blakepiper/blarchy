-- Use the installed Liquid Glass material, window rules and Super + O toggle.
local base = os.getenv("HOME") .. "/.local/share/desktop-themes/liquid-glass/config/hypr/appearance.lua"
local gaps, toggle = dofile(base)
hl.config({
  general = {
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
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = monitor.active_workspace.id, silent = true }))
  end
  if w.floating or (w.fullscreen or 0) ~= 0 then return end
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
