#!/usr/bin/env bash
# Decrypt a key that the HSM exported for the escrow key, and compare it with its public key.
# Usage: escrow-decrypt-export.sh <label>
# Needs <label>.wrapped, <label>-public.pem, escrow-private.enc.pem and secret.hex.
# Result: <label>.der, a private key in PKCS #8 format.
set -euo pipefail
umask 077

label=${1:?usage: escrow-decrypt-export.sh <label>}
tmp=$(mktemp -d -p .)
trap 'rm -rf "$tmp"' EXIT

# The export has two parts: an AES key that the escrow key encrypts (512 bytes),
# then the private key that this AES key encrypts.
head -c 512 "$label.wrapped" > "$tmp/aeskey.enc"
tail -c +513 "$label.wrapped" > "$tmp/key.enc"
openssl pkeyutl -decrypt -inkey escrow-private.enc.pem -passin file:secret.hex \
  -pkeyopt rsa_padding_mode:oaep -pkeyopt rsa_oaep_md:sha256 -pkeyopt rsa_mgf1_md:sha256 \
  -in "$tmp/aeskey.enc" -out "$tmp/aeskey.bin"
openssl enc -d -id-aes256-wrap-pad -K "$(xxd -p -c 64 "$tmp/aeskey.bin")" -iv A65959A6 \
  -in "$tmp/key.enc" -out "$label.der"

got=$(openssl pkey -inform DER -in "$label.der" -pubout -outform DER | sha256sum)
want=$(openssl pkey -pubin -in "$label-public.pem" -outform DER | sha256sum)
if [ "$got" != "$want" ]; then
  echo "FAILED: $label.der does not match $label-public.pem." >&2
  exit 1
fi
echo "OK: $label.der matches $label-public.pem. Fingerprint: ${got%% *}"
