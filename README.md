# Personal dotfiles

ArchCrafted (`v0.8.0-rc.1` personal profile or later compatible revision)
installs the operating system packages and owns the desktop configuration.
This repository contains only additional personal preferences and utilities,
plus optional standalone qvim configuration and machine migration examples.
No packages or services are installed by dotfiles setup.

## Fresh ArchCrafted installation

Keep this checkout at a stable location (for example `~/dotfiles`). Run from
its root as your ordinary user, after installing ArchCrafted:

```bash
bash bin/.local/bin/setup-dotfiles.sh --plan
bash bin/.local/bin/setup-dotfiles.sh --apply
```

The default links only the three portable LazyVim Lua files and the Bash
Quarto wrapper. If the preview reports only the three unmodified LazyVim starter files, close
Neovim and use `bash bin/.local/bin/setup-dotfiles.sh --apply --migrate-starter`.
This recognizes exact known starter contents, backs them up privately, and
refuses customized files. See [PORTABLE.md](PORTABLE.md) for recovery.
Add `rstudio` or `positron` after `--plan` or `--apply` to opt in to those IDE
preferences. Close the IDE first; apps may replace links when saving settings.
RStudio uses `/usr/bin/r-air format` from ArchCrafted; on other distributions
choose the locally installed Air executable. Positron preferences are unchanged.

## Ownership

| Owner | Configuration |
| --- | --- |
| ArchCrafted | Packages, Hyprland, Noctalia, greeter, Kitty, fonts, GTK/Qt, Strata, Brave policies, security, base Bash/Git, Compose, base LazyVim and theme |
| Default Stow packages | `nvim`, `portable-shell` |
| Optional IDE settings | `rstudio`, `positron` |
| Personal notes and data | `zettui`, `zettui-stats`, `zettlr` (manual; close apps and protect live data) |
| Optional separate editor | `qvim` and its launcher (not part of LazyVim; legacy theme integration is Omarchy-specific) |
| Personal utilities | `bin` (run or link individual scripts only) |
| Local only | Host-specific Hyprland settings, shell aliases/author, Git identity/credentials, private Compose |

`examples/monitors/` is reference material, not a Stow package. See
[MIGRATION.md](MIGRATION.md) for retired shortcuts, Git preferences, and safe
migration of older installations. Do not stow all directories indiscriminately.

## Notes and scripts

Existing Zettui and Zettlr configs, snippets, dictionary, targets, tags and
writing statistics are retained unchanged. Never replace a newer live stats
file with an older repository snapshot. Close both apps and back up both stats
files before handoff or linking; use `sync-writing-stats --dry-run` to inspect
its decision (the script may create lock/state paths). These data may be private;
review repository visibility and access. Do not delete stats as part of cleanup.
R libraries, Rust tooling, Anaconda and personal backup/export/sync utilities
remain separate and opt-in. Review paths and destinations before running any
backup or restore utility. The Anaconda setup accepts repository terms; run it
only if you agree to them. Do not use a blanket `stow bin` operation.

## Maintenance

Update ArchCrafted packages using its own documented updater. For dotfiles,
review `git status`, then `git pull --ff-only` in this repository. Linked files
change immediately; close affected applications before pulling and back up live
writing data. Run the setup preview for any new portable configuration paths.
Do not move/delete this checkout while links depend on it.

## Private files

Keep private shell settings in `~/.config/bash/local.sh`, Git identity and
credential configuration locally, and private Compose in `~/.XCompose.local`
(refresh using ArchCrafted's `xcompose-refresh`). Never commit generated Compose,
credentials, private keys, or backups. Removing files from the current tree
never erases prior Git history. Review repository access and rotate exposed
credentials if necessary.

**Before applying or pulling this cleanup on an existing PC**, read
[MIGRATION.md](MIGRATION.md). Legacy Stow links may otherwise become dangling.
