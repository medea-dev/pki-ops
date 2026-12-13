#!/usr/bin/env bash
# Erase one internal drive of the offline computer, then read it back.
# Usage: wipe-drive.sh /dev/<drive>
# For a rehearsal with a file in place of a drive, set WIPE_ALLOW_FILE=1.
set -euo pipefail

dev=${1:?usage: wipe-drive.sh /dev/<drive>}
if [ ! -b "$dev" ] && [ -z "${WIPE_ALLOW_FILE:-}" ]; then
  echo "$dev is not a drive." >&2
  exit 1
fi

if [ -b "$dev" ]; then
  lsblk -d -o NAME,SIZE,MODEL,TRAN "$dev"
fi
read -r -p "Type ERASE to destroy all data on $dev: " answer
if [ "$answer" != ERASE ]; then
  echo "Stopped. Nothing changed." >&2
  exit 1
fi

swapoff -a || true
case "$dev" in
  /dev/nvme*) nvme format "$dev" --ses=1 ;;
esac
shred -v -n 1 -z "$dev"
sync
if [ -w /proc/sys/vm/drop_caches ]; then
  echo 3 > /proc/sys/vm/drop_caches
fi

# cmp reports "EOF on <drive>" when each byte of the drive is zero.
result=$(cmp "$dev" /dev/zero 2>&1 || true)
case "$result" in
  *"EOF on"*) echo "OK: $dev contains only zeros." ;;
  *) echo "FAILED: $dev is not empty: $result" >&2; exit 1 ;;
esac
