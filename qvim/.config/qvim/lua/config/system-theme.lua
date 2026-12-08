-- Use Omarchy's own active Neovim theme, not a second palette or LazyVim.
local M = {}
local paths = {
  '~/.local/state/omarchy/current/theme/neovim.lua',
  '~/.config/omarchy/current/theme/neovim.lua',
}
local known, active, source, applied = {}, nil, nil, nil

local function read()
  for _, path in ipairs(paths) do
    path = vim.fn.expand(path)
    local file = io.open(path, 'r')
    if file then
      local text = file:read('*a')
      file:close()
      if text == source then return active end
      local chunk = assert(loadstring(text, '@' .. path))
      local theme = { names = {} }
      for _, spec in ipairs(chunk()) do
        if type(spec) == 'string' then spec = { spec } end
        if spec[1] == 'LazyVim/LazyVim' then
          theme.scheme = spec.opts.colorscheme
        elseif type(spec[1]) == 'string' then
          local name = spec.name or spec[1]:match('([^/]+)$'):gsub('%.git$', '')
          spec.name, spec.lazy = name, true
          known[name] = spec
          theme.names[#theme.names + 1] = name
        end
      end
      assert(type(theme.scheme) == 'string', 'Omarchy colorscheme not specified')
      active, source = theme, text
      return theme
    end
  end
end

function M.specs()
  local ok, theme = pcall(read)
  if not ok or not theme then return nil end
  -- Keep themes used this session registered, but don't preload other themes.
  local specs = {}
  for _, spec in pairs(known) do specs[#specs + 1] = vim.deepcopy(spec) end
  return specs
end

local function transparency()
  for _, group in ipairs({ 'Normal', 'NonText', 'ColorColumn', 'SignColumn', 'LineNr', 'CursorLine', 'CursorLineNr' }) do
    vim.cmd('highlight ' .. group .. ' guibg=none ctermbg=none')
  end
end

local function apply(theme, reload)
  local plugins = require('lazy.core.plugin')
  local loader = require('lazy.core.loader')
  local config = require('lazy.core.config')
  if reload then plugins.load() end
  local missing, visited = {}, {}
  local function collect(name)
    if visited[name] then return end
    visited[name] = true
    local p = assert(config.plugins[name], 'Missing theme spec: ' .. name)
    for _, dep in ipairs(p.dependencies or {}) do collect(dep) end
    if not p._.installed then missing[#missing + 1] = name end
  end
  for _, name in ipairs(theme.names) do collect(name) end
  if #missing > 0 then
    require('lazy.manage').install({ plugins = missing, wait = true, show = false, lockfile = true, clear = false })
    require('lazy.core.cache').reset()
    plugins.load()
  end
  for _, name in ipairs(theme.names) do
    local p = assert(config.plugins[name])
    assert(p._.installed, 'Theme installation failed: ' .. name)
    if not p._.loaded then
      if reload and p.init then p.init(p) end
      loader.load(p, { colorscheme = theme.scheme })
    elseif reload and (p.opts or p.config) then
      p._.cache = nil
      loader.config(p)
    end
  end
  -- Rebuild cached statusline palettes, including same-plugin theme changes.
  for name in pairs(package.loaded) do
    if name:match('^lualine%.themes%.') then package.loaded[name] = nil end
  end
  vim.cmd.colorscheme(theme.scheme)
  applied = source
end

function M.start()
  local group = vim.api.nvim_create_augroup('QVimSystemTheme', { clear = true })
  vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = transparency })
  local ok, theme = pcall(read)
  if not ok or not theme then
    if not pcall(vim.cmd.colorscheme, 'kanagawa') then vim.cmd.colorscheme('default') end
    if not ok then vim.notify(tostring(theme), vim.log.levels.WARN) end
    return
  end
  local success, err = pcall(apply, theme, false)
  if not success then
    vim.cmd.colorscheme('default')
    applied = source
    vim.notify('QVim theme: ' .. tostring(err), vim.log.levels.WARN)
  end
  local timer = vim.uv.new_timer()
  local busy = false
  timer:start(1000, 1000, vim.schedule_wrap(function()
    if busy or timer:is_closing() then return end
    local valid, next_theme = pcall(read)
    if not valid or not next_theme or source == applied then return end
    busy = true
    local done, failure = pcall(apply, next_theme, true)
    busy = false
    if not done then
      applied = source
      vim.notify('QVim theme: ' .. tostring(failure) .. ' (restart to retry)', vim.log.levels.WARN)
    end
  end))
  vim.api.nvim_create_autocmd('VimLeavePre', { group = group, callback = function()
    timer:stop()
    timer:close()
  end })
end

return M
