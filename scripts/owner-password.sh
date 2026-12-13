#!/usr/bin/env bash
# Create the password of the HSM user root_owner: 30 random characters in ten parts of three.
# The password exists only in the memory of this process. The script never shows it and
# never writes it to a file. Each custodian receives six parts, encrypted for their PGP key.
# Usage: owner-password.sh
# Run it in a folder that contains custodian1.asc to custodian5.asc.
set -euo pipefail
umask 077

for n in 1 2 3 4 5; do
  [ -f "custodian$n.asc" ] || { echo "custodian$n.asc is missing." >&2; exit 1; }
done

# 32 characters that are easy to tell apart: no l, o, 0 or 1. Each character gives 5 bits.
alphabet='abcdefghijkmnpqrstuvwxyz23456789'
password=$(head -c 4096 /dev/urandom | LC_ALL=C tr -dc "$alphabet")
password=${password:0:30}
[ "${#password}" -eq 30 ] || { echo "Could not create 30 characters." >&2; exit 1; }

parts() {
  local i
  for i in "$@"; do echo "part $i: ${password:(i-1)*3:3}"; done
}

# Each section goes to a different group of three custodians. Any three custodians
# together know all ten parts. Two custodians know nine parts at most.
encrypt_for() {
  local n=$1
  shift
  parts "$@" | gpg --batch --yes --encrypt --recipient-file "custodian$n.asc" -o "owner-parts-$n.gpg"
}
encrypt_for 1 1 2 3 4 5 6
encrypt_for 2 1 2 3 7 8 9
encrypt_for 3 1 4 5 7 8 10
encrypt_for 4 2 4 6 7 9 10
encrypt_for 5 3 5 6 8 9 10

unset password
echo "Created owner-parts-1.gpg to owner-parts-5.gpg."
