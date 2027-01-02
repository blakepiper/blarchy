-- Use the installed Liquid Glass material, window rules and Super + O toggle.
local base = os.getenv("HOME") .. "/.local/share/desktop-themes/liquid-glass/config/hypr/appearance.lua"
local gaps, toggle = dofile(base)
hl.config({
  general = {
    border_size = 1,
    col = {
      active_border = "rgba(ffffff55)",
      inactive_border = "rgba(ffffff20)",
    },
  },
  decoration = {
    rounding = 15,
    blur = { enabled = true },
    shadow = { enabled = true, range = 24, render_power = 3 },
  },
})

for _, layer in ipairs({ "desktop-coastal-bar", "desktop-coastal-dock", "desktop-coastal-controls" }) do
  hl.layer_rule({
    name = layer,
    match = { namespace = "^" .. layer .. "$" },
    blur = true,
    ignore_alpha = 0.05,
  })
  if layer ~= "desktop-coastal-bar" and hl.plugin.hyprglass then
    hl.plugin.hyprglass.layer(layer, {
      preset = "desktop-bar-glass",
      mask_mode = "contour",
      mask_threshold = 0.05,
      mask_feather = 0.03,
    })
  end
end
return gaps, toggle
