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

local timer
local function stop()
  if timer and not timer:is_closing() then
    timer:stop()
    timer:close()
  end
  timer = nil
end

function M.start()
  stop()
  local group = vim.api.nvim_create_augroup('QVimSystemTheme', { clear = true })
  vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = transparency })
  vim.api.nvim_create_autocmd('VimLeavePre', { group = group, callback = stop })

  local initialized, previous, previous_nord, using_noctalia
  local function refresh()
    local text = read('noctalia')
    local changed = not initialized or text ~= previous
    if changed then
      initialized, previous, using_noctalia = true, text, false
      if text then
        local ok, err = apply('noctalia')
        if ok then
          using_noctalia = true
          return
        end
        vim.notify('Qvim Noctalia theme: ' .. tostring(err), vim.log.levels.WARN)
      end
    elseif using_noctalia then
      return
    end
    local nord = read('archcrafted_nord')
    if not changed and nord == previous_nord then return end
    previous_nord = nord
    if previous_nord and apply('archcrafted_nord') then return end
    apply('default')
  end

  refresh()
  timer = vim.uv.new_timer()
  if not timer then return end
  local current = timer
  current:start(2000, 2000, vim.schedule_wrap(function()
    if timer == current then refresh() end
  end))
end

return M
