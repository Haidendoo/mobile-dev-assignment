# Challenge deadline boundaries — 2 December 2026

The existing PostgreSQL functions were tested against real row-lock waits on the
loopback Supabase stack. Only temporary guests and their rooms were locked or
modified. Hosted player rooms, scores and device data were not changed by this
suite. No schema or RPC change was needed.

## Observed results

| Check | Expected / observed |
|---|---|
| Finalize after waiting on a room lock | Initial submission context was valid. A competing fixture transaction held the room lock and expired the play deadline before committing. Finalization then returned HTTP 410 / SUBMISSION_TOO_LATE; no receipt was inserted. |
| Join after waiting on a room lock | A competing fixture transaction expired the join deadline before releasing its lock. Join returned HTTP 410 / ROOM_EXPIRED and left the opponent slot empty. |
| Recover an accepted receipt across the deadline | An earlier accepted submission was retried while the room was locked. After expiry, the retry returned duplicate with the original verification timestamp; exactly one receipt remained. |
| Cleanup | Only the suite's temporary guest identities and fixtures were removed. |

The lock holder emits a marker only after acquiring the row lock. The test then
starts the waiting API operation; it does not guess lock acquisition with a sleep.
The 1.5-second hold is deliberately short and affects only the local test room.

## Reproduce

Start the existing local backend, then run from the repository root:

```sh
tools/local-backend.sh
python3 tools/test-challenge-deadlines.py
```

The helper accepts only the existing loopback API and fixed local database
container. It uses the trusted finalizer directly to isolate transaction behavior.
Edge authentication, canonical replay and hosted concurrency have separate
coverage in [the online report](online-hardening.md). These checks do not claim
hosted lock-stress, two-physical-device acceptance or performance percentiles.
[Machine-readable results](deadline-verification.json)

AI assisted with the test helper and this report.
