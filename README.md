# ArchCrafted dotfiles

Keep this checkout at `~/dotfiles` while its GNU Stow links are active.
ArchCrafted manages the desktop. Install Stow with `sudo pacman -S --needed stow`.

## Install

```bash
./install.sh                  # Preview nvim and shell
./install.sh --apply          # Link nvim and shell
./install.sh bin qvim         # Preview with extra packages
./install.sh --apply bin qvim # Link the same selection
./install.sh --help           # List all options
```

The installer reports missing commands. It never installs software or runs backups.
If only the original LazyVim starter files conflict, close Neovim and run
`./install.sh --apply --migrate-starter` to back them up before linking.

## Packages

- `nvim`, `shell` — LazyVim settings and Bash functions, linked by default.
- `qvim`, `positron`, `rstudio` — optional editors. Use `qvim slides.qmd --revealjs` for slides.
- `bin` — PDF and EPUB exports and writing statistics sync. EPUB export needs `python-yaml` and `pandoc-cli`.
- `maintenance` — preview with `arch-cleaner scan` before cleaning.
- `local-docs-sync`, `cloud-backup` — optional backup commands. See the [cloud backup guide](cloud-backup/README.md).

Manage `zettlr`, `zettui` and `zettui-stats` manually. Close both writing apps
and back up current statistics before linking or pulling changes. Preview a
single package with `stow -nv --no-folding -t "$HOME" zettui`. Omit `-n` to apply.

Run the optional environment installers in `setup/` separately. Keep `tests/`
for regression checks and the LazyVim starter files used by the installer.
Keep credentials, SSH settings and private shell aliases outside Git.
