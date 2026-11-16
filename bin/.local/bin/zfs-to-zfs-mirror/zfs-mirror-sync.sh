#!/usr/bin/env bash
# Non-destructive, resumable replication of the original backuppool to mirror.
# Run on the second PC with BOTH external drives connected.
set -Eeuo pipefail
BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$BASE_DIR/lib.sh"
[[ $# -eq 0 ]] || die 'Usage: sudo ./zfs-mirror-sync.sh'
require_environment
register_imports

check_disk "$SOURCE_DISK_BY_ID" "$SOURCE_EXPECTED_SERIAL" 'ORIGINAL'
source_real="$CHECKED_DISK_REAL"
check_disk "$MIRROR_DISK_BY_ID" "$MIRROR_EXPECTED_SERIAL" 'MIRROR'
[[ "$source_real" != "$CHECKED_DISK_REAL" ]] || die 'Original and mirror are the same physical disk!'

import_pool_checked "$SOURCE_POOL" "$SOURCE_DISK_BY_ID" "$SOURCE_EXPECTED_SERIAL" 'ORIGINAL'
import_pool_checked "$MIRROR_POOL" "$MIRROR_DISK_BY_ID" "$MIRROR_EXPECTED_SERIAL" 'MIRROR'

role="$(zfs get -H -o value org.local:zfs-mirror-role "$MIRROR_POOL")"
[[ "$role" == 'mirror-of-backuppool' ]] || \
  die "Expected mirror role marker missing on $MIRROR_POOL ($role). Did you initialize this drive with zfs-mirror-init.sh?"

load_pool_key "$SOURCE_POOL"
load_pool_key "$MIRROR_POOL"

replicate_tree "${SOURCE_POOL}/${DATASET_ROOT}" "${MIRROR_POOL}/${DATASET_ROOT}"

log 'Mirror synchronization finished; both imported pools will be exported.'
echo 'It is now safe to disconnect the drives AFTER the export messages complete.'
