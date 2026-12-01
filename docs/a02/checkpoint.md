# Current checkpoint — 2 December 2026

Current app: **0.4.4+8**, branch `feat/campaign-score-backend`. Analysis and all
**92 host tests passed**. The hosted database and Edge verifier are deployed;
scores and a two-user verified Challenge passed real HTTPS checks. Navigation
Menu exits and Android Back paths passed on the emulator without changing the
saved campaign or scores. [Navigation audit](navigation-audit.md)

The missing menu audio was traced to the emulator's `-no-audio` launch flag.
It was reopened with host audio enabled. Android reported active Home music,
and the user confirmed the listening test succeeded on 2 December. No app-code
or APK change was needed for this environment correction. Preserve the saved
audio preferences; menus reuse The Awakening theme.

The current signed hosted APK is
`app/build/app/outputs/flutter-apk/app-release.apk` (59,076,429 bytes), SHA-256
`b0c5daad0937e079df5878615be79c32a64cd1312d420a02e81997ab8a008ea7`.
Its signature was verified. Rebuild from `app` using
`flutter build apk --release --dart-define-from-file=config/supabase.hosted.json`.
Keep the existing private signing files outside Git.

Next work: custom SMTP and real hosted OTP delivery, complete release acceptance
on the Samsung S21+, startup/performance and accessibility checks, two-device
Challenges and deadline-race tests, remote CI and final submission evidence.
The hosted build can be tested without starting the local Docker stack.

## Historical shutdown checkpoint — 29 November 2026

**Update — 1 December 2026.** Version 0.4.4 connects to the supplied hosted Supabase project. Navigation exits and Back routes are reviewed in [navigation-audit.md](navigation-audit.md), with 92 passing host tests. Three migrations and the Edge verifier are deployed; real HTTPS score and two-user Challenge checks passed. Use the checked-in public `app/config/supabase.hosted.json` for phone/emulator builds. Hosted email delivery and OTP templates still require custom SMTP. The emulator update preserved the campaign save, best scores and old owner-bound score rows. Version 0.4.2 added chapter prerequisite lists and completion stars; its checkpoint had 80 passing host tests. Current APK details and remaining performance checks are in [the release report](android-release.md), with [hosted setup and evidence](hosted-supabase.md). The original shutdown state follows; its APK checksums and local-only backend status are historical.

Saved on branch `feat/campaign-score-backend` during the shutdown checkpoint requested at 17:48 ICT. The app version is **0.4.0+4**. The user selected local Supabase for now and will supply a hosted project later.

## Implemented

- Twelve offline campaign boards with canonical solutions, atomic saves/progress/outbox, Undo, pause, restart and Continue.
- Cached Figma UI, animated pushes, three music themes, fourteen effects and independent persisted audio controls.
- Seven English story scenes with Next/Skip, unlocked Archive replay, saved dialogue position and outro/ending recovery.
- Anonymous identity, guest email linking and manual OTP sign-in with owner-bound score publication.
- Campaign rankings, level activity and private personal best APIs.
- Challenge create/join/status/list/cancel RPCs, canonical server trace replay, server-only finalization, stable receipts and derived outcomes.
- Challenge room forms, owner-scoped caches, separately saved attempts, offline solved payloads and manual verification retry.

## Verified

- Final `dart format` check passed for `lib`, `test` and `integration_test`.
- Final `flutter analyze --no-pub` passed.
- Final host test run passed **74 tests**.
- Local HTTP challenge suite passed concurrent create/join, authorization, validation, draw/winner, timeout outcomes, expired duplicate receipts, cancellation and pagination.
- TypeScript checks passed all five canonical challenge maps/reference solutions, Undo and digest checks.
- Explicit production Flutter client test passed real local create/join and an Edge-verified draw with two Auth identities.
- The 0.4.0 release and configured x86_64 debug APKs built. Release signature verification passed.

## APKs on this workstation

The files remain under the ignored build directory and survive an ordinary shutdown.

| Build | Path | SHA-256 |
|---|---|---|
| Signed universal release, offline configuration | `app/build/app/outputs/flutter-apk/app-release.apk` | `c2293e09e62c06c6d94d75e916eec2d837323134789c8979021f6966c64340d1` |
| x86_64 debug, local Supabase configuration | `app/build/app/outputs/flutter-apk/app-debug.apk` | `ab652a988b9bc8c10010e77423db409e709429106d760b708163cc70a668f33f` |

Private signing material is in the ignored `app/android/submission.jks` and `app/android/key.properties`. Preserve these files privately to sign future updates with the same identity.

## First work after restarting

1. Investigate Android startup and complete the actual APK Challenge walkthrough. The latest configured debug install remained at the native Flutter splash on the API 37 test emulator. Android logs also showed system-app ANRs and heavy memory pressure. The root cause remains unresolved. Host/widget/client tests cover the flow, while the Android walkthrough is pending.
2. Repeat launch and gameplay on the Samsung Galaxy S21+ and record device/OS details, startup timing, audio and layout results.
3. Stress-test join versus cancel, finalization at the deadline, concurrent submissions and account changes while requests are in flight.
4. Review the new dynamic room/viewer surfaces against live Figma when access is restored. MCP currently reports insufficient file access.
5. Complete manual acceptance, accessibility, traceability, contribution/AI declarations and the oral-defence demo.
6. Connect hosted Supabase and email when the user supplies its public build configuration.

Implementation paths for all Must features are present. Full acceptance and submission readiness still depend on the pending checks above.

## Resume local development

Open this WSL repository in VS Code. Ensure Docker is running. In the first terminal, from the repository root:

```sh
source tools/env-wsl.sh
tools/local-backend.sh
```

Keep the Edge Function running in a second terminal:

```sh
tools/local-functions.sh
```

The helper uses the same Docker network as the backend. The Edge handler verifies user JWTs directly through Supabase Auth. Its `verify_jwt=false` setting accommodates the local gateway's ES256 limitation. [Challenge details](challenges.md)

For ordinary offline work and checks:

```sh
source tools/env-wsl.sh
cd app
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --release
```

For an Android debug build connected to the local backend:

```sh
flutter build apk --debug --target-platform android-x64 --dart-define-from-file=../.toolchains/supabase/emulator.json
```

A Windows emulator uses `10.0.2.2:55321` to reach the host. Confirm Windows can reach the WSL backend first. For the S21+, use an appropriate reachable development endpoint or the later hosted HTTPS project.

## Shutdown state

The shutdown checkpoint stops this project's Edge watcher and Supabase stack with data preservation. The test emulator was already absent. Source, assets, documentation and tests are saved in the local Git checkpoint. APKs, SDK caches, database volumes and signing files remain local.
