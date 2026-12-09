# Forest Sokoban — Complete Demo Guide

**Updated:** 9 December 2026 · **App:** 0.5.3+21 · **Device:** Samsung Galaxy S21+

**Team:** Trần Hải Đăng — 2352254; Võ Hoàng Sơn — 2353057.

Everything needed to launch, present and explain the demo is in this file.
Use the installed signed app and the existing hosted Supabase backend.

## 1. Quick start and preparation

Open a **WSL terminal in VS Code**. All helper commands below run from the
repository root, `/home/haiden/bku/mobile`, not from `app/`.

```bash
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh devices
bash tools/s21-demo.sh open
```

`open` launches the installed game without rebuilding or clearing data. It may
return to the current screen. If the verified Challenge result is open, return
through **Back to room → My Rooms → Back → Back → Back** to reach Home.

Before presenting:

1. Charge S21+, unlock it, keep USB connected and accept Allow USB debugging if asked.
2. Enable Do Not Disturb and Wi-Fi. Close personal email and notifications.
3. Open More → Leaderboard → Refresh; confirm a ranking and personal best load.
   Return through Menu → Back to Home.
4. In More → Settings, keep music low and effects audible. Return with Back → Back.
5. Keep this Markdown file and a WSL terminal side by side. No Android Studio,
   Docker, dependency installation or new build is needed for the presentation.
6. The current campaign save is **Heartwood Passage**. Use Continue to preserve
   it. Starting a different campaign level can replace this unfinished save after
   confirmation; Challenge uses a separate save and does not replace it.

## 2. Run, install and build

### Open the already installed app

```bash
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh open
```

### Install the packaged signed APK and open it

```bash
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh install
```

The helper reads `deliverables/a02/release.json`, installs with `adb install -r`
and opens the app. It does not uninstall or clear storage.

APK: `deliverables/a02/Forest-Sokoban-0.5.3.apk`.
Checksum: `deliverables/a02/SHA256SUMS`.

### After editing source: build, package and install

```bash
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh build
bash tools/s21-demo.sh install
```

Build uses the existing WSL SDKs, public hosted config and two-worker Gradle
limit. Packaging verifies version/signature and writes the APK, checksum and
release manifest. Keep the private signing files for compatible updates.
Run one heavy job at a time; do not rebuild immediately before presenting.

### Optional quality checks, run sequentially

```bash
cd /home/haiden/bku/mobile
source tools/env-wsl.sh
cd app
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=1
```

### Generic Flutter run on a device visible to Linux ADB

```bash
source tools/env-wsl.sh
cd app
flutter devices
flutter run --release -d DEVICE_ID --dart-define-from-file=config/supabase.hosted.json
```

Replace DEVICE_ID with an actual listed Android ID. This workstation reaches
S21+ through Windows ADB, so use `s21-demo.sh` if Linux `flutter devices` does not
list it. Do not install a debug-signed APK over the signed demo installation.

## 3. Suggested speaking roles

These are rehearsal roles, not claims about who authored the code.

| Member | Presentation role |
|---|---|
| Trần Hải Đăng | Introduce the game; show campaign controls, save/Continue, story/audio and UI; explain MVVM and local persistence. |
| Võ Hoàng Sơn | Show rankings/Profile and operate the laptop Challenge opponent; explain Auth/RLS, outbox/idempotency and server replay. |
| Both | Explain actual contributions, AI assistance, tests and remaining limitations. |

Confirm actual implementation/review contributions separately before submission.

## 4. Main presentation — approximately 6 minutes

| Time | Phone actions | Explain |
|---|---|---|
| 0:00–0:30 | Start at Home | “Forest Sokoban is an offline-friendly puzzle game. Players push Light Seeds onto restoration altars across twelve levels and three chapters.” |
| 0:30–1:30 | Continue → Resume; make one visibly legal move, then Undo | Four directions, one tile per move, one-crate pushing, no pulling. Undo restores the board and costs one step; elapsed time does not rewind. Swipes also work outside the map. |
| 1:30–2:00 | Pause → Home → Continue | The board/history persist, restoration is paused, and paused/background time is excluded. Use the saved Heartwood Passage attempt rather than replacing it. |
| 2:00–2:40 | From paused gameplay: Home → More → Settings; adjust Music and Effects independently; Back to More | Three music themes and fourteen effects, independent persisted toggles/volumes, lifecycle stop/resume. |
| 2:40–3:25 | More → Leaderboard → Refresh → Choose level → L03 | Real hosted ranking, level/version separation, personal best, fewest steps first, then time. Menu returns to More. |
| 3:25–4:00 | More → Profile | Show Email verified / Linked account. Explain same-ID linking and six-digit OTP. Avoid requesting a fresh email unless asked. Back returns to More. |
| 4:00–5:10 | More → Challenge → My Rooms → completed L01 → Review saved attempt | Show Verified · draw. Both participants used two steps; the server replayed their actions. The opponent was a separate laptop API identity. |
| 5:10–6:00 | Explain architecture/tests while keeping the result visible | View → ChangeNotifier ViewModel → rules/repositories → SQLite or Supabase. Show the test summary and disclose incomplete acceptance. |

To leave the Challenge result: **Back to room → My Rooms → Back → Back → Back**.

If you deliberately want a new campaign L01 instead of preserving Heartwood
Passage, choose Play → The Awakening → First Steps and handle the save-replacement
confirmation intentionally. Its solution is right twice. Right → Undo → right →
right demonstrates a four-step win; Undo does not erase the saved personal best.

## 5. Live Challenge — one phone and one laptop

Allow one or two extra minutes, replacing the saved-result section above.
S21+ is one player; a separate anonymous API identity on the laptop is the other.
This uses the real backend and Edge verifier. It is not a two-Android-UI test.

### A. Create and join

1. Phone: More → Challenge → Create room. Keep **L01 · First Steps** and create it.
2. Read the eight-character invite code on the phone.
3. Laptop, from the repository root:

```bash
python3 tools/challenge-demo.py join
```

Enter the code when prompted. Alternatively, run
`python3 tools/challenge-demo.py join PHONE_CODE`, replacing PHONE_CODE with the
new room's real code. Wait for `room_status: active`.

### B. Submit the phone solution first

4. Phone: **Refresh → Open puzzle → Resume**.
5. Swipe **right twice** to solve L01.
6. Tap **Verify result**. Expect **Verified · pending**.

Say: “The server accepted the phone's legal solution. The room is still waiting
for the opponent's verified result.”

### C. Submit the laptop solution and show the result

7. Only after the phone shows pending, run:

```bash
python3 tools/challenge-demo.py finish
```

The helper sends the canonical actions to the real Edge verifier, which derives
two verified steps. Expect `accepted`, `room_status: completed`, `outcome: draw`.

8. Phone: **Refresh result**. Expect **Verified · draw**.
9. **Back to room → Review saved attempt** demonstrates saved-result recovery.
   Tap Refresh result again if you want the latest server snapshot displayed.

Say: “Both participants solved the same version in two steps, so the result is a
draw. The server verifies Challenge actions; campaign rankings are labelled casual.”

### D. Optional duplicate-safe retry

```bash
python3 tools/challenge-demo.py finish
python3 tools/challenge-demo.py status
```

The second finish must return **duplicate**, preserving the accepted steps.
The helper saves the original submission UUID/payload before sending. It uses
only public app configuration; private guest credentials stay in ignored
`.toolchains/supabase/demo-opponent.json`. Do not share/delete that file to retry.
A new room can be joined later using the same API guest.

This exact live sequence passed on 0.4.13: phone-created L01, API join, phone
pending, two-step draw, duplicate retry and saved review. No campaign save was replaced.

## 6. Optional demonstrations if the teacher asks

### Offline campaign and queued scores

Use Continue to show the saved board without network, then Pause/Home/Continue.
A completed offline campaign result remains pending until online publication.
After restoring Internet, open rankings and Refresh. Keep pending visible if a
request fails; do not claim synced before a server ACK. The recorded L03 test
completed at 19 steps and uploaded exactly one receipt after restart.

### Auth reconnect

Version 0.4.13 closes stalled Auth requests and retains an explicit Retry through
an older failed request. The physical private-best Refresh recovered after a
network disconnect in the same process; Profile and the campaign save remained.
An expired-session case was tested using a controlled GoTrue SDK fixture.
Phone token expiry was not forced during the physical check.

### Email OTP

More → Profile → Sign in requests an email code. Use the latest six-digit code;
Resend has a cooldown. Email linking/sign-in were already verified with Gmail
and retained the original user ID and records. A live OTP depends on inbox
access/network, so keep this optional. Do not switch accounts during the main demo.

### Story

From Home: More → Chapters → Story Archive. Open an available scene and show
Next/Skip/Replay. Dialogue is bundled and works offline. Locked scenes explain
progress requirements. Do not claim the optional Archive thumbnails/filter are complete.

## 7. Failure handling during the demo

| Situation | Action |
|---|---|
| Phone not detected / unauthorized | Unlock it, accept USB debugging and retry `bash tools/s21-demo.sh devices`. Keep USB connected. |
| More than one device | Set `FOREST_DEVICE_ID` to the desired ID printed by devices. |
| Windows ADB path differs | Set `FOREST_ADB` to the existing adb.exe path. `FOREST_ADB_PORT` defaults to 5067. No SDK reinstallation is needed. |
| `flutter devices` does not list S21+ | Use `bash tools/s21-demo.sh open` or `install`; those use Windows ADB. |
| Install reports incompatible signer | Keep the existing install; use the same private signer. Do not uninstall or clear data. |
| Venue Internet fails | Show campaign, Undo, Pause/Continue, audio and Story offline. Show cached rankings and the already verified Challenge result. New join/verification requires Internet. |
| Ranking/private service unavailable | Tap Refresh after reconnect and let Auth retry finish. Keep offline/pending status honest; use saved evidence if the service stays unavailable. |
| Challenge still pending | Confirm laptop join/finish completed; tap Refresh result. There is no polling. |
| API request times out | Retry the same helper command with its saved state; the UUID/payload remain fixed. |

## 8. Oral defence — short answers

**Preparation order:** learn Q4–Q10, Q15, Q19, Q22–Q30 and Q35–Q42 first.
Answer in 20–40 seconds, then open the relevant code or demonstrate the behavior.
These are project-specific answers; each member must understand and confirm them.

### A. Product, scope and technology

**Q1. What problem does your application solve?**

“Forest Sokoban provides short puzzle sessions that work without Internet. The
player restores the forest by pushing every Light Seed onto a target. Progress
is saved locally; optional online services add rankings and verified challenges.”

**Q2. What is the accepted scope, and how does it relate to A01?**

“Our implementation follows the updated A01 v1.1-r1 report: twelve levels, three
chapters, story/audio, persistent gameplay, rankings, email identity and
asynchronous challenges. It contains 27 Must requirements, four Should
refinements and two excluded Could features. The older five-level A01 files are
historical, so they are not our current implementation baseline.”

**Q3. Which features need Internet? Does login restore campaign progress?**

“Campaign, story, audio, settings and save/Continue work locally. Creating or
joining rooms, verifying Challenge results, sending scores, refreshing rankings
and email OTP need Internet. Daily needs Internet to download a new date and publish results; a downloaded daily puzzle can be played offline before the submission deadline. Email restores online identity and ownership;
campaign cloud synchronization is excluded, so it does not restore local progress
on another phone. On the same installation, campaign progress, chapter unlocks, story and Continue are now isolated by Auth identity and restored when signing back in. A previously downloaded Challenge can be played offline, but
its new result still needs timely server acceptance.”

**Q4. What is the technology stack?**

“Flutter/Dart implements the Android UI and game logic. SQLite stores local
state, and OS-backed secure storage holds the Auth session. Supabase supplies
Auth, PostgreSQL and RPCs with access controls. A TypeScript/Deno Edge Function
replays Challenge actions. Native Android audio is controlled through a platform
adapter. We develop in WSL/VS Code and demonstrate on Samsung S21+.”

**Q5. Why Flutter, and why no dedicated game engine?**

“The game has small fixed tile boards, simple animations and conventional menu
screens. Flutter widgets can render these directly, and pure Dart rules are easy
to test. This keeps the technology manageable for a two-person course project.”

### B. Architecture and design patterns

**Q6. Explain MVVM in your project.**

“The View renders state and forwards actions. A ChangeNotifier ViewModel manages
presentation state, coordinates game rules and repositories, and notifies the
View when state changes. Repositories own persistence or remote access. Puzzle
rules have no dependency on widgets or the database.”

**Q7. Which design patterns are actually used?**

“MVVM structures presentation. ChangeNotifier provides Observer-style updates.
Repository separates data access, and constructor injection supplies dependencies.
Undo uses immutable board snapshots, similar to Memento. A durable outbox holds
pending remote writes. We do not claim a full Command hierarchy or another
pattern just because the app has buttons.”

**Q8. What belongs in a ViewModel instead of a View?**

“The ViewModel coordinates state such as paused, busy, solved, elapsed time,
feedback and pending publication. The View handles layout, rendering, navigation
presentation and gestures. SQLite and network operations are reached through
repositories/services rather than being embedded in widget rendering.”

**Q9. Why use ChangeNotifier and constructor injection?**

“ChangeNotifier is sufficient for this small state model and fits the planned
architecture. Constructor injection lets tests replace persistence and network
services with controlled implementations. We can exercise storage failures,
delayed responses and account changes without depending on a live phone.”

**Q10. Trace one swipe from the finger to the saved board.**

“GameSwipeSurface converts the gesture into a direction. The ViewModel checks
whether input is allowed and calls the pure rules. For a valid action it waits
for local persistence, then exposes the acknowledged attempt and notifies the
View. The View animates the new state. A blocked action keeps the board and
step count unchanged and provides feedback.”

**Q11. Why keep immutable board state and snapshots for Undo?**

“Each acknowledged action produces a new attempt and history state. Undo restores
the previous board snapshot. This makes transitions predictable and prevents
widgets from mutating an object that is also being used as saved history.”

**Q12. What happens if a user taps repeatedly while saving?**

“State-changing writes use an exclusive operation guard. A timer-only checkpoint
is handled separately: it keeps an active swipe alive and lets a waiting action
continue after the checkpoint. Pause and storage-error conditions are checked
again before that action can change the acknowledged board.”

Code for this group: `app/lib/ui/game_swipe_surface.dart`,
`app/lib/viewmodels/campaign_view_model.dart`, `app/lib/domain/puzzle.dart`, and
`app/lib/data/campaign_repository.dart`.

### C. Rules, local data and lifecycle

**Q13. Explain movement, pushing, blocked input and Undo scoring.**

“A valid direction moves one tile. One crate can be pushed only if the tile behind
it is free; pulling and pushing two crates are disallowed. A valid move adds one
step, blocked input adds none, and a successful Undo adds one step while restoring
the board. Undo does not rewind elapsed time.”

**Q14. Can a player get stuck? How do you know every level is solvable?**

“Sokoban allows deadlocks, so Undo and confirmed Restart are available. The app
does not include an automatic deadlock detector or solver assistant. The bundled
maps have canonical solutions, which automated tests replay. We claim a known
valid solution, not that every reference solution is globally optimal.”

**Q15. Why SQLite, and what exactly is atomic at completion?**

“SQLite gives us durable offline state and transactions. Completion updates the
best score if appropriate, records progress, inserts the pending score and removes
the unfinished save in one transaction. A partial write must not show a completed
level without its associated progress/outbox state.”

**Q16. What happens if a local write fails or the process is killed?**

“The UI retains the last acknowledged board if persistence fails and provides a
recovery path. A stored unfinished attempt includes board, history, steps, elapsed
time and level/version. Reopening restores it paused. Campaign and Challenge
attempts use separate namespaces. Save/restore behavior has host tests and selected
physical process-recovery evidence; the full fault matrix remains partial.”

**Q17. How do chapter unlocks work?**

“Chapter 2 requires completion of L01–L05. Chapter 3 requires L01–L09. Completion
is read from persisted progress for the correct level/version. Locked chapters
show missing levels, and completed cards have a star. Reading or replaying story
does not mark a puzzle completed.”

**Q18. How are time and audio handled when the app goes to the background?**

“Active time uses a monotonic clock. Pause/background stops active gameplay time
and input; restoring a save starts paused. Music and effects obey lifecycle stop
behavior, with independent persisted settings. Server Challenge deadlines continue
regardless of whether the phone is paused. Exact physical audio-stop latency
still needs the planned timing measurements.”

Code: `app/lib/data/campaign_repository.dart`, `app/lib/ui/locked_chapter.dart`,
`app/lib/viewmodels/campaign_view_model.dart`, and
`app/lib/viewmodels/audio_view_model.dart`.

### D. APIs, synchronization and security

**Q19. Explain the durable outbox and the lost-response case.**

“A completion is stored with a fixed submission UUID and payload. The publisher
binds it to the authenticated owner before sending. If the server accepts it but
the response is lost, Retry sends the same UUID and payload. The server returns
the original receipt as duplicate; local state becomes synced only after a valid
ACK. A different payload under the same ID is a conflict.”

**Q20. Which APIs did you implement, and what does the backend do?**

“Auth handles anonymous identity, linking and OTP. PostgreSQL RPCs expose the game
data operations below. The Edge endpoint verifies a Challenge trace before the
privileged finalizer can commit it.”

| Interface | Purpose |
|---|---|
| `submit_score` | Idempotent campaign result submission |
| `get_leaderboard` | Top twenty best-per-user results for a level/version |
| `get_level_stats` | Participation and finish counts |
| `get_my_level_best` | Authenticated player's online best |
| `create_challenge`, `join_challenge` | Create a room and join by invite code |
| `get_challenge_status`, `list_my_challenges` | Read a permitted room or discover the user's rooms |
| `cancel_challenge` | Cancel an eligible waiting room |
| `submit-challenge` Edge Function | Authenticate, validate and replay actions; finalize the verified submission |

**Q21. How are rankings ordered and cached?**

“The server chooses each user's best result for the selected level/version and
orders by fewer steps, shorter elapsed time, then deterministic receipt time/ID
tie-breaks. The client caches rankings by level/version with a generated timestamp.
Loading/empty/error/offline states are explicit, and request guards prevent a
late response for another selected level from replacing the current screen.”

**Q22. Does email linking create a new player?**

“Successful guest-to-email linking keeps the same Auth user ID and the same score
and room ownership. We tested real Gmail linking and subsequent sign-in on S21+.
An existing-email conflict is not automatically merged. Actual expiry and
physical different-account cases still have acceptance gaps.”

**Q23. Where are tokens and keys stored? Is the publishable key a secret?**

“The session uses the OS-backed secure-storage adapter; it is not intentionally
stored in the campaign SQLite database or logs. The publishable key is included
in app configuration so the client can reach the service. Authorization depends
on the user's JWT and server permissions. Database passwords, service-role keys
and the signing key are kept outside the app's public configuration.”

**Q24. What are RLS and SECURITY DEFINER doing here?**

“RLS and private schemas restrict direct data access. Public-facing RPCs validate
the authenticated actor and permitted operation. Some functions run with elevated
database privileges, so they need explicit ownership checks, a controlled search
path and carefully restricted execution grants. The app cannot call the privileged
Challenge finalizer as an ordinary client.”

**Q25. What was the reconnect bug, and why is Future.timeout alone insufficient?**

“An Auth request could remain pending below the shared token-refresh future after
network loss. Timing out a caller does not necessarily terminate that underlying
request. Our transport bounds both response headers and the body and closes the
request client on timeout. The next request uses a fresh connection. GoTrue still
owns token rotation/retry behavior; we do not solve a transient failure by clearing
the session or creating another identity.”

**Q26. Is every Auth operation guaranteed to finish in ten seconds?**

“No. Ten seconds bounds one actual HTTP request. The SDK can retry transient
failures within its own backoff window. The UI has separate deadlines for ranking
loads, and the durable queue remains pending until a valid ACK. We distinguish a
request timeout from the entire SDK retry window.”

**Q27. What prevents queued data being uploaded under a different account?**

“The outbox entry is bound to an owner, and each submission session pins its
identity/token. The publisher selects only unbound entries or entries for that
owner. Account-change and stale-response guards prevent a later account from
receiving another user's room/cache or sending an already bound queue.”

Code: `app/lib/data/score_publisher.dart`, `app/lib/data/supabase_scores.dart`,
`app/lib/data/deadline_http_client.dart`, `app/lib/data/leaderboard_repository.dart`,
and `supabase/migrations/`.

### E. Challenge behavior and the one-phone demonstration

**Q28. Is Challenge real-time multiplayer? Why does Refresh exist?**

“It is asynchronous: participants solve the same fixed puzzle independently.
We do not stream moves or use a real-time game session. Create/join/read/submit
are explicit requests. Refresh retrieves the latest outcome, keeping the scope
small and avoiding polling/background traffic.”

**Q29. How does server replay prevent trusting a submitted step count?**

“The Edge Function verifies the JWT, validates request structure/size and actions,
loads the canonical level/version and replays the trace. It derives steps and
checks that the final board is solved. A server-only database function commits
an accepted receipt atomically. The submitted trace is the input to verification;
a client-provided claim of winning is not sufficient.”

**Q30. Can campaign rankings also be cheated?**

“Campaign results are client-reported metrics and intentionally labelled Casual /
Unverified. Basic validation and idempotency do not prove that a player performed
the moves. Challenge has stronger validation through canonical action replay.
Even valid replay proves a legal solution, not that a human solved it unaided.”

**Q31. How do you decide Challenge win, loss, draw and expiry?**

“Fewer server-verified steps wins. Equal verified steps produce a draw; elapsed
time is not the Challenge tie-break. On expiry, one accepted result can win over
a missing result; no accepted results produce no winner. Room lifecycle status
and the viewer-relative outcome are separate fields.”

**Q32. What happens if two people join at the same time, or join races Cancel?**

“The transaction locks the room and rechecks its state and deadline. Only one
opponent slot can be committed. Join and Cancel cannot both commit incompatible
states. Local transaction tests and hosted concurrency checks cover these races;
full two-phone and hosted deadline-lock stress coverage is not claimed.”

**Q33. Can changing the phone clock or playing offline extend the deadline?**

“No. The server uses its own time. A room has a 24-hour join window; after a valid
join, the play deadline is set on the server. A new late submission is rejected
even if the phone shows a local win. A retry of a previously accepted identical
receipt can recover that receipt after the deadline.”

**Q34. Why did you use an API opponent with only one phone? Is the result fake?**

“We use two real Auth identities against the deployed backend. S21+ creates and
solves the room; the laptop guest joins and sends canonical legal actions through
the same Edge verifier. We observed pending → draw, two verified steps each and
a duplicate response on Retry. The helper automates a player for demonstration;
it does not insert a winner directly. This proves integration, not the second
Android UI experience.”

Code: `supabase/functions/submit-challenge/index.ts`,
`supabase/functions/_shared/replay.ts`,
`supabase/migrations/20261129000200_challenges.sql`, and `tools/challenge-demo.py`.

### F. Testing, deployment and measurable claims

**Q35. What do the 130 tests cover? Do they mean the application has no bugs?**

“They cover rules/maps, state transitions, SQLite integrity, publication and
ownership, story/audio, navigation/layout and Auth transport. Separate local and
hosted API checks and physical S21+ walkthroughs provide integration evidence.
The count does not prove complete acceptance; our matrix marks remaining NFR,
manual and edge-case gaps explicitly.”

**Q36. How would you reproduce an important test instead of only showing a count?**

“Open a regression with a clear failure condition: for example, hold a timer
checkpoint while a swipe finishes, or stall an Auth HTTP response. Show the
expected board/step or timeout/recovery behavior and the relevant assertion.
Run selected tests sequentially if requested.”

```bash
cd /home/haiden/bku/mobile
source tools/env-wsl.sh
cd app
flutter test --no-pub --concurrency=1 test/auth_transport_test.dart test/score_publisher_test.dart
```

**Q37. Did startup meet the three-second requirement?**

“We measured twenty successful process-cold Android Activity launches on S21+:
median 252 ms and p95 304 ms on the measured release. These are Activity display
timings, not full useful-Home readiness. We therefore do not claim the complete
three-second NFR passed. Full input, frame and audio percentiles remain pending.”

**Q38. What evidence proves the app builds and can be installed?**

“Exact source commit 7e43efa built from an isolated Git archive with locked
dependencies and no previous app output. SDK caches were reused. The release was
signed with the existing project key, its signature/checksum were verified, and
0.4.13 installed on S21+ while preserving data. The corrected GitHub workflow also
passed. CI's debug build and the signed release have separate evidence.”

**Q39. Why must updates use the same signing key, and does USB need to stay connected?**

“Android checks signing identity for an in-place update. We retain the private
project key so updates can preserve the existing installation. Once installed,
the app runs independently: offline features need no network, and hosted features
use Wi-Fi/mobile data. USB is for installation/debugging, not normal gameplay.”

**Q40. Describe one real bug you found and how you fixed it.**

“One bug dropped a swipe when a periodic timer save marked the screen busy and
cancelled the gesture. We reproduced it with controlled asynchronous tests,
separated timer-checkpoint input busy state, and applied waiting actions only
after rechecking Pause/error conditions. Another bug involved stalled Auth
connections; the final transport closes timed-out requests and preserves explicit
Retry intent. Explain one fix end-to-end rather than listing test totals.”

Evidence: `docs/a02/test-report.md`, `docs/a02/acceptance-matrix.csv`,
`docs/a02/single-device-acceptance.md`, `docs/a02/submission-build.json`,
`docs/a02/auth-recovery.md`, and `.github/workflows/android.yml`.

### G. Rubric, team contribution and honest limitations

**Q41. Did you change anything from the design?**

“Yes. We recorded changes with reasons and affected requirements/tests, including
Figma-based UI adaptation, physical map/control adjustments, clearer navigation,
leaderboard presentation and reliability fixes. The updated twelve-level A01
baseline is the reference. Not every implementation path has complete device
acceptance, and an incomplete Should needs a recorded review/deferral rather
than being silently marked passed.”

**Q42. Who wrote each part, and how much AI was used?**

“State each member's actual work and review, using real Git and test evidence.
Codex assisted implementation/refactoring, UI/API integration, tests and documents;
the user supplied requirements/assets/configuration and physical feedback and
entered real OTPs. Both members must explain the code they present. The suggested
speaking split is not an authorship record; confirm the contribution table before
submission.”

**Q43. What are the main limitations and next improvements?**

“The application still needs complete physical performance/accessibility evidence,
some OTP/account-switch and Challenge offline/clock-skew cases, and a second
Android client walkthrough. Archive thumbnails/chapter filtering are incomplete.
Haptics and campaign cloud sync are excluded Could features. We would finish
acceptance and reliability work before expanding the product scope.”

**Q44. Can you modify or debug the code in front of the teacher?**

“Follow the data flow and make a small understood change, then run the relevant
test. For example, explain the blocked-move guard, show how a best-score pair is
compared, or add a focused rule test. Avoid an unfamiliar large refactor or an
unnecessary release build during the presentation.”

### Quick code/evidence requests to rehearse

| If asked to show… | Open / demonstrate |
|---|---|
| Why a wall or two crates block movement | `app/lib/domain/puzzle.dart`; its movement guards and `app/test/puzzle_test.dart` |
| Why Undo costs a step | `app/lib/domain/puzzle.dart`; Undo construction, then a phone move/Undo |
| Atomic completion | `app/lib/data/campaign_repository.dart`; the completion transaction |
| Duplicate-safe upload | `app/lib/data/score_publisher.dart`; fixed row payload and receipt ACK; `submit_score` SQL |
| Token storage / Auth timeout | `app/lib/data/supabase_scores.dart` and `app/lib/data/deadline_http_client.dart` |
| Server-derived result | `supabase/functions/submit-challenge/index.ts` and `_shared/replay.ts` |
| Join versus Cancel protection | `supabase/migrations/20261129000200_challenges.sql`; room row locks and guards |
| App working after USB removal | Open the installed app normally; use Wi-Fi/mobile data for hosted features |
| Two identities with one phone | Follow section 5, show phone pending, run laptop finish, then Refresh to draw |
| Tests tied to A01 | `docs/a02/acceptance-matrix.csv`; find the requested FR/AC and its evidence/remaining column |

## 9. Evidence, AI disclosure and handoff

Current evidence: 130 host tests passed; analysis clean; source 7e43efa built
from a clean Git archive. The signed 0.4.13 APK installed on S21+ without clearing
data. The corrected remote workflow passed at d2f1fb3:
https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/47144843511

Leaderboard display fixtures: L01–L03 include **Demo · Fern**, **Demo · Moss**
and **Demo · Cedar** (nine synthetic score rows in total, added on 4 December).
These are labelled demo data, not real player achievements or usability evidence.
The original phone scores were preserved. Refresh the selected level to load them.
Fixture ownership is recorded privately for targeted removal after the demo.

OpenAI Codex assisted with implementation/refactoring, UI adaptation, SQL/Edge
integration, tests, guarded device checks and documentation. The user supplied
requirements/assets/configuration, device feedback and manually entered real
email OTPs. Both members must understand what they present and confirm their
actual contributions/reviews. Asset redistribution rights still require confirmation.

Supporting files are optional evidence, not additional instructions needed to run
this demo: `acceptance-matrix.csv`, `test-report.md`, `submission-build.json`,
`s21-auth-recovery.json`, `one-phone-challenge-verification.json`, and
`contributions-and-ai.md`, all under `docs/a02/`.

Keep the APK and checksum locally. Before presenting, rehearse this route once,
confirm speaking roles and leave the phone on Home with the saved campaign intact.


## 10. Account switching and Daily Challenge — 0.5.0

These additions supersede older statements above about shared local campaign progress.
Earlier physical-device observations remain evidence for the versions explicitly named.

### Account demonstration

1. Open **More → Profile**. For a linked email, note the existing campaign chapter and Continue state.
2. Tap **Log out**, then **Cancel** to demonstrate the safe confirmation.
3. Tap **Log out** and confirm. The menu now uses a separate device-guest save.
4. Sign in with another email using its six-digit OTP. It gets its own local campaign save, completed stars, chapter unlocks and story state.
5. Sign back into the original email on this installation. Its previous save and progress return.

Do not perform this live unless you can receive the original account’s OTP. Anonymous
players should link email first: logging out loses the anonymous authentication
credential, so that identity cannot later be recovered by email. Settings remain
shared on the device. This feature does **not** synchronize campaign progress to
another phone or restore saves after uninstalling/clearing application data.

### Daily demonstration with one phone

1. Open **More → Daily Challenge** with Internet enabled. Show the server date.
2. Tap **Resume**. Move, Undo and Pause; show the same square map and outside-map swipes as campaign.
3. Return to Menu and reopen Daily: the attempt resumes independently of campaign.
4. Open **Daily leaderboard**. It shows only that date’s best result per player.
   Empty rankings on a fresh day are expected; no fictional daily scores are seeded.
5. Finish the puzzle and tap **Submit / Retry**. Show **Verified · Published** and
   reopen the daily leaderboard. Steps come from server replay of the move/undo trace.
6. **Choose day** opens historical rankings for dates that were published. Use
   **Load today / Retry** in the puzzle overlay to return to today.

A new, original 9×8, three-crate board is deterministically generated on the first
request each day. Everyone receives the same immutable board for that date.
Reset is **00:00 Vietnam time (Asia/Ho_Chi_Minh)**, based on server time, not the
phone clock. Ranking is fewest verified steps, then shortest active time, then
first receipt. Published daily bests remain after Restart. Daily is separate from
the existing room-code Challenge.

Download requires a network connection at least once. A cached daily puzzle and
attempt can be played offline; submit before that date closes. Retry uses the
same submission UUID. New late submissions are rejected; an already accepted
identical retry remains idempotent. Historical leaderboard dates do not accept
new results. Active time is client measured; this is not competition-grade anti-cheat.

### Questions about these additions

- **Why are unlocks different after login?** SQLite now switches an atomic campaign
  snapshot keyed by Supabase Auth ID. Linking an email keeps the same ID; signing
  into another account selects a different snapshot.
- **Does logout delete scores?** No. Online results retain their owner. The pending
  campaign outbox is owner bound and cannot be sent as the next signed-in player.
- **Where do daily maps come from?** Original reverse-pull generation from solved
  boards. A forward replay proves solvability before publication. No maps or
  assets are copied from online games.
- **How does midnight work without cron?** The server computes the Vietnam date;
  the first read publishes that date once. Concurrent publication is protected by
  a date primary key and unique board fingerprint. The client refreshes on resume
  and uses a one-shot server-time deadline while foregrounded.
- **How is Daily different from Challenge?** Daily is one shared board and ranking
  per date. Challenge is an asynchronous room between two identities.

Verification: **138 Flutter tests passed**, including account isolation/rollback,
logout confirmation, daily save/restore/retry and two landscape sizes at 1.3× text.
Deno tested **120 deterministic, distinct, solvable dates**. Real hosted verification
covered authorized submit, invalid replay, duplicate/conflict and daily ranking;
temporary test-user data was removed. See [feature contract](account-daily.md) and
[hosted evidence](daily-hosted-verification.json). New physical S21+ acceptance and
an actual midnight crossing remain pending; earlier physical tests do not cover 0.5.0.


### 0.5.1 physical-test fixes

Use the latest 0.5.1 APK, not 0.5.0. Physical testing found that restoring a solved
Daily attempt displayed its active time but submitted zero; 0.5.1 restores the
immutable Attempt time as well as the timer base. The same S21+ solution now
publishes exactly **172 steps / 85.949 seconds**, with one receipt after Retry.
A second regression protects the first online guest’s visible Level Clear result
when anonymous ownership adopts the device-only save. Both were reproduced by
focused tests before correction. **140 Flutter tests pass**, analysis is clean,
and [CI on the fixed source](https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/48324168744)
passed. [Physical acceptance report](s21-052-acceptance.md).


Previous delivery was **0.5.2+20**. It also corrects the unlocked ending button’s
accessibility label. The 0.5.1 physical campaign results above remain applicable
to the unchanged game rules; final-APK smoke checks cover preserved saves,
independent/persisted audio settings, native foreground/background music behavior,
ending label, guide, populated rankings and the picker Menu exit. See the versioned
[physical acceptance report](s21-052-acceptance.md) for exact test scope and limits.


### 0.5.3 pause controls

Current delivery is **0.5.3+21**. Pause uses a shared forest card across Campaign,
Daily and Challenge: a gold Resume/verify action, separate Restart and exit buttons,
visible steps/time, icons and56dp minimum targets. Small screens can scroll the
card. Campaign keeps **Home**, Daily keeps **Menu**, Challenge keeps **Back to room**;
Restart confirmation and all save/score behavior remain unchanged.
See [pause-menu verification](pause-menu.md).
