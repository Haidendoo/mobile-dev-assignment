# Challenge result and device follow-up — 2 December 2026

## Changes in 0.4.10+14

The result screen previously reused the outcome embedded in the original submit
receipt. If the opponent finished later, Review saved attempt could still show
pending after the server had decided the room. The result now reads the latest
room snapshot separately from the immutable submission receipt. Refresh result
calls get_challenge_status, validates the room and level, and caches the snapshot.
A connection failure keeps the verified result and labels the room outcome saved.
Reopening a result uses the cached outcome without requiring a new submission.

Back to room refreshes that room after leaving the puzzle. Late submit/leave
callbacks check the current model, room and route before updating navigation.
An expired/canceled unfinished attempt is read-only; Resume, Restart and movement
do not mutate it. Already accepted results remain reviewable.

Challenge gameplay now uses the same maximum-fit centered square-cell board and
top controls as campaign. The mode is labeled CHALLENGE, and swipes work across
both margins outside the map. Pause/results appear above the retained board with
a visible Back to room exit. Campaign progress and attempts remain independent.

## Verification

Analysis passed and all 118 host tests passed. New coverage verifies outcome
refresh without receipt mutation, offline result reopening, account changes during
a status read, expired unfinished review and two landscape sizes at 1.3x text.
The complete UI flow includes Verify result → pending → Refresh result → final
outcome → Back to room → Review saved attempt, with no campaign progress writes.

Four additional local database checks passed: finalization and Join recheck their
deadlines after a real row-lock wait; accepted receipts survive expiry; only test
fixtures are removed. [Deadline report](challenge-deadlines.md)

## Physical S21+ walkthrough

The actual installed APK created an L01 room using its existing hosted guest.
A separate guest joined through the public hosted API. That second participant
is an HTTP client, not a second physical device.

The signed 0.4.10 update installed successfully, and the phone's hosted identity
and newly created room remained available. Two swipes outside the map solved L01
in two steps; the phone displayed 00:12. Verify result returned Verified · pending.
The HTTP participant then submitted the two-step canonical solution, and the
server completed the room as a draw. Refresh result on the S21+ displayed
Verified · draw. Back to room showed both verified counts as 2; Review saved
attempt restored the final outcome without sending the solution again.

After force-stopping and restarting the app, the same hosted guest could reopen
My Rooms → completed L01 → Review saved attempt. The saved two-step verified draw
and 00:12 elapsed display were restored. The first automation probe reached the
room list while it was loading; subsequent inspection used the completed room
and finished the check. This timing of the probe is not recorded as an app failure.
[Physical result screenshot](s21-challenge-draw.png) ·
[Non-secret structured evidence](s21-challenge-verification.json)

The validation room and its participant are retained as private Challenge history
for this phone. They do not create campaign leaderboard scores. Partner credentials
remain only in ignored private workstation state and are not included in evidence.

## Remaining acceptance

A second Android client/device, controlled physical offline/reconnect and complete
accessibility/performance acceptance remain pending. Hosted email OTP also needs
custom SMTP. Local lock tests do not claim hosted lock-boundary stress coverage.

AI assisted with the implementation, tests, device walkthrough and documentation.
