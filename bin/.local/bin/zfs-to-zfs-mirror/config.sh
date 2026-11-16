#!/usr/bin/env bash
# EDIT THIS FILE ON THE SECOND PC BEFORE FIRST USE.
# Existing WD backup drive: unchanged from your server's backup scripts.
SOURCE_POOL="backuppool"
SOURCE_DISK_BY_ID="/dev/disk/by-id/ata-WDC_WD10JMVW-11AJGS4_WD-WXW1EB507ALR"
SOURCE_EXPECTED_SERIAL="WD-WXW1EB507ALR"

# Brand-new external USB drive used only as the mirror.
# Use `ls -l /dev/disk/by-id/` and `lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN`
# to find these TWO values. Do NOT use /dev/sdX.
MIRROR_POOL="backuppool_mirror"
MIRROR_DISK_BY_ID="/dev/disk/by-id/REPLACE_WITH_NEW_DRIVE_ID"
MIRROR_EXPECTED_SERIAL="REPLACE_WITH_NEW_DRIVE_SERIAL"

# Root of the dataset hierarchy to mirror; matches your original scripts.
DATASET_ROOT="mediapool"
