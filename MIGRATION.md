# Moving personal settings to ArchCrafted

## Before updating an existing machine

1. Review git status and back up local changes.
2. Close affected editors and applications.
3. Independently back up current Zettlr statistics.
4. Inspect existing Stow links and configuration ownership.
5. Keep Git identity and credentials in local configuration.
6. Never stow all packages together.

## Before applying the desktop cleanup

Run the following read-only check from the old checkout before applying
the patch. It checks for file links and Stow directory links.

```bash
python3 - <<'PYTHON'
from pathlib import Path
root = Path.cwd()
for package in ('bash', 'hypr', 'kitty', 'monitors-home', 'monitors-work', 'bin'):
    base = root / package
    for src in base.rglob('*'):
        if package == 'bin' and src.is_file() and src.name != 'setup-omarchy.sh':
            continue
        dst = Path.home() / src.relative_to(base)
        if dst.is_symlink() and dst.resolve() == src.resolve():
            print(dst, '->', src)
PYTHON
```

If links appear, pause before applying. Back up personal changes and arrange
ArchCrafted replacements for the shell and desktop first. Preview removal
with `stow -nvD -t "$HOME" PACKAGE` for each linked retired package. Only
after reviewing the preview, run it without `-n`. Keep the current shell open.
For bin, unlink only the verified obsolete installer symlink. If a parent
directory is linked, review its other commands before changing ownership.
Do not remove the entire bin package. Check the equivalent paths manually
if you used another checkout or a custom Stow target.

## Personal desktop preferences

Check the existing ArchCrafted bindings for Super+Shift+R/P/K/Z (RStudio,
Positron, Zettlr and Zotero), Proton VPN autostart and Right Alt Compose.
Check `hyprctl binds` for conflicts before merging any additional shortcuts
into `~/.config/hypr/local.lua`. Keep SSH connection details in your local
SSH configuration. These examples are inactive.

| Previous Super+Shift key | Application | Suggested command |
| --- | --- | --- |
| C | Proton Calendar | `brave --app=https://calendar.proton.me` |
| M | WhatsApp | `brave --app=https://web.whatsapp.com` |
| S | Signal | `signal-desktop` |
| D | SSH to first server | `kitty ssh YOUR_HOST_ALIAS` |
| A | SSH to second server | `kitty ssh YOUR_OTHER_HOST_ALIAS` |
| G | Counter-Strike 2 | `steam steam://rungameid/730` |
| Y | SnapGene | `snapgene` |

For example (only if the chord is free):

```lua
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("signal-desktop"))
```

Use separate SSH aliases for the two servers. Check installed applications
before enabling shortcuts. The retired installer also selected metric units
(`LC_MEASUREMENT=en_GB.UTF-8`) without changing the display language.

`examples/monitors/home.lua` and `examples/monitors/work.lua` preserve the old
hardware-specific layouts as reference only. Compare with `hyprctl monitors`
and merge only required rules into your local.lua. In particular the old
work laptop and first external monitor shared a position; resolve this and
check lid behavior before applying. Do not replace ArchCrafted's generic
monitor module. The previous Kitty font size was 14.

Git defaults in ArchCrafted cover common aliases, default branch, rebase,
histogram and rerere. The former Git config also set the preferences below;
apply individually to local Git configuration only if wanted. These are not
applied automatically, and `rerere.autoupdate` changes conflict behavior.

```bash
git config --global diff.colorMoved plain
git config --global diff.mnemonicPrefix true
git config --global commit.verbose true
git config --global column.ui auto
git config --global branch.sort -committerdate
git config --global tag.sort -version:refname
git config --global rerere.autoupdate true
```

## Shell preferences

The shell package replaces portable-shell. The Bash entry point is still
`~/.config/bash/personal.sh`. The qvim package now includes the executable
at `~/.local/bin/qvim`. Keep that directory on PATH. Before moving packages,
check for directory links and local changes. Retire only links that point to
the previous personal.sh and bin launcher in this checkout. Leave private
`~/.config/bash/local.sh` in place. For a fresh install use the README.

Open a new terminal after migrating. Check `type nvim` for the interactive
function and `type qvim` for the executable. Existing aliases and functions
take precedence. Both support `--typst` and `--revealjs` before `--`.
Qvim defaults to Typst. If needed, keep these optional environment settings
in `~/.config/bash/local.sh`. Check existing settings to avoid duplication.

```bash
case ":$PATH:" in
    *":$HOME/.cargo/bin:"*) ;;
    *) export PATH="$HOME/.cargo/bin:$PATH" ;;
esac
[[ ! -r "$HOME/.config/air/env.sh" ]] || source "$HOME/.config/air/env.sh"
```

## Previous package selections

Use this inventory to compare with ArchCrafted and local needs. Names are
historical. No packages are installed or removed by this patch. The old
installer also offered Posit Air separately. Check the RStudio formatter
path before installing a second copy.

- **Development** `base-devel`, `git`, `github-cli`, `stow`, `cmake`, `ninja`, `gcc-fortran`, `clang`, `llvm`, `lldb`, `pkgconf`, `openssl`, `gnupg`, `openssh`, `gtk3`, `gtk4`, `webkitgtk-6.0`, `webkit2gtk-4.1`, `python`, `python-gobject`, `python-pip`, `python-pipx`, `nodejs`, `npm`, `jq`, `gawk`, `pacman-contrib`, `libsecret`, `tree-sitter-cli`, `wget`
- **R and native libraries** `r`, `curl`, `libxml2`, `libgit2`, `libssh2`, `libsodium`, `icu`, `zlib`, `xz`, `bzip2`, `cairo`, `pango`, `fontconfig`, `freetype2`, `harfbuzz`, `fribidi`, `libpng`, `libjpeg-turbo`, `libtiff`, `libwebp`, `imagemagick`, `glpk`, `gsl`, `sqlite`, `libuv`
- **Applications and utilities** `zettlr`, `pika-backup`, `signal-desktop`, `tailscale`, `proton-vpn-gtk-app`, `typst`, `pandoc-cli`, `libreoffice-fresh`, `jre-openjdk`, `parted`, `dosfstools`, `exfatprogs`
- **TeX Live** `texlive-xetex`, `texlive-fontsrecommended`, `texlive-latexrecommended`, `texlive-latexextra`, `texlive-plaingeneric`, `texlive-luatex`, `texlive-fontsextra`
- **AUR selections** `brave-debloater`, `rstudio-desktop-bin`, `quarto-cli-bin`, `zotero-bin`, `bibata-cursor-theme-bin`, `positron-ide-bin`
- **Fonts** `otf-libertinus`, `otf-montserrat`, `ttf-firacode-nerd`, `ttf-opensans`, `ttf-ibm-plex`
- **Optional font** Maple Mono NF (`maplemono-nf`)

## Script locations after Phase 3

Keep the checkout in its permanent location. Use `./install.sh` in the
repository root. The environment installers now live under `setup/`.
Update any personal aliases or automation using the old paths.

For a manual transition, check `~/.local/bin` before updating. If the directory
itself is linked, review that layout first. Retire only symlinks to this
checkout's previous setup scripts. Move the links for `arch-cleaner` and
`local-docs-sync` to their respective maintenance and local-docs-sync
packages if they were installed. The public command names are unchanged.
Leave other links and local files in place. See the README for Stow previews.
