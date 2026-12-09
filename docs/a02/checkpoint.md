# Current checkpoint — 9 December 2026 · 0.5.3

Signed delivery: `deliverables/a02/Forest-Sokoban-0.5.3.apk`, source `702ebec`.
Pause menus now share clear gold primary actions and separate large Restart/exit
buttons across Campaign, Daily and Challenge. The final Daily pause card shows
all normal actions without clipping on S21+. Campaign save remained 3 steps/00:04.
Local 140-test suite passed; 31 focused interaction tests and 19 final layout tests
passed. Analysis clean. Refined signed build completed in 60.4 seconds and was
installed over existing data. [Verification](pause-053-verification.json) ·
[Screenshots and design](pause-menu.md).

Final source CI rerun passed all checks, including 140 tests and an Android build.
Its initial attempt failed downloading the Android NDK before app checks; the
verified retry is linked in the verification JSON. Core full-device campaign,
accounts and online-service evidence from 0.5.1/0.5.2 remains below and in the
[versioned full functional report](s21-052-acceptance.md).

```sh
bash tools/s21-demo.sh open
bash tools/s21-demo.sh install
```

---

# Previous full functional checkpoint — 9 December 2026

Delivered **0.5.2+20**, source `b39db58`, branch `feat/campaign-score-backend`.
Signed APK: `deliverables/a02/Forest-Sokoban-0.5.2.apk` (60,486,913 bytes).
SHA-256: `d1357e8eb4bb9955b9b448dbdd08fa72022e48ea55f4fc45b327c069cd4b6d7c`.
[Build manifest](s21-052-build.json) · [Physical report](s21-052-acceptance.md).

Final source CI passed **140 Flutter tests**, analysis, formatting, Deno checks
and an Android build. Signed release built in 89.8 seconds and installed on S21+.
Physical all 12 boards,5/4/3 stars, chapter unlocks, ending replay/recovery, real
email link/sign-in, account isolation, Daily offline/reconnect/exact-time retry,
verified phone/API Challenge draw and final-APK audio/navigation checks passed.

Testing fixed restored Daily zero time, first-guest win reset and stale ending
accessibility label. Original account and exact 3-step L01/00:04 save are restored.
Phone is on original-account Home with Continue; network and audio settings restored.
Second verified account retains its own 12 stars and unfinished 1-step L02.
Actual midnight/OTP-expiry waits, full accessibility/performance sampling and
optional Archive refinements remain outside this completed functional walkthrough.

```sh
bash tools/s21-demo.sh open
bash tools/s21-demo.sh install
```

APK runs independently of the laptop. Campaign is offline; online services use
hosted Supabase and require Internet. Campaign progress is isolated locally by
account; cross-device campaign synchronization is excluded.
Use only the [single demo guide](demo-runbook.md) for the walkthrough and commands.

---

# Previous checkpoint — 9 December 2026 (initial account/Daily candidate)

Candidate **0.5.0+18** adds confirmed Logout, per-account local campaign snapshots
and hosted Daily Challenge with server-verified date-specific scores.
**138 Flutter tests passed**, analysis clean; Deno 120-date generation test and
Edge type-check passed. Migration and daily Edge function deployed.

Signed APK: `deliverables/a02/Forest-Sokoban-0.5.0.apk` (60,486,913 bytes).
Build completed in 96.2 seconds from clean tracked source `2de634e`; v2 signature
and compatibility with the previous release certificate verified.
SHA-256: `1a4c3c60bdec73755a42e711c8b60c6aab287bb9c47a920f19c1c15cc62fbf0d`.
[Build manifest](account-daily-build.json).

See [feature contract](account-daily.md), [hosted verification](daily-hosted-verification.json)
and the [single demo guide](demo-runbook.md#10-account-switching-and-daily-challenge--050).
Campaign cloud synchronization is still excluded. New S21+ testing is pending;
the phone was not detected over USB during preparation. Preserve existing saves.

```sh
bash tools/s21-demo.sh install
bash tools/s21-demo.sh open
```

The release manifest and SHA256SUMS identify the latest packaged APK. Build with
`bash tools/s21-demo.sh build` after edits; do not run tests and builds concurrently.

---

# Previous checkpoint — 3 December 2026

Candidate: **0.4.13+17**. Source fix: `7e43efa`, branch
`feat/campaign-score-backend`. **130 host tests passed**, analysis clean.

## Current delivery

- APK: `deliverables/a02/Forest-Sokoban-0.4.13.apk`.
- Size: 59,404,241 bytes.
- SHA-256: `1b56736eb57a8017b12ae61843810722e475c019702812c1c356caa3a80c5493`.
- Exact committed source built from an isolated Git archive with no ignored
  signing files or previous app output, in 113.0 seconds. SDK caches were reused.
- The clean-export release was re-signed using the existing private project key;
  signature v2 and certificate compatibility verified. [Build](submission-build.json)
- Signed update installed on S21+. Same-process offline/reconnect Refresh passed,
  linked Profile and Heartwood Passage were retained, and network settings restored.
  [Physical result](s21-auth-recovery.json)

## Start here

```sh
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh open
```

Use `bash tools/s21-demo.sh install` for the packaged update and
`bash tools/s21-demo.sh build` after source edits. Do not build/test concurrently.
[All commands](demo-commands.md) · [Six-minute demo](demo-runbook.md) ·
[Oral defence](oral-defence.md)

## Implemented and observed

Twelve offline boards, square centered swipe gameplay, chapter unlock/stars,
seven story scenes, three BGM tracks, fourteen SFX and independent persisted audio
settings. MVVM/ChangeNotifier, pure Dart rules and atomic SQLite save/progress/outbox.
Hosted Supabase Auth/RPC/RLS and Edge replay verification are deployed.

Gmail linking and sign-in preserved the original user and data on S21+. Campaign
controls/Undo/Restart/process recovery passed. An offline 19-step L03 completion
survived restart and uploaded one receipt; subsequent Refresh did not duplicate it.
A fresh 0.4.13 S21+ Challenge completed against the laptop API participant: two
verified steps each, pending → draw, duplicate retry and saved review passed.
[Repeat live](one-phone-challenge-demo.md).
Leaderboard 0.4.12 layout, picker and Menu were reviewed on the physical phone.

Version 0.4.13 bounds actual Auth connections and retains explicit Retry through
an older failed upload. Real GoTrue SDK fixtures recovered an expired session in
the same client without changing owner. [Fix/evidence](auth-recovery.md)

## Acceptance and limits

[54-row matrix](acceptance-matrix.csv) · [Test report](test-report.md) ·
[Manual scenarios](manual-tests.csv). All 27 Must have implementation paths;
full acceptance is not claimed. Source and handoff were pushed to
`origin/feat/campaign-score-backend`. The first remote CI run failed during
obsolete SDK tools installation; the corrected workflow passed at d2f1fb3.
[Remote CI evidence](remote-ci.md) Four core manual scenarios passed on S21+;
email/rankings/Challenge have additional partial physical evidence. A second
Android client, full useful-Home/move/audio timing, production TalkBack, real OTP
expiry/account switch, whole-campaign fresh install and ending remain incomplete.
Archive thumbnails/chapter filtering are an incomplete Should refinement.

Team: Trần Hải Đăng (2352254), Võ Hoàng Sơn (2353057). Names are confirmed; actual
contributions/review must still be entered by the members. AI assistance is
recorded in [the team declaration](contributions-and-ai.md). No PR review or
independent authorship is fabricated.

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
