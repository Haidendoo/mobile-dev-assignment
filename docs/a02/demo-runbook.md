# Forest Sokoban — Complete Demo Guide

**Demo:** 4 December 2026 · **App:** 0.4.13+17 · **Device:** Samsung Galaxy S21+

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

APK: `deliverables/a02/Forest-Sokoban-0.4.13.apk`.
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

| Question | Answer |
|---|---|
| Why Flutter? | A small native Android tile game with testable Dart rules; no extra game engine is needed. |
| What architecture/patterns? | MVVM with ChangeNotifier/Observer, constructor injection and Repository. Snapshot history supports Undo; a durable outbox supports uploads. |
| What is separate from UI? | Move/push/Undo/win rules, repositories, session management and server verification. Views do not access SQLite or APIs directly. |
| Why SQLite transactions? | Acknowledge state after persistence. Completion updates progress/best/outbox and removes the unfinished save atomically. |
| How does time work? | Active monotonic time; Pause/background stops it. Undo does not rewind it. Server Challenge deadlines keep running. |
| How are duplicates prevented? | Fixed submission UUID/payload and owner, server uniqueness, accepted/duplicate ACK before local synced state. |
| What is server-verified? | Challenge replays actions and derives verified steps. Campaign metrics are client-reported and labelled Casual / Unverified. |
| Why can public ranking work while private data fails? | Public reads do not need a user JWT; private reads/writes need a valid session. Auth transport now has real connection/body timeouts. |
| Does timeout erase the session? | Transient network failure preserves local data/session. GoTrue controls token refresh/rotation and permanent invalid-token behavior. No new user is created to bypass an expired session. |
| How is data protected? | HTTPS, OS-backed session storage, authenticated owner checks/RLS, and no database/admin/signing secrets in the app configuration. |
| Is email login cloud campaign sync? | It restores online identity. Local campaign progress is not synced across devices in this version. |
| How do deadlines work? | Server time and atomic transactions decide acceptance. Offline local completion is not an accepted receipt. |
| What tests passed? | 130 host tests, analysis, exact-source clean release build, remote CI and selected real S21+/hosted checks. |
| What is not fully verified? | Full useful-Home/input/audio timing, TalkBack/contrast, some OTP/account-switch and physical offline/clock-skew cases, and a second Android client. |
| What optional work is incomplete? | Archive thumbnails/chapter filtering. Haptics and campaign cloud sync are excluded Could features. |
| What did each member contribute? | State confirmed actual work and review. Speaking roles above are not authorship evidence. |

Useful code to open while explaining:

- `app/lib/domain/puzzle.dart`: movement, pushing, Undo and solved state.
- `app/lib/viewmodels/campaign_view_model.dart`: UI state, active time and save ordering.
- `app/lib/data/campaign_repository.dart`: atomic local persistence.
- `app/lib/data/score_publisher.dart`: durable owner-bound publication and retries.
- `app/lib/data/deadline_http_client.dart`: bounded actual Auth connections.
- `supabase/migrations/` and `supabase/functions/`: RPCs, permissions and server replay.

## 9. Evidence, AI disclosure and handoff

Current evidence: 130 host tests passed; analysis clean; source 7e43efa built
from a clean Git archive. The signed 0.4.13 APK installed on S21+ without clearing
data. The corrected remote workflow passed at d2f1fb3:
https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/47144843511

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
