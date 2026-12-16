# GUAC v1.1.0 release check: results

Checked on Dec 13, 2026. Raw output is in `../evidence/`.

File tested: `guacone-windows-amd64.exe`

| Question | Result |
|---|---|
| Can I find the file? | Yes, on the release page with 52 other files |
| Is the checksum file's signature valid? | Yes, online (`evidence/5`) |
| Who signed it? | GUAC's `release.yaml` workflow at tag `v1.1.0`, through GitHub Actions |
| Does the file match the signed checksum? | Yes (`evidence/7`) |
| Can I check the signature offline? | **Only with an extra file.** Without Sigstore's `trusted_root.json`, cosign tries to download it and fails (`evidence/6`). With the file saved beforehand, it passes (`evidence/6b`). |
| Does a changed checksum file fail offline? | Yes (`evidence/6c`) |
| Is there proof of how it was built (provenance)? | No |

## Where a stranger gets stuck

Docs page: https://docs.guac.sh/guac/verification/

1. The signature command needs `guac_checksums.txt-keyless.pem` and `guac_checksums.txt-keyless.sig`. Both return 404 for v1.1.0. They exist for v1.0.1.
2. v1.1.0 has `guac_checksums.txt.bundle` instead. The page doesn't mention it. The command that works is:
   `cosign verify-blob --bundle guac_checksums.txt.bundle --certificate-identity https://github.com/guacsec/guac/.github/workflows/release.yaml@refs/tags/v1.1.0 --certificate-oidc-issuer https://token.actions.githubusercontent.com guac_checksums.txt`
3. The provenance step downloads `multiple.intoto.jsonl`, which returns 404 for v1.1.0.
4. The docs don't say how to check offline, or that `trusted_root.json` must travel with the files.
5. Three release files have no checksum: `guac-compose.tar.gz`, `guac-demo-compose.yaml`, `guac-postgres-compose.yaml`.
6. The docs use `shasum` and bash, with no Windows steps.

## Why provenance is missing

The provenance jobs failed: https://github.com/guacsec/guac/actions/runs/23065104153
GUAC requires every action to be pinned to a full commit SHA, but `slsa-github-generator` must be used by tag. GUAC already knows: https://github.com/guacsec/guac/issues/2909. The generator is now archived.
