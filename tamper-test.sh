#!/usr/bin/env bash
# Changes the web page inside the signed package, getting past one more layer
# each time, and checks that "zarf package verify" still refuses it offline.
set -uo pipefail
cd "$(dirname "$0")"
P="${PKG:-zarf-package-hello-release-amd64-0.1.0.tar.zst}"
# How to check the signature: a public key by default, or a signer identity
# (keyless) when VERIFY_ARGS is set.
VERIFY="${VERIFY_ARGS:---key keys/cosign.pub}"
S='s/\x1b\[[0-9;]*m//g'
build() {  # $1 = level
  rm -rf tampered work-tar && ./tools.sh zarf tools archiver decompress "$P" tampered >/dev/null 2>&1
  mkdir work-tar && tar -xf tampered/components/web.tar -C work-tar
  sed -i 's/This page came from a signed Zarf package./CHANGED BY AN ATTACKER/' work-tar/web/manifests/web-0.yaml
  (cd work-tar && tar -cf ../tampered/components/web.tar web)
  if [ "$1" -ge 2 ]; then   # also fix the file's line in checksums.txt
    new=$(sha256sum tampered/components/web.tar | cut -d' ' -f1)
    sed -i -E "s|^[0-9a-f]{64} components/web.tar$|$new components/web.tar|" tampered/checksums.txt
  fi
  if [ "$1" -ge 3 ]; then   # also fix the total checksum in zarf.yaml
    agg=$(sha256sum tampered/checksums.txt | cut -d' ' -f1)
    sed -i -E "s|aggregateChecksum: [0-9a-f]{64}|aggregateChecksum: $agg|" tampered/zarf.yaml
  fi
  rm -f "tampered-$1.tar.zst"
  ./tools.sh zarf tools archiver compress $(cd tampered && ls -A | sed 's|^|tampered/|') "tampered-$1.tar.zst" >/dev/null 2>&1
  rm -rf work-tar
}
for level in 1 2 3; do
  build $level
  echo "--- level $level"
  ./tools.sh zarf package verify "tampered-$level.tar.zst" $VERIFY 2>&1 | sed "$S" | grep -E 'ERR|PASSED|SUCCESS'
  echo "exit code: ${PIPESTATUS[0]}"
done
