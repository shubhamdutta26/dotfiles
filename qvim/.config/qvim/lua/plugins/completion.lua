
return {
  {
    'windwp/nvim-autopairs',
    config = function()
      require('nvim-autopairs').setup {}
      require('nvim-autopairs').remove_rule '`'
    end,
  },

  { -- Completion plugin
    'saghen/blink.cmp',
    enabled = true,
    dev = false,
    -- version = '*',
    -- OR build from source, requires nightly:
    -- https://rust-lang.github.io/rustup/concepts/channels.html#working-with-nightly-rust
    build = function()
      require('blink.cmp').build():pwait()
    end,
    lazy = false,

    dependencies = {
      'saghen/blink.lib',
      { 'rafamadriz/friendly-snippets' },
      { 'moyiz/blink-emoji.nvim' },
      { 'Kaiser-Yang/blink-cmp-git' },
      {
        'saghen/blink.compat',
        dev = false,
        opts = {
          impersonate_nvim_cmp = true,
          enable_events = true,
          debug = true,
        },
      },
      {
        'jmbuhr/cmp-pandoc-references',
        dev = false,
        ft = { 'quarto', 'markdown', 'rmarkdown' },
      },
      { 'kdheepak/cmp-latex-symbols' },
      { 'erooke/blink-cmp-latex' },
    },

    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      keymap = {
        preset = 'enter',
        ['<c-y>'] = { 'show', 'show_documentation', 'hide_documentation' },
        ['<c-k>'] = {},
      },

      cmdline = {
        enabled = false,
      },

      sources = {
        default = {
          'lazydev',
          'lsp',
          'path',
          'references',
          'git',
          'snippets',
          'buffer',
          'emoji',
          'latex',
        },

        providers = {
          emoji = {
            module = 'blink-emoji',
            name = 'Emoji',
            score_offset = -1,
            enabled = function()
              return vim.tbl_contains(
                { 'markdown', 'quarto' },
                vim.bo.filetype
              )
            end,
          },

          lazydev = {
            name = 'LazyDev',
            module = 'lazydev.integrations.blink',
            score_offset = 100,
          },

          git = {
            module = 'blink-cmp-git',
            name = 'Git',
            opts = {},
            enabled = function()
              return vim.tbl_contains(
                { 'octo', 'gitcommit', 'git' },
                vim.bo.filetype
              )
            end,
          },

          references = {
            name = 'pandoc_references',
            module = 'cmp-pandoc-references.blink',
            score_offset = 2,
          },

          symbols = {
            name = 'symbols',
            module = 'blink.compat.source',
          },

          latex = {
            name = 'Latex',
            module = 'blink-cmp-latex',
            opts = {
              insert_command = function(ctx)
                local ft = vim.api.nvim_get_option_value('filetype', {
                  scope = 'local',
                  buf = ctx.bufnr,
                })

                return ft == 'tex' or ft == 'latex'
              end,
            },
          },
        },
      },

      appearance = {
        use_nvim_cmp_as_default = true,
        nerd_font_variant = 'mono',
      },

      completion = {
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 100,
          treesitter_highlighting = true,
        },

        menu = {
          auto_show = true,
        },

        ghost_text = {
          enabled = false,
        },
      },

      signature = {
        enabled = true,
      },
    },

    -- Blink v2 compatibility for older completion sources
    config = function(_, opts)
      package.loaded['blink.cmp.lib.async'] = (function()
        local task = require('blink.lib.task')

        task.empty = task.resolve
        task.on_completion = task.on_resolve
        task.on_failure = task.on_reject
        task.task = task

        return task
      end)()

      require('blink.cmp').setup(opts)
    end,
  },
}

