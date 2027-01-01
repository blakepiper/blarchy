hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "24")
local gaps = { gaps_in = 8, gaps_out = 14 }
hl.config({
  general = {
    gaps_in = gaps.gaps_in,
    gaps_out = gaps.gaps_out,
    border_size = 9,
    col = {
      active_border = "rgb(575a41)",
      inactive_border = "rgb(85876b)",
    },
  },
  decoration = {
    rounding = 0,
    active_opacity = 1,
    inactive_opacity = 0.96,
    blur = { enabled = false },
    shadow = { enabled = false },
  },
})

-- Let the folded corner settle with the tile. Quickshell draws the fold
-- without taking input or participating in the workspace animation.
hl.layer_rule({
  name = "paper-motion",
  match = { namespace = "^desktop-paper-motion$" },
  no_anim = true,
})
hl.curve("paperSettle", { type = "bezier", points = { { 0.18, 0.76 }, { 0.24, 1 } } })
hl.curve("paperTurn", { type = "bezier", points = { { 0.32, 0.04 }, { 0.22, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.6, bezier = "paperSettle", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.2, bezier = "paperSettle" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4, bezier = "paperTurn", style = "popin 97%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.2, bezier = "paperSettle" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4, bezier = "paperTurn" })
hl.animation({ leaf = "border", enabled = true, speed = 1.5, bezier = "paperSettle" })

-- Keep adjacent pages moving together so their ink stays legible in transit.
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.8, bezier = "paperTurn", style = "slide" })

-- Only the terminal draws a translucent background. Keep the text solid.
local marker = io.open(os.getenv("XDG_RUNTIME_DIR") .. "/hypr/" ..
  os.getenv("HYPRLAND_INSTANCE_SIGNATURE") .. "/restore-opacity", "r")
if marker then marker:close() end
local windows = hl.window_rule({
  name = "paper-solid",
  enabled = marker ~= nil,
  match = { class = ".*" },
  opacity = "1.0 override 1.0 override 1.0 override",
})
local terminal = hl.window_rule({
  name = "paper-terminal",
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
