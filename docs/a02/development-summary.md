# A02 development summary — 3 December 2026

**Latest delivery — 9 December 2026: 0.5.2+20.** Account isolation/Logout and
server-verified Daily are implemented. Full S21+ functional walkthrough completed,
with all 12 campaign boards, chapter unlocks/stars, ending recovery, two email
identities, offline Daily→verified day ranking, Challenge draw and audio checks.
Three defects found in testing are corrected; final source CI passed 140 tests.
Original account/save restored. [Physical report](s21-052-acceptance.md) ·
[APK/build manifest](s21-052-build.json) · [Demo guide](demo-runbook.md).
Earlier sections below retain their original version-specific status.


Current candidate: **0.4.13+17**. Auth transport and explicit queued Retry are
hardened; all 130 host tests and analysis passed. Exact committed source built
from a clean archive. [Current checkpoint](checkpoint.md),
[acceptance/test report](test-report.md), [demo commands](demo-commands.md) and
[team/AI declaration](contributions-and-ai.md) contain the final handoff status.
The following sections retain historical observations with their original versions.

The user confirmed the emulator listening test on 2 December. Menu music was
already active in Android but the emulator had been launched with `-no-audio`.
Restarting with host audio enabled resolved the reported silence; saved audio
preferences were preserved. At that audio checkpoint the app remained 0.4.4+8 and its APK was unchanged.
[Current checkpoint and remaining work](checkpoint.md)

[Shutdown checkpoint and next-session instructions](checkpoint.md) record the earlier 0.4.0 state before the Android startup and Challenge work below.

## Leaderboard presentation

Version 0.4.12 replaces the oversized empty-state layout with a compact header,
level/personal-best card and aligned rank/player/steps/time columns. The existing
Dusk forest art and app palette are retained; first place has a gold accent.
Analysis and all 126 host tests passed. The signed update built in 99.3 seconds
with bounded Gradle memory and installed on S21+ without clearing data.
[Layout and verification](leaderboard-ui.md)

## Timer-save input follow-up

Version 0.4.11 keeps active swipes alive during timer-only saves and applies a
waiting move after the save, with Pause and storage-error guards retained.
Analysis and all 124 host tests passed. The signed update installed on S21+
without clearing data. The preserved ten-step L03 attempt completed offline in
19 steps after all nine remaining swipes outside the map were accepted.
Restart reopened Home and cached rankings; no new server receipt was present
while disconnected. After an online app restart, publication added one L03/v1 receipt (19 steps /
355744 ms); same-process private Auth recovery remains a limitation.
[Regression details](checkpoint-input.md)

## Hosted SMTP follow-up

The user received and verified real Gmail codes for linking and sign-in on the
S21+. The same Auth ID retained all eight original campaign receipts, the existing
room and its verified result. A new server sign-in event and restored linked
session were confirmed. Private best/room APIs and saved Challenge review still
worked after restart. Resend cooldown and local short-code rejection passed.
[Detailed acceptance and remaining scope](hosted-email-acceptance.md)

## Challenge result and deadline follow-up

Version 0.4.10 adds Refresh result using the current room snapshot while retaining
the accepted receipt. It restores cached final outcomes, makes closed unfinished
attempts read-only and shares the approved centered square-map controls. All 118
host tests and four local deadline/cleanup checks passed.
[Physical walkthrough and remaining scope](challenge-acceptance.md)

## Online recovery follow-up

Version 0.4.9 adds durable per-account My Rooms pages, guards delayed session/room
responses across account changes and bounds ranking waits while score publication
continues. Analysis and 113 host tests passed. On S21+, Wi-Fi enabled real hosted
publication and L01 personal best displayed 2 steps / 2.423 seconds.
[Detailed scope and remaining checks](online-hardening.md)

## Physical-device UX follow-up

The S21+ release reached Home offline and the user completed campaign levels
without network access. Physical feedback identified letterboxing, a small map
and inconsistent button sounds. Immersive display and shared SFX are implemented.
The latest user decision rejects horizontal stretching and restores square cells.
Version 0.4.8 centers the largest complete map below a compact top toolbar, with
movement swipes accepted on both side margins outside the map. Victory results
remain above the completed board with an animated reveal; story progression
waits for the result action. Analysis and 106 host tests pass.
[Device evidence and remaining acceptance](s21-acceptance.md)

## Navigation and UX corrections

Version 0.4.4 gives leaderboard states and the ranking picker a visible Menu
exit, unifies UI and Android Back routing, pauses gameplay before leaving,
and ignores late ranking/Challenge navigation after exit. A missing-room view
has an exit, and the Create Challenge level selector fits long names. Prototype
controls without implemented destinations are hidden. Analysis and all 92 host
tests passed. [Mapping review and regression scope](navigation-audit.md)

## Hosted connection

Version 0.4.3 builds against the supplied hosted Supabase project. Three migrations
and the replay verifier are deployed. Real HTTPS checks passed guest Auth, score
submission and duplicate recovery, rankings and personal-best isolation, room
operations and a two-user verified draw. Temporary test identities and records
were removed. The emulator update preserved the campaign save, completed levels
and existing score rows. The signed release contains only the public app key and
endpoint; database credentials and CLI tokens remain outside Git and the APK.
Hosted email templates are blocked by the provider's Free-tier entitlement until
custom SMTP is configured. [Configuration, verification and build commands](hosted-supabase.md)

## Chapter progress visibility

Version 0.4.2 adds gold stars to completed level cards and lists every missing prerequisite on locked chapters. Available prerequisites link directly to their levels through the existing save-replacement confirmation. The list scrolls on smaller displays. Both indicators use the persisted campaign level/version keys; Challenge results remain separate.

All 80 host tests passed, including missing-level navigation, unlocking after the last prerequisite, star placement and scrolling at 1.3x text. The API 37 emulator update preserved the campaign save and best scores exactly. Its five completed Chapter 1 levels showed stars and Chapter 2 opened normally. Seven score receipts from this install were independently matched to the local Supabase database. Hosted configuration and physical S21+ acceptance remain pending. AI assisted with this change and its tests and documentation.

## Android startup and Challenge verification

Version 0.4.1 renders Flutter while orientation is acknowledged. Native audio is created lazily on a HandlerThread and music is prepared asynchronously. Closing an audio engine clears its player reference before releasing it. Paused campaign and challenge checkpoints now return before toggling busy state or notifying the UI.

All 77 host tests passed, including a pending-orientation first-frame regression and two idle-checkpoint regressions. A configured Android debug build created a real room, recovered it after an APK update, solved L01, retained its pending result during a verifier timeout and retried to a verified draw. The second participant used a real local Auth session and the Edge Function. Exactly two two-step server receipts were recorded. The verified result reopened after process restart. Android diagnostics showed one foreground music player, no active music player in the background, and one after returning.

Debug cold activity launches recorded 11.098, 9.327 and 8.737 seconds. The tested launches reached Home. Release performance acceptance remains pending on the physical S21+. [Detailed evidence](android-release.md#startup-and-challenge-verification--1-december-2026)

## Verified asynchronous challenges

Version 0.4.0 adds create/join/status/list/cancel RPCs and the submit-challenge Edge Function. Flutter has live room forms, owner-scoped cached rooms, separately saved puzzle attempts and duplicate-safe trace submission. The server replays canonical boards and computes outcomes from verified steps. Local HTTP, TypeScript and production Flutter client checks passed. [Setup and verification](challenges.md)

## Story and ending

Version 0.3.0 bundles seven English scenes based on the A01 draft. Next and Skip persist the current line and handled scenes independently of campaign scores. Chapter intros appear once, Archive permits unlocked replays, and completed chapter outros lead to the ending after all twelve levels are complete. Pending story is derived from committed progress, including recovery after app termination. All 69 host tests pass, including a UI walkthrough from an out-of-order final L10 completion through outro and ending. Emulator checks verified Archive playback, Next, recovery of line 2 after APK update and restart, and Skip returning to Archive. The latest cold activity start measured 11.011 seconds; startup performance remains open.

The live Figma connection returned an access error. Story playback composes the existing chapter backgrounds and FigmaDialog, and the Archive extends its cached Figma scene. The viewer and additional Archive rows need visual review against the current file when access returns. Ending reuses the third chapter's artwork and OST.

## Audio and level activity

Three chapter loops and fourteen gameplay/menu effects ship inside the APK. Settings persists independent music/effects toggles and levels. Leaderboards display public activity counts and the current player's own uploaded best through two additional read-only RPCs. All 63 Flutter tests passed. The transactional SQL assertions and the Supabase HTTP/OTP suite passed locally. [Android release guide](android-release.md)

## Campaign score integration

The score milestone is implemented on `feat/campaign-score-backend` in `3d2fa3e` (Supabase) and `f49f62f` (Flutter). Configured builds can publish campaign scores and read live or cached rankings. The local HTTP tests verified duplicate-safe submission and recovery of the same guest ID after email linking. Profile now invokes both OTP flows through the Flutter Supabase client and restores an interrupted verification step. [Setup and verification](local-scores.md)

## Earlier UI and environment work

- Preserve the updated A01 report and clearly labeled hypothetical research scenarios as the implementation baseline.
- Configure WSL + VS Code development, portable workspace tasks, and build/install helpers for the existing Windows emulator. Machine-specific settings, SDKs, caches and signing keys remain ignored.
- Replace the active foundation interface with the supplied Figma designs: fresh/saved Home, More, World Map, chapters, gameplay themes, guide, dialogs and results. Bundle SVGs and licensed fonts for offline use.
- Bind unlocks, personal bests, counters and saved games to real local data. Keep the twelve canonical maps, MVVM, pure puzzle rules and SQLite transactions.
- Add smooth player/crate movement, push settling/dust, altar glow, animated Undo and a brief victory presentation delay. Honor reduced motion and preserve immediate score persistence/timer freeze.
- Include regression tests, rendered previews, asset provenance/audit, build checksums and AI assistance declarations.

## Verification

- **Audio release 0.2.0.** Signed universal APK installed on a separate API 37 emulator. Fresh offline L01 completed in two steps. Audio toggles persisted after process restart, and Android diagnostics confirmed background music stops and resumes. The first emulator boot remained loading, while subsequent fresh-data launches passed. S21+ reliability, listening and performance checks are pending. [Release evidence](android-release.md)


- **Profile OTP build.** Flutter analysis and 60 host tests passed. A separate local integration test used real Supabase and Mailpit to reject an invalid code, restore verification metadata, link the original ID, switch accounts, recover the old score receipt and keep another account's queued score pending. The test used simulated platform storage. The debug APK built successfully. The Windows emulator disconnected during installation. [Profile and score verification](local-scores.md)

- **Score build at `f49f62f`.** Flutter analysis passed, all 59 default host tests passed, and a separate Flutter integration test published a saved result to local Supabase and restored the guest session using simulated platform storage. SQL and HTTP/OTP checks passed. The ARM64/x86_64 debug APK was built. Emulator and S21+ checks for this APK are pending. [Score build and test evidence](local-scores.md)
- **Earlier UI build at `c79fbe1`.** All 53 host tests passed. This APK was installed and launched on the API 37 emulator. [Push animation verification](push-motion.md) · [UI build evidence](push-build.json)

The APK is generated under `app/build/app/outputs/flutter-apk/` and is not committed. Follow [the application README](../../app/README.md) or [the WSL guide](wsl-development.md) to reproduce the build.

## Remaining A02 work

Hosted Gmail delivery, OTP templates, linking and sign-in passed on S21+; remaining negative email/account cases are documented separately. Challenge deadline-race stress testing and two-device acceptance remain pending. Physical Samsung Galaxy S21+ acceptance, release performance, full manual acceptance and remote CI verification remain pending.

These commits consolidate actual local work; they do not represent completed participant research, a final A02 submission or separate team-member contributions. Review [project progress](../../project-step.md) for the remaining milestones.
