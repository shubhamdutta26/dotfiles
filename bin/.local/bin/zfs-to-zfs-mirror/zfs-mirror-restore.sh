#!/usr/bin/env bash
# Disaster recovery: rebuild ORIGINAL pool backuppool on a REPLACEMENT USB disk.
# The original backuppool is presumed LOST. Connect mirror + replacement to PC.
# Usage:
#   sudo ./zfs-mirror-restore.sh create /dev/disk/by-id/NEW_REPLACEMENT_DISK SERIAL
#   sudo ./zfs-mirror-restore.sh resume /dev/disk/by-id/NEW_REPLACEMENT_DISK SERIAL
# 'create' PERMANENTLY ERASES the replacement drive; 'resume' never erases it.
set -Eeuo pipefail
BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$BASE_DIR/lib.sh"
[[ $# -eq 3 && ( "$1" == create || "$1" == resume ) ]] || \
  die 'Usage: sudo ./zfs-mirror-restore.sh create|resume /dev/disk/by-id/REPLACEMENT SERIAL'
MODE="$1"
RESTORE_DISK_BY_ID="$2"
RESTORE_SERIAL="$3"
require_environment
register_imports

check_disk "$MIRROR_DISK_BY_ID" "$MIRROR_EXPECTED_SERIAL" 'MIRROR'
mirror_real="$CHECKED_DISK_REAL"
check_disk "$RESTORE_DISK_BY_ID" "$RESTORE_SERIAL" 'REPLACEMENT' yes
restore_real="$CHECKED_DISK_REAL"
[[ "$mirror_real" != "$restore_real" ]] || die 'Replacement and mirror refer to the SAME drive!'
[[ "$RESTORE_SERIAL" != "$SOURCE_EXPECTED_SERIAL" ]] || \
  die 'Refusing to use the known original backup disk as a replacement.'

import_pool_checked "$MIRROR_POOL" "$MIRROR_DISK_BY_ID" "$MIRROR_EXPECTED_SERIAL" 'MIRROR'
role="$(zfs get -H -o value org.local:zfs-mirror-role "$MIRROR_POOL")"
[[ "$role" == 'mirror-of-backuppool' ]] || die 'Expected mirror identity marker is missing.'
load_pool_key "$MIRROR_POOL"

if [[ "$MODE" == create ]]; then
  new_encrypted_pool "$SOURCE_POOL" "$RESTORE_DISK_BY_ID" "$RESTORE_SERIAL" 'REPLACEMENT'
  zfs set org.local:zfs-mirror-restore-source="$MIRROR_POOL" "$SOURCE_POOL"
else
  import_pool_checked "$SOURCE_POOL" "$RESTORE_DISK_BY_ID" "$RESTORE_SERIAL" 'REPLACEMENT'
  from="$(zfs get -H -o value org.local:zfs-mirror-restore-source "$SOURCE_POOL")"
  [[ "$from" == "$MIRROR_POOL" ]] || die "Replacement $SOURCE_POOL lacks our restore marker. Refusing."
  load_pool_key "$SOURCE_POOL"
fi

replicate_tree "${MIRROR_POOL}/${DATASET_ROOT}" "${SOURCE_POOL}/${DATASET_ROOT}"

log 'Replacement backuppool has been restored with verified snapshot GUIDs.'
echo 'New pool has its OWN new passphrase, chosen when you created it.'
echo 'Exporting drives automatically for safe disconnect.'
echo 'IMPORTANT: Your home-server incremental script checks the OLD disk serial.'
echo 'Save a separate copy updated with the NEW disk by-id and serial.'
echo 'Before trying it, check that the home server still has at least one'
echo 'snapshot in common with the restored drive.'
