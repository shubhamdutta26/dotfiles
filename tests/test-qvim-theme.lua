-- Run from the checkout with texlua or nvim --headless -u NONE -i NONE -l.
-- No writes to the user's palette, plugin state or configuration.
local root = 'qvim/.config/qvim/'
local files, events, timers, applied = {}, {}, {}, {}
local warnings = 0
local function timer()
  local t = {}
  function t:start(_, interval, fn) assert(interval == 2000); self.tick = fn end
  function t:is_closing() return self.closed end
  function t:stop() self.stopped = true end
  function t:close() self.closed = true end
  timers[#timers + 1] = t
  return t
end
local env = setmetatable({
  vim = {
    env = { XDG_CONFIG_HOME = '/fixture' },
    cmd = { colorscheme = function(name)
      if name ~= 'default' then
        local body = files['/fixture/nvim/colors/' .. name .. '.lua']
        assert(body and body ~= 'broken')
      end
      applied[#applied + 1] = name
    end },
    api = {
      nvim_create_augroup = function() return 1 end,
      nvim_create_autocmd = function(name, opts) events[name] = opts.callback end,
    },
    uv = { new_timer = timer },
    schedule_wrap = function(fn) return fn end,
    notify = function() warnings = warnings + 1 end,
    log = { levels = { WARN = 2 } },
  },
  package = { loaded = {} },
  io = { open = function(path)
    if files[path] then return { read = function() return files[path] end, close = function() end } end
  end },
  dofile = function(path) assert(path == '/fixture/nvim/colors/noctalia.lua') end,
}, { __index = _G })
local path = root .. 'lua/config/system-theme.lua'
local chunk
if setfenv then
  chunk = setfenv(assert(loadfile(path)), env)
else
  chunk = assert(loadfile(path, 't', env))
end
local theme = chunk()
theme.load('noctalia')
assert(not pcall(theme.load, '../other'))
theme.start()
local tick = timers[1].tick
local nord, live = '/fixture/nvim/colors/archcrafted_nord.lua', '/fixture/nvim/colors/noctalia.lua'
tick()
files[nord] = 'nord'
tick()
files[live] = 'light'
tick()
tick()
files[live] = 'dark'
tick()
files[live] = 'broken'
tick()
tick()
assert(warnings == 1)
files[nord] = 'broken'
tick()
files[live] = 'restored'
tick()
files[live] = nil
files[nord] = 'nord'
tick()
assert(table.concat(applied, ',') == 'default,archcrafted_nord,noctalia,noctalia,archcrafted_nord,default,noctalia,archcrafted_nord')
theme.start()
assert(timers[1].stopped and timers[1].closed)
files[live] = 'late'
tick()
events.VimLeavePre()
timers[2].tick()
assert(timers[2].closed and #applied == 9)
print('Qvim theme tests passed')
