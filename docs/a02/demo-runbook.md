# S21+ demo runbook — 4 December 2026

Candidate: **0.4.13+17**. Start with [the tested commands](demo-commands.md). Use the already installed, signed release on the
Samsung Galaxy S21+. Keep this demo to about six minutes. Do not uninstall,
clear storage or switch accounts immediately before presenting.

## Preparation

1. Charge the phone, enable Do Not Disturb and keep the USB cable available.
2. Start with Wi-Fi enabled. Open Forest Sokoban, then More → Leaderboard →
   Refresh. Return through Menu → Back to Home. Avoid depending on receiving a fresh
   email during the live presentation; the linked session is already verified.
3. In Settings, keep music low and effects audible. Return to Home. Check the
   installed candidate is 0.4.13. Close personal email and notifications.
4. Keep the APK, README and this runbook available locally. The hosted backend
   must remain available for rankings and Challenge verification.

## Six-minute route

| Time | Action | What to explain |
|---|---|---|
| 0:00–0:30 | Home → Play → The Awakening; Skip an intro if offered | Twelve canonical puzzles work offline; Figma-based landscape UI |
| 0:30–1:30 | Open First Steps; swipe right, Undo, right, right | Four-direction movement, one-crate pushing, Undo costs a step; completion is saved |
| 1:30–2:00 | Replay; make one move; Pause → Home → Continue | Board/history persist; resume is paused and active time excludes pauses |
| 2:00–2:45 | Home → More → Settings; change Music and Effects independently; return | Three music themes, fourteen effects, saved audio preferences and lifecycle handling |
| 2:45–3:30 | More → Leaderboard; Choose level → L03; inspect ranking; Menu → Back exits | Hosted PostgreSQL RPC, per-version ranking, owner-bound durable score outbox |
| 3:30–4:15 | More → Profile | Guest-to-email linking preserves the original identity; six-digit OTP and secure session storage |
| 4:15–5:15 | Challenge → My Rooms; open the existing completed L01 room; Review result | Server replay verifies actions; the existing two-player draw survives restart. The second participant in this evidence used HTTPS, not a second Android phone |
| 5:15–6:00 | Return through Back to room / My Rooms / Back to Home; explain architecture | View → ChangeNotifier ViewModel → pure Dart rules/repositories → SQLite or Supabase; show tests and evidence |

If the starting attempt exists, Resume it or use a replacement confirmation only
when intentionally selecting the demo level. Do not overwrite an unexpected
player save without checking it. Replay does not erase the best score.

After reconnect, tap Refresh and allow the Auth retry to finish. Version 0.4.13
bounds Auth connections and preserves Retry intent. If the service remains
unavailable, use the offline fallback; do not sign out or clear storage. The
older online-restart workaround belongs to the historical 0.4.11 evidence.

## Optional live one-phone Challenge

To demonstrate a new room instead of reviewing history, follow
[the one-phone live guide](one-phone-challenge-demo.md). The S21+ creates/solves
L01; `python3 tools/challenge-demo.py join` supplies a separate API opponent and
`python3 tools/challenge-demo.py finish` submits its solution. Allow one or two
extra minutes. Clearly identify the laptop as an API client, not a second phone.

## Offline fallback

If venue Wi-Fi fails, show campaign, Undo, Pause/Continue, Settings and Story
Archive offline. Rankings retain saved rows and clearly report Offline. Results
remain queued until connectivity returns and publication is retried. Show the
recorded physical offline/reconnect evidence rather than claiming a new upload
succeeded during an outage. Challenge review can show its saved final result;
a new server verification requires Internet.

## Defence points for both members

- Rules and rendering are separate. Immutable board/history changes are saved
  before the UI acknowledges them; completion/progress/outbox commit atomically.
- Timer-only autosaves keep active swipes alive and serialize waiting moves;
  Pause and failed writes still guard the acknowledged board.
- A campaign receipt is idempotent by submission ID. Retry preserves the same
  ID; ranking sorts by fewer steps, then shorter time and earlier accepted time.
- Public publishable configuration is included; database/admin credentials and
  the signing key are excluded. Authenticated RPCs and row policies restrict data.
- Challenge results require server replay; campaign rankings are labelled Casual
  / Unverified and do not claim competitive anti-cheat.
- Report the actual contributions and AI assistance. Do not claim second-phone,
  complete TalkBack or p95 move-latency acceptance that was not measured.

## Evidence to open

- [Current checkpoint](checkpoint.md)
- [Offline score acceptance](offline-score-acceptance.md)
- [Hosted email acceptance](hosted-email-acceptance.md)
- [Challenge acceptance](challenge-acceptance.md)
- [Manual results](manual-tests.csv)
- [Release/build instructions](android-release.md)

Before submitting, fill in actual member names, contributions, review and demo
responsibilities. Each member should explain the code they present.
