# Personal dotfiles

Personal settings for ArchCrafted. See [migration notes](MIGRATION.md)
before updating a checkout with active Stow links.

## Package ownership

| Package | Purpose | Installation |
| --- | --- | --- |
| nvim | Personal LazyVim settings | Default |
| shell | Personal Bash functions | Default |
| qvim | Standalone Quarto editor and launcher | Optional |
| rstudio | RStudio preferences | Optional |
| positron | Positron preferences | Optional |
| bin | Personal utilities | Optional; review scripts first |
| foot | Legacy theme dependency, pending review | Leave unlinked |
| xcompose | Legacy include, pending review | Leave unlinked |
| zettlr | Zettlr preferences and writing statistics | Manual |
| zettui | Zettui configuration | Manual |
| zettui-stats | Zettui statistics | Manual |
| git | Private local configuration | Never tracked or stowed |

ArchCrafted owns desktop configuration. Monitor examples are for reference.
Review utility dependencies and machine-specific paths before linking bin.

### Never stow

| Folder | Purpose |
| --- | --- |
| git | Private local Git configuration |
| examples | Reference configurations |
| tests | Automated tests |

Install GNU Stow and the required applications separately.

### Zettlr

Close Zettlr and back up existing writing statistics.

```bash
stow -nv --no-folding -t "$HOME" zettlr
stow -v --no-folding -t "$HOME" zettlr
```

Apply only if the preview is clean.
Never replace newer statistics with an older snapshot.

## ArchCrafted

ArchCrafted manages the desktop, Noctalia, Hyprland, Kitty,
greeter, fonts, GTK/Qt and base system configuration.

From a stable checkout at ~/dotfiles:

```bash
bash bin/.local/bin/setup-dotfiles.sh --plan
bash bin/.local/bin/setup-dotfiles.sh --apply
```

Optional editor and IDE configurations:

```bash
bash bin/.local/bin/setup-dotfiles.sh --plan qvim rstudio positron
bash bin/.local/bin/setup-dotfiles.sh --apply qvim rstudio positron
```

If the only conflicts are recognized LazyVim starter files:

```bash
bash bin/.local/bin/setup-dotfiles.sh --apply --migrate-starter
```

## Qvim

Stow qvim to install the editor configuration and its launcher together.
Ensure `~/.local/bin` is on PATH. Qvim defaults to Typst.
Use `qvim slides.qmd --revealjs` for slides. Both editor commands accept
`--typst` and `--revealjs` before a literal `--`.

On ArchCrafted, Qvim uses Noctalia with a Nord fallback.

## Writing statistics

Preserve the latest Zettlr statistics when updating the repository.
Close Zettlr and back up live statistics before linking or pulling changes.

Never replace newer statistics with an older repository snapshot.

## Private configuration

Keep Git identity, credentials, private shell aliases and SSH
configuration locally. Never commit credentials or private keys.

The git package is excluded from version control and must not be stowed.

## Maintenance

Review git status before updating.

```bash
git pull --ff-only
```

Linked files change immediately when the repository is updated.
Do not move or delete a checkout while Stow links depend on it.

Never stow every package indiscriminately.
Review bin before linking the entire package.

See PORTABLE.md and MIGRATION.md for additional instructions.
