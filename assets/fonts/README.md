# Licensed IRANSansX assets

This public repository intentionally does not contain the proprietary IRANSansX binary files.

For a licensed local/private build, place these two files in this directory with the exact names below:

- IRANSansXFaNum-Regular.ttf
- IRANSansXFaNum-Bold.ttf

The project loads them at startup as the IRANSansXFaNum family and falls back safely to the platform font when they are absent (for example in public CI).

You can install the files from the purchased IranSansX(Eco).zip package by running:

    bash tool/install_iransansx.sh "/path/to/IranSansX(Eco).zip"

If your FontIran license requires a project-specific license code or FontLicense.txt, keep that licensing material with the private build assets as required by your issued license; do not publish proprietary font binaries through this public repository.

## Official Persian UI font — Vazirmatn v33.003

Arvin's official UI family is Vazirmatn v33.003, sourced from the upstream v33.003 release:

- Upstream: https://github.com/rastikerdar/vazirmatn/tree/v33.003
- Source archive SHA-256: 0a9afd41967e6f57096a56a181a23f81a2b999b62f1f2a4e4b26736580854fdb
- License: SIL Open Font License 1.1, retained at assets/fonts/ui/vazirmatn/LICENSE.txt
- Authors: upstream AUTHORS.txt, retained byte-for-byte at assets/fonts/ui/vazirmatn/AUTHORS.txt

The app registers the five weights required by the approved UI roles. These are real static TTF files, not synthesized weights:

| Role | Weight | File | Git blob SHA |
|---|---:|---|---|
| Secondary text | 300 | Vazirmatn-Light.ttf | 2dfd5c35ed4c26f7ce9f3ba753f11d9a38356c42 |
| Main text | 400 | Vazirmatn-Regular.ttf | 64e4a8189557a17b63fd7a77794207483e592972 |
| Menus and buttons | 500 | Vazirmatn-Medium.ttf | 1e08dd54d90a4879451ef0f80fe0d8068fb7462f |
| Important emphasis | 600 | Vazirmatn-SemiBold.ttf | 6b3842aca6055c8258404b1758133b81c961a13f |
| Headings | 700 | Vazirmatn-Bold.ttf | efa9b095da01d299310bdcae293e24e657fe6da9 |

The missing Light 300 and SemiBold 600 binaries were recovered from the repository's historical branch command-63-r/path-d-vazirmatn. Their Git blob IDs match the provenance table above. No replacement font, duplicate file, or fabricated weight was created. We intentionally register only the five role weights; the other four upstream weights are not required by the current UI contract.

The optional private IRANSansX files are not the default UI family. VazirHarf and device fonts must not silently replace Vazirmatn.
