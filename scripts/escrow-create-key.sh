#!/usr/bin/env bash
# Create the escrow key pair, and encrypt its private half with a random secret.
# Result: escrow-public.pem, escrow-private.enc.pem and secret.hex.
# Run it on the offline computer, in a folder in memory.
set -euo pipefail
umask 077

openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out escrow-private.pem 2>/dev/null
openssl pkey -in escrow-private.pem -pubout -out escrow-public.pem

openssl rand -hex 32 > secret.hex
openssl pkcs8 -topk8 -v2 aes-256-cbc -v2prf hmacWithSHA256 -iter 600000 \
  -in escrow-private.pem -passout file:secret.hex -out escrow-private.enc.pem

echo "Fingerprint of escrow-public.pem:"
openssl pkey -pubin -in escrow-public.pem -outform DER | sha256sum
