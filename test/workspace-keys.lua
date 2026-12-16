-- Exercise the installed binding callbacks without switching consoles.
local config = assert(io.open("config/hypr/hyprland.lua")):read("*a")
local bindings, held, timers = {}, {}, {}
local moves, switches = 0, 0
local hl = {
  bind = function(key, callback) bindings[key] = callback end,
  is_key_down = function(code) return held[code] end,
  timer = function(callback) table.insert(timers, callback) end,
  exec_cmd = function(command)
    assert(command == "/home/test/.local/bin/control-menu tty")
    switches = switches + 1
  end,
  dsp = { focus = function() end, window = { move = function(args) return args.workspace end } },
  dispatch = function(workspace) moves = workspace end,
}
local tty = assert(config:match('local pending_tty.-Switch to TTY6" %}%)'))
local numbers = assert(config:match('for i = 1, 10 do.-\nend'))
assert(load(tty .. "\n" .. numbers, "bindings", "t", { hl = hl, home = "/home/test" }))()

local function press(...)
  held, timers, moves, switches = {}, {}, 0, 0
  for _, code in ipairs({...}) do
    held[code] = true
    bindings["SUPER + SHIFT + code:" .. code]()
  end
  for _, callback in ipairs(timers) do callback() end
end

press(24)
assert(switches == 1 and moves == 0)
for code = 10, 19 do
  press(code)
  assert(moves == code - 9 and switches == 0)
  press(24, code)
  assert(moves == code - 9 and switches == 0)
  press(code, 24)
  assert(moves == code - 9 and switches == 0)
end
