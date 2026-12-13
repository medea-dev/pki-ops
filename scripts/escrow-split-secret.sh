#!/usr/bin/env bash
# Split the escrow secret into five shares. Any three shares restore it.
# Run it on the offline computer, in the folder that contains secret.hex. Result: shares.txt.
set -euo pipefail
umask 077

[ -f secret.hex ] || { echo "secret.hex is missing in this folder." >&2; exit 1; }

# The name after -w must not contain a hyphen, or ssss-combine rejects the shares.
ssss-split -t 3 -n 5 -s 256 -x -Q -w escrow < secret.hex > shares.txt

sed -n '1p;3p;5p' shares.txt | ssss-combine -t 3 -x -Q 2> check.hex
cmp secret.hex check.hex
rm check.hex
echo "OK: three shares restore the secret."
