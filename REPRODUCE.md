# How to reproduce

Run these in Git Bash from this folder. Docker Desktop must be running. `tools.sh` runs the Linux builds of `zarf` and `cosign` inside Docker, because Windows Smart App Control blocks the `.exe` files.

## 0. Get the tools

```bash
mkdir -p bin && cd bin
curl -fLO https://github.com/zarf-dev/zarf/releases/download/v1.1.0/checksums.txt
curl -fL -o zarf-linux https://github.com/zarf-dev/zarf/releases/download/v1.1.0/zarf_v1.1.0_Linux_amd64
grep ' zarf_v1.1.0_Linux_amd64$' checksums.txt | sed 's/zarf_v1.1.0_Linux_amd64/zarf-linux/' | sha256sum -c -
curl -fLO https://github.com/sigstore/cosign/releases/download/v3.1.6/cosign_checksums.txt
curl -fL -o cosign-linux https://github.com/sigstore/cosign/releases/download/v3.1.6/cosign-linux-amd64
grep ' cosign-linux-amd64$' cosign_checksums.txt | sed 's/cosign-linux-amd64/cosign-linux/' | sha256sum -c -
cd ..
```

Both checks must print `OK`. To download the GUAC files for step 4:

```bash
mkdir -p guac-test/downloads && cd guac-test/downloads
for f in guac_checksums.txt guac_checksums.txt.bundle guacone-windows-amd64.exe; do curl -fLO https://github.com/guacsec/guac/releases/download/v1.1.0/$f; done
cd ../..
```

## 1. Make a signing key

The key goes in `keys/`, which `.gitignore` excludes. Never publish `cosign.key`.

```bash
rm -rf keys && mkdir keys
MSYS_NO_PATHCONV=1 docker run --rm -it -v "$(cygpath -w "$PWD"):/work" -w /work/keys alpine:3.22 /work/bin/cosign-linux generate-key-pair
```

## 2. Build, sign and verify

```bash
P=zarf-package-hello-release-amd64-0.1.0.tar.zst
rm -f $P
./tools.sh zarf package create package --confirm
MSYS_NO_PATHCONV=1 docker run --rm -it -v "$(cygpath -w "$PWD"):/work" -w /work alpine:3.22 /work/bin/zarf-linux package sign $P --signing-key keys/cosign.key
./tools.sh zarf package verify $P --key keys/cosign.pub
```

## 3. Offline, then changed

```bash
NET=none ./tools.sh zarf package verify $P --key keys/cosign.pub   # should pass
NET=none ./tamper-test.sh                                          # all 3 should fail
```

To go further, also turn off Wi-Fi and run the first line again.

## 4. GUAC

```bash
G="--bundle guac-test/downloads/guac_checksums.txt.bundle --certificate-identity https://github.com/guacsec/guac/.github/workflows/release.yaml@refs/tags/v1.1.0 --certificate-oidc-issuer https://token.actions.githubusercontent.com guac-test/downloads/guac_checksums.txt"
./tools.sh cosign verify-blob $G                                                       # online: passes
NET=none ./tools.sh cosign verify-blob $G                                              # offline: fails
NET=none ./tools.sh cosign verify-blob --trusted-root guac-test/trust/trusted_root.json $G   # offline + trust file: passes
```
