# Encrypted ZFS-to-ZFS mirror for `backuppool`

## What these scripts do

These scripts run on a **second Linux PC** (for example, Arch Linux) with **two USB external drives connected at once**:

1. Original WD backup drive (`backuppool`), exported from your home server.
2. NEW empty USB drive (`backuppool_mirror`).

After one-time initialization, `zfs-mirror-sync.sh` creates a native ZFS replication of every filesystem and all snapshots under `backuppool/mediapool` to `backuppool_mirror/mediapool`. A later run copies only new changes since the last common snapshot. A disaster-recovery script rebuilds a `backuppool` pool on another replacement USB drive.

**No existing home-server scripts are modified by these scripts.** The backup drive must be **exported** on the home server before unplugging. The mirror has its **own encrypted root and own passphrase**, independent from the original. To send without `zfs send -w` (non-raw), both ZFS pools must be unlocked on the second PC. The ZFS receive encrypts the replicated datasets using the mirror pool's key.

These scripts replicate snapshots and file data, not every original pool-level feature/property, device layout, or boot sector. They are specifically designed for your current backup datasets. They do **not** copy `mediapool/movies` or `mediapool/vmbackups` unless those datasets were separately backed up into `backuppool/mediapool`.

## Install on the second PC

You need a Linux PC with OpenZFS/ZFS kernel support that works for your currently running kernel. This often requires additional packages/repository configuration, especially on Arch Linux. Confirm:

```bash
zfs --version
sudo zpool list
```

Other dependencies are normal Linux CLI utilities: `bash`, `flock`, `lsblk`, `udevadm`, `wipefs`, `zpool`, `zfs`.

Copy this whole folder to the PC. The four `.sh` programs and `config.sh` and `lib.sh` must stay together.

Identify disks carefully:

```bash
lsblk -o NAME,SIZE,FSTYPE,MODEL,SERIAL,TRAN,MOUNTPOINTS
ls -l /dev/disk/by-id/
```

Edit `config.sh` and replace BOTH `REPLACE...` placeholders with the **new mirror drive**'s `/dev/disk/by-id/...` whole-disk symlink (not `...-part1`) and `ID_SERIAL_SHORT`. To display that serial:

```bash
sudo udevadm info --query=property --name=/dev/disk/by-id/YOUR_DRIVE_ID | grep '^ID_SERIAL_SHORT='
```

The original WD source path and serial are prefilled from your earlier scripts. **If you already initialized the new drive as `backuppool2` for movies/VM backups, STOP**: this setup expects a dedicated new drive and will NOT reuse or convert that pool without a different plan.

## 1. ONE-TIME initialization (DESTRUCTIVE to NEW mirror disk)

Connect original WD backup drive and the new blank drive to the PC. The original is checked only for identity here; it is never erased.

```bash
sudo ./zfs-mirror-init.sh
```

The script checks the new drive's `/dev/disk/by-id` and serial, USB transport, whether it is mounted, and whether it belongs to an imported ZFS pool. It shows a final disk summary and requires an explicit `ERASE-<serial>` confirmation before it destroys anything on the NEW drive. You will choose a **new ZFS encryption passphrase** for `backuppool_mirror`. Keep it in a safe location.

If you have not set the placeholders, it will stop without writing.

## 2. Copy existing snapshots / incremental mirror (SAFE, NONDESTRUCTIVE)

Make sure the original WD drive has been safely exported from the **home server**. Connect BOTH drives to the second PC and run:

```bash
sudo ./zfs-mirror-sync.sh
```

The script will:

- Verify both disks' serial numbers, verify pool vdevs, and import pools with `-N` (no mounts).
- Prompt for the original and mirror encryption passphrases as needed.
- For each dataset below `backuppool/mediapool`, send the oldest source snapshot if this dataset is new on the mirror, then transfer the remaining snapshots with `zfs send -I`.
- On later runs, use the last shared snapshot and send only incremental changes, including intermediate snapshots.
- Resume interrupted transfers when supported by `zfs receive -s` and a `receive_resume_token`.
- Check snapshot GUIDs for all source snapshots, then export pools that were imported by the script.

**Never unplug either drive while it is being accessed.** Wait for export messages and `zpool list` to show the pools are no longer imported. If a pool was already imported outside the script, export it manually before unplugging.

The script deliberately does **not** automatically delete/prune snapshots that are no longer on the original WD drive. The mirror can therefore accumulate additional older restore points; monitor available space (`zpool list`). This also means the mirror is a superset of the original backup history, not a bitwise clone.

### Snapshot retention warning — VERY important

Your original incremental script has `KEEP=3`, so it deletes old `zbak-*` backup snapshots from both home server and original backup drive. Synchronize this mirror **after each home-server backup** (or at least while there is still a common snapshot). If the mirror has fallen behind and **no** snapshot remains in common with the original WD backup, the sync script will STOP SAFELY. You would need a fresh baseline into a separate destination dataset or a deliberate re-seeding workflow. Do not run `zfs receive -F` or destroy datasets just to bypass that error.

A rebuild from the mirror can continue normal server incrementals only if its latest restored backup snapshot still exists on the HOME SERVER for each dataset. If it has already been pruned, a new full server-to-backup baseline is necessary. The mirror cannot magically reconstruct snapshots pruned from the server.

## 3. Disaster recovery — restore onto a NEW USB disk

In this scenario your ORIGINAL WD drive was damaged or destroyed. Connect:

1. The **mirror drive** (`backuppool_mirror`), containing your replicated snapshots.
2. A **replacement empty USB drive** (this is NOT the mirror).

Identify the whole replacement disk symlink and serial exactly as above. The replacement only needs to be large enough to hold restored data and metadata; it need not have the same byte capacity as the original disk.

**DESTRUCTIVE initial restore:**

```bash
sudo ./zfs-mirror-restore.sh create \
  /dev/disk/by-id/YOUR_REPLACEMENT_DRIVE_ID \
  YOUR_REPLACEMENT_SERIAL
```

The script checks that the replacement is not the mirror, identifies the exact serial, and requires `ERASE-<serial>` confirmation. It creates a new **encrypted pool named `backuppool`**, with a NEW passphrase, and replicates all datasets and their snapshots from the mirror. It verifies GUIDs and exports.

**If it is interrupted, do not use `create` again.** Use:

```bash
sudo ./zfs-mirror-restore.sh resume \
  /dev/disk/by-id/YOUR_REPLACEMENT_DRIVE_ID \
  YOUR_REPLACEMENT_SERIAL
```

The resume mode checks a dedicated restore identity marker and continues existing transfers without erasing the drive.

### Return to your home server

The recovered external drive's pool name is `backuppool`, and the restore preserves the snapshot GUIDs. It is **not a bitwise clone**: it has a new disk serial and encryption passphrase. Your current home-server backup scripts are hardcoded to your old WD disk:

```bash
DISK="/dev/disk/by-id/ata-WDC_WD10JMVW-11AJGS4_WD-WXW1EB507ALR"
EXPECTED_SERIAL="WD-WXW1EB507ALR"
```

Leave your original scripts intact if you want, but create an UPDATED COPY of your incremental backup script with the new replacement disk by-id path and serial. Do **not** run the original initialize script on a restored disk—it will ERASE the restored snapshots.

Check that at least one `zbak-*` snapshot still exists on BOTH `mediapool/*` (the server) and the restored `backuppool/mediapool/*`, with matching GUIDs, before running incremental backups. The existing incremental script requires the newest snapshot on the backup to be in common with the source. If the server's snapshots have been pruned past the mirror's latest snapshot, you cannot continue with a simple incremental; re-seeding must be planned.

## Safety and limitations

- Scripts are supplied as **unverified examples**: `bash -n` and static inspection are possible here, but actual OpenZFS hardware tests have **not** been performed on your devices. Try a recovery onto a spare USB drive first.
- **No `zfs destroy`, `zfs receive -F`, or source-disk formatting** occurs in these scripts.
- `zpool create -f` is used **only** in the explicit, confirmed initialization or restore mode on the target disk. Those two operations erase the target disk.
- Source and mirror drives must both be available at the PC for mirror sync.
- For large filesystems a first full copy can take substantial time. `zfs send -v` reports progress.
- Separate pool passphrases are required. Preserve them independently. A destroyed primary disk and an inaccessible mirror passphrase together mean no recovery.
- `zfs send -I` retains intermediate snapshot history, and `zfs receive -s` uses resumable receive tokens. OpenZFS documentation: https://openzfs.github.io/openzfs-docs/Basic%20Concepts/Operations/Send%20and%20Receive.html
