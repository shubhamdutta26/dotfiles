# Portable dotfiles on ArchCrafted

ArchCrafted owns the desktop, Kitty, GTK/Qt, fonts, XCompose, application
compatibility, basic shell/Git defaults and the base LazyVim starter. This repo
owns portable editor preferences and personal shell functions. The updated `setup-dotfiles.sh` previews and links only portable packages.
Do not stow all packages at once. See [README.md](README.md) for usage.

## Editor and Bash (after base LazyVim is installed)

From this repository, run a dry run first:

```sh
stow -nv --no-folding -t "$HOME" nvim portable-shell
```

Existing regular editor files from the starter will be reported as conflicts.
Close Neovim and back up just those files to a private directory before Stow:

```sh
backup=$(mktemp -d "$HOME/.nvim-before-stow.XXXXXXXX")
chmod 700 "$backup"
for file in autocmds.lua keymaps.lua options.lua; do
    path="$HOME/.config/nvim/lua/config/$file"
    if [ -f "$path" ] && [ ! -L "$path" ]; then
        mv -- "$path" "$backup/$file"
    fi
done
printf 'Backup: %s\n' "$backup"
stow -nv --no-folding -t "$HOME" nvim portable-shell
```

If the preview shows any other conflicts, stop and inspect them. Do not use
`--adopt` or force overwrites. When the preview succeeds:

```sh
stow -v --no-folding -t "$HOME" nvim portable-shell
```

The three editor files are now symlinks to the repo. Leave all other LazyVim
files, plugin extras, lockfiles and the live config directory untouched.
The ArchCrafted-managed Bash block sources the portable fragment automatically
(after migrating it with `python3 scripts/personal_shell.py` in ArchCrafted).
On another distro, add this outside managed blocks in your own `.bashrc`:

```sh
[[ ! -r "$HOME/.config/bash/personal.sh" ]] || source "$HOME/.config/bash/personal.sh"
[[ ! -r "$HOME/.config/bash/local.sh" ]] || source "$HOME/.config/bash/local.sh"
```

Keep author name, private paths and credentials in the non-tracked local file.
An existing custom `nvim` alias or function is preserved; reconcile it manually
if it conflicts. Start a new terminal and test new filenames:

```sh
nvim note.md
nvim document.qmd
nvim slides.qmd --revealjs
```

No qvim integration is added. For changes to these files, edit the linked files
and review the repository diff before committing. Never commit credentials or
private Compose content. Do not stow the legacy `bash`, `hypr`, `kitty`,
`monitors-*`, `xcompose`, `git` or entire `bin` packages on ArchCrafted yet.
The existing R setup script can be invoked directly, separately from the installer.
RStudio and Positron are optional portable packages. Legacy desktop packages
remain available for other installations, but private Bash, Git and Compose
entries are local only. See README.md for migration notes. Zettui is unchanged.

To undo the transfer, run `stow -Dv --no-folding -t "$HOME" nvim portable-shell`
from this repository, then restore the three files from your private backup
if they do not already exist. Re-source a local format wrapper if needed.

## Tests

```sh
python3 tests/test-portable-shell.py
nvim --headless -u NONE -i NONE -n -l tests/test-personal-nvim.lua
```

Use a disposable HOME for native tests if you have a local clipboard module.
