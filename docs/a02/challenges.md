# Asynchronous challenges

The challenge implementation uses the accepted L01–L05/v1 boards, a 24-hour join deadline and a common 24-hour play deadline. It adds five authenticated room RPCs and a user-authenticated Edge submission endpoint.

**Hosted update — 1 December 2026.** The migrations and verifier are deployed to
the supplied project. Anonymous Auth, room operations and a two-user verified
draw passed over its HTTPS API. Use `app/config/supabase.hosted.json` to build
an APK that reaches it from a phone. [Hosted configuration and evidence](hosted-supabase.md)

## Run locally

From the repository root, start the existing loopback backend:

```sh
tools/local-backend.sh
```

In a separate terminal keep the Edge Runtime running on the same Docker network:

```sh
tools/local-functions.sh
```

Use the public emulator configuration to run a debug build:

```sh
source tools/env-wsl.sh
cd app
flutter run -d ANDROID_DEVICE_ID --dart-define-from-file=../.toolchains/supabase/emulator.json
```

The emulator configuration uses `10.0.2.2:55321`. A physical S21+ and a teacher's installed APK require a reachable hosted HTTPS project. Apply the repository migrations, deploy `submit-challenge`, configure anonymous Auth and email, then build with the hosted URL and public publishable key as described in the [release guide](android-release.md).

## In-app walkthrough

Home → More → Challenge opens the Hub. Create room selects any of the first five boards. Copy the invite code and let a second user join from another install or session. Refresh the waiting room once the opponent joins.

Open puzzle creates or restores a paused challenge attempt. Resume and swipe to solve. Undo costs one action. Restart asks for confirmation and resets this attempt. Campaign progress and its save have their own SQLite namespace.

A solved board is saved as pending verification. Verify result sends the saved UUID and complete action trace. A receipt permits the app to display verification. The server outcome remains pending until both submissions are accepted or the play deadline passes. Equal verified action counts produce a draw. My Rooms and Refresh retrieve current outcomes without polling.

Solved results remain in SQLite after app termination or network failure. Reopen the room and Open puzzle to retry. Completed or expired room snapshots provide Review saved attempt so an accepted result with a lost ACK can still recover its receipt. A late new submission is rejected. An accepted UUID and digest can recover its original receipt after expiry.

## Architecture and persistence

- Views use `ChallengeViewModel` for room operations and `ChallengePlayViewModel` for puzzle state. Both use repositories and the existing pure Dart rules.
- SQLite metadata keys scope room caches and attempts by owner ID and room ID. Attempt state contains its UUID, level version, action trace, elapsed time, submission state and receipt.
- Solving persists the complete pending payload in one row before acknowledging completion. Retries preserve the UUID and action trace. Input and local writes are serialized.
- The Supabase gateway pins each request to the session owner and checks the identity again after awaits. Account flows clear room presentation while preserving previous owners' durable data.
- Create stores its request UUID before the network call. Retrying an interrupted create uses that UUID and the same level until the room is recovered.

## Server implementation

`20261129000200_challenges.sql` provides room state, request deduplication, participant authorization, rate limits, pagination and receipt constraints. Room locks serialize join/cancel and finalization. Status and outcomes are derived at read time using server deadlines. The immutable create receipt is recoverable after room expiry.

The Edge Function verifies the bearer through Supabase Auth and derives the actor ID from the authenticated user. It bounds the streamed body to 256 KiB, allows 1–5000 actions, validates action fields, computes the canonical SHA-256 digest and replays a bundled canonical board. Legal moves and Undo each cost one action. Blocked moves, Undo without history, actions after a solved board and unsolved final boards are rejected.

The server-role-only finalizer locks the room, looks up accepted receipts before applying expiry to new results, then rechecks membership, deadline and the one-result-per-player constraint. Public client roles have no execute permission for the context or finalizer functions.

The pinned local gateway fails to verify ES256 JWTs. `verify_jwt=false` therefore routes requests to the handler's explicit provider verification. Missing user JWTs, admin-only bearer requests and nonmember requests are rejected by the tested authentication and membership checks. Hosted user-authenticated requests and missing-user rejection passed the deployment review on 1–2 December. The private service credential is supplied to the Edge Runtime through its server environment.

## Reproduce verification

All commands target the local project:

```sh
SUPABASE_CLI=.toolchains/supabase/supabase python3 tools/test-local-challenges.py
docker run --rm -v "$PWD:/workspace:ro" -w /workspace node:22-alpine node --experimental-strip-types tools/test-challenge-replay.mts
source tools/env-wsl.sh
cd app
flutter test --no-pub
flutter test --no-pub test/local_challenge_client.dart --dart-define-from-file=../.toolchains/supabase/emulator.json --dart-define=SUPABASE_URL=http://127.0.0.1:55321
```

The HTTP suite exercises concurrent create/join, membership, user-only auth, strict trace validation, payload limits, finalizer permissions, winner/draw, expired duplicates, late new submissions, one-result expiry, cancellation and owner-scoped pagination. The TypeScript suite compares the five maps against the Dart bundle and replays their reference solutions. Flutter tests cover UUID recovery, owner isolation, durable offline traces, disk failure, late rejection and the UI path from room creation through result verification. The explicit client test uses the production SDK with two real local Auth identities and a real Edge submission.

Current Figma MCP calls return an access error. Create/join/list reuse the cached Figma frames. Dynamic room and puzzle views compose the existing Material components, palette and Figma board. Current-file visual review, full physical S21+ acceptance and lock-boundary deadline stress remain pending. Hosted deployment and simultaneous submission / Join-versus-Cancel checks passed.

AI assistance was used for the SQL, Edge handler, Flutter implementation, tests and this document. Team review and oral-defence preparation remain required.


## Android verification — 1 December 2026

The configured 0.4.1 debug APK ran on the isolated Android API 37 x86_64 emulator at a 1280×576 landscape resolution. Its room host was created by the actual app through Supabase Auth. A second local Auth user joined and submitted the reference two-step L01 solution through the Edge Function. The app recovered the room and its paused puzzle after an APK update.

The app solved L01 in two swipes. Pausing only the local Edge Runtime caused verification to time out, and the app kept the result pending. The Runtime was resumed in a finally block. Retry returned a verified draw. The database contained exactly two receipts with two verified steps each. Force-stopping and restarting the app, then opening My Rooms → completed room → Review saved attempt, restored the verified result.

The tested flow preserves the independent campaign namespace. Host tests additionally cover local-write failure, account isolation and immutable retry payloads. The two-person physical-device walkthrough and deadline-race stress tests remain pending.

![Verified draw restored in the Android app](challenge-verified-emulator.png)


## Online recovery and concurrency — 2 December 2026

Release 0.4.9 persists loaded room-list pages separately from full room snapshots,
updates list summaries when a room changes and guards pending operations across
account transitions. All 113 Flutter host tests passed. The hosted verifier
passed concurrent duplicate create/submit, simultaneous player finalization,
three Join-versus-Cancel races and expired-receipt recovery versus new late-result
rejection. Only its test identities and fixtures were removed.
[Evidence and remaining acceptance](online-hardening.md)
