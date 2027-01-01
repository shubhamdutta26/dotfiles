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
| bin | deck-export, zettlr-export, sync-writing-stats | Optional |
| maintenance | arch-cleaner | Optional |
| local-docs-sync | Local drive backup and restore | Optional |
| zettlr | Zettlr preferences and writing statistics | Manual |
| zettui | Zettui configuration | Manual |
| zettui-stats | Zettui statistics | Manual |
| git | Private local configuration | Never tracked or stowed |

ArchCrafted owns desktop configuration. Monitor examples are for reference.
ArchCrafted generates `~/.XCompose`. Keep private shortcuts in `~/.XCompose.local` (mode 0600), run `xcompose-refresh`, then restart affected applications.
Review utility dependencies and machine-specific paths before linking bin.

### Never stow

| Folder | Purpose |
| --- | --- |
| git | Private local Git configuration |
| setup | Standalone environment installers |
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
./install.sh --plan
./install.sh --apply
```

Optional editor and IDE configurations:

```bash
./install.sh --plan qvim rstudio positron
./install.sh --apply qvim rstudio positron
```

If the only conflicts are recognized LazyVim starter files:

```bash
./install.sh --apply --migrate-starter
```

## Scripts

Run `./install.sh` from the checkout to preview the default packages.
To include the three optional command packages, use `./install.sh --plan bin maintenance local-docs-sync`.
Use `--apply` after reviewing the preview. Linking these commands does
not run a cleanup, backup or restore. To link just one package, preview
with `stow -nv --no-folding -t "$HOME" maintenance` and repeat without
`-n` if the preview is clean. Substitute the desired package name.

Run environment setup separately when needed. Review each script first.

| Environment | Command |
| --- | --- |
| Anaconda | `bash setup/anaconda.sh` |
| R packages | `Rscript setup/r.R` |
| Rust | `bash setup/rust.sh` |

## Qvim

Stow qvim to install the editor configuration and its launcher together.
Ensure `~/.local/bin` is on PATH. Qvim defaults to Typst.
Use `qvim slides.qmd --revealjs` for slides. Both editor commands accept
`--typst` and `--revealjs` before a literal `--`.

Qvim follows Noctalia, then ArchCrafted Nord, then the built-in default.
See the [Qvim guide](qvim/.config/qvim/README.md) for details.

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

## Maintenance and exports

- Preview with `arch-cleaner scan`. The default selection covers the pacman
  cache, thumbnails, fontconfig, Mesa shader caches and selected browser
  caches. Add `--dev` for developer caches. Review `--aur` separately because
  it can remove local build edits. Only `clean` with interactive confirmation
  deletes files. Close applications and stop builds first.
- Run `deck-export talk.html` for a PDF or add `--screenshot` for 4K PNGs.
  Install Chromium and DeckTape. If DeckTape is absent, npx may download it.
  Existing screenshot directories must be moved aside before another export.
- Run `zettlr-export` for the configured folders or pass folders explicitly,
  e.g. `zettlr-export --output-dir ~/Exports "My notes"`. Install python-yaml
  and pandoc-cli. Choose an output directory outside the input folders.
- Both exporters require `--force` to replace existing regular output files.
  They stage conversions in a temporary directory. Each file is published
  separately, so a filesystem error during publication may leave mixed versions.

Run `python3 tests/test-utilities.py` for isolated checks.
