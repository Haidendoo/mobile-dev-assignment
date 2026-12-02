# Online recovery and hosted verification — 2 December 2026

## Application changes

Release 0.4.9+13 keeps the square centered campaign layout approved provisionally
by the user on the S21+. It strengthens the existing online architecture without
changing the accepted game rules, database schema or RPC request contracts.

- My Rooms persists every loaded page in an owner-scoped SQLite list. A list
  summary is distinct from a full room snapshot, so an unopened online room can
  appear offline without being mistaken for a playable cached snapshot.
- Opening, joining or canceling a room updates its cached list summary while
  preserving other cached pages and full snapshot details.
- Account transitions invalidate pending operations before any returned session
  or room is presented. Late completion cannot replace the new account's room,
  show an old error, or enable controls while a newer operation is still busy.
- Room-full, expired, self-join, session-change and rate-limit responses provide
  readable recovery instructions.
- Rankings wait up to one second for score publication, then proceed with their
  public read. A ten-second primary-read budget includes this grace period.
  Slow/failing uploads remain durable and continue independently. Activity and
  personal-best requests have separate bounded waits after the ranking appears.

The app still uses foreground/manual retries; no network polling or background
upload service was introduced. Refresh is required to fetch a score published
after the ranking's initial read. Account-owned outbox rows are not reassigned.

## Automated checks

Analysis passed with no issues and all 113 Flutter host tests passed. New cases
cover loaded-page offline reopening, account isolation, stale session completion,
create-response races with a newer busy operation, cached summary updates,
actionable messages, pending/failed publication and ranking timeout fallback.
These checks complement the existing core rules, persistence, online-client,
UI navigation, audio and layout tests.

## Physical S21+ observations

The user enabled Wi-Fi and authorized checking real publication and rankings.
The 0.4.8 app reached the hosted L01 leaderboard and showed its account's online
best of 2 steps / 2.423 seconds. A temporary verification guest was also visible
while the backend suite ran; that fixture must not be used as permanent demo
content. The verification script removes only its own users and records.

The signed 0.4.9 APK installed successfully as an update without clearing data.
After fixture cleanup, Refresh showed only the real L01 player, with one player
and one finish. [S21+ hosted leaderboard](s21-hosted-leaderboard.png)
The 0.4.9 Challenge Hub and My Rooms opened on the S21+ and returned the expected
online empty list. Room-cache offline/reconnect and two-device Challenge acceptance
remain pending; an HTTP second participant is not a second physical device.

## Backend checks

The deployment verifier now includes concurrent duplicate create and submit,
simultaneous two-player finalization, three Join-versus-Cancel races, and
accepted-receipt recovery after expiry versus rejection of a new late result.
It changes deadlines only on its temporary guests' rooms. SQL transport retries
are bounded and apply only to idempotent fixture operations or reads. Public
activity may increase when the real phone publishes during verification.

The expanded live run passed all 11 checks. Its timestamp and named checks are
recorded in [hosted-verification.json](hosted-verification.json). Concurrent
identical submissions returned one accepted receipt and one duplicate with the
same verification timestamp. Simultaneous player finalization produced a draw.
Three Join-versus-Cancel rounds each produced exactly one winner. New late
submissions returned HTTP 410, while an accepted UUID recovered its original
receipt after expiry. Only the temporary guests and their fixtures were removed.

The first attempts encountered intermittent management-API TLS/disconnect errors;
cleanup succeeded for the created fixtures. Another run exposed an overly strict
test assumption: real phone uploads can increase public counters during a test.
The verifier now checks its own single receipt and allows genuine public activity
to grow. The completed run above passed after these test-tool corrections.

## Remaining handoff work

Hosted email OTP still requires a custom SMTP provider and verified delivery.
No SMTP credentials or email provider have been supplied. Physical two-device
Challenges, deadline-lock stress, full manual acceptance, performance samples,
accessibility, remote CI and submission evidence remain separate work items.

AI assisted with the implementation, regressions and this report.
