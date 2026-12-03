# Android release and grading walkthrough

Forest Sokoban 0.4.12 (build 16) targets Android 10 and later. The current candidate
uses the deployed hosted Supabase project. From the repository root in WSL:

```sh
source tools/env-wsl.sh
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/supabase.hosted.json
```

The universal APK is `app/build/app/outputs/flutter-apk/app-release.apk` relative to the repository root. Run the release command with package resolution enabled so Flutter regenerates the production plugin registry after tests. A fresh checkout without a private keystore uses local development signing for testing.

## Demo candidate — 4 December 2026

The signed 0.4.12+16 delivery copy is
`deliverables/a02/Forest-Sokoban-0.4.12.apk`, 59,405,197 bytes. Its SHA-256 is
`789d33c2c5dd73004d0a1154d537f9daa09efa6a047fe1d0058b0ded550baccb`.
The v2 signature verified. Analysis and all 126 host tests passed. Release
assembly passed with a 2 GB Gradle heap and two workers in 99.3 seconds.
[Leaderboard layout and checks](leaderboard-ui.md)

The earlier source commit 7fb2b7b (0.4.11) built from an isolated archive with
the development-signer fallback. A new isolated export of 0.4.12 has not been
built. [Historical clean-source check](clean-build-0411.json)

Use [the six-minute demo route](demo-runbook.md). Physical offline completion
survived restart and uploaded one 19-step L03 receipt after restarting online.
If private data remains unavailable immediately after reconnect, reopen online
and Refresh. [Evidence and known limits](offline-score-acceptance.md)

## Signing the submission

The development workspace already contains an ignored submission key. Back up `app/android/submission.jks` and `app/android/key.properties` privately. Future updates of the submitted app require the same signer. The APK is the only file the teacher needs to install.

For a new signing identity on another machine, run this **once**, from `app/android`, using a new filename if a key already exists:

```sh
keytool -genkeypair -keystore submission.jks -storetype PKCS12 -alias forest -keyalg RSA -keysize 3072 -validity 10000
```

Create the ignored `app/android/key.properties` with the values below and the password selected at the prompt. With PKCS12 use the same password for both entries.

```properties
storeFile=submission.jks
keyAlias=forest
storePassword=<private password>
keyPassword=<private password>
```

## Offline and hosted builds

The campaign works on a fresh phone in airplane mode. Open Play, choose The Awakening and start First Steps. Swipe right twice to finish. Under More → Settings, mute just music, adjust the effects level, close and reopen the app, and verify the mix survived. Press Home during gameplay and check that music and effects stop. Physical listening and latency measurements belong in the S21+ manual results.

For a grading APK with live rankings, score retry and email OTP, apply the repository migrations to a reachable Supabase project, enable anonymous auth, and configure email delivery and its OTP templates as described in the [backend guide](local-scores.md). Build with the HTTPS project URL and its **public** publishable key:

```sh
flutter build apk --release --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_PUBLISHABLE_KEY
```

The current candidate uses `config/supabase.hosted.json`; its migrations and verifier
are deployed. Gmail SMTP delivery, same-ID linking and OTP sign-in passed on S21+.
[Email acceptance and remaining cases](hosted-email-acceptance.md). The emulator's
loopback URL works only in the local debug setup. Publish a new result, then open
More → Leaderboard to compare the public top twenty, level participation and your
own uploaded best. Existing local-backend scores are separate. To build an
offline-only APK, omit the Dart defines. [Hosted setup and verification](hosted-supabase.md)

## Verify and install

From the repository root with the WSL environment loaded:

```sh
apk=app/build/app/outputs/flutter-apk/app-release.apk
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs "$apk"
sha256sum "$apk"
adb install -r "$apk"
```

On a phone with a debug-signed copy, Android can return `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. Use a fresh test phone or preserve the existing install until its local saves can be discarded intentionally.

## Audio source and implementation

The two project-supplied archives under `sound_sfx/` are the source of the three Ogg tracks and fourteen WAV effects in Android's raw resources. The preview MP3 is excluded. The archives contain no license statement; the team should confirm redistribution rights before distributing the APK beyond course review. Music uses one looping MediaPlayer. SoundPool limits overlapping effects to four. Music volume defaults to 70% and effects to 100%. Settings live in SQLite. The campaign emits movement sounds after local persistence succeeds. The Android activity stops playback on pause independently of the Flutter lifecycle callback.

AI assistance was used for audio integration, API and client changes, tests and release documentation. Team review, listening tests and physical device measurements are pending.

## Verification on 29 November 2026

The universal release was installed on a separate API 37 x86_64 emulator named ForestReview with its own data directory. The following checks passed with the device in airplane mode.

- Startup after clearing this test app's data reaches Home.
- Choosing The Awakening and L01, then swiping right twice, reaches Level clear with two steps.
- Independent Music and Sound effects toggles update their labels and persist after force-stop and restart.
- Android playback diagnostics report an active music player in the foreground and no active music player after pressing Home. Returning to the game restarts its theme.
- Replay creates a fresh saved attempt. Force-stop and restart shows Continue on Home. Continue restores the attempt with zero steps and a paused timer.

The initial cold run on the first emulator boot remained on the loading view. Subsequent startup checks, including clearing the test app's data, passed. This observation needs a repeat on the S21+ before accepting startup reliability. The later cold activity launch took 4.413 seconds according to `am start -W`. This exceeds the proposed three-second target for that emulator run. Physical-device performance measurements are pending.

All 63 Flutter tests pass and analysis reports no issues. PostgreSQL transactional checks cover caller isolation, missing auth, counts, duplicates and version separation. The local HTTP suite checks both new RPCs and the existing score/OTP paths. Actual speaker output and acoustic balance have yet to be checked on the Samsung S21+.

Hosted Supabase configuration, email delivery, two-device challenge acceptance and deadline-race stress testing remain pending for the complete A02 submission.

The 29 November APK was 59,190,933 bytes. Its SHA-256 was `9ded8085e80f6515fe4fad4cce9e7628a8aa443f50a284cdb965032283f1a471`. Signature verification passed with the private project signer.

The final rebuilt APK was installed as an update and force-started successfully. Home showed the saved First Steps attempt through Continue. This cold activity launch took 5.431 seconds on the emulator.


## Story release 0.3.0

From Home choose Play → The Awakening to open the intro. Next advances one persisted line and Skip completes the scene, then opens chapter selection. Re-entering the chapter opens its cards directly. World Map → Story Archive replays available scenes and shows the locked ending until all twelve boards are complete.

Chapter outros and the ending are derived from committed completion data. Completing the last required board offers its pending outro and then ending. Killing the app between scenes keeps the ending pending. Replay uses a separate persisted cursor and preserves the campaign save, best scores and score outbox.

All 69 host tests pass. The tests include SQLite cursor recovery, failed writes, overlapping input, locked scenes, and a UI walkthrough completing L10 last before stepping through outro and ending. The viewer uses existing FigmaDialog and chapter artwork because the current Figma MCP connection rejected file access. Current-file visual review and S21+ acceptance are pending. The English script translates and adapts Appendix A.2 of the accepted specification. Ending uses the chapter 3 art and OST.

The 0.3.0 APK was installed on the API 37 emulator while airplane mode remained enabled. World Map → Story Archive → The Awakening · Intro showed the bundled first line with Next and Skip. Next reached line 2. Updating to the final APK and force-starting restored line 2; Skip returned to Archive with the ending locked. The rendered viewer was inspected for text and action visibility. All referenced chapter and Archive assets were checked for non-empty local files.

This update's cold activity launch took 11.011 seconds on the emulator, so startup performance remains an open issue against NFR-01. Physical S21+ timing and a clean-device startup reliability check remain required.


## Challenge release 0.4.0

The default signed release preserves offline campaign, story and audio. A second x86_64 debug APK was built with the public local Supabase configuration to exercise online room operations. Keep the local stack and `tools/local-functions.sh` running for that debug build. [Challenge setup and test evidence](challenges.md)

The user confirmed on 29 November that hosted Supabase will be connected later. Local verification remains the current scope. Teacher-ready online delivery requires the hosted configuration and a new build.

All 74 host tests pass. The explicit production client test creates and joins a real local room with two Auth identities, submits through Edge and receives a draw. Local HTTP checks additionally cover race, expiry, replay, permissions and pagination. The private signing key continues to reside outside Git.


## Startup and Challenge verification — 1 December 2026

The 0.4.1 update moves audio setup and commands to a dedicated HandlerThread and uses asynchronous MediaPlayer preparation. The Android manifest supplies the launch orientation while Flutter renders without waiting for the platform acknowledgement. Two idle-checkpoint guards prevent paused screens from briefly toggling their controls every second.

All 77 host tests passed. The configured debug APK reached Home on three recorded cold starts, created a room through the actual SDK, recovered its room and puzzle after an update, solved L01 and displayed a verified draw. A deliberate local verifier pause caused a timeout, after which Retry recovered verification. Exactly two two-step receipts were present on the server. The app restored the verified result after process restart. [Challenge walkthrough and screenshot](challenges.md#android-verification--1-december-2026)

Android playback diagnostics showed one foreground music player, zero after pressing Home and one after returning. The emulator used disabled host audio, so listening quality remains a physical-device check. Sampled debug cold activity launch times were 11.098, 9.327 and 8.737 seconds. These samples exceed the three-second target and use debug mode. Physical release-mode timing and full startup reliability acceptance remain pending.

The final rebuilt local debug APK also reached Home. On its first post-update launch, Android System UI displayed an ANR dialog. Selecting Wait allowed the app to continue. Emulator startup reliability therefore remains an acceptance item. This system-level interruption is recorded separately from the successful in-app Challenge, persistence and timeout/retry checks.

Recreating the activity in the final binary reached Home and left exactly one ForestAudio thread. Android playback diagnostics showed the restarted music player using GAME/MUSIC audio attributes. This checks the final audio-worker teardown and recreation path.

## Chapter progress release 0.4.2 — 1 December 2026

Locked chapters show the exact missing campaign levels and the completed prerequisite count. Available levels open through the existing save-replacement confirmation. The list has a visible scrollbar, and unavailable prerequisites remain disabled until their chapter opens. Each completed level card has a gold star in its top-right corner and an accessible Completed label. Both indicators use the current level/version's persisted campaign progress.

Analysis passed and all 80 host tests passed. New widget checks cover direct navigation to the last missing level, chapter unlock after winning it, star placement and tapping, and scrolling nine prerequisites at 640×360 with 1.3x text. Configured x86_64 debug and signed universal release APKs built successfully.

The debug APK was installed as an update on the existing API 37 emulator. Database comparisons before and after installation confirmed that the campaign save and best scores were unchanged. All five Chapter 1 cards displayed stars; Chapter 2 opened; Chapter 3 listed L06–L09, including the last row after scrolling. The seven synced score receipts from this installation were independently matched in local Supabase. Campaign saves and unlock progress remain in SQLite; hosted Supabase is not configured.

[Completed level cards](chapter-completion-emulator.png) · [Missing prerequisites](chapter-prerequisites-emulator.png)

The 0.4.2 signed release APK was 59,207,457 bytes. Its SHA-256 was `8c66e52d8d49b2bc6ce35c73ea9d3ae41993bd23c3353861063b0b3e43f4d42e`. APK Signature Scheme v2 verification passed with one signer. The emulator walkthrough used the local-backend debug build. Physical S21+ acceptance and release performance remain pending. AI assisted with implementation, tests and documentation; the change is recorded as A02-016.

## Hosted release 0.4.3 — 1 December 2026

The supplied online project now hosts all three migrations and `submit-challenge`.
Real public-key HTTP checks passed anonymous Auth, campaign submission and duplicate
recovery, rankings, activity, personal-best isolation, room operations and two
server-verified solutions producing a draw. Temporary verification identities and
their test data were removed. [Hosted evidence and remaining email setup](hosted-supabase.md)

The configured x86_64 debug APK was installed as an update on the existing
emulator. SQLite comparisons verified that the saved campaign, completed levels
and owner-bound score rows were unchanged. Auth sessions are scoped to the new
endpoint. The signed universal release includes the hosted HTTPS URL and public
publishable key. Checks found neither the supplied database password nor the CLI
access token inside the APK.

The updated emulator app fetched the hosted L01 leaderboard and cached its empty
response after fixture cleanup. It showed No scores yet with zero players and
finishes. [Hosted leaderboard on the emulator](hosted-leaderboard-emulator.png)

The 0.4.3 signed release was 59,272,993 bytes. SHA-256:
`a7604740c18bd89f0a2cdfb26d1d6690b19dbd6bb9765bf14fa0a11dcf7644ca`.
APK Signature Scheme v2 verification passed. The canonical output remains
`app/build/app/outputs/flutter-apk/app-release.apk`. S21+ acceptance, hosted email
delivery and physical release performance remain pending.


## Navigation release 0.4.4 — 1 December 2026

Leaderboard and picker have visible Menu exits in all states. UI and Android
Back follow the same hierarchy; gameplay Back pauses before leaving. Ranking
loads are invalidated after exit. Challenge restore cannot navigate into its
puzzle after leaving the room. Missing room data has an exit and long puzzle
names fit the Create dropdown. Unimplemented prototype menu/guide links are
hidden. [Detailed UX findings and screen mapping](navigation-audit.md)

Analysis passed and all 92 host tests passed. The configured debug and universal
hosted release APKs built. The 0.4.4 signed release was 59,076,429 bytes; SHA-256
is `b0c5daad0937e079df5878615be79c32a64cd1312d420a02e81997ab8a008ea7`.
APK Signature Scheme v2 verification passed. Hosted email and physical S21+
acceptance remain pending.

The debug update preserved the saved campaign, progress and score rows exactly.
The emulator passed both ranking Menu exits and the picker → leaderboard → More
Android Back path. Screenshots and verification scope are in the navigation audit.


## S21+ UX release 0.4.6 — 2 December 2026

Physical feedback prompted immersive Android presentation, background artwork
extending to the viewport edges and consistent button SFX, including saved Home,
Material controls, dialogs and Resume while gameplay audio is paused. The menu
click sample was normalized without clipping. Saved audio settings remain honored.

The user's clarification required enlarging the rendered map itself. Campaign
now uses the available landscape height for its square-cell board, with steps,
time, goals and fixed 48 dp controls in a compact right column. Existing chapter
art and live sprites are retained. The first 0.4.5 change only expanded the swipe
surface; 0.4.6 also changes the actual board layout. [Physical-device record](s21-acceptance.md)

Analysis passed and all 102 host tests passed. Six layout cases check actual grid
height above 80% of the viewport, square cells and non-overlapping controls for
L01/L06/L10 at 640×360 and 853×384 with 1.3x text. Other new checks cover scenery
swipes, single move dispatch, disabled/paused controls, and click mute/volume and
foreground behavior.

The signed universal hosted APK is 59,289,709 bytes, SHA-256
`7c6f9dc3c9d11d6b622d60b5f5e0739f2e76b3b444e2244379dce8fe21da3cf2`.
Signature verification passed. It was installed on the S21+ as an update without
uninstalling or clearing data. Physical map/touch/listening retest is in progress;
host tests are not substituted for that acceptance.

Immersive bars use the Android window insets controller with transient system
navigation available by edge swipe. See [Android immersive-mode guidance](https://developer.android.com/develop/ui/views/layout/immersive).


## Full-width stage and completion flow 0.4.7 — 2 December 2026

The user explicitly selected a complete map stretched horizontally, with controls
and level information above it. The side rail from 0.4.6 was not accepted. The
current stage has a top toolbar and a map filling the width below it. Cell
positions and floor/wall tiles use independent horizontal and vertical dimensions;
player, crate and goal sprites keep their original aspect ratios. No camera or
cropped rows are introduced. Gameplay rules, board versions and saves are unchanged.

The board now remains mounted when winning. After the final push settles for
300 ms, a result card fades and scales in over that same completed board for
200 ms. Reduced motion skips the delay and reveal animation. Timer and score are
committed/frozen immediately as before. Result actions are unavailable during the
reveal. The score-publication row reserves a fixed height to avoid shifting the
card when upload status changes. Chapter outro/ending waits for the player's
result action instead of replacing Level clear automatically.

Analysis and 104 host tests passed. Coverage checks full grid width, every row
remaining visible, top controls, sprite proportions, in-place result geometry,
replay, reduced-motion behavior, stable card size across publication updates and
explicit progression to outro/ending. Physical S21+ review remains in progress.


## Centered square-cell stage 0.4.8 — 2 December 2026

The user rejected the horizontally stretched map. The final candidate restores
square cells and centers the complete board below a compact 56 dp toolbar.
The grid uses the largest cell size fitting both available dimensions, with
8 dp outer spacing. No rows or columns are cropped. Swipes across both empty
side margins and the board dispatch one move; toolbar gestures and paused or
completed gameplay do not move the player. The existing chapter art, sprites,
immersive display, button feedback and in-place Level clear reveal are retained.

Analysis passed and all 106 host tests passed. Eight geometry cases cover
L01/L06/L08/L10 at 640×360 and 853×384 with 1.3x text, checking equal cell sides,
center alignment, maximum fitting size, sprite proportions and control bounds.
The gesture test explicitly starts outside the map on both sides and verifies
that toolbar swipes and paused swipes leave the board unchanged. Physical
acceptance remains distinct from these automated checks.


The signed universal hosted 0.4.8 APK is 59,306,093 bytes. SHA-256:
`21b8259928dadd0959f98de26f926735635821ae1d4df4402f7b9455176d1fcb`.
APK Signature Scheme v2 verification passed. The previous release sections are
historical; use the current candidate for the next physical acceptance run.


## Online recovery release 0.4.9 — 2 December 2026

My Rooms now saves the loaded list and pages per owner, including rooms that
have never been opened. Individual room snapshots remain separate and update
their list summaries. Offline fallback removes the live pagination cursor.
Account changes invalidate pending session initialization, room selection and
create/join/cancel callbacks; an old operation cannot clear the busy state of a
new account's request. Server errors now explain the next useful player action.

Public rankings wait at most one second for pending publication before reading
the server independently. The main read shares a ten-second budget including
that grace period; timeout returns to the version-specific cache. Optional
activity/personal-best reads also have bounded waits. Uploads continue with their
original owner and submission IDs. Refresh fetches scores published afterward.

Analysis and all 113 host tests passed. The signed universal hosted APK is
59,306,097 bytes. SHA-256:
`d21acf2787e82d4c997ba4b7d29b94c63e8ad8e6ee769f7090df158be4434c94`.
APK Signature Scheme v2 verification passed. [Online evidence](online-hardening.md)


## Challenge result release 0.4.10 — 2 December 2026

The result view can refresh the latest room outcome without mutating or resending
its accepted receipt. Back/Review paths preserve the result, closed unfinished
attempts are read-only, and Challenge uses the approved campaign square-map stage
with top controls and external swipes. Analysis and all 118 host tests passed.
Four additional loopback row-lock/deadline/cleanup checks passed.

The signed universal hosted APK is 59,388,017 bytes. SHA-256:
`d45d9e2306ba263beb9e8517d8533fc96e99e6c83fb8a871d72888a9696198e3`.
APK Signature Scheme v2 verification passed.
[Challenge acceptance record](challenge-acceptance.md)
