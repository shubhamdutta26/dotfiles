# Personal dotfiles on ArchCrafted

ArchCrafted owns the desktop, Kitty, GTK/Qt, fonts, XCompose, application
compatibility, basic shell/Git defaults and the base LazyVim starter. This repo
owns portable editor preferences and personal shell functions. The updated `setup-dotfiles.sh` previews and links only portable packages.
Do not stow all packages at once. See [README.md](README.md) for usage.

## Editor and Bash (after base LazyVim is installed)

From this repository, run a dry run first:

```sh
stow -nv --no-folding -t "$HOME" nvim shell
```

If the only conflicts are the three default starter files, close Neovim and run:

```sh
bash bin/.local/bin/setup-dotfiles.sh --apply --migrate-starter
```

The explicit migration compares each existing regular file against the exact
known starter snapshots in `tests/fixtures/lazyvim-starter/`, and refuses
customized files before moving any. It saves matching files in a private
`~/.nvim-before-stow.*` directory, prints the path, then runs the usual Stow
simulation and apply. If either fails, it restores backed-up files whose
original paths are still absent; any partial links are left for review and the
backup is retained. Keep the backup. Existing symlinks are never moved by
this migration. Other conflicts require manual review. Do not use `--adopt`.
If the original preview is already clean, use the ordinary `--apply` command.

The three editor files are now symlinks to the repo. Leave all other LazyVim
files, plugin extras, lockfiles and the live config directory untouched.
The ArchCrafted-managed Bash block sources the shell fragment automatically
(after migrating it with `python3 scripts/personal_shell.py` in ArchCrafted).
Keep author name, private paths and credentials in the non-tracked local file.
An existing custom `nvim` alias or function is preserved; reconcile it manually
if it conflicts. Start a new terminal and test new filenames:

```sh
nvim note.md
nvim document.qmd
nvim slides.qmd --revealjs
```

Qvim is optional. Its launcher is installed by the qvim package. Review linked files before committing.
Keep Git configuration and private Compose content local.
See [MIGRATION.md](MIGRATION.md) before changing existing Stow links.
The R setup script can be invoked directly, separately from the installer.
RStudio and Positron remain optional portable packages. Zettui is unchanged.

To undo the transfer, run `stow -Dv --no-folding -t "$HOME" nvim shell`
from this repository, then restore the three files from your private backup
if they do not already exist. Re-source a local format wrapper if needed.

## Tests

```sh
python3 tests/test-shell.py
nvim --headless -u NONE -i NONE -n -l tests/test-personal-nvim.lua
```

Use a disposable HOME for native tests if you have a local clipboard module.


## Optional packages

Review personal utilities before selecting bin. Leave foot and xcompose
unlinked until their external dependencies have been reviewed.

## Setup tests

```sh
python3 tests/test-dotfiles-setup.py -v
```
