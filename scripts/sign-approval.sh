#!/usr/bin/env bash
# Sign a CloudHSM token value with the approval key on the connected YubiKey (PIV slot 9c).
# Usage: sign-approval.sh '<value>' [path to libykcs11.so]
# The script shows the approval. Send it to the operator.
#
# Run it on the computer of the custodian, with one YubiKey connected.
# Needs pkcs11-tool (OpenSC), xxd, and libykcs11.so from yubico-piv-tool.
#
# <value>      The unsigned value from the token file: a SHA-256 hash in base64.
#              The operator shows it on the session host.
# The module   The YubiKey PKCS #11 library. Give its path as the second argument,
#              or set YKCS11_MODULE.
# APPROVAL_PIN For a rehearsal only. If you set it, the script does not ask for the PIN.
#              Do not set it in a real session, because other processes can read it.
#
# Output: the approval, on the last line. It is the RSA signature (PKCS #1 v1.5) in base64.
# All other messages go to stderr, so that you can copy stdout as it is.
#
# The value is only a hash. It does not name the action that you approve. Look at the
# command on the shared screen before you sign.
set -euo pipefail

value=${1:?usage: sign-approval.sh '<value>' [path to libykcs11.so]}
module=${2:-${YKCS11_MODULE:-}}
[ -n "$module" ] || { echo "Give the path to libykcs11.so, or set YKCS11_MODULE." >&2; exit 1; }
pin_args=(--login)
[ -z "${APPROVAL_PIN:-}" ] || pin_args+=(--pin "$APPROVAL_PIN")   # for a rehearsal only

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The value must be a hash of exactly 32 bytes. A different length shows a copy error.
printf '%s' "$value" | base64 -d > "$tmp/token.bin"
if [ "$(wc -c < "$tmp/token.bin")" -ne 32 ]; then
  echo "The value is not a SHA-256 hash of 32 bytes." >&2
  exit 1
fi

# The HSM already calculated the hash, so the YubiKey must sign it and not hash it again.
# The mechanism RSA-PKCS does that: it adds the padding and signs the input as it is.
# A PKCS #1 v1.5 signature covers a DigestInfo structure, not a hash alone. The 19 bytes
# below are the DigestInfo prefix for SHA-256 (RFC 8017, section 9.2). Without the prefix,
# the HSM rejects the signature.
{ printf '3031300d060960864801650304020105000420' | xxd -r -p; cat "$tmp/token.bin"; } > "$tmp/to-sign.bin"
# The object ID 02 is PIV slot 9c in the YubiKey PKCS #11 library. The slot needs the PIN
# for each signature, and the key needs a touch.
pkcs11-tool --module "$module" "${pin_args[@]}" --sign --id 02 --mechanism RSA-PKCS \
  --input-file "$tmp/to-sign.bin" --output-file "$tmp/approval.sig" >&2
base64 -w0 "$tmp/approval.sig"
echo
