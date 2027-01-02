-- Exercise the actual Liquid Glass rules and callback without a compositor.
local rules, messages = {}, {}
local function ignore() end
local hl = {
  plugin = { load = ignore },
  env = ignore, config = ignore, curve = ignore, animation = ignore,
  layer_rule = ignore, on = ignore,
  window_rule = function(rule)
    rules[rule.name] = rule
    function rule:is_enabled() return self.enabled end
    function rule:set_enabled(value) self.enabled = value end
    return rule
  end,
  exec_cmd = function(command) table.insert(messages, command) end,
}
local presets = { default = true, pomme = true }
hl.plugin.hyprglass = {
  config = function(settings) assert(presets[settings.default_preset]) end,
  preset = function(name, settings)
    assert(presets[settings.inherits])
    presets[name] = true
  end,
  layer = function(_, settings) assert(presets[settings.preset]) end,
}
local restore = false
local env = {
  hl = hl, ipairs = ipairs, tostring = tostring,
  os = { getenv = function() return "" end },
  io = { open = function() if restore then return { close = ignore } end end },
}
local loadAppearance = assert(loadfile("config/hypr/appearance.lua", "t", env))
local _, toggle = loadAppearance()
local function check(enabled)
  local windows = rules["opaque-all-windows"]
  local clients = rules["opaque-client-backgrounds"]
  assert(windows.enabled == enabled and clients.enabled == enabled)
  assert(windows.tag == "-hyprglass_enabled")
  assert(clients.force_rgbx and clients.opaque and clients.match.float == false)
  assert(clients.match.class == "^(com[.]mitchellh[.]ghostty|org[.]gnome[.]Nautilus)$")
  assert(messages[#messages] == "qs ipc call bar setOpaque " .. tostring(enabled))
end
check(false)
toggle()
check(true)
toggle()
check(false)
restore = true
loadAppearance()
check(true)

env.dofile = function(path)
  assert(path == "/.local/share/desktop-themes/liquid-glass/config/hypr/appearance.lua")
  return loadAppearance()
end
local loadMac = assert(loadfile("themes/macos/config/hypr/appearance.lua", "t", env))
local _, macToggle = loadMac()
check(true)
macToggle()
check(false)

local loadPaper = assert(loadfile("themes/torn-paper/config/hypr/appearance.lua", "t", env))
local gaps, paperToggle = loadPaper()
assert(gaps.gaps_in == 8)
assert(rules["paper-solid"].enabled and rules["paper-terminal"].enabled)
paperToggle()
assert(not rules["paper-solid"].enabled and not rules["paper-terminal"].enabled)
assert(messages[#messages] == "qs ipc call bar setOpaque false")
