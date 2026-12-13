#!/usr/bin/env bash
# Put the signature of the HSM into a prepared root certificate, and verify the result.
# Usage: root-cert-finish.sh <label> '<signature>'
# Needs <label>.unsigned.der from root-cert-prepare.sh. Result: <label>.crt.
set -euo pipefail

label=${1:?usage: root-cert-finish.sh <label> '<signature>'}
signature=${2:?usage: root-cert-finish.sh <label> '<signature>'}

printf '%s' "$signature" | base64 -d > "$label.sig"
if [ "$(wc -c < "$label.sig")" -ne 512 ]; then
  echo "The signature is not 512 bytes. Is this an RSA 4096 key?" >&2
  exit 1
fi
{ head -c -512 "$label.unsigned.der"; cat "$label.sig"; } > "$label.der"
openssl x509 -inform DER -in "$label.der" -out "$label.crt"
openssl verify -x509_strict -check_ss_sig -CAfile "$label.crt" "$label.crt"
