#!/usr/bin/env bash
# One-time destructive creation of the new, separate encrypted mirror drive.
set -Eeuo pipefail
BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$BASE_DIR/lib.sh"
[[ $# -eq 0 ]] || die 'Usage: sudo ./zfs-mirror-init.sh'
require_environment
register_imports

check_disk "$SOURCE_DISK_BY_ID" "$SOURCE_EXPECTED_SERIAL" 'ORIGINAL'
source_real="$CHECKED_DISK_REAL"
check_disk "$MIRROR_DISK_BY_ID" "$MIRROR_EXPECTED_SERIAL" 'MIRROR' yes
[[ "$CHECKED_DISK_REAL" != "$source_real" ]] || die 'Original and mirror point to the same disk!'

new_encrypted_pool "$MIRROR_POOL" "$MIRROR_DISK_BY_ID" "$MIRROR_EXPECTED_SERIAL" 'MIRROR'
zfs set org.local:zfs-mirror-role=mirror-of-backuppool "$MIRROR_POOL"

log "New empty encrypted mirror pool created: $MIRROR_POOL"
echo 'The mirror pool will now be exported automatically.'
echo 'Next: sudo ./zfs-mirror-sync.sh (with BOTH external drives connected).'
