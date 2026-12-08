local function set_terminal_keymaps()
  local opts = { buffer = 0 }
  vim.keymap.set('t', '<esc>', [[<C-\><C-n>]], opts)
  vim.keymap.set('t', '<C-h>', [[<Cmd>wincmd h<CR>]], opts)
  vim.keymap.set('t', '<C-j>', [[<Cmd>wincmd j<CR>]], opts)
  vim.keymap.set('t', '<C-k>', [[<Cmd>wincmd k<CR>]], opts)
  vim.keymap.set('t', '<C-l>', [[<Cmd>wincmd l<CR>]], opts)
end

vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter' }, {
  pattern = { '*' },
  command = 'checktime',
})

vim.api.nvim_create_autocmd({ 'TermOpen' }, {
  pattern = { '*' },
  callback = function(_)
    vim.cmd.setlocal 'nonumber'
    vim.wo.signcolumn = 'no'
    set_terminal_keymaps()
  end,
})

-- Highlight when yanking (copying) text
--  Try it with `yap` in normal mode
--  See `:help vim.highlight.on_yank()`
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.highlight.on_yank()
  end,
})

-- Add custom YAML header to Markdown files
vim.api.nvim_create_autocmd("BufNewFile", {
  pattern = "*.md",
  callback = function()
    local date = os.date("%Y-%m-%d")

    -- Get filename without .md
    local filename = vim.fn.expand("%:t:r")

    -- Convert hyphens/underscores to spaces
    local title = filename:gsub("[-_]", " ")

    -- Capitalize only the first character
    title = title:gsub("^%l", string.upper)

    local lines = {
      "---",
      "title: " .. title,
      "author: Shubham Dutta",
      "date: " .. date,
      "tags: []",
      "---",
      "",
    }

    vim.api.nvim_buf_set_lines(0, 0, 0, false, lines)

    -- Put cursor on first line after YAML
    vim.api.nvim_win_set_cursor(0, { 7, 0 })

    vim.cmd("startinsert")
  end,
})

-- Add custom YAML header to Quarto files
vim.api.nvim_create_autocmd("BufNewFile", {
  pattern = "*.qmd",
  callback = function()
    -- Get filename without .qmd
    local filename = vim.fn.expand("%:t:r")

    -- Convert hyphens/underscores to spaces
    local title = filename:gsub("[-_]", " ")

    -- Capitalize only the first character
    title = title:gsub("^%l", string.upper)

    -- Get requested Quarto type
    -- Default = typst
    local quarto_type = vim.env.QUARTO_TYPE or "typst"

    local lines

    if quarto_type == "revealjs" then
      -- RevealJS YAML
      lines = {
        "---",
        "title: " .. title,
        "subtitle: Shubham Dutta, Ph.D.",
        "date: today",
        "date-format: long",
        "format:",
        "  revealjs:",
        "    width: 1920",
        "    height: 1080",
        "    slide-number: true",
        "#   theme: [default, theme.scss]",
        "knitr:",
        "  opts_chunk:",
        "    dpi: 300",
        "    dev: 'ragg_png'",
        "editor:",
        "  markdown:",
        "    wrap: 72",
        "---",
        "",
        "## Some title",
        "",
        "```{r}",
        "#| label: setup",
        "",
        "library(here)",
        "library(readxl)",
        "library(readr)",
        "library(tidyr)",
        "library(dplyr)",
        "library(ggplot2)",
        "library(tidyplate)",
        "library(ggtext)",
        "",
        "systemfonts::register_variant(",
        "  name = 'google-sans',",
        "  family = 'Google Sans',",
        "  weight = c('normal', 'bold')",
        ")",
        "",
        "theme_custom <- function(font_size = 20) {",
        "  theme_linedraw(",
        "    base_size = font_size,",
        "    base_family = 'google-sans'",
        "  ) +",
        "  theme(",
        "    panel.grid.major.x = element_blank(),",
        "    panel.grid.minor = element_blank(),",
        "    strip.background.x = element_rect(fill = 'gray90'),",
        "    strip.background.y = element_rect(fill = 'lightblue1'),",
        "    strip.text.x = element_markdown(color = 'black'),",
        "    strip.text.y = element_markdown(color = 'black', size = 10)",
        "  )",
        "}",
        "",
        "sd_colors <- c(",
        "  '#00a5a6', '#e03d90', '#fc6538',",
        "  '#6a3ecb', '#0058dc', '#a75237'",
        ")",
        "```",
        "",
        "::: notes",
        "",
        ":::",
      }
    else
      -- Typst YAML
      lines = {
        "---",
        "title: " .. title,
        "author: Shubham Dutta",
        "date: today",
        "date-format: long",
        "format:",
        "  typst: default",
        "---",
        "",
        "",
      }
    end

    vim.api.nvim_buf_set_lines(0, 0, 0, false, lines)

    -- Put cursor after YAML
    vim.api.nvim_win_set_cursor(0, { #lines, 0 })

    vim.cmd("startinsert")
  end,
})
