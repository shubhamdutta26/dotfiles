# proton-sync

Manual one-way transfer between selected local folders and the existing
`proton-drive:` rclone remote. Arch Linux; requires Python 3, rclone and GNU Stow.

## Install into dotfiles

Extract the ZIP into your dotfiles repository (do not overwrite an existing package):

```bash
cd ~/dotfiles
unzip -n ~/Downloads/proton-sync.zip
stow --no-folding -t "$HOME" proton-sync
proton-sync list
```

If needed, add `~/.local/bin` to PATH. The package contains only
`proton-sync/.local/bin/proton-sync`. No credentials or backup data are included.

## Configure folders

Edit:

```bash
nvim ~/dotfiles/proton-sync/.local/bin/proton-sync
```

At the top, edit `FOLDERS`. Each entry is a short profile name and a
(local directory, cloud directory) pair:

```python
FOLDERS = {
    "test": ("~/Documents/Test_folder", "Test_folder"),
    "personal": ("~/Documents/01_Personal", "Personal"),
}
```

Only the disposable `test` profile is enabled initially. Use the actual cloud
folder path for existing data. Choose independent, non-overlapping folder pairs;
do not select the home directory, cloud root or recovery history.

## Use

```bash
proton-sync                            # choose direction and folders
proton-sync list                       # configured profiles
proton-sync upload test --dry-run       # preview
proton-sync upload test                 # local -> Proton, protected copy
proton-sync download test               # Proton -> local, protected copy
proton-sync upload personal test        # multiple profiles, confirm each
proton-sync upload test --mirror        # exact one-way mirror (deletions)
proton-sync download test --mirror      # exact reverse-direction mirror
proton-sync upload test --full-verify   # transfer then byte-level verification
```

Every transfer displays source, destination and recovery location, runs a dry
run, and requires a typed confirmation (e.g. `UPLOAD COPY test`). The script
checks the files afterward. `--full-verify` reads content from both sides and
may consume substantial bandwidth. No timer or bidirectional sync is installed.

## Safety

- Default copy mode transfers new/changed files but never intentionally deletes
  destination-only files. Existing changed destination files are moved into
  recovery history before replacement.
- Mirror mode additionally archives destination-only files before removing them
  from the active mirror. It has a 25-file deletion limit per folder/run; a limit
  or transfer error can leave a partial operation. Re-preview before retrying.
- Replaced/deleted destination files are kept in unique per-operation locations:
  - Upload: `proton-drive:_proton-sync-history/PROFILE/TIMESTAMP-ID/`
  - Download: `~/.local/share/proton-sync/recovery/PROFILE/TIMESTAMP-ID/`
- Recovery history is not automatically pruned. Copy back a needed file into a
  **separate** restore location before overwriting anything important.
- Missing/empty sources, invalid/overlapping paths, local symlinks and special
  files, and concurrent runs on the same machine are rejected. Keep source and
  destination unchanged by other apps/users during transfer. This is not an
  atomic operation; if it fails, inspect the destination and recovery history.
- Upload recovery depends on Proton Drive's support for server-side move via
  rclone's `--backup-dir`. If unsupported or a move fails, stop; do not remove
  the recovery flag to force the operation. Proton's rclone backend is beta.
- Keep independent Restic backups. A mirror is not a snapshot backup;
  recovery history protects changed destination files only. Preserve local
  recovery files on an encrypted disk, outside Git.
- For a new PC, reconfigure rclone separately and check the selected paths.
  Never alternate upload/download without deciding which side is authoritative.

## Live test before using important files

First use the existing disposable `Test_folder`:

1. Run `proton-sync upload test --dry-run`. Confirm the destination.
2. Run `proton-sync upload test`, then change a disposable local file and repeat.
   Verify the previous version appears under the printed cloud recovery path.
3. Create a disposable cloud-only file; run `proton-sync download test --dry-run`
   and then `proton-sync download test`. For an overwrite test, change a
   disposable file on Proton Drive, then repeat and inspect local recovery.
4. Test `--mirror` only with disposable files: remove one local file, preview,
   confirm and verify that it has moved into the cloud history folder.
5. Open a downloaded file to verify it is readable. Do not use the important
   folders until these tests succeed.

Offline validation: real rclone local-alias integration passed for upload,
download, non-deleting copies, overwrite/deletion recovery, both mirror
directions, full verification, dry run, cancellation and the empty-source guard.
Live Proton API behavior has not been tested by this package's author.

## Git

```bash
cd ~/dotfiles
git add proton-sync PROTON-SYNC.md
git diff --cached
git commit -m "Add protected Proton Drive transfer utility"
git push
```

Only commit these script/docs files if appropriate for your repository.
Never commit `~/.config/rclone/rclone.conf`, authentication tokens, passwords,
recovery folders or private data. The profile names and paths are visible to
anyone with access to your dotfiles repository.

Reference: https://rclone.org/protondrive/ and https://rclone.org/docs/#backup-dir-dir
