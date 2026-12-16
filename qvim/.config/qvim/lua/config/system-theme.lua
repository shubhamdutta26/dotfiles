-- Select the available system theme provider.
local M = {}

local root = vim.env.XDG_CONFIG_HOME
if not root or root == '' then
  root = vim.fn.expand('~/.config')
end

local function exists(path)
  return vim.fn.filereadable(vim.fn.expand(path)) == 1
end

local provider

if exists(root .. '/nvim/colors/noctalia.lua')
    or exists(root .. '/nvim/colors/archcrafted_nord.lua') then
  provider = 'noctalia'
elseif exists('~/.local/state/omarchy/current/theme/neovim.lua')
    or exists('~/.config/omarchy/current/theme/neovim.lua') then
  provider = 'omarchy'
else
  provider = 'standalone'
end

local backend = require(
  provider == 'omarchy'
    and 'config.system-theme-omarchy'
    or 'config.system-theme-noctalia'
)

function M.specs()
  if backend.specs then return backend.specs() end
  return nil
end

function M.start()
  backend.start()
end

function M.load(name)
  require('config.system-theme-noctalia').load(name)
end

M.provider = provider

return M
