# Forest Sokoban — A02 Project Progress

**Baseline:** updated A01 report in `rp/A1_Mobile_dev.zip`, v1.1-r1.
**Platform:** Android 10+, landscape, Flutter/Dart.
**Language:** English. **Team:** two members; names not yet supplied.
**Schedule:** four relative weeks; actual mid-term/final dates not supplied.
**Last updated:** 1 December 2026 (Asia/Bangkok).
**Development environment:** WSL Ubuntu + VS Code, using the existing Linux toolchain.
**Demo device:** Samsung Galaxy S21+ (confirmed by the user on 16 November 2026).
See [the WSL guide](docs/a02/wsl-development.md).

Latest shutdown checkpoint and resume instructions are in [checkpoint.md](docs/a02/checkpoint.md).

## Current status

The offline campaign is playable across all 12 levels. Version 0.4.4 connects to the supplied hosted Supabase project. Online scores, rankings and a two-user server-verified Challenge passed real HTTPS checks. The app preserves local saves and chapter progress. **More → Profile** supports linking and six-digit sign-in on the local Mailpit stack; hosted email delivery and custom OTP templates still require SMTP. [Hosted setup and evidence](docs/a02/hosted-supabase.md)

**All 27 Must requirements now have at least one implementation path.** The five challenge requirements have local HTTP, client, widget and Android emulator coverage, plus a hosted HTTP walkthrough. The local APK walkthrough includes a verifier timeout followed by a successful retry and a restored verified draw. Full acceptance on the S21+, hosted email, startup performance and submission evidence remain pending. [Challenge implementation and verification](docs/a02/challenges.md)

**Next milestone:** validate the hosted build and measure startup, Profile, scores and two-user challenges on the Samsung Galaxy S21+. Add custom SMTP and accept hosted OTP delivery. The device walkthrough should also cover an offline win followed by a retry. The manual checklist currently has **0 of 15 scenarios fully accepted on the physical demo device**. [Manual test checklist](docs/a02/manual-tests.csv)

| Area | Status |
|---|---|
| Flutter toolchain | WSL Linux Flutter 3.50.0 / Dart 3.14.0, JDK 21 and Android SDK configured; VS Code uses the Linux SDK |
| Android project | Generated, Android 10+ minimum, landscape, Gradle wrapper and dependency lockfile included |
| Canonical content | All 12 updated boards/versions and reference solutions bundled |
| Pure Dart rules | Movement, single-crate push, collision, Undo cost, history validation, completion freeze |
| Architecture | Flutter views use ChangeNotifier view models. Puzzle rules run in Dart, campaign and ranking caches use SQLite, and the score gateway calls Supabase Auth and PostgreSQL RPCs |
| Campaign UI | Active screens use the supplied Figma designs; Play/Continue, full More, map/chapters, swipe gameplay with three themes, animated pushes/altar feedback, dialogs and result UI. Locked chapters list missing prerequisite levels with direct play links; completed level cards show a gold star. Ranking screens have Menu exits; UI and Android Back share parent routes |
| Local persistence | Save/resume, personal best pairs, atomic completion and pending score outbox |
| Automated checks | 92 host tests passed. The separate Flutter-to-Supabase test verified invalid-code handling, same-ID linking, account switching and receipt ownership with Mailpit. See [verification](docs/a02/local-scores.md). Device acceptance pending |
| Android build | Release signing supports a private project keystore. See the [release guide](docs/a02/android-release.md) for the APK and verification scope. |
| Windows setup/runtime | User reported successful x86_64 APK build and game launch on Android API 37 emulator on 15 November; full manual acceptance remains pending |
| Research/Figma | Updated report/mockups used as references; viewer/runtime and user-study evidence not revalidated |
| Story and ending | Seven bundled English scenes; intro, Next/Skip, Archive replay, persisted cursor and pending ending recovery implemented. Visual and S21+ acceptance pending |
| Music/SFX/settings | Three looping chapter tracks, 14 effects and independent saved switches/volumes. Physical listening and timing tests pending. |
| Supabase/Auth/OTP | Hosted project linked and migrated; guest Auth enabled with approved six-digit OTP settings. Local Profile flows passed with Mailpit. Hosted templates and email delivery require custom SMTP; Android Keystore acceptance on the S21+ is pending |
| Rankings/challenges | Campaign submission, top-20 ranking, public level activity, private personal best and server-verified Challenges passed real hosted HTTP checks. See [hosted backend](docs/a02/hosted-supabase.md) |
| Release/device acceptance | Local debug APK completed a real two-user Challenge with timeout/retry and saved-result recovery on API 37. Signed hosted 0.4.4 release includes navigation fixes; emulator update preserved the campaign and scores. Physical S21+ acceptance and startup performance targets pending |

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
- [ ] Verify CI on the remote repository (workflow has not been run remotely).
- [x] Verify WSL build → Windows emulator installation and activity launch without Android Studio.
- [ ] Complete emulator manual acceptance and physical-device validation.
- [x] Create the local Supabase environment and verify same-ID linking and sign-in using local OTP email.
- [x] Deploy the database RPCs and verifier to the supplied hosted project and verify scores and a two-user Challenge.
- [ ] Configure custom SMTP and verify real hosted email delivery.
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
- [ ] Stress-test deadline races and clock skew, and execute the two-device walkthrough.
- [ ] Finish four Should refinements or document reviewed deferrals and fallbacks.

## Week 4 — Acceptance and handoff

- [ ] Execute all Must/Should acceptance cases and 21 NFR checks.
- [ ] Use the Samsung Galaxy S21+ demo device for release performance samples; record its actual Android version, build and device details before measuring.
- [ ] Complete two-size layout, enlarged text, TalkBack and permission review.
- [ ] Produce final signed release APK/checksum and perform clean-checkout build/run.
- [ ] Complete manual results, traceability, asset sources, contribution and AI declarations.
- [ ] Rehearse offline campaign, story/audio, score retry, OTP and verified challenge demo.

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
