-- Run the real shortcut without launching applications or changing focus.
local file = assert(io.open("config/hypr/hyprland.lua"))
local source = file:read("*a")
file:close()
local snippet = assert(source:match('local terminal_workspace.-"Open Ghostty" %}%)'))
local start, open, special, focused
local launches, fallbacks = 0, 0
local timers, windows = {}, {}
local hl = {
  on = function(event, callback)
    assert(event == "hyprland.start")
    start = callback
  end,
  bind = function(key, callback)
    assert(key == "SUPER + Return")
    open = callback
  end,
  timer = function(callback) table.insert(timers, callback) end,
  get_active_workspace = function() return { id = 7 } end,
  get_active_special_workspace = function() return special end,
  get_workspace_windows = function(name)
    assert(name == "special:ready-terminal")
    return windows
  end,
  exec_cmd = function(cmd, rules)
    if rules then
      assert(rules.workspace == "special:ready-terminal silent")
      assert(cmd:find("--gtk-single-instance=false", 1, true))
      assert(cmd:find("--quit-after-last-window-closed=true", 1, true))
      launches = launches + 1
    else
      assert(cmd:find("new-window || exec ghostty", 1, true))
      fallbacks = fallbacks + 1
    end
  end,
  dsp = {
    window = { move = function(args)
      assert(args.workspace == 7 and args.silent)
      return function()
        assert(args.window == windows[#windows])
        table.remove(windows)
      end
    end },
    focus = function(args) return function() focused = args.window end end,
  },
  dispatch = function(action) action() end,
}
assert(load(snippet, "terminal", "t", { hl = hl, ipairs = ipairs }))()
start()
open()
assert(launches == 1 and fallbacks == 1)
local terminal = { mapped = true, class = "com.mitchellh.ghostty" }
windows = { { mapped = true, class = "other" }, terminal }
open()
assert(focused == terminal and #windows == 1 and launches == 2)
timers[1]() -- A stale timeout must not clear the replacement's pending state.
open()
assert(launches == 2 and fallbacks == 2)
timers[2]() -- Failed to map. Retry on demand.
open()
assert(launches == 3 and fallbacks == 3)
windows = { terminal }
special = {}
open()
assert(#windows == 1 and launches == 3 and fallbacks == 4)
