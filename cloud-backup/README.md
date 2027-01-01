# Cloud Backup v1.1.0

Back up selected folders to **four independent encrypted Restic repositories**: local disk, Dropbox, OneDrive and Google Drive. Backups are incremental: only missing data is copied. The script asks for the repository password when needed.

## Requirements

Linux, Python 3.11 or newer, Restic, rclone and GNU Stow.

- Arch Linux: `sudo pacman -S --needed python restic rclone stow`
- Ubuntu: `sudo apt install python3 restic rclone stow`

Configure the cloud accounts with `rclone config`. Use `rclone listremotes` to see their names.

## Install on a new PC

If the package is already in your dotfiles repository:

```bash
cd ~/dotfiles
stow --no-folding --target="$HOME" cloud-backup
cloud-backup menu
```

For a completely new backup setup, configure rclone first, then run `cloud-backup setup` and review `cloud-backup config`. Run `cloud-backup init` **only for new, empty repositories**. Create your first backup, restore it to a new folder, inspect the recovered files, and then enable retention using `cloud-backup retention`.

For an existing backup setup, see **Recovery on another PC** below; do not initialize existing repositories.

## Add or remove backup folders

The folders to back up are stored in your private configuration file, not in the script. This makes it possible to use the same stowed script on different PCs with different folder selections.

1. View your current folders with `cloud-backup config`.
2. Open the configuration:

   ```bash
   nvim ~/.config/cloud-backup/config.json
   ```

   Find the `"sources"` list. For example, your current configuration might contain:

   ```json
   "sources": [
     "~/Documents/01_Personal/01_Personal-notes",
     "~/Documents/03_Documents"
   ],
   ```

   To add `~/Pictures` and remove `~/Documents/03_Documents`, change only that list to:

   ```json
   "sources": [
     "~/Documents/01_Personal/01_Personal-notes",
     "~/Pictures"
   ],
   ```

   You can add or remove any number of folders this way, but keep at least one. Use existing directories, avoid duplicates and folders inside other listed folders, and keep each path in double quotes. Separate paths with commas; do not put a comma after the last path inside the brackets. Leave the rest of the configuration unchanged.
3. Save and close the editor (in Neovim, press Esc, type `:wq` and press Enter). Check the new selection:

   ```bash
   cloud-backup --dry-run
   ```

4. If the preview is correct, create a new backup:

   ```bash
   cloud-backup backup
   ```

**Adding a folder** includes it in the next backup. **Removing a folder** excludes it from future snapshots; it does not delete your original files or immediately erase older snapshots. Older backups may eventually expire under your retention policy.

`cloud-backup sync` only copies existing snapshots. It does not create a new backup of the changed folder selection. No script changes or repository reinitialization are needed.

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

New configurations have retention disabled. When enabled, the policy keeps the latest 20 approved snapshots per repository. Expiration starts only after all clouds pass replication checks. Each repository must still match its verified inventory. Local retention runs last. A later pruning failure cannot undo earlier pruning. A partial backup is not copied or expired as a successful snapshot.

The script uses a Linux anonymous password file descriptor, private files and locks. It does not write a named plaintext password file or export the plaintext repository password to child environments. Passwords with surrounding whitespace are rejected to avoid silently changing them. Process memory remains accessible to a sufficiently privileged or compromised account.

**Only the script, documentation and tests belong in Git.** Keep your configuration, identities, cloud credentials, backup data, caches and logs private; do not commit them.

## Recovery on another PC

Keep private copies of `config.json`, `repositories.json` and your repository password. Reconfigure rclone with the matching remote names. With the matching configuration and password, the restore wizard can recover a cloud snapshot even if the original local repository is missing. To resume the same backup chain, the original local repository and all saved identities must also match. If starting a new independent chain, choose new empty repository locations.

## Tests

`python3 ~/dotfiles/cloud-backup/tests/test_release.py --require-restic --require-stow`

The tests use disposable local repositories and temporary Stow directories, not your backups. The upgrade helper runs them automatically.
