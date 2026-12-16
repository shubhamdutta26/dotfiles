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

## Linux distribution compatibility

### Distribution-independent packages

| Package | Requirements |
| --- | --- |
| zettlr | Zettlr installed; preserve writing statistics |
| rstudio | RStudio installed; verify Air formatter path |
| positron | Positron installed |
| qvim | Neovim and Quarto |
| nvim | Base LazyVim installation |
| portable-shell | Bash |
| xcompose | Compatible keyboard input system |
| zettui | Zettui installed |
| zettui-stats | Zettui writing statistics |

### Partially distribution-independent packages

| Package | Requirements |
| --- | --- |
| bin | Review script dependencies and machine-specific paths |
| foot | Wayland and compatible theme configuration |
| kitty | Compatible theme paths |

### Omarchy and hardware-specific packages

| Package | Intended environment |
| --- | --- |
| bash | Omarchy |
| hypr | Omarchy Hyprland |
| monitors-home | Home monitor hardware |
| monitors-work | Work monitor hardware |

Never stow both monitor packages simultaneously.
Avoid overwriting ArchCrafted-managed configurations.

### ArchCrafted-specific integration

No top-level package is exclusively ArchCrafted-specific.

The following Qvim files provide ArchCrafted theme integration:

- `qvim/.config/qvim/colors/archcrafted_nord.lua`
- `qvim/.config/qvim/colors/noctalia.lua`
- `qvim/.config/qvim/lua/config/system-theme-noctalia.lua`

Qvim also supports Omarchy themes and a standalone fallback.

### Never stow

| Folder | Purpose |
| --- | --- |
| git | Private local Git configuration |
| examples | Reference configurations |
| tests | Automated tests |

## General Linux setup

Install GNU Stow and the required applications separately.

Preview portable configurations:

```bash
bash bin/.local/bin/setup-dotfiles.sh --plan qvim rstudio positron
```

Apply if there are no conflicts:

```bash
bash bin/.local/bin/setup-dotfiles.sh --apply qvim rstudio positron
```

### Zettlr

Close Zettlr and back up existing writing statistics.

```bash
stow -nv --no-folding -t "$HOME" zettlr
stow -v --no-folding -t "$HOME" zettlr
```

Apply only if the preview is clean.
Never replace newer statistics with an older snapshot.

### Additional packages

Preview compatible packages individually:

```bash
stow -nv --no-folding -t "$HOME" foot
stow -nv --no-folding -t "$HOME" xcompose
stow -nv --no-folding -t "$HOME" bin
```

Remove the simulation flag only after reviewing conflicts.
Never use --adopt blindly or stow every package together.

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
