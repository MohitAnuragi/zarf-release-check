#!/usr/bin/env bash
# Runs the Linux builds of zarf or cosign (from bin/) inside Docker.
# On Windows, Smart App Control blocks the .exe files, so this is how they run there.
#   ./tools.sh zarf version
#   NET=none ./tools.sh zarf package verify ...   (no network: offline test)
#   NET=kind ./tools.sh zarf init ...             (can reach a local kind cluster)
set -euo pipefail
tool="$1"; shift
here="$(cd "$(dirname "$0")" && pwd)"
if command -v cygpath >/dev/null 2>&1; then
  # Windows (Git Bash): Docker Desktop needs a Windows path. The cache lives in a
  # Docker volume, because large writes to the Windows folder ran out of memory.
  export MSYS_NO_PATHCONV=1
  mounts=(-v "$(cygpath -w "$here"):/work" -v zarf-release-check-home:/root -e HOME=/root)
else
  # Linux (for example GitHub Actions): run as the current user, so files that
  # zarf creates can still be edited afterwards.
  mkdir -p "$here/.home"
  mounts=(-v "$here:/work" -e HOME=/work/.home --user "$(id -u):$(id -g)")
fi
exec docker run --rm -i --network "${NET:-bridge}" "${mounts[@]}" -w /work \
  -e KUBECONFIG=/work/.home/.kube/config ${PASS:+-e COSIGN_PASSWORD} \
  alpine:3.22 "/work/bin/${tool}-linux" "$@"
