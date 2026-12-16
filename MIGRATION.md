# Migrating to unified Linux dotfiles

ArchCrafted and Omarchy configurations now coexist in one repository.

## Before updating an existing machine

1. Review git status and back up local changes.
2. Close affected editors and applications.
3. Independently back up current Zettlr statistics.
4. Inspect existing Stow links and configuration ownership.
5. Keep Git identity and credentials in local configuration.
6. Never stow all packages together.

## Platform-specific migration

ArchCrafted owns its desktop and system configuration.
Do not stow the Omarchy bash, hypr or monitor packages on ArchCrafted.

Omarchy users may retain their existing compatible configuration links.

Other Linux users should select only compatible packages.

The setup script previews Stow operations before applying them.
Do not use --adopt to resolve conflicts automatically.

## Reference settings for migration from Omarchy to ArchCrafted

The four research shortcuts (Super+Shift+R/P/K/Z), ProtonVPN autostart, Right Alt
Compose and public scientific Compose entries are already in ArchCrafted.
Other Omarchy-only shortcuts below were not present in the tested ArchCrafted
source. If desired, merge reviewed bindings into the existing machine-specific
`~/.config/hypr/local.lua` (do not overwrite it). Examples below are suggestions,
not tested live bindings. Check `hyprctl binds` for conflicts and verify the
commands exist before using them. Omarchy launchers are not needed.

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

Keep SSH aliases and host addresses privately in `~/.ssh/config` and use your
existing host names. Steam and SnapGene are not installed by the reviewed
ArchCrafted manifests; install separately only if needed. The old Omarchy
installer also set up plugins and optional development packages; these are
not automatically migrated or uninstalled. Refer to the previous commit if
any of those packages are still needed.

`examples/monitors/home.lua` and `examples/monitors/work.lua` preserve the old
hardware-specific layouts as reference only. Compare with `hyprctl monitors`
and merge only required rules into your local.lua. In particular the old
work laptop and first external monitor shared a position; resolve this and
check lid behavior before applying. Do not replace ArchCrafted's generic
monitor module. The old Kitty/Foot font size was 14; ArchCrafted currently
seeds Kitty at 11. Change the ArchCrafted Kitty seed or local preference if
that is intentional. Foot and its Omarchy configuration remain optional. The qvim config and launcher remain optional; their theme resolver supports Omarchy and ArchCrafted.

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

The old Bash file additionally added Cargo to PATH, sourced Air's optional
user installer environment and provided a qvim wrapper. Rustup and the
optional Rust setup can configure Cargo; add any needed local environment to
`~/.config/bash/local.sh`. The ArchCrafted system Air package does not require
the old Air installer hook. The standalone qvim launcher is still available
if you want a second editor. No live settings are modified by this cleanup.
