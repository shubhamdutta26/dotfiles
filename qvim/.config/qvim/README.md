# Qvim for ArchCrafted

This profile is adapted from [Jannik Buhr’s Neovim configuration](https://github.com/jmbuhr/nvim-config).
See [LICENSE](LICENSE) for the original MIT license. The TeX snippets include
templates adapted from Julian Tao’s examples.

From the dotfiles checkout, run `./install.sh --plan qvim` and review the
preview before using `./install.sh --apply qvim`. For just this package,
preview with `stow -nv --no-folding -t "$HOME" qvim` and omit `-n` to apply.

Use `qvim notes.qmd` for Typst or `qvim slides.qmd --revealjs` for slides.
The launcher sets NVIM_APPNAME=qvim so the profile keeps separate plugins
and state. The first launch may download plugins.

The theme loader checks the shared nvim/colors directory under XDG_CONFIG_HOME
(default ~/.config) every two seconds. It prefers noctalia.lua, then
archcrafted_nord.lua, then Neovim's built-in default. Use `:echo g:colors_name`
to inspect the current scheme. Kanagawa and Rose Pine remain available
for manual selection. A changed shared palette restores automatic selection.

The experimental R helpers are in examples/qvim outside the runtime.
