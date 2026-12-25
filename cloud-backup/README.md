# Cloud Backup v1.1.0

Back up selected folders to **four independent encrypted Restic repositories**: local disk, Dropbox, OneDrive and Google Drive. Backups are incremental: only missing data is copied. The script asks for the repository password when needed.

## Requirements

Linux, Python 3.11 or newer, Restic, rclone and GNU Stow.

- Arch Linux: `sudo pacman -S --needed python restic rclone stow`
- Ubuntu: `sudo apt install python3 restic rclone stow`

Configure the cloud accounts with `rclone config`. Use `rclone listremotes` to see their names.

## Upgrade from the old script

The new package belongs in `~/dotfiles/cloud-backup/`. Extract the supplied archive directly into the dotfiles folder, not into the old `bin` package.

```bash
cd ~/dotfiles &&
test ! -e cloud-backup && test ! -L cloud-backup &&
tar -xzf ~/Downloads/cloud-backup-1.1.0-stow.tar.gz &&
python3 cloud-backup/migrate.py
```

If the folder already exists, stop rather than extracting over it. The migration helper tests temporary local Restic repositories and Stow, checks your existing configuration and all four repositories, and asks for confirmation. **Only after everything passes** does it move the old `bin/.local/bin/cloud-backup` outside dotfiles and stow the new package. A failed migration attempts rollback.

The retirement location is printed at the end. Keep it until you've tested the replacement. No configuration or repository needs to be recreated.

To roll back after a successful migration, unstow `cloud-backup`, move the printed retired executable back to `bin/.local/bin/cloud-backup`, and restow `bin`.

## Install on a new PC

If the package is already in your dotfiles repository:

```bash
cd ~/dotfiles
stow --no-folding --target="$HOME" cloud-backup
cloud-backup menu
```

For a completely new backup setup, configure rclone first, then run `cloud-backup setup` and review `cloud-backup config`. Run `cloud-backup init` **only for new, empty repositories**. Create your first backup, restore it to a new folder, inspect the recovered files, and then enable retention using `cloud-backup retention`.

For an existing backup setup, see **Recovery on another PC** below; do not initialize existing repositories.

## Everyday commands

The interactive menu is the easiest way to use the script.

| Command | What it does |
|---|---|
| `cloud-backup menu` | Open the interactive menu |
| `cloud-backup` | Create a backup and replicate it to all clouds (same as `cloud-backup backup`) |
| `cloud-backup --dry-run` | Preview without a password, network access or writes |
| `cloud-backup sync` | Retry copying existing snapshots without taking another |
| `cloud-backup status` | List snapshots from all repositories |
| `cloud-backup status --from local` | List only local snapshots |
| `cloud-backup verify` | Check repository integrity; add `--full` to read and authenticate all data |
| `cloud-backup restore-wizard` | Choose a repository, snapshot and new destination |
| `cloud-backup config` | Show configuration without changes |
| `cloud-backup doctor` | Offline checks of dependencies, permissions and configuration |
| `cloud-backup logs --lines 20` | Show the last 20 operation log entries |
| `cloud-backup retention` | Review or change retention with confirmation |

Status lists snapshots; it does not verify or restore their contents. Restore writes **unencrypted files** into a new private directory. It cannot overwrite an existing destination.

## Repository locations and safety

- Settings and repository identities: `~/.config/cloud-backup/config.json` and `repositories.json`
- Local repository (default): `~/.local/share/cloud-backup/repository`
- Operation log: `~/.config/cloud-backup/operation.log`
- Rclone credentials (usual location): `~/.config/rclone/rclone.conf`

New configurations have retention disabled. When enabled, the policy keeps the latest 20 approved snapshots per repository. Older approved snapshots may be removed after the selected snapshots are copied and checked; local retention runs only after all clouds succeed. A partial backup is not copied or expired as a successful snapshot.

The script uses a Linux anonymous password file descriptor, private files and locks. It does not write a named plaintext password file or export the plaintext repository password to child environments. Passwords with surrounding whitespace are rejected to avoid silently changing them. Process memory remains accessible to a sufficiently privileged or compromised account.

**Only the script, documentation and tests belong in Git.** Keep your configuration, identities, cloud credentials, backup data, caches and logs private; do not commit them.

## Recovery on another PC

Keep private copies of `config.json`, `repositories.json` and your repository password. Reconfigure rclone with the matching remote names. With the matching configuration and password, the restore wizard can recover a cloud snapshot even if the original local repository is missing. To resume the same backup chain, the original local repository and all saved identities must also match. If starting a new independent chain, choose new empty repository locations.

## Tests

`python3 ~/dotfiles/cloud-backup/tests/test_release.py --require-restic --require-stow`

The tests use disposable local repositories and temporary Stow directories, not your backups. The upgrade helper runs them automatically.
