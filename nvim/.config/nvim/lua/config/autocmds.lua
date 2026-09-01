-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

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
