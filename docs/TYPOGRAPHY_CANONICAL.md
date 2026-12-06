# Canonical Arvin Typography

Decision reference: Issue #2974  
Official UI family: Vazirmatn v33.003  
Source: upstream static TTF release v33.003  
License: SIL Open Font License 1.1 (assets/fonts/ui/vazirmatn/LICENSE.txt)

## Approved UI roles

| UI role | Weight | Static asset |
|---|---:|---|
| Secondary text | 300 | Vazirmatn-Light.ttf |
| Main text | 400 | Vazirmatn-Regular.ttf |
| Menus and buttons | 500 | Vazirmatn-Medium.ttf |
| Important emphasis | 600 | Vazirmatn-SemiBold.ttf |
| Headings | 700 | Vazirmatn-Bold.ttf |

The app registers these five real static weights. The font manifest and regression test verify that each binary's OpenType OS/2.usWeightClass matches its declared Flutter weight. Do not synthesize missing weights.

## Global rendering contract

- Use the single family name Vazirmatn throughout the application UI.
- Keep Persian text shaping and RTL layout intact; mixed Persian/Latin content and both numeral systems must remain readable.
- Do not use VazirHarf as the default or automatic fallback.
- Do not silently substitute the device font for the official UI family.
- Do not fetch UI fonts from the network.
- Preserve the upstream OFL license and AUTHORS attribution with the font files.
- Keep font size/scaling settings independent from family and weight selection.

## Asset provenance

The Light 300 and SemiBold 600 binaries were restored from the historical repository branch command-63-r/path-d-vazirmatn:

- Light 300 Git blob: 2dfd5c35ed4c26f7ce9f3ba753f11d9a38356c42
- SemiBold 600 Git blob: 6b3842aca6055c8258404b1758133b81c961a13f
- Upstream archive SHA-256: 0a9afd41967e6f57096a56a181a23f81a2b999b62f1f2a4e4b26736580854fdb

Other four upstream weights are not registered because they are not required by the current UI role mapping. This does not change the upstream family or license.

## Acceptance boundary

Asset registration and binary weight metadata are covered by test/vazirmatn_typography_contract_test.dart. Full Persian/Latin numeral, RTL shaping, app-wide page rendering and installed-device visual acceptance remain separate gates and must be verified on one exact SHA. This document does not authorize PR merge or release.
