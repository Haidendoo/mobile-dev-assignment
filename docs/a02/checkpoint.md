# Current checkpoint — 3 December 2026

Current app: **0.4.12+16**, branch `feat/campaign-score-backend`. Analysis and all
**126 host tests passed**. The hosted database and Edge verifier remain deployed;
scores and a two-user verified Challenge passed real HTTPS checks. Hosted Gmail linking and OTP sign-in passed on S21+;
full submission acceptance and remaining negative cases are still pending.

The latest S21+ feedback restores square map cells after the user rejected the
horizontal-stretch iteration. The complete map is centered below a compact top
toolbar and uses the largest fitting square-cell size. Both side margins accept
movement swipes; toolbar gestures and paused gameplay do not move the player.
Level clear reveals above the same completed board after push feedback, and
chapter story waits for a result action. Immersive fullscreen and shared button
SFX remain in place. [Physical-device record](s21-acceptance.md)

Online follow-up: 0.4.9 persists My Rooms pages per owner, invalidates delayed
account/room callbacks and bounds ranking waits while publication continues.
S21+ Wi-Fi was enabled; its hosted L01 best displayed 2 steps / 2.423 seconds.
All 11 expanded hosted checks passed, including concurrent submissions, three
Join/Cancel races and expiry recovery; temporary fixtures were removed.
[Online recovery and verification](online-hardening.md)

Challenge follow-up: 0.4.10 refreshes room outcomes independently from accepted
receipts, restores cached final results, makes closed unfinished attempts read-only
and shares campaign's approved square-map controls. Four isolated local
row-lock/deadline/cleanup checks passed. The actual S21+ APK created an L01 room
and a separate hosted HTTP participant joined. The phone verified its two-step
solution, refreshed pending to draw after the partner submitted, and restored
the saved verified draw after process restart. A second Android device and
physical offline/reconnect acceptance remain pending. [Challenge evidence](challenge-acceptance.md)

Single-device follow-up: M-02–M-05 have passing S21+ evidence, including a
nonzero pushed board, frozen timer, restored Undo history and both Restart
branches. Twenty process-cold Activity starts measured median 252 ms / p95 304 ms;
full useful-Home timing remains unmeasured. An isolated export of commit 6621e61
built successfully with locked dependencies and development-signer fallback.
[Physical results and clean-build scope](single-device-acceptance.md)

Offline follow-up: cached rankings passed with no active default network. A
physical swipe sequence exposed dropped input; controlled regression tests
reproduced cancellation during timer-only autosaves. Version 0.4.11 keeps the
swipe active and waits for the serialized save before applying the move. Pause
and failed writes still reject waiting input. All 124 host tests passed. The
S21+ update succeeded without clearing data; offline completion and
restart passed. Reconnect uploaded exactly one new 19-step L03 receipt after
an online process restart; same-process private-session recovery remains a
known limitation. Two further online Refresh operations kept the same nine
receipt IDs.
[Physical offline record](offline-score-acceptance.md) [Input fix and verification](checkpoint-input.md)

The signed hosted APK is
`deliverables/a02/Forest-Sokoban-0.4.12.apk` (59,405,197 bytes), SHA-256
`789d33c2c5dd73004d0a1154d537f9daa09efa6a047fe1d0058b0ded550baccb`. Its v2 signature verified. Release assembly passed with bounded
Gradle memory and two workers in 99.3 seconds; the update installed on S21+ without clearing data. The physical ranking
and personal-best layout were visually reviewed. [Leaderboard update](leaderboard-ui.md)

Rebuild from `app` using
`flutter build apk --release --dart-define-from-file=config/supabase.hosted.json`.
Keep package resolution enabled and preserve private signing files outside Git.
The isolated export of 7fb2b7b validates 0.4.11, not the later 0.4.12 layout/config
changes. [Historical clean-source build](clean-build-0411.json)

Initial physical evidence includes first-launch Home offline on 0.4.4 and user
wins on L02 and L08 without network. The user provisionally accepted the 0.4.8 square centered map. Full
visual/touch/listening acceptance remains separate from host tests.
[Navigation routes and regression scope](navigation-audit.md)

SMTP follow-up: the user received and verified both link/sign-in emails. The
same Auth ID retained eight campaign receipts, one room and one Challenge receipt;
exactly one account matched the inbox. A new server sign-in event was recorded.
After process restart, linked Profile, the original personal best and saved draw
remained available. Resend cooldown and incomplete-code rejection also passed.
[Email acceptance and limits](hosted-email-acceptance.md)

Next work: complete release acceptance on the Samsung S21+, startup/performance
and accessibility checks, remaining OTP negative cases, two-device Challenges and
deadline races, remote CI and final submission evidence. The hosted build can be
tested without starting the local Docker stack.

## Tomorrow's demo

Use the signed delivery APK at `deliverables/a02/Forest-Sokoban-0.4.12.apk` and
[the six-minute runbook](demo-runbook.md). The phone retains its existing account,
progress and verified Challenge. Avoid reinstalling or switching accounts before
the presentation. The final candidate is a demo build with documented acceptance
limits: same-process private Auth reconnect, full useful-Home/move-latency NFRs,
physical accessibility, remaining OTP negatives and a second Android device.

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
