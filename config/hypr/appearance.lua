-- Load before configuring the plugin. Whitelist the glass-enabled app and layer surfaces.
local glassPlugin = os.getenv("HYPRGLASS_PLUGIN")
if glassPlugin and glassPlugin ~= "" then hl.plugin.load(glassPlugin) end
if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass
  hg.config({
    enabled = false,
    default_theme = "dark",
    -- Leave startup validation independent of the custom presets assigned below.
    default_preset = "default",
    layers = { enabled = true },
  })
  hg.preset("desktop-glass", {
    inherits = "pomme",
    blur_strength = 0.7,
    edge_thickness_px = 18,
    edge_height = 24,
    refraction_strength = 0.8,
    chromatic_aberration = 0.12,
    dark = {
      tint_color = 0x10182738,
      brightness = 0.85,
      contrast = 1.05,
      saturation = 1.0,
      adaptive_dim = 0.25,
    },
  })
  -- Shared material for the bar and launchers.
  hg.preset("desktop-bar-glass", {
    inherits = "desktop-glass",
    blur_strength = 0.25,
    edge_thickness_px = 5,
    edge_height = 8,
    refraction_strength = 0.25,
    chromatic_aberration = 0.02,
    dark = {
      tint_color = 0x10182718,
      brightness = 1.0,
      contrast = 1.0,
      saturation = 1.0,
      adaptive_dim = 0.08,
    },
  })
  hg.preset("terminal-glass", {
    inherits = "desktop-bar-glass",
    blur_strength = 0.18,
    dark = {
      tint_color = 0x1010100c,
      saturation = 0.85,
    },
  })
  for _, namespace in ipairs({ "desktop-workspace-glass", "desktop-clock-glass", "desktop-controls-glass", "wofi", "desktop-launcher" }) do
    hg.layer(namespace, {
      preset = namespace == "desktop-launcher" and "terminal-glass" or "desktop-bar-glass",
      mask_mode = "contour",
      mask_threshold = 0.05,
      mask_feather = 0.03,
    })
  end
end
-- These clients set background alpha themselves. Keep their foregrounds solid.
for _, client in ipairs({
  { name = "ghostty", match = { class = "^com[.]mitchellh[.]ghostty$" } },
  { name = "nautilus", match = { class = "^org[.]gnome[.]Nautilus$" } },
  { name = "settings", match = { class = "^org[.]quickshell$", title = "^Desktop Settings$" } },
}) do
  hl.window_rule({
    name = client.name .. "-glass",
    match = client.match,
    tag = "+hyprglass_enabled",
    opacity = "1.0 override 1.0 override 1.0 override",
  })
  hl.window_rule({
    name = client.name .. "-clear-material",
    match = client.match,
    tag = "+hyprglass_preset_terminal-glass",
  })
end

hl.env("XCURSOR_THEME", "capitaine-cursors")
hl.env("XCURSOR_SIZE", "24")
local normalGaps = {
  gaps_in = 5,
  gaps_out = { top = 4, right = 10, bottom = 10, left = 10 },
}

hl.config({
  general = {
    gaps_in = normalGaps.gaps_in,
    gaps_out = normalGaps.gaps_out,
  },
  decoration = {
    active_opacity = 0.85,
    inactive_opacity = 0.80,
    rounding = 10,
  },
})

-- A short spring on entry, with a smaller travel distance for workspace changes.
hl.curve("windowSpring", { type = "spring", mass = 1, stiffness = 430, damping = 31 })
hl.curve("glide", { type = "bezier", points = { { 0.18, 0.85 }, { 0.25, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, spring = "windowSpring", style = "popin 82%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "glide", style = "popin 94%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.6, bezier = "glide" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4, bezier = "glide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.8, bezier = "glide", style = "slidefade 28%" })

hl.layer_rule({
  name = "wofi-glass",
  match = { namespace = "^wofi$" },
  blur = true,
  ignore_alpha = 0.0,
})
for _, namespace in ipairs({ "desktop-workspace-glass", "desktop-clock-glass", "desktop-controls-glass", "desktop-launcher" }) do
  hl.layer_rule({
    name = namespace,
    match = { namespace = "^" .. namespace .. "$" },
    blur = true,
    ignore_alpha = 0.0,
  })
end

-- Carry the current choice through a theme switch only.
local restore = os.getenv("XDG_RUNTIME_DIR") .. "/hypr/" .. os.getenv("HYPRLAND_INSTANCE_SIGNATURE") .. "/restore-opacity"
local marker = io.open(restore, "r")
local restoreOpaque = marker ~= nil
if marker then marker:close() end

-- Restore full compositor opacity even for dialogs.
local opaqueWindows = hl.window_rule({
  name = "opaque-all-windows",
  enabled = restoreOpaque,
  match = { class = ".*" },
  opacity = "1.0 override 1.0 override 1.0 override",
  tag = "-hyprglass_enabled",
})
-- Popups can inherit their tiled parent's RGBX override. Only discard alpha
-- for tiled apps whose backgrounds we explicitly make translucent.
local opaqueBackgrounds = hl.window_rule({
  name = "opaque-client-backgrounds",
  enabled = restoreOpaque,
  match = {
    float = false,
    class = "^(com[.]mitchellh[.]ghostty|org[.]gnome[.]Nautilus)$",
  },
  force_rgbx = true,
  opaque = true,
})
local function sync_bar_opacity()
  hl.exec_cmd("qs ipc call bar setOpaque " .. tostring(opaqueWindows:is_enabled()))
end
sync_bar_opacity()
local function toggle_opacity()
  local enabled = not opaqueWindows:is_enabled()
  opaqueWindows:set_enabled(enabled)
  opaqueBackgrounds:set_enabled(enabled)
  sync_bar_opacity()
end
hl.on("hyprland.start", function()
  hl.exec_cmd("hyprctl setcursor capitaine-cursors 24")
end)

return normalGaps, toggle_opacity
