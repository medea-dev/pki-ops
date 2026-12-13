#!/usr/bin/env bash
# Encrypt one share of the escrow secret for the two security keys of one custodian.
# Usage: escrow-encrypt-share.sh <custodian number> <recipient a> <recipient b>
# The script shows the checksum of the share, never the share.
set -euo pipefail

n=${1:?usage: escrow-encrypt-share.sh <custodian number> <recipient a> <recipient b>}
a=${2:?missing recipient a}
b=${3:?missing recipient b}
case "$n" in [1-5]) ;; *) echo "The custodian number must be 1 to 5." >&2; exit 1 ;; esac

sed -n "${n}p" shares.txt | age -r "$a" -r "$b" -o "share-$n.age"
echo "Checksum of share $n:"
sed -n "${n}p" shares.txt | sha256sum
