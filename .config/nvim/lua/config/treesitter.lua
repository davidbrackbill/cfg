-- [[ Treesitter ]]
-- Highlighting is built into nvim; parsers live in ~/.local/share/nvim/site.
-- Install more with :TSInstall <lang> (c cpp go lua python rust javascript
-- typescript tsx svelte css html vimdoc vim bash sql are already installed).
vim.api.nvim_create_autocmd('FileType', {
  callback = function() pcall(vim.treesitter.start) end,
})
