-- LazyVim-inspired presentation only; no LazyVim dependency or keymaps.
return {
  {
    'folke/noice.nvim',
    event = 'VeryLazy',
    dependencies = { 'MunifTanjim/nui.nvim' },
    opts = {
      cmdline = { enabled = true, view = 'cmdline_popup' },
      popupmenu = { enabled = true, backend = 'nui' },
      -- Preserve native command output and existing Snacks notifications.
      messages = { enabled = false },
      notify = { enabled = false },
      -- Do not replace QVim/Blink/Otter's existing LSP presentation.
      lsp = {
        progress = { enabled = false },
        hover = { enabled = false },
        signature = { enabled = false, auto_open = { enabled = false } },
        message = { enabled = false },
        override = {
          ['vim.lsp.util.convert_input_to_markdown_lines'] = false,
          ['vim.lsp.util.stylize_markdown'] = false,
          ['cmp.entry.get_documentation'] = false,
        },
      },
      presets = { command_palette = true, bottom_search = true },
    },
  },
  {
    'nvim-lualine/lualine.nvim',
    event = 'VeryLazy',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    opts = {
      options = {
        theme = 'auto',
        globalstatus = true,
        component_separators = { left = '', right = '' },
        section_separators = { left = '', right = '' },
        disabled_filetypes = { statusline = { 'alpha' } },
      },
      sections = {
        lualine_a = { 'mode' },
        lualine_b = { 'branch' },
        lualine_c = {
          {
            function()
              return '󰉋 ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':t')
            end,
          },
          { 'diagnostics', sources = { 'nvim_diagnostic' } },
          { 'filetype', icon_only = true, separator = '', padding = { left = 1, right = 0 } },
          { 'filename', path = 1, symbols = { modified = ' ●', readonly = ' ', unnamed = '[No Name]' } },
        },
        lualine_x = {
          {
            function()
              return 'recording @' .. vim.fn.reg_recording()
            end,
            cond = function()
              return vim.fn.reg_recording() ~= ''
            end,
          },
          'diff',
        },
        lualine_y = { 'progress', 'location' },
        lualine_z = {
          function()
            return '󰥔 ' .. os.date('%H:%M')
          end,
        },
      },
      extensions = { 'nvim-tree', 'lazy' },
    },
  },
  {
    'akinsho/bufferline.nvim',
    event = 'VeryLazy',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    opts = {
      options = {
        -- QVim uses actual tabpages (H/L), not LazyVim's buffer cycling.
        mode = 'tabs',
        always_show_bufferline = false,
        separator_style = 'thin',
        show_buffer_icons = true,
        show_buffer_close_icons = false,
        show_close_icon = false,
        offsets = {
          { filetype = 'NvimTree', text = 'Files', text_align = 'left', separator = true },
        },
      },
    },
  },
}
