# Personal dotfiles

Unified personal dotfiles for ArchCrafted, Omarchy and other Linux distributions.

## Package ownership

| Package | Purpose | Installation |
| --- | --- | --- |
| nvim | Personal LazyVim settings | Default |
| portable-shell | Personal Bash functions | Default |
| qvim | Standalone Quarto editor | Optional |
| rstudio | RStudio preferences | Optional |
| positron | Positron preferences | Optional |
| bin | Personal utilities | Optional; review scripts first |
| foot | Foot terminal | Optional |
| xcompose | Compose key configuration | Optional |
| bash | Omarchy Bash configuration | Manual |
| hypr | Omarchy Hyprland configuration | Manual |
| kitty | Terminal configuration | Manual |
| monitors-home | Home monitor layout | Manual |
| monitors-work | Work monitor layout | Manual |
| zettlr | Zettlr preferences and writing statistics | Manual |
| zettui | Zettui configuration | Manual |
| zettui-stats | Zettui statistics | Manual |
| git | Private local configuration | Never tracked or stowed |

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

Do not stow the Omarchy desktop or Bash packages on ArchCrafted.

## Omarchy

Install system packages separately using the optional
bin/.local/bin/setup-omarchy.sh script.

Use the portable dotfiles setup for personal editor preferences.
Review and selectively stow the Omarchy-specific packages as needed.

Do not install both monitor layout packages simultaneously.

## Other Linux distributions

Install the required applications and GNU Stow separately.
Use the portable setup script and select compatible packages.
Review application-specific paths and dependencies.

## Qvim

Qvim maintains its own configuration and plugin state.

Theme selection:
- ArchCrafted: Noctalia with Nord fallback.
- Omarchy: native Omarchy theme integration.
- Other Linux: Kanagawa fallback.

Live theme switching requires validation on each environment.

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
