# Campaign scores and local Supabase

**Hosted deployment is now available.** Use `app/config/supabase.hosted.json` for
the online APK and read [hosted setup and verification](hosted-supabase.md).
The loopback workflow below remains available for local development. Hosted
email delivery and OTP templates still require custom SMTP.

The Android build takes two optional Dart defines, `SUPABASE_URL` and
`SUPABASE_PUBLISHABLE_KEY`. With both set, a committed campaign win can publish
a casual score. More → Leaderboard reads public top-20 rankings by canonical
level and version. With the defines omitted, local play, saves and queued
results work from first launch.

## Run from WSL

Use Docker Engine and Supabase CLI 2.75.0. The helper accepts a CLI on PATH,
a path in `SUPABASE_CLI`, or the workspace copy in `.toolchains/supabase/`.
The initial start downloads the PostgreSQL, Auth, PostgREST, gateway and local
mail images. The service ports bind to loopback. Run from the repository root.

```bash
tools/local-backend.sh
source tools/env-wsl.sh
cd app
flutter build apk --debug --target-platform android-arm64,android-x64 \
  --dart-define-from-file=../.toolchains/supabase/emulator.json
```

The generated JSON contains the emulator URL and a public client key. The
Android emulator uses `10.0.2.2:55321` for the host. For the Windows emulator
with a WSL backend, first verify that Windows can reach
`http://127.0.0.1:55321` (a gateway authentication response confirms reachability).
On this workstation the Windows ADB server uses port 5038. To install the APK
from the WSL project root while the emulator is running:

```bash
adb_win=/mnt/c/Users/tranh/AppData/Local/Android/Sdk/platform-tools/adb.exe
"$adb_win" -P 5038 -s emulator-5554 install -r -t \
  "$(wslpath -w "$PWD/app/build/app/outputs/flutter-apk/app-debug.apk")"
"$adb_win" -P 5038 -s emulator-5554 shell am start -n edu.hcmut.forest_sokoban/.MainActivity
```

Solve First Steps, look for **Score published**, then open **More → Leaderboard**
and choose L01. Reopen a previously loaded ranking offline to see its saved
timestamp. Restoring connectivity and tapping **Refresh** retries pending scores
before reading the ranking. The Samsung Galaxy S21+ requires its own reachable
API URL. Use the project's HTTPS endpoint and public key for a hosted build.
The emulator address applies only to the debug emulator workflow.

## Verify Profile email on the local stack

Open **More → Profile → Link email** in the configured debug build and enter a
test address such as `keeper@example.test`. Read the six-digit code in Mailpit
at `http://127.0.0.1:55324` and return to the app to verify. Select **Sign in**
and request a new code to recover the linked account. A successful sign-in
uses that account's online identity. Campaign saves stay on the device and
pending scores stay bound to the account that first attempted to send them.

After reopening an interrupted verification, enter the original email again.
SQLite stores the operation mode, source user ID and send time. The email and
code are entered in the form. Supabase sessions use the secure storage adapter.

The hosted environment needs a project HTTPS URL and publishable key, enabled
anonymous sign-ins, email verification with secure email changes, and working
outbound email delivery. Use the OTP-only email templates and match the Auth
settings checked into `supabase/config.toml`. Keep the OTP verification entirely
inside the app.

## Persistence and ownership

The completion transaction persists the board result, personal best and a
pending submission in SQLite. Startup, completion, opening rankings and explicit
retry can drain that queue. A public ranking read alone does not create a guest.
The first eligible upload obtains a Supabase session, stores it through
`flutter_secure_storage` and binds the row to that user before the network
write. A retry reuses the stored UUID and payload. Publication requires an
accepted or duplicate receipt for that UUID. A transient failure keeps the
entry pending. A validation, unknown-level or idempotency rejection is terminal.
Rows bound to another account stay with their original owner.

The migration exposes `submit_score` to authenticated users and
`get_leaderboard` to both public readers and authenticated users. Tables are
in a private schema with RLS enabled. Each level/version contributes one best
pair per user. Ties use receipt time and submission UUID. Public entries contain
rank, a generated guest name, steps and elapsed milliseconds.

## Verification on 18 November 2026

- Flutter analysis passed. All 59 default host tests passed.
- A separate Flutter host smoke published a SQLite outbox row, read rankings
  through the production Dart gateway and reopened the secure-store adapter
  with the same guest ID. Platform key storage was simulated for this test.
- The SQL checks passed on the local Supabase database. The HTTP checks passed
  using the public key configured for the emulator. Two simultaneous HTTP
  submissions returned one accepted receipt and one duplicate. Both OTP flows
  passed using Mailpit, including recovery of the original score owner.
- The configured debug APK contains arm64-v8a and x86_64, SHA-256
  `73307bc8a6ddca88d2fd7934d660ba86ef1311719cff33d998e08db4aa17d0fc`. Windows reached the local gateway over loopback.
  Installation of this build and its Android Keystore and network walkthrough
  on the emulator and physical S21+ remain pending.

## Profile verification on 19 November 2026

Flutter analysis, all 60 host tests and the separate Supabase/Mailpit integration
test passed. The widget test covers navigation from Profile, correcting an
invalid OTP and returning to the linked account. The integration test verifies
restoring the pending step, retaining the guest ID, recovering its original
score and keeping the other account's score pending.

The latest configured debug APK contains ARM64 and x86_64. Its SHA-256 is
`cb46af79b0f1a8275784da03589b8bcf5b4ff0818ed11678aaa447026562d038`.
The Windows emulator disconnected during installation. Android runtime
verification and the Galaxy S21+ walkthrough remain pending.

## Reproduce the checks

Run against the dedicated local stack. SQL fixtures roll back. The HTTP and
Flutter smoke checks create local guests and scores. Email goes to Mailpit at
`http://127.0.0.1:55324`.

```bash
# From the repository root after starting the stack.
docker exec -i supabase_db_forest-sokoban psql -U postgres -v ON_ERROR_STOP=1 \
  < supabase/tests/campaign_scores.sql
SUPABASE_CLI=.toolchains/supabase/supabase python3 tools/test-local-scores.py
source tools/env-wsl.sh
cd app
flutter analyze --no-pub
flutter test --no-pub
flutter test --no-pub test/local_score_client.dart \
  --dart-define-from-file=../.toolchains/supabase/emulator.json \
  --dart-define=SUPABASE_URL=http://127.0.0.1:55321
```

The SQL suite checks grants, owner isolation, score selection, duplicate
handling, server validation and the top-20 limit. The HTTP suite checks
concurrent writes, both Auth OTP flows and all twelve level/version pairs.
The opt-in Flutter host test uses the production gateway and Mailpit with
in-memory platform storage. It checks invalid-code handling, verification
recovery, guest linking, account switching and score ownership. Android
Keystore, hosted delivery and S21+ runtime acceptance remain pending.

Run `supabase stop` from the project root to stop the local stack and preserve
its database. Never put a service-role key in Dart defines or app config.

**Implementation assistance.** Codex drafted the migration, client, local setup
and tests. Team review and the physical-device walkthrough are pending.
