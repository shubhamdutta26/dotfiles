#!/usr/bin/env bash
# Shared helpers for zfs-mirror-* scripts. Do not run directly.
set -Eeuo pipefail

die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }
log() { printf '\n==> %s\n' "$*"; }

require_environment() {
  [[ $EUID -eq 0 ]] || die 'Run as root with sudo.'
  local executable
  for executable in zfs zpool lsblk udevadm readlink awk grep sed flock wipefs; do
    command -v "$executable" >/dev/null 2>&1 || die "Missing command: $executable"
  done
  exec 9>/run/lock/zfs-mirror.lock
  flock -n 9 || die 'Another ZFS mirror task is running.'
  # This file is part of a trusted local script bundle, not a user-supplied file.
  # shellcheck source=config.sh
  source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/config.sh"
  [[ "$SOURCE_POOL" == 'backuppool' ]] || die 'SOURCE_POOL must remain backuppool.'
  [[ "$MIRROR_POOL" == 'backuppool_mirror' ]] || die 'MIRROR_POOL must remain backuppool_mirror.'
  [[ "$DATASET_ROOT" == 'mediapool' ]] || die 'Unexpected DATASET_ROOT; edit only if you understand the dataset layout.'
}

check_disk() {
  # Sets CHECKED_DISK_REAL and CHECKED_DISK_SERIAL in caller's shell.
  local disk_path="$1" expected_serial="$2" role="$3" must_be_usb="${4:-no}"
  [[ "$disk_path" == /dev/disk/by-id/* ]] || die "$role: must use /dev/disk/by-id/ (not /dev/sdX)."
  [[ "$disk_path" != *REPLACE* && "$expected_serial" != *REPLACE* ]] || \
    die "$role: edit config.sh with the actual drive ID and serial first."
  [[ -b "$disk_path" ]] || die "$role: missing block device $disk_path"
  CHECKED_DISK_REAL="$(readlink -f -- "$disk_path")"
  [[ "$(lsblk -dn -o TYPE "$CHECKED_DISK_REAL" | tr -d '[:space:]')" == 'disk' ]] || \
    die "$role: select a WHOLE disk, not a partition."
  CHECKED_DISK_SERIAL="$(udevadm info --query=property --name="$CHECKED_DISK_REAL" | sed -n 's/^ID_SERIAL_SHORT=//p' | head -n1)"
  [[ -n "$CHECKED_DISK_SERIAL" && "$CHECKED_DISK_SERIAL" == "$expected_serial" ]] || \
    die "$role: serial mismatch. Expected $expected_serial, observed ${CHECKED_DISK_SERIAL:-unknown}."
  if [[ "$must_be_usb" == 'yes' ]]; then
    [[ "$(lsblk -dn -o TRAN "$CHECKED_DISK_REAL" | tr -d '[:space:]')" == 'usb' ]] || \
      die "$role: not reported as USB. Refusing to risk an internal disk."
  fi
}

assert_unmounted_disk() {
  local device="$1"
  if lsblk -nr -o MOUNTPOINTS "$device" | grep -q '[^[:space:]]'; then
    die "Something on $device is mounted; unmount before continuing."
  fi
}

assert_not_in_imported_pool() {
  local candidate="$1" p vdev rp parent
  while IFS= read -r p; do
    [[ -n "$p" ]] || continue
    while IFS= read -r vdev; do
      [[ -e "$vdev" ]] || continue
      rp="$(readlink -f -- "$vdev")"
      parent="$(lsblk -ndo PKNAME "$rp" 2>/dev/null | head -n1)"
      [[ "$rp" != "$candidate" && "$parent" != "$(basename "$candidate")" ]] || \
        die "Disk $candidate is part of imported pool $p; refusing."
    done < <(zpool status -LP "$p" | awk '$1 ~ /^\/dev\// {print $1}')
  done < <(zpool list -H -o name 2>/dev/null || :)
}

verify_pool_disk() {
  local pool="$1" expected_real="$2" p vdev rp parent
  local -a paths=()
  mapfile -t paths < <(zpool status -LP "$pool" | awk '$1 ~ /^\/dev\// {print $1}')
  [[ ${#paths[@]} -eq 1 ]] || die "$pool should be backed by exactly ONE disk vdev. Found ${#paths[@]}."
  vdev="${paths[0]}"
  [[ -b "$vdev" ]] || die "$pool's vdev $vdev is not a block device."
  rp="$(readlink -f -- "$vdev")"
  parent="$(lsblk -ndo PKNAME "$rp" 2>/dev/null | head -n1)"
  [[ "$rp" == "$expected_real" || "$parent" == "$(basename "$expected_real")" ]] || \
    die "POOL IDENTITY MISMATCH: $pool uses $vdev, not $expected_real."
  [[ "$(zpool list -H -o health "$pool")" == 'ONLINE' ]] || \
    die "$pool is not ONLINE. Check its health before copying."
}

IMPORTED_BY_SCRIPT=()
cleanup_imports() {
  local status="$?" pool i
  trap - EXIT
  for ((i=${#IMPORTED_BY_SCRIPT[@]}-1; i>=0; i--)); do
    pool="${IMPORTED_BY_SCRIPT[i]}"
    if zpool list -H -o name 2>/dev/null | grep -Fxq "$pool"; then
      printf 'Exporting %s ...\n' "$pool" >&2
      if ! zpool export "$pool" >&2; then
        printf 'ERROR: export failed for %s; do NOT unplug this drive yet.\n' "$pool" >&2
        status=1
      fi
    fi
  done
  exit "$status"
}

register_imports() { trap cleanup_imports EXIT; }

import_pool_checked() {
  local pool="$1" devlink="$2" serial="$3" role="$4" real
  check_disk "$devlink" "$serial" "$role"
  real="$CHECKED_DISK_REAL"
  if ! zpool list -H -o name 2>/dev/null | grep -Fxq "$pool"; then
    log "Importing $pool without mounting its datasets"
    zpool import -N -o cachefile=none -d /dev/disk/by-id "$pool"
    # Register even if verification fails, so a wrong import is exported.
    IMPORTED_BY_SCRIPT+=("$pool")
  fi
  verify_pool_disk "$pool" "$real"
}

load_pool_key() {
  local pool="$1" key_status
  key_status="$(zfs get -H -o value keystatus "$pool")"
  if [[ "$key_status" == 'unavailable' ]]; then
    log "Unlocking $pool (enter its ZFS passphrase)"
    zfs load-key "$pool"
  elif [[ "$key_status" != 'available' ]]; then
    die "$pool key status is '$key_status', expected encrypted pool."
  fi
}

new_encrypted_pool() {
  local name="$1" devlink="$2" serial="$3" role="$4" real
  check_disk "$devlink" "$serial" "$role" yes
  real="$CHECKED_DISK_REAL"
  assert_unmounted_disk "$real"
  assert_not_in_imported_pool "$real"
  if zpool list -H -o name 2>/dev/null | grep -Fxq "$name"; then
    die "Pool $name already imported. Refusing to overwrite."
  fi
  echo
  echo '==================== DANGER: PERMANENT DATA LOSS ==================='
  echo "This operation will erase ALL existing contents of the $role disk:"
  lsblk -d -o NAME,SIZE,MODEL,SERIAL,TRAN "$real"
  echo "ZFS pool to create: $name"
  echo 'Existing data, partitions, and filesystem signatures will be lost.'
  echo '===================================================================='
  read -r -p "Type ERASE-${serial} to confirm: " response
  [[ "$response" == "ERASE-${serial}" ]] || die 'Disk erase was cancelled.'
  log "Creating encrypted ZFS pool $name (choose a NEW passphrase)"
  zpool create -f \
    -o ashift=12 \
    -o cachefile=none \
    -O encryption=aes-256-gcm \
    -O keyformat=passphrase \
    -O keylocation=prompt \
    -O compression=lz4 \
    -O atime=off \
    -O mountpoint=none \
    -O canmount=off \
    "$name" "$devlink"
  IMPORTED_BY_SCRIPT+=("$name")
  verify_pool_disk "$name" "$real"
}

snapshots_direct() {
  local ds="$1"
  zfs list -H -t snapshot -r -s creation -o name "$ds" 2>/dev/null | \
    awk -F@ -v wanted="$ds" '$1 == wanted {print $0}'
}

snapshot_guid() { zfs get -H -o value guid "$1"; }

replicate_tree() {
  # Call only after source and destination pool disk identities are verified.
  # Sends ALL snapshots of EVERY filesystem under SOURCE_ROOT. Never destroys.
  local src_root="$1" dst_root="$2" src dst snap first latest last_dest token
  local source_base="${src_root%%/*}" dest_base="${dst_root%%/*}"
  local src_ext other
  local -a source_datasets=() snaps=() dest_snaps=()
  zfs list -H -t filesystem "$src_root" >/dev/null || die "Missing dataset $src_root"
  if zfs list -r -t volume -H -o name "$src_root" 2>/dev/null | grep -q .; then
    die "$src_root contains ZFS volumes (zvols). Extend the script before proceeding."
  fi
  mapfile -t source_datasets < <(zfs list -r -H -t filesystem -o name "$src_root")
  [[ ${#source_datasets[@]} -gt 0 ]] || die "No datasets below $src_root"
  # Preflight: fail BEFORE any transfer if a dataset has no snapshots.
  for src in "${source_datasets[@]}"; do
    mapfile -t snaps < <(snapshots_direct "$src")
    [[ ${#snaps[@]} -gt 0 ]] || die "No snapshots on $src. Refusing incomplete mirror."
  done

  for src in "${source_datasets[@]}"; do
    dst="${dst_root}${src#"$src_root"}"
    mapfile -t snaps < <(snapshots_direct "$src")
    first="${snaps[0]}"
    latest="${snaps[${#snaps[@]}-1]}"
    log "${src} -> ${dst} (${#snaps[@]} available source snapshots)"

    if zfs list -H "$dst" >/dev/null 2>&1; then
      token="$(zfs get -H -o value receive_resume_token "$dst")"
      if [[ -n "$token" && "$token" != '-' ]]; then
        log "Resuming an interrupted receive into $dst"
        zfs send -v -t "$token" | zfs receive -s -u "$dst"
      fi
    else
      log "Full send of oldest available snapshot: $first"
      zfs send -v "$first" | \
        zfs receive -s -u -o mountpoint=none -o canmount=off -o readonly=on "$dst"
    fi

    mapfile -t dest_snaps < <(snapshots_direct "$dst")
    [[ ${#dest_snaps[@]} -gt 0 ]] || die "$dst has no completed snapshots after full/resume."
    last_dest="${dest_snaps[${#dest_snaps[@]}-1]}"
    local tag="${last_dest#*@}" src_base="${src}@${last_dest#*@}"
    if ! zfs list -H -t snapshot "$src_base" >/dev/null 2>&1; then
      die "$dst's newest snapshot $last_dest no longer exists at source $src.\nSource retention has removed the common base. Do NOT force rollback; a new full seed into a separate dataset is needed."
    fi
    [[ "$(snapshot_guid "$src_base")" == "$(snapshot_guid "$last_dest")" ]] || \
      die "Snapshot GUID mismatch between $src_base and $last_dest. Refusing incremental."
    [[ "$(zfs get -H -o value readonly "$dst")" == 'on' ]] || \
      die "$dst must be read-only; refusing to update a changed destination."
    if [[ "$src_base" != "$latest" ]]; then
      log "Incremental transfer of all snapshots from $src_base to $latest"
      zfs send -v -I "$src_base" "$latest" | zfs receive -s -u "$dst"
    else
      printf 'Already current: %s\n' "$dst"
    fi

    # All snapshots currently retained at the source must exist on mirror and
    # have the same GUID, including any intermediate snapshots.
    for snap in "${snaps[@]}"; do
      tag="${snap#*@}"
      zfs list -H -t snapshot "${dst}@${tag}" >/dev/null 2>&1 || \
        die "Missing received snapshot ${dst}@${tag}"
      [[ "$(snapshot_guid "$snap")" == "$(snapshot_guid "${dst}@${tag}")" ]] || \
        die "Snapshot GUID verification failed for ${dst}@${tag}"
    done
    printf 'Verified %s snapshots on %s\n' "${#snaps[@]}" "$dst"
  done
  log "Successful replication: ${#source_datasets[@]} datasets verified."
  zfs list -t snapshot -r -o name,used,creation "$dst_root"
}
