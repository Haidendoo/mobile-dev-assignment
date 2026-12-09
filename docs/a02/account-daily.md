# Account isolation and Daily Challenge — A02 extension

Feature introduced: 0.5.0+18; validated delivery: 0.5.2+20 · Approved by user on 9 December 2026.
This extension supplements the A01 v1.1-r1 baseline; see change log A02-037/038.

## Account behavior

Profile provides a confirmed Log out action. Cancel retains the current session.
Linked email identities select independent campaign progress on this installation:
current attempt, completed stars, best results, chapter unlocks and story state.
Supabase Auth ID is the key, not a user-entered email string. Linking a guest to
email keeps its ID and campaign. Signing into another existing email does not
adopt the device guest’s progress. Settings remain device wide.

SQLite metadata holds snapshots; the existing campaign tables are an active
projection. Snapshot, replacement and active identity marker commit in one
transaction. A failure rolls back and blocks further campaign play until recovery.
First upgrade adopts legacy progress into its restored identity, preferring a
unique owner already recorded in the outbox. No user saves are intentionally cleared.
The score outbox stays owner bound across switches. A newly created anonymous
identity can adopt its device-only guest once; an unrelated linked identity cannot.

Logout uses local-session Supabase sign-out and removes the secure persisted
credential. An anonymous identity cannot be recovered later without previously
linking email; the confirmation explicitly warns the player. Linked accounts can
sign in again using OTP to reopen their local snapshot. Campaign cloud sync,
restore after uninstall and cross-device chapter synchronization remain excluded.

## Daily rules and architecture

One immutable shared original board per server date, 9 columns × 8 rows with three
crates. Dates use Asia/Ho_Chi_Minh and reset at 00:00. Publication is lazy on the
first request: no scheduler or client polling is required. A one-shot foreground
deadline and resume refresh use server time. Reverse-pull generation starts solved;
replaying its reverse trace proves a valid forward solution before publication.
A date primary key prevents competing publications and a unique map fingerprint
prevents board reuse. Generation failure returns a retryable error instead of a
fake puzzle. Maps are original; no third-party maps or assets are imported.

Daily uses the existing MVVM layering and pure movement/undo rules:
DailyChallengeScreen → DailyViewModel → DailyRepository → SQLite / Supabase gateway.
A Daily attempt is stored separately by owner/date with action trace, active time
and submission UUID. It never marks campaign levels completed. Downloaded Daily
boards can be played offline. New submissions must arrive before that day closes;
accepted identical retries remain idempotent even after closing. Old published
dates can be viewed through Choose day; dates with no publication have no board.

## Hosted API

Migration: `supabase/migrations/20261209000100_daily_challenges.sql`.
Edge function: `supabase/functions/daily-challenge/index.ts`.
Both are deployed to the configured hosted project. App uses only its public key.

`POST /functions/v1/daily-challenge`:

```json
{"operation":"get","day":"2026-12-09"}
```

Omit day for today. Response includes `day`, `server_day`, `server_now`, `closes_at`,
`map`, `fingerprint` and `leaderboard.entries`. The generator’s solution is never
included in the response. Reading is public; write requires a valid Auth JWT.

```json
{
  "operation":"submit",
  "day":"2026-12-09",
  "submission_id":"00000000-0000-4000-8000-000000000001",
  "elapsed_ms":120000,
  "actions":[{"type":"move","direction":"R"},{"type":"undo"}]
}
```

This schema-only example is not a complete valid solution. Server replays all
moves/undos and derives the step count; caller cannot send authoritative steps
or an owner ID. Up to 5000 actions, body ≤256 KiB and elapsed time ≤24 hours.
Response: submission ID, `accepted` / `duplicate` and `verified_steps`.
Changed payload under a UUID is a conflict. Error cases include invalid input400,
unauthorized401, missing historical board404, conflicting retry409, closed410,
body too large413, invalid replay422 and unavailable service503. Client preserves
the attempt and fixed retry UUID when upload fails. These limits are per-request;
this coursework service has no separate abuse-rate limiter.

Private daily tables have RLS enabled and direct public writes revoked. Only the
Edge service role can publish maps or finalize results. Date-specific leaderboard
RPC returns the best per owner, ordered by steps, active time, first receipt and
stable ID; top20 only. Time is client measured, so this is not competition-grade
anti-cheat. Existing two-player room Challenge remains separate.

## Acceptance and traceability

| Requirement | Given / When / Then | Components | Verification |
| --- | --- | --- | --- |
| FR-23 refinement: Logout | Linked player cancels logout → identity stays; confirms → separate guest projection; returns via same email → original local save | AccountViewModel; SupabaseScores; CampaignProfileStore; Profile | profile_test.dart; campaign_profile_test.dart |
| FR-29 scope clarification | A has completed levels; B signs in → B sees only B progress; A returns → A restored; transaction fails → original state retained | CampaignProfileStore; CampaignViewModel; SQLite | campaign_profile_test.dart, four migration/isolation/rollback tests |
| FR-30a: Daily publication | First get on a date → original solvable board published; repeated get → same board; distinct date → distinct generated board | Edge generator; daily_levels | Deno 120-date test; hosted immutable get |
| FR-30b: Daily attempt | Downloaded puzzle is moved, paused and reopened offline → same board/trace/time restored without changing campaign | DailyViewModel; DailyRepository; DailyChallengeScreen | daily_test.dart; daily_widget_test.dart |
| FR-30c: Daily score | Valid solved trace → verified day result; same UUID retry → duplicate; forged/unsolved trace → rejected | Edge replay; accept_daily; get_daily_leaderboard | Hosted verification JSON; daily_test.dart |
| FR-30d: Daily navigation | Player pauses, opens rankings and returns → Puzzle/Menu available; large text → usable layout | DailyChallengeScreen; More routing | daily_widget_test.dart at 640×360 and 853×384, 1.3× text |

Verification: 140 Flutter tests passed with one worker; analysis clean. Deno
generator tests and Edge type-check passed. Hosted verification accepted a real
solution and checked invalid/duplicate/conflicting requests and restricted writes;
only its temporary fixture user was removed. See daily-hosted-verification.json.
Core physical Logout/Daily and two-account tests passed on S21+; actual midnight
crossing remains pending. See [versioned physical report](s21-052-acceptance.md).

Inspiration: standard push-only rules in [Sokoban Online Help](https://www.sokobanonline.com/help)
and the shared daily puzzle format in [Arealme Daily Sokoban](https://www.arealme.com/daily-puzzle/sokoban/).
AI assistance generated implementation, tests and this documentation; the team must
review and be able to explain the changes. No personal contribution is inferred.
