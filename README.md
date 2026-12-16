# zarf-release-check

[![release](https://github.com/MohitAnuragi/zarf-release-check/actions/workflows/release.yml/badge.svg)](https://github.com/MohitAnuragi/zarf-release-check/actions/workflows/release.yml)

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
| Install on a local kind cluster | Failed on the laptop: `zarf init` ran out of memory (Docker had about 2 GB) | `evidence/4-*.log` |
| GUAC v1.1.0 stranger test | See `guac-test/results.md` | `evidence/5`-`7` |

## Automated release (GitHub Actions)

[`release.yml`](.github/workflows/release.yml) runs on every push to `main`. Each step must pass:

1. Download zarf and kind, and check their checksums.
2. Build the package.
3. Sign it **keyless**: Sigstore gives this workflow a short-lived certificate, so there is no private key to protect or leak. The signer is the workflow (`.../release.yml@refs/heads/main`), not a person.
4. Verify it online, then **with no network**.
5. Check that a **different signer identity** is refused.
6. Check that **changed copies fail at all 3 layers**, with no network.
7. Create a **kind** cluster, run `zarf init`, and **deploy with `--verify`**, which refuses anything not signed by this workflow.
8. Check that the page is served, then keep the signed package as a build artifact.

Every action is pinned to a full commit SHA.

First passing run: https://github.com/MohitAnuragi/zarf-release-check/actions/runs/49814759004

## Lessons

- **Three layers protect a Zarf package.** Each file has a checksum in `checksums.txt`. A total checksum of that file is in `zarf.yaml`. `zarf.yaml` is signed. An attacker would have to get past all three, and the last one needs the private key.
- **A signature proves who signed and that nothing changed since.** It doesn't prove the software is safe, how it was built, or that the signer's key wasn't stolen.
- **Offline checks need trust material.** A key-signed package needs only `cosign.pub`. A keyless signature checked with cosign also needs `trusted_root.json`. Zarf includes a copy of the trusted root, so `zarf package verify` can check its keyless signature offline.
- **Zarf's own init package was downloaded without a signature check.** It showed only a warning (see `zarf-dev/zarf#5743`).
- **Pinning a multi-platform digest packs every platform.** Here that was 8 CPU types (63 MB), where one was needed.
- **Windows Smart App Control blocked the zarf and cosign Windows builds,** so this setup runs the Linux builds in Docker (`tools.sh`).

## How to reproduce

See [REPRODUCE.md](REPRODUCE.md).

## Never share

`keys/` holds the private key and its password. `.gitignore` excludes it.

## License

Apache-2.0. See [LICENSE](LICENSE).
