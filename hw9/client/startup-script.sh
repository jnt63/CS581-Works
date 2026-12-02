#!/usr/bin/env bash
set -euo pipefail

export META_URL="http://metadata.google.internal/computeMetadata/v1/instance/attributes"
export EXTERNAL_IP=$(curl -s -H "Metadata-Flavor: Google" "${META_URL}/ex_ip")
export BUCKET_NAME="jasont63-nta"

gcloud storage cp "gs://${BUCKET_NAME}/bin/http-client" /root/http-client
chmod +x /root/http-client

/root/http-client \
    -d "$EXTERNAL_IP" \
    -b none \
    -w none \
    -p 80 \
    -n 300 \
    -i 11999 | tee /var/log/http-client.log