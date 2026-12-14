# Personal dotfiles

ArchCrafted installs the desktop and applications. This repository provides
portable personal configuration for Linux. Install GNU Stow and base LazyVim
first; no packages or services are installed by the dotfiles setup.

From the repository root:

```bash
bash bin/.local/bin/setup-dotfiles.sh --plan
bash bin/.local/bin/setup-dotfiles.sh --apply
```

Add `rstudio` or `positron` after `--plan` or `--apply` to opt into those
preferences. Close the IDE before linking its preferences; applications may
replace a symlink when saving. Check the links after changing settings.
The RStudio external formatter uses `/usr/bin/r-air format`, provided by
ArchCrafted's reviewed `r-air-bin` package. The separate native Air download
option is disabled so RStudio uses the selected external formatter. On other
Linux distributions, choose the actual installed Air executable in RStudio
(e.g. `air format` if it is on the GUI application's PATH). This preference is
shared through Stow; avoid committing a machine-specific change inadvertently.
Positron's existing formatter preferences are unchanged.

The setup stops on Stow conflicts without moving or adopting files. Review
and back up conflicting files privately before retrying. On a fresh LazyVim
installation, see [PORTABLE.md](PORTABLE.md) for the three starter files to
back up and the Bash source lines needed outside ArchCrafted.

## Ownership

- Default: `nvim`, `portable-shell` (editor and Bash format flags).
- Optional IDE preferences: `rstudio`, `positron`.
- `zettlr`: snippets, dictionary and existing writing statistics; review
  manually before linking the whole package. Do not overwrite live statistics.
- `bin`: individual utilities, including `setup-r.R`. Run the desired script
  directly or link individual files; never stow the whole package by default.
- `bash`, `git`, `hypr`, `kitty`, `foot`, `monitors-home`, `monitors-work`,
  `xcompose`, `qvim`: legacy/optional configurations, not installed by setup.
  On Omarchy, keep your existing desktop links or manage them explicitly.
  Do not stow legacy desktop or Git configurations on ArchCrafted.
- `zettui` and `zettui-stats`: existing workflow, unchanged.

## Private files and local binaries

Keep private shell aliases, author identity and machine paths in
`~/.config/bash/local.sh` (not a link to the repository). Keep private Compose
entries in `~/.XCompose.local` on ArchCrafted and use `xcompose-refresh`.
Git identity belongs in local Git configuration, not a shared preference file.
The old Git file uses the plaintext credential store; migrate authentication
locally to a secure helper (or GitHub CLI) before removing that setting.

The Proton Drive executable and encrypted SSH backup are not tracked in the
current tree. Install standalone executables separately, and store encrypted
backups outside this repository. Ignore rules prevent accidental re-addition.

The legacy Bash, Git and XCompose configurations are sanitized templates.
Private aliases and SSH setup belong in `~/.config/bash/local.sh`; set Git
identity and a secure credential helper locally. On ArchCrafted, merge private
Compose shortcuts into `~/.XCompose.local` and run `xcompose-refresh`. On other
systems, maintain a local Compose file with the required public and private
entries using the desktop's supported Compose workflow.

Before pulling the cleanup on another computer, check legacy Stow links and
save any local identity, credentials configuration, Compose entries and shell
aliases privately. If `~/.local/bin/proton-drive` links into this repo, replace
that link with an independently installed executable before pulling. If an
SSH backup is needed, save a verified copy outside the repo. Do not commit
those private copies. Legacy Hyprland, Kitty, monitor, Foot and qvim packages
remain available for existing installations, but are not part of the portable
setup. No legacy directory is renamed, so existing unrelated links still work.

Removing files from the current tree does not erase them from Git history.
Review repository access and rotate any exposed credentials as appropriate.

Do not run `stow --adopt` or stow every package indiscriminately.
