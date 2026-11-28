-- [[ Neovim Configuration ]]
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

require('config.options')
require('config.keymaps')
require('config.autocmds')
require('config.lazy-plugins')
require('config.lsp')
require('config.fzf')
require('config.treesitter')

-- flagpls: LD flag lookup (:Flagpls / <leader>fd). Plugin symlinked into lua/flagpls.lua.
-- The symlink points into ~/ld/flagpls, which only exists where that repo is cloned.
-- fs_stat follows the link, so a dangling symlink skips setup instead of erroring.
if vim.uv.fs_stat(vim.fn.stdpath('config') .. '/lua/flagpls.lua') then
  require('flagpls').setup()
end
