#!/bin/bash
set -euo pipefail
cd /app
source ./provider_release.sh

# CI pins the release used for the registry tags. Local builds discover it.
tag=${PROVIDER_TAG:-$(provider_tag)}
archive=$(mktemp)
trap 'rm -f "$archive"' EXIT
provider_archive "$tag" "$archive"
for arch in amd64 arm64; do
    provider_extract "$archive" "$arch" "urnetwork_${arch}_nightly"
done
echo "${tag#v}" > version.txt
