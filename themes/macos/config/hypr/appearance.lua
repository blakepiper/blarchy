hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "24")
local gaps = { gaps_in = 5, gaps_out = 10 }
hl.config({
  general = {
    gaps_in = gaps.gaps_in,
    gaps_out = gaps.gaps_out,
    border_size = 1,
    col = {
      active_border = "rgba(ffffff55)",
      inactive_border = "rgb(3a3a40)",
    },
  },
  decoration = {
    rounding = 15,
    active_opacity = 1,
    inactive_opacity = 0.96,
    blur = { enabled = true },
    shadow = { enabled = true, range = 24, render_power = 3 },
  },
})

for _, layer in ipairs({ "desktop-coastal-bar", "desktop-coastal-dock", "desktop-coastal-controls", "desktop-launcher" }) do
  hl.layer_rule({
    name = layer,
    match = { namespace = "^" .. layer .. "$" },
    blur = true,
    ignore_alpha = 0.05,
  })
end

local marker = io.open(os.getenv("XDG_RUNTIME_DIR") .. "/hypr/" ..
  os.getenv("HYPRLAND_INSTANCE_SIGNATURE") .. "/restore-opacity", "r")
if marker then marker:close() end
local windows = hl.window_rule({
  name = "coastal-solid",
  enabled = marker ~= nil,
  match = { class = ".*" },
  opacity = "1.0 override 1.0 override 1.0 override",
})
local terminal = hl.window_rule({
  name = "coastal-terminal",
  enabled = marker ~= nil,
  match = { class = "^(com[.]mitchellh[.]ghostty|org[.]gnome[.]Nautilus)$", float = false },
  force_rgbx = true,
  opaque = true,
})
local function sync()
  hl.exec_cmd("qs ipc call bar setOpaque " .. tostring(windows:is_enabled()))
end
sync()
return gaps, function()
  local enabled = not windows:is_enabled()
  windows:set_enabled(enabled)
  terminal:set_enabled(enabled)
  sync()
end
