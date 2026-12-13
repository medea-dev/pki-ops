#!/usr/bin/env bash
# Prepare a self-signed root certificate for a signature by the HSM.
# Usage: root-cert-prepare.sh <label> '<name>'
# Needs <label>-public.pem. Result: <label>.unsigned.der and <label>.tbs, the data that the HSM signs.
set -euo pipefail

label=${1:?usage: root-cert-prepare.sh <label> '<name>'}
name=${2:?usage: root-cert-prepare.sh <label> '<name>'}
[ -f "$label-public.pem" ] || { echo "$label-public.pem is missing." >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/root.ext" <<'END'
basicConstraints=critical,CA:TRUE
keyUsage=critical,digitalSignature,keyCertSign
subjectKeyIdentifier=hash
authorityKeyIdentifier=none
END

# openssl needs a key to make the file. The placeholder signature is replaced later.
# The warning "Signature key and public key of cert do not match" is expected.
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out "$tmp/placeholder.pem" 2>/dev/null
openssl x509 -new -subj "/O=Medea/CN=$name" -days 7305 -sha256 -key "$tmp/placeholder.pem" \
  -force_pubkey "$label-public.pem" -extfile "$tmp/root.ext" -outform DER -out "$label.unsigned.der"
openssl asn1parse -inform DER -in "$label.unsigned.der" -strparse 4 -noout -out "$label.tbs"
echo "Created $label.tbs. SHA-256: $(sha256sum < "$label.tbs" | cut -d' ' -f1)"
