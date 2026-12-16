#!/usr/bin/env bash
# Runs the Linux builds of zarf or cosign inside Docker, because Windows
# Smart App Control blocks the Windows .exe files on this PC.
#   ./tools.sh zarf version
#   NET=none ./tools.sh zarf package verify ...   (no network: offline test)
#   NET=kind ./tools.sh zarf init ...             (can reach the kind cluster)
set -euo pipefail
tool="$1"; shift
here="$(cd "$(dirname "$0")" && pwd)"
export MSYS_NO_PATHCONV=1
exec docker run --rm -i --network "${NET:-bridge}" \
  -v "$(cygpath -w "$here"):/work" -w /work \
  -v zarf-release-check-home:/root -e HOME=/root -e KUBECONFIG=/work/.home/.kube/config \
  ${PASS:+-e COSIGN_PASSWORD} \
  alpine:3.22 "/work/bin/${tool}-linux" "$@"
