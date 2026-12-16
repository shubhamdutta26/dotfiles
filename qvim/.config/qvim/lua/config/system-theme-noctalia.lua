-- Share only ArchCrafted's colorschemes; keep Qvim's plugins and state separate.
local M = {}
local function path(name)
  local root = vim.env.XDG_CONFIG_HOME
  if not root or root == '' then root = vim.fn.expand('~/.config') end
  return root .. '/nvim/colors/' .. name .. '.lua'
end

local function read(name)
  local file = io.open(path(name), 'r')
  if not file then return nil end
  local text = file:read('*a')
  file:close()
  return text ~= '' and text or nil
end

-- Called by the Qvim colorscheme shims, not by LazyVim's plugin loader.
function M.load(name)
  assert(name == 'noctalia' or name == 'archcrafted_nord', 'Unknown shared theme')
  dofile(path(name))
end

local function transparency()
  for _, group in ipairs({ 'Normal', 'NonText', 'ColorColumn', 'SignColumn', 'LineNr', 'CursorLine', 'CursorLineNr' }) do
    vim.cmd('highlight ' .. group .. ' guibg=none ctermbg=none')
  end
end

local function apply(name)
  -- Allow statusline plugins to rebuild their palettes on ColorScheme.
  for key in pairs(package.loaded) do
    if key:match('^lualine%.themes%.') then package.loaded[key] = nil end
  end
  return pcall(vim.cmd.colorscheme, name)
end

local function fallback()
  if read('archcrafted_nord') and apply('archcrafted_nord') then return end
  if not apply('kanagawa') then apply('default') end
end

local timer
function M.start()
  if timer and not timer:is_closing() then timer:stop(); timer:close() end
  local group = vim.api.nvim_create_augroup('QVimSystemTheme', { clear = true })
  vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = transparency })
  local seen, initialized
  local function refresh()
    local text = read('noctalia')
    if initialized and text == seen then return end
    initialized, seen = true, text
    if text then
      local ok, err = apply('noctalia')
      if ok then return end
      vim.notify('QVim Noctalia theme: ' .. tostring(err), vim.log.levels.WARN)
    end
    fallback()
  end
  refresh()
  timer = vim.uv.new_timer()
  local current = timer
  current:start(2000, 2000, vim.schedule_wrap(function()
    if not current:is_closing() then refresh() end
  end))
  vim.api.nvim_create_autocmd('VimLeavePre', { group = group, callback = function()
    if not current:is_closing() then current:stop(); current:close() end
  end })
end

return M
