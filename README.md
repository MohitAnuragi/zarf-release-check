# zarf-release-check

A small signed Zarf package, checked offline, plus a "can a stranger verify this?" test of the GUAC v1.1.0 release.

## Results (Dec 13, 2026)

| Test | Result | Evidence |
|---|---|---|
| Build `hello-release` (v1beta1, image pinned by digest) | Built, 63 MB | |
| Sign with a key file, verify | PASSED | |
| Verify with no network | PASSED | `evidence/0`, `evidence/1` |
| Verify with the wrong public key | FAILED, as expected | `evidence/2` |
| Page changed inside the package | FAILED: file checksum | `evidence/3` |
| ...and `checksums.txt` updated to match | FAILED: total checksum in `zarf.yaml` | `evidence/3` |
| ...and `zarf.yaml` updated to match | FAILED: signature | `evidence/3` |
| Unpacked and repacked with no change (control) | PASSED | `evidence/3b` |
| Install on a local kind cluster | **Not done.** `zarf init` failed twice because Docker has only about 2 GB of memory. | `evidence/4-*.log` |
| GUAC v1.1.0 stranger test | See `guac-test/results.md` | `evidence/5`-`7` |

## Lessons

- **Three layers protect a Zarf package.** Each file has a checksum in `checksums.txt`. A total checksum of that file is in `zarf.yaml`. `zarf.yaml` is signed. An attacker would have to get past all three, and the last one needs the private key.
- **A signature proves who signed and that nothing changed since.** It doesn't prove the software is safe, how it was built, or that the signer's key wasn't stolen.
- **Offline checks need trust material.** A key-signed package needs only `cosign.pub`. A keyless (Sigstore) signature also needs `trusted_root.json`.
- **Zarf's own init package was downloaded without a signature check.** It showed only a warning (see `zarf-dev/zarf#5743`).
- **Pinning a multi-platform digest packs every platform.** Here that was 8 CPU types (63 MB), where one was needed.
- **Windows Smart App Control blocked the zarf and cosign Windows builds,** so this setup runs the Linux builds in Docker (`tools.sh`).

## How to reproduce

See [REPRODUCE.md](REPRODUCE.md).

## Never share

`keys/` holds the private key and its password. `.gitignore` excludes it.

## License

Apache-2.0. See [LICENSE](LICENSE).
