hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "24")
local gaps = { gaps_in = 8, gaps_out = 14 }
hl.config({
  general = {
    gaps_in = gaps.gaps_in,
    gaps_out = gaps.gaps_out,
    border_size = 2,
    col = {
      active_border = "rgb(71cead)",
      inactive_border = "rgb(214237)",
    },
  },
  decoration = {
    rounding = 8,
    active_opacity = 1,
    inactive_opacity = 0.96,
    blur = { enabled = true },
    shadow = { enabled = false },
  },
})

local marker = io.open(os.getenv("XDG_RUNTIME_DIR") .. "/hypr/" ..
  os.getenv("HYPRLAND_INSTANCE_SIGNATURE") .. "/restore-opacity", "r")
if marker then marker:close() end
local windows = hl.window_rule({
  name = "jade-solid",
  enabled = marker ~= nil,
  match = { class = ".*" },
  opacity = "1.0 override 1.0 override 1.0 override",
})
local terminal = hl.window_rule({
  name = "jade-terminal",
  enabled = marker ~= nil,
  match = { class = "^com[.]mitchellh[.]ghostty$", float = false },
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
