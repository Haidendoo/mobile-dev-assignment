# Forest Sokoban — A02 Project Progress

**9 December 2026 update — 0.5.3:** implemented Logout and per-account local campaign
snapshots (save, stars, chapter unlocks and story), plus original daily puzzles and
server-verified date-specific rankings. Final source CI passed 140 host tests. S21+ all 12 boards, chapter unlocks,
ending, two-account isolation, Daily offline/retry, Challenge and audio passed.
Original account/save restored. Campaign cloud sync remains excluded.
[Physical report and limits](docs/a02/s21-052-acceptance.md).
Pause actions were redesigned for clarity in0.5.3. [UI change](docs/a02/pause-menu.md).
[Current feature contract](docs/a02/account-daily.md) · [Demo guide](docs/a02/demo-runbook.md#10-account-switching-and-daily-challenge--050)


**Baseline:** updated A01 report in `rp/A1_Mobile_dev.zip`, v1.1-r1.
**Platform:** Android 10+, landscape, Flutter/Dart.
**Language:** English. **Team:** two members; Trần Hải Đăng (2352254), Võ Hoàng Sơn (2353057).
**Schedule:** four relative weeks; actual mid-term/final dates not supplied.
**Last updated:** 9 December 2026 (Asia/Bangkok).
**Development environment:** WSL Ubuntu + VS Code, using the existing Linux toolchain.
**Demo device:** Samsung Galaxy S21+ (confirmed by the user on 16 November 2026).
See [the WSL guide](docs/a02/wsl-development.md).

The physical S21+ connected over USB on 2 December. The initial 0.4.4 release reached Home offline and the user completed L02 offline. The user reported display, touch-area and click-sound issues. The latest layout decision restores square cells: center the largest complete map beneath a compact top toolbar, with swipes accepted on the background outside the map. Release 0.4.8 implements this layout and retains the in-place victory overlay; later physical layout checks are recorded with the 0.4.12 leaderboard update. [Device record and test sequence](docs/a02/s21-acceptance.md)

Latest shutdown checkpoint and resume instructions are in [checkpoint.md](docs/a02/checkpoint.md).

## Current status

The offline campaign is playable across all 12 levels. Version 0.5.3 connects to the supplied hosted Supabase project. Online scores, rankings and a two-user server-verified Challenge passed real HTTPS checks. The app preserves local saves and chapter progress. **More → Profile** supports linking and six-digit sign-in on the local Mailpit stack; Hosted Gmail delivery, same-ID linking, OTP sign-in and linked-session restoration passed on the S21+. [Hosted setup and evidence](docs/a02/hosted-supabase.md)

**All 27 Must requirements now have at least one implementation path.** The five challenge requirements have local HTTP, client, widget and Android emulator coverage, plus a hosted HTTP walkthrough. The local APK walkthrough includes a verifier timeout followed by a successful retry and a restored verified draw. Full acceptance on the S21+, remaining email negative cases, startup performance and submission evidence remain pending. [Challenge implementation and verification](docs/a02/challenges.md)

**Online follow-up — 2 December:** S21+ Wi-Fi was enabled and the hosted leaderboard displayed the device account's L01 best (2 steps / 2.423 s). Version 0.4.10 persists paged My Rooms for offline reopening, blocks stale account responses and bounds leaderboard loading while uploads continue. [Online recovery and evidence](docs/a02/online-hardening.md)

**Challenge follow-up:** 0.4.10 adds fresh room outcomes on result review, read-only closed attempts and the approved shared square-map controls. All 118 host tests and four local deadline/cleanup checks passed. The S21+ completed a verified draw against a hosted HTTP partner and restored its saved result after process restart. [Challenge device follow-up](docs/a02/challenge-acceptance.md)

**Single-device acceptance:** floor/wall/single- and double-crate controls, Undo, Restart and nonzero-history process recovery passed on the S21+. Twenty process-cold Activity starts measured median 252 ms / p95 304 ms; full useful-Home timing remains open. The clean committed-source release build also passed. The second-device test remains deferred; hosted Gmail linking and sign-in also passed. [Evidence and scope](docs/a02/single-device-acceptance.md)

**Demo candidate — 3 December:** 0.4.11+15 is installed on S21+ and all 124 host
tests passed. Nine remaining outside-map swipes completed the saved L03 offline
at 19 steps. The queued score survived restart and uploaded after reopening the
app online; all eight old receipts were preserved. Two more Refresh operations kept the
same nine receipt IDs. A clean archive of source commit 7fb2b7b built successfully
and its signature verified. Same-process private Auth
recovery after long offline use remains a known limitation with an online-restart
workaround. [Demo runbook](docs/a02/demo-runbook.md) ·
[Offline acceptance](docs/a02/offline-score-acceptance.md)

**Leaderboard polish:** 0.4.12+16 is installed on S21+ with a compact action
header, personal-best card and aligned ranking columns using existing forest
assets. All 126 host tests passed, including 20-row scrolling at two landscape
sizes with 1.3x text. Release assembly passed with two Gradle workers and bounded
memory. [Presentation and evidence](docs/a02/leaderboard-ui.md)

**Final verification:** 0.4.13 adds bounded Auth transport and services Retry
following an older failed request. All 130 host tests and analysis passed. The
exact source commit 7e43efa built from a clean archive in 113.0 seconds. The
54-row [acceptance matrix](docs/a02/acceptance-matrix.csv) and
[test report](docs/a02/test-report.md) separate implementation from actual
acceptance. Signed APK update passed and retained Heartwood Passage. The final physical
same-process reconnect check passed, with linked Profile and the existing save
retained; network settings were restored.

**Live one-phone Challenge:** on 0.4.13, S21+ created/solved L01 and a separate
API guest joined/submitted through the hosted Edge verifier. Both counted two
steps; pending changed to draw. Repeated API submission returned duplicate and
saved-result review passed. The new CLI helper makes this repeatable without a
second phone. [Demo guide](docs/a02/one-phone-challenge-demo.md)

**Next milestone:** rehearse the [demo route](docs/a02/demo-runbook.md), confirm
actual member contributions/AI review and finish remaining NFR/manual cases.
Physical first-install whole-campaign, full useful-Home/move/audio timing,
TalkBack, remaining OTP negatives and two-Android-client Challenge tests remain
partial/pending. They are not converted to PASS by the host-test count.

| Area | Status |
|---|---|
| Flutter toolchain | WSL Linux Flutter 3.50.0 / Dart 3.14.0, JDK 21 and Android SDK configured; VS Code uses the Linux SDK |
| Android project | Generated, Android 10+ minimum, landscape, Gradle wrapper and dependency lockfile included |
| Canonical content | All 12 updated boards/versions and reference solutions bundled |
| Pure Dart rules | Movement, single-crate push, collision, Undo cost, history validation, completion freeze |
| Architecture | Flutter views use ChangeNotifier view models. Puzzle rules run in Dart, campaign and ranking caches use SQLite, and the score gateway calls Supabase Auth and PostgreSQL RPCs |
| Campaign UI | Active screens use the supplied Figma designs; Play/Continue, full More, map/chapters, swipe gameplay with three themes, animated pushes/altar feedback, dialogs and result UI. Locked chapters list missing prerequisite levels with direct play links; completed level cards show a gold star. Ranking screens have Menu exits; UI and Android Back share parent routes |
| Local persistence | Save/resume, personal best pairs, atomic completion and pending score outbox |
| Automated checks | 130 host tests passed. The separate Flutter-to-Supabase test verified invalid-code handling, same-ID linking, account switching and receipt ownership with Mailpit. See [verification](docs/a02/local-scores.md). Device acceptance pending |
| Android build | Release signing supports a private project keystore. See the [release guide](docs/a02/android-release.md) for the APK and verification scope. |
| Windows setup/runtime | User reported successful x86_64 APK build and game launch on Android API 37 emulator on 15 November; full manual acceptance remains pending |
| Research/Figma | Updated report/mockups used as references; viewer/runtime and user-study evidence not revalidated |
| Story and ending | Seven bundled English scenes; intro, Next/Skip, Archive replay, persisted cursor and pending ending recovery implemented. Visual and S21+ acceptance pending |
| Music/SFX/settings | Three looping chapter tracks, 14 effects and independent saved switches/volumes. Physical listening and timing tests pending. |
| Supabase/Auth/OTP | Hosted project linked and migrated; guest Auth enabled with approved six-digit OTP settings. Local Profile flows passed with Mailpit. Hosted Gmail linking and OTP sign-in passed on S21+ with unchanged Auth ID and owned records; restart/private API reads passed; full Keystore and alternate-account acceptance pending |
| Rankings/challenges | Campaign submission, top-20 ranking, public level activity, private personal best and server-verified Challenges passed real hosted HTTP checks. See [hosted backend](docs/a02/hosted-supabase.md) |
| Release/device acceptance | Local debug APK completed a real two-user Challenge with timeout/retry and saved-result recovery on API 37. Signed hosted 0.4.13 release includes immersive display, the largest centered square-cell map below the toolbar, in-place results and button SFX; emulator update preserved the campaign and scores. Physical S21+ acceptance and startup performance targets pending |

## Week 1 — Foundation

- [x] Record the updated baseline and preserve historical A01 artifacts.
- [x] Create the Flutter Android project with dependency lockfile.
- [x] Implement all twelve canonical boards and pure puzzle rules.
- [x] Implement serialized intents, active timer, pause and save restoration.
- [x] Implement SQLite completion/progress/outbox transaction.
- [x] Implement Home, level selection, Guide and gameplay foundation.
- [x] Replace active foundation UI with the supplied Figma designs and swipe controls; preserve canonical maps and saved progress.
- [x] Add core/database/widget tests and CI workflow source.
- [x] Supply a Windows Flutter installation/check script and setup guide.
- [x] Configure WSL + VS Code SDK paths, terminal environment, analysis/test/build and emulator tasks.
- [x] Build a signed debug arm64 APK and repeat the build from a clean source copy in WSL.
- [x] Verify remote CI: corrected SDK setup passed at d2f1fb3. [Run evidence](docs/a02/remote-ci.md)
- [x] Verify WSL build → Windows emulator installation and activity launch without Android Studio.
- [ ] Complete emulator manual acceptance and physical-device validation.
- [x] Create the local Supabase environment and verify same-ID linking and sign-in using local OTP email.
- [x] Deploy the database RPCs and verifier to the supplied hosted project and verify scores and a two-user Challenge.
- [x] Configure Gmail SMTP and apply/read back the Magic Link and Change Email OTP templates.
- [x] Verify real-inbox receipt, same-ID linking and hosted OTP sign-in on S21+. [Evidence](docs/a02/hosted-email-acceptance.md)
- [ ] Team review of foundation artwork, architecture and baseline changes.

## Week 2 — Campaign completion and online scores

- [x] Bundle seven English chapter/story scenes and implement Next/Skip/Replay and ending recovery.
- [x] Bundle the three supplied tracks and fourteen effects. Asset rights confirmation is pending.
- [x] Persist independent toggles and volumes, and test audio routing on the host.
- [ ] Measure lifecycle latency and listen to the mix on the physical S21+.
- [x] Implement on-demand guest Auth and the secure session storage adapter for score publication.
- [x] Connect Profile to email linking and OTP sign-in, including invalid or expired codes and account-switch handling.
- [x] Implement score RPCs/RLS and owner-bound publication of pending results.
- [x] Implement leaderboard loading/empty/error/offline/cache states.
- [ ] Deliver preliminary APK and collect mid-term feedback.

## Week 3 — Verified asynchronous challenges

- [x] Implement create/join/list/status/cancel room RPCs.
- [x] Implement shared Dart/TypeScript rule fixtures and server trace replay.
- [x] Implement server-only atomic finalizer, deadlines and receipts.
- [x] Implement account-scoped challenge attempts, outbox/cache and recovery.
- [x] Bind Challenge Hub, forms, room status, saved puzzles and verification results to real repositories.
- [ ] Complete physical-device error-state, accessibility and current-Figma visual review.
- [x] Test two-user HTTP/client flows, authorization, join concurrency and retries locally.
- [x] Verify concurrent duplicate create/submit, simultaneous player finalization and three Join/Cancel races on hosted Supabase.
- [x] Verify local Join/finalizer lock-boundary expiry and accepted receipt recovery with isolated fixtures. [Deadline evidence](docs/a02/challenge-deadlines.md)
- [ ] Complete hosted lock-boundary stress and the two-device walkthrough.
- [ ] Finish four Should refinements or document reviewed deferrals and fallbacks.

## Week 4 — Acceptance and handoff

- [ ] Execute all Must/Should acceptance cases and 21 NFR checks.
- [ ] Use the Samsung Galaxy S21+ demo device for release performance samples; record its actual Android version, build and device details before measuring.
- [ ] Complete two-size layout, enlarged text, TalkBack and permission review.
- [x] Build the final source from an isolated Git archive with locked dependencies and verify release/signing compatibility. [Clean-build evidence](docs/a02/submission-build.json)
- [x] Package the final signed demo APK/checksum from exact clean-source build.
- [ ] Complete the final fresh-install physical walkthrough on an isolated installation.
- [ ] Complete manual results, traceability, asset sources, contribution and AI declarations.
- [x] Prepare English demo route, commands, defence notes and team/AI declaration.
- [ ] Both members rehearse and confirm actual contributions/review.

## Change and evidence policy

Use short feature branches and incremental commits/PRs reviewed by the other member.
No commits or PRs have been fabricated by this implementation session. Record actual
team identities, reviews and contributions as they occur. Design changes are tracked
in `docs/a02/change-log.csv`; the supplied entries await team review.

`docs/a02/manual-tests.csv` lists device/manual scenarios with honest pending status.
Host tests do not prove Android runtime, physical-device performance, production
accessibility, Figma usability, or deployed backend behavior. The README build/run
gate must pass before submission; failure caps A02 at 40/100.

The original `docs/`, `data/levels.json`, `prototype/`, and `deliverables/` A01 package
remain historical. Do not rerun its generator to overwrite A02 contract/content.
