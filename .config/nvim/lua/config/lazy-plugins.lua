-- [[ Configure plugins with lazy ]]
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system {
    'git',
    'clone',
    '--filter=blob:none',
    'https://github.com/folke/lazy.nvim.git',
    '--branch=stable',
    lazypath,
  }
end
vim.opt.rtp:prepend(lazypath)

require('lazy').setup({

  { 'tpope/vim-sleuth', event = { 'BufReadPre', 'BufNewFile' } },

  {
    'catppuccin/nvim',
    name = 'catppuccin',
    priority = 1000,
    opts = {
      flavour = 'mocha',
      color_overrides = {
        mocha = {
          base = '#1a1a26',
          mantle = '#141420',
          crust = '#10101a',
          text = '#cdd6f4',
          subtext1 = '#bac2de',
          subtext0 = '#a6adc8',
          overlay2 = '#9399b2',
          overlay1 = '#7f849c',
          overlay0 = '#6c7086',
        },
      },
    },
    config = function(_, opts)
      require('catppuccin').setup(opts)
      vim.cmd.colorscheme('catppuccin')
    end,
  },

  {
    'neovim/nvim-lspconfig',
    event = { 'BufReadPre', 'BufNewFile' },
    dependencies = {
      'williamboman/mason.nvim',
      'williamboman/mason-lspconfig.nvim',
    },
    config = function() require('config.lsp') end,
  },

  { 'williamboman/mason.nvim', cmd = 'Mason', lazy = true },

  {
    'folke/which-key.nvim',
    event = 'VeryLazy',
    opts = {
      preset = "helix",
      delay = 0,
      sort = { "manual" },
      spec = {
        -- Names
        { '<leader>f', group = 'Find' },
        { '<leader>r', group = 'gRep' },
        { '<leader>g', group = 'Git' },
        { '<leader>g', group = 'Git',         mode = { 'v' } },
        { '<leader>',  group = 'Commands' },
        { '\\',        group = 'Diagnostics' },
        { 'g',         group = 'Goto' },
      },
      icons = {
        breadcrumb = "",
        separator = "",
        group = "",
        ellipsis = "",
        mappings = false,
        colors = false,
        keys = {
          Esc = "Esc",
          BS = "<==",
          Space = "⌴ ",
          Tab = "Tab",
        },
      },
    },
  },

  {
    'lewis6991/gitsigns.nvim',
    event = { 'BufReadPost', 'BufNewFile' },
    opts = {
      -- See `:help gitsigns.txt`
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
      on_attach = function(bufnr)
        local gs = package.loaded.gitsigns

        local function map(mode, l, r, opts)
          opts = opts or {}
          opts.buffer = bufnr
          vim.keymap.set(mode, l, r, opts)
        end

        -- Navigation
        map({ 'n', 'v' }, ']', function()
          if vim.wo.diff then
            return ']'
          end
          vim.schedule(function()
            gs.next_hunk()
          end)
          return '<Ignore>'
        end, { expr = true, desc = 'Jump to next hunk' })

        map({ 'n', 'v' }, '[', function()
          if vim.wo.diff then
            return '['
          end
          vim.schedule(function()
            gs.prev_hunk()
          end)
          return '<Ignore>'
        end, { expr = true, desc = 'Jump to previous hunk' })

        map('v', '<leader>hs', function()
          gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
        end, { desc = 'stage git hunk' })
        map('v', '<leader>hr', function()
          gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' }
        end, { desc = 'reset git hunk' })

        map('n', '<leader>gs', gs.stage_hunk, { desc = 'Stage hunk' })
        map('n', '<leader>gr', gs.reset_hunk, { desc = 'Reset hunk' })
        map('n', '<leader>gS', gs.stage_buffer, { desc = 'Stage buffer' })
        map('n', '<leader>gu', gs.undo_stage_hunk, { desc = 'Undo stage hunk' })
        map('n', '<leader>gR', gs.reset_buffer, { desc = 'Reset buffer' })
        map('n', '<leader>gp', gs.preview_hunk, { desc = 'Preview hunk' })
        map('n', '<leader>gb', function()
          gs.blame_line { full = false }
        end, { desc = 'Blame line' })
        map('n', '<leader>gd', gs.diffthis, { desc = 'Diff against index' })
        map('n', '<leader>gD', function()
          gs.diffthis '~'
        end, { desc = 'Diff against last commit' })
        map('n', '<leader>gB', gs.toggle_current_line_blame, { desc = 'Toggle blame' })
        map('n', '<leader>gt', gs.toggle_deleted, { desc = 'Toggle deleted' })

        map({ 'o', 'x' }, 'ih', ':<C-U>Gitsigns select_hunk<CR>', { desc = 'select git hunk' })
      end,
    },
  },


  {
    'nvim-lualine/lualine.nvim',
    event = 'VeryLazy',
    dependencies = { 'arkav/lualine-lsp-progress' },
    opts = {
      options = {
        theme = 'auto',
        icons_enabled = false,
        component_separators = '',
        section_separators = '',
      },
      sections = {
        lualine_a = { { '%l', type = 'stl' } },
        lualine_b = {},
        lualine_c = { 'diff', 'diagnostics', 'lsp_progress' },
        lualine_x = { { 'filename', path = 1 } },
        lualine_y = {},
        lualine_z = {},
      },
    },
  },

  {
    'ibhagwan/fzf-lua',
    lazy = true, -- loaded by the keymaps in config/fzf.lua
    opts = {
      'max-perf',
      winopts = {
        height = 0.60,
        width  = 0.95,
        row    = 0.40,
        preview = {
          hidden  = 'hidden',
          layout  = 'vertical',
          vertical = 'down:50%',
        },
      },
      keymap = {
        fzf = {
          ['esc'] = 'abort',
          ['ctrl-j'] = 'preview-down',
          ['ctrl-k'] = 'preview-up',
        },
      },
      fzf_opts = {
        ['--layout'] = 'reverse',
      },
    },
  },

  {
    -- Highlighting is built into nvim (see config/treesitter.lua); the plugin
    -- is only needed to install parsers: :TSInstall <lang>
    'nvim-treesitter/nvim-treesitter',
    lazy = true,
    cmd = { 'TSInstall', 'TSUpdate', 'TSUninstall' },
    build = ':TSUpdate',
  },

}, {
  git = {
    filter = false,
  },
})
