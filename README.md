# ArchCrafted dotfiles

Use this guide after ArchCrafted is installed. It sets up or updates your personal Bash and Neovim settings. ArchCrafted desktop updates and system upgrades are separate tasks.

| What do you see on this PC? | Start here |
| --- | --- |
| You already have a copy of this repository in `~/dotfiles` | [A. Update an existing installation](#a-update-an-existing-installation) |
| You just installed ArchCrafted or have never downloaded these dotfiles | [B. Set up a new PC](#b-set-up-a-new-pc) |

Unsure? Run `ls -ld ~/dotfiles`. If the directory exists, start with A. If you see “No such file or directory,” start with B.

**Before you begin** — Open a terminal as your regular user. Run one code block at a time. Stop if a command fails. Keep this terminal open until you have tested a new one.

GNU Stow links files in your home directory to files in this repository. Editing either end of a link changes the same file. Keep the repository at `~/dotfiles` while the links are active. Never run the installer with `sudo`.

## A. Update an existing installation

### 1. Check for local work

Close Neovim and any other apps whose settings you plan to update. If you use Zettlr or Zettui, close both and [back up your writing statistics](#writing-apps-and-statistics) before pulling.

```bash
cd ~/dotfiles
git status --short --branch
git remote -v
```

Check that the remote points to your dotfiles repository. A line such as `## main...origin/main` is normal. If you see changed files underneath it, **stop before pulling**. For example, `M rstudio/.config/rstudio/rstudio-prefs.json` means RStudio settings have changed locally. Review changes with `git diff` and `git diff --cached`. Save your work before continuing. Files marked `??` are new and need separate review.

### 2. Download updates

```bash
git pull --ff-only
```

“Already up to date” is fine. If Git says it cannot fast-forward, stop and review the local and remote commits. Avoid a hard reset, which can discard your work.

Existing links already point to the updated files. Run the preview below to catch new files that need links or conflicts such as an incoming `shell/.bashrc`. Continue to [Preview and apply](#preview-and-apply).

## B. Set up a new PC

### 1. Install Git and GNU Stow

```bash
sudo pacman -S --needed git stow
```

### 2. Download your dotfiles

Open your dotfiles repository in your browser. Copy its HTTPS clone URL from the **Code** menu. Replace `YOUR_CLONE_URL` below with the URL you copied, keeping the quotes.

```bash
git clone "YOUR_CLONE_URL" "$HOME/dotfiles"
```

If Git reports that the destination already exists, leave it in place and check [section A](#a-update-an-existing-installation).

```bash
cd ~/dotfiles
ls install.sh
```

You should see `install.sh`. Continue below.

## Preview and apply

### 1. Choose what to link

Start with the defaults if you are unsure. The installer always includes **nvim** and **shell**. Extra names add packages. On an existing PC, include the extras you already use so that new files in those packages get linked too.

| Selection | Preview | Apply after a successful preview |
| --- | --- | --- |
| Bash and Neovim | `./install.sh` | `./install.sh --apply` |
| Also include export tools and qvim | `./install.sh bin qvim` | `./install.sh --apply bin qvim` |

Run **only the preview** for your selection first. For the defaults, run

```bash
./install.sh
```

Look for `Selected packages: nvim shell` followed by any extras. A preview ending in `Preview only. No configuration files changed.` succeeded. If you see a conflict, follow the matching instructions below before applying.

### 2. Resolve conflicts only if reported

#### An existing .bashrc

ArchCrafted may have created a regular `~/.bashrc`. Check whether this checkout also contains a tracked copy.

```bash
git ls-files -- shell/.bashrc
ls -l ~/.bashrc
```

- **No output from Git** means the package does not track `.bashrc`. Leave your existing file in place. The shell package can still provide `~/.config/bash/personal.sh`.
- **An arrow in the listing** means the file is a link. Check `readlink -f ~/.bashrc`. If it points to `~/dotfiles/shell/.bashrc`, it is already linked. If it points elsewhere, stop and inspect the other setup.
- **Git lists `shell/.bashrc` and the home file is a regular file**. Compare the two before replacing anything.

```bash
diff -u ~/.bashrc shell/.bashrc
```

No output means the contents match. Lines beginning with `-` belong to the current home file and lines beginning with `+` belong to the repository copy. Check aliases, PATH, and machine-specific Conda paths. If you need local settings, preserve them before proceeding. Keep secrets out of Git.

Only if you want the repository version and the existing file is a regular file, move the old file to a unique backup directory.

```bash
backup=$(mktemp -d "$HOME/.bashrc-backup.XXXXXXXX") &&
    mv -- "$HOME/.bashrc" "$backup/.bashrc" &&
    printf 'Saved original in %s\n' "$backup"
```

Keep the printed path. Repeat your preview. If you stop before linking, restore the original in the same terminal with `cp -i -- "$backup/.bashrc" "$HOME/.bashrc"` **only if no file or symlink exists at `~/.bashrc`**.

#### LazyVim starter files

If the only remaining conflicts are `autocmds.lua`, `keymaps.lua`, or `options.lua` under `~/.config/nvim/lua/config/`, close Neovim. For the default selection, run

```bash
./install.sh --apply --migrate-starter
```

Append the same optional package names you previewed. This command **applies** the installation. On success, skip to verification. It backs up recognized starter files under `~/.nvim-before-stow.*` and refuses modified or unfamiliar ones. Keep the printed backup path. The installer needs `tests/fixtures/lazyvim-starter/` for this check.

#### Other conflicts

Stop and inspect the path named in the error. Back up any custom settings and compare them with the repository version. Avoid deleting entire configuration directories. Repeat the preview after resolving the conflict.

### 3. Apply your selection

For the defaults, run

```bash
./install.sh --apply
```

If you previewed extras, include those same names after `--apply`. The installer simulates the links again before applying them. Look for `Dotfiles linked. No applications or shell files were restarted.`

### 4. Verify the result

Open a **second terminal**. Check the paths and start Neovim.

```bash
readlink -f ~/.bashrc
readlink -f ~/.config/bash/personal.sh
readlink -f ~/.config/nvim/lua/config/options.lua
nvim
```

For files supplied by the repository, expect paths under `~/dotfiles/shell/` or `~/dotfiles/nvim/`, with `~` expanded to your home directory. A local `.bashrc` is expected when the repository does not supply one. In Neovim, type `:q` and press Enter to quit.

## Personal Bash settings

When `~/.bashrc` links to `shell/.bashrc`, edit it with `nvim ~/.bashrc` to change your shared aliases. Check the result before opening a new terminal.

```bash
bash -n ~/.bashrc
git -C ~/dotfiles diff -- shell/.bashrc
```

A successful syntax check prints nothing. Review the diff before committing. The `personal.sh` helper provides the Neovim wrapper for `--revealjs` and `--typst`. Keep machine-specific settings in `~/.config/bash/local.sh` if your Bash startup file sources it. Check the source lines with

```bash
grep -nE 'personal\.sh|local\.sh' ~/.bashrc
```

## Optional packages

Run `./install.sh --help` to see available options. Linking a package makes its settings or commands available. The installer does not install applications, clean your PC, or start backup jobs.

| Package | What it adds |
| --- | --- |
| `qvim` | Quarto editing. Try `qvim slides.qmd --revealjs`. |
| `positron`, `rstudio` | Settings for the corresponding editor. |
| `bin` | PDF and EPUB export tools and writing statistics sync. EPUB export needs `python-yaml` and `pandoc-cli`. |
| `maintenance` | Maintenance commands. Preview with `arch-cleaner scan` before cleaning. |
| `local-docs-sync` | Local document sync commands. |
| `cloud-backup` | Backup commands. Read the [cloud backup guide](cloud-backup/README.md) before use. |

Optional environment installers live in `setup/`. Run them separately if needed. Keep `tests/` in the repository.

### Writing apps and statistics

Manage `zettlr`, `zettui`, and `zettui-stats` separately with Stow. Close both apps before pulling or linking. To back up the standard statistics files, run

```bash
stats_backup=$(mktemp -d "$HOME/.writing-stats.XXXXXXXX") && (
    set -e
    echo "Statistics backup folder: $stats_backup"
    for file in "$HOME/.config/Zettlr/stats.json" "$HOME/.local/share/zettui/stats.json"; do
        if [[ -f "$file" ]]; then
            cp -L -- "$file" "$stats_backup/$(basename "$(dirname "$file")")-stats.json"
        fi
    done
    ls -l "$stats_backup"
)
```

Check that the expected copies are listed. If a file is missing, check the app's configured path and back it up separately before proceeding.

From `~/dotfiles`, preview one package at a time. For example, run

```bash
stow -nv --no-folding -t "$HOME" zettui
```

If the preview shows only the links you want and no conflicts, apply with

```bash
stow -v --no-folding -t "$HOME" zettui
```

Use the same procedure for `zettlr` or `zettui-stats`. If statistics conflict, compare both copies before choosing one.

## Troubleshooting

| Message | What to do |
| --- | --- |
| `Missing commands` | Linking can continue. Install the listed tools before using the affected features. |
| `Run as your regular user` | Run `./install.sh` without `sudo`. |
| `Linked target directory` | Inspect the reported directory with `ls -ld`. It may link to another repository. Leave it intact until you know what manages it. |
| `.stowrc` or `Nonstandard XDG_CONFIG_HOME` | The installer stops because your setup changes where Stow may write. Review your custom settings before using Stow manually. |
| `Not a recognized starter file` | Preserve your edited Neovim files. Compare them manually with the repository versions. |
