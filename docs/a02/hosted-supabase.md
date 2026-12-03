# Hosted Supabase deployment — updated 2 December 2026

The game project is `wziodugphdkdqphedwfa`, hosted in `ap-northeast-1`.
Its API endpoint is `https://wziodugphdkdqphedwfa.supabase.co`.
The public build configuration is [supabase.hosted.json](../../app/config/supabase.hosted.json).
It contains the public publishable key and HTTPS endpoint. Database passwords,
CLI access tokens, user tokens and signing material are excluded from Git and
from that configuration.

## Deployed services

- All three repository migrations are recorded in the hosted migration history:
  `20261118000100`, `20261129000100` and `20261129000200`.
- All twelve canonical level/version pairs are available to score validation.
- The six application tables are in `forest_private`, with RLS enabled.
  Select this schema in the Dashboard to inspect the tables. The `public`
  schema exposes the score, activity, personal-best and Challenge RPCs.
- `submit-challenge` is deployed with the checked-in configuration. Its handler
  verifies the user with Supabase Auth before requesting server-only replay
  context or finalization. Unauthenticated invocation returns 401.
- Anonymous Sign-ins and Manual Linking are enabled. Email verification and
  secure email changes remain required. OTP length is six digits and expiry is
  600 seconds. The user explicitly approved these Auth changes.

The direct database endpoint required IPv6, unavailable inside this WSL network.
CLI login and project linking selected the reachable pooler. The database was
inspected before migration: no application tables existed. A dry run listed the
three expected migrations before they were applied. No database reset was used.

## Build and run

From the repository root:

```sh
source tools/env-wsl.sh
cd app
flutter pub get --enforce-lockfile
flutter run -d ANDROID_DEVICE_ID --dart-define-from-file=config/supabase.hosted.json
flutter build apk --release --dart-define-from-file=config/supabase.hosted.json
```

The WSL VS Code emulator build task uses the hosted configuration. A separate
`Android: Build hosted release APK (WSL)` task builds the submission candidate.
The APK is `app/build/app/outputs/flutter-apk/app-release.apk` from the repository
root. Android phones and installed grading APKs reach the HTTPS backend without
the WSL Docker services. Building without the Dart defines still creates an
offline-only build.

## Identity and existing local data

Campaign saves, chapter unlocks, stars and personal device records remain in
SQLite. Updating the app preserves these records. Auth sessions are scoped to
the backend URL, so the hosted project uses its own guest identity.

Local-stack users, rooms and previously published scores are not imported into
the hosted project. Owner-bound pending rows are not reassigned to a new user.
Completing another campaign attempt creates a new result eligible for hosted
publication. This also works when replaying an already completed level.

The deployment verifier creates two temporary guests, checks real writes, and
removes only those guests and their test records. It does not populate rankings
with the local development fixtures.

## Verified hosted behavior

Run from the repository root after CLI login:

```sh
python3 tools/verify-hosted-backend.py
```

The check uses the public app key for all game calls. The CLI management token
is used only to inspect migration/RLS metadata and remove the temporary fixtures.

The 1 December run passed these checks:

- Three migration versions and RLS on all six private application tables.
- Real anonymous Auth using the supplied public publishable key.
- Campaign score write, duplicate receipt recovery, public ranking and activity.
- Caller-specific personal best without exposing the other guest's result.
- Challenge creation, duplicate create recovery, joining and owner-scoped listing.
- Hosted Edge rejection without user Auth, replay of both two-action L01
  solutions, verified draw, status read and duplicate receipt recovery.
- Cleanup of the two temporary identities and their records. Public activity
  returned to its values before verification.

The recorded non-secret report is [hosted-verification.json](hosted-verification.json).
The private workstation copy is `.toolchains/supabase/hosted-verification.json`.
The previous 80-test Flutter suite covers the unchanged application logic;
these hosted checks additionally exercise the real deployed services.

The configured 0.4.3 debug APK was installed on the existing API 37 emulator.
Before/after SQLite comparisons confirmed that the campaign save, five completed
levels and existing score rows were unchanged. More → Leaderboard fetched the
hosted L01 result and displayed No scores yet, Players: 0 and Finishes: 0 after
the test fixtures had been removed. The empty response was stored in its ranking
cache. [Emulator screenshot](hosted-leaderboard-emulator.png)

## Online hardening verification — 2 December 2026

The expanded verifier passed all 11 live checks, including concurrent duplicate
create and submit, simultaneous two-player finalization, three Join/Cancel races,
late-new-result rejection and accepted-receipt recovery after expiry. Test guests
and their records were removed while the real S21+ account's scores were retained.
No new migration or function deployment was needed for these existing contracts.
The current result is in [hosted-verification.json](hosted-verification.json).
[App changes and physical observations](online-hardening.md)

## SMTP and hosted email — 2 December 2026

The user saved Gmail custom SMTP in the Dashboard and authorized using that inbox
for the email-link test. Management API inspection confirmed smtp.gmail.com:587,
matching sender/username, six-digit codes, 600-second expiry, required email
verification and secure email changes. Credentials and inbox addresses are not
included in this repository or the app configuration.

The checked-in `supabase/templates/code.html` was applied successfully to Magic
Link and Change Email templates and read back to verify the saved content. This
unblocks the earlier `entitlement_required` template failure from the default
email-provider setup. No Auth security flag was disabled.

The user received and verified Link email and Sign in codes in the actual S21+
APK. Management API checks confirmed the same Auth ID, confirmed/non-anonymous
account, one account for the inbox and preserved counts: eight campaign receipts,
one Challenge room and one Challenge receipt. A new server sign-in event was
recorded. Resend cooldown and local rejection of incomplete code passed.

After process restart, the linked Profile restored correctly. Authenticated reads
still returned the original personal best and completed Challenge; Review restored
the original accepted draw. [Detailed acceptance scope](hosted-email-acceptance.md)

[Configuration and verification status](hosted-email-verification.json) ·
[Setup guide](smtp-setup.md)

## Redeploy

Use an account with access to the project. The link and password are supplied
through the CLI; do not paste database credentials into app config.

```sh
supabase login
supabase link --project-ref wziodugphdkdqphedwfa
supabase db push --dry-run
supabase db push
supabase functions deploy submit-challenge --project-ref wziodugphdkdqphedwfa --use-api
```

Database passwords previously shared in chat should be rotated in the Dashboard
and updated in private workstation configuration. Rotating that password does
not require placing it in the APK. Keep the existing private APK signer for
future release updates.

AI assisted with deployment, configuration, verification and documentation.
Full physical acceptance, remote CI and remaining performance/accessibility
checks are pending. Hosted email core flows passed; physical alternate-account
switching, new-device recovery and real-time expiry remain separate checks.
