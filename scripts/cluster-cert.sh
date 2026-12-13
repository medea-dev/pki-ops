#!/usr/bin/env bash
# Sign the certificate request of the CloudHSM cluster with a new, temporary CA key.
# Run it on the offline computer, in a folder in memory that contains cluster.csr.
# Result: customerRootCA.crt and cluster.crt. Do not keep customerRootCA.key.
set -euo pipefail
umask 077

[ -f cluster.csr ] || { echo "cluster.csr is missing in this folder." >&2; exit 1; }

openssl genrsa -out customerRootCA.key 4096
openssl req -new -x509 -days 7305 -key customerRootCA.key \
  -subj "/O=Medea/CN=Medea HSM cluster" -out customerRootCA.crt
openssl x509 -req -days 7305 -in cluster.csr -CA customerRootCA.crt \
  -CAkey customerRootCA.key -CAcreateserial -out cluster.crt
openssl verify -CAfile customerRootCA.crt cluster.crt
openssl x509 -in customerRootCA.crt -noout -fingerprint -sha256
