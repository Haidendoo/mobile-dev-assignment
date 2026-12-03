# Run and demo commands — WSL + VS Code

Use the repository root, not app/, for the helper commands below. Android Studio,
Docker and a new SDK download are unnecessary for the hosted demo.

```sh
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh devices
bash tools/s21-demo.sh open
```

`open` launches the installed game; it does not compile or change its data.
Unlock the USB S21+ and accept Allow USB debugging if prompted. Keep only one USB
phone connected; otherwise set FOREST_DEVICE_ID to the ID from devices.

## Install the packaged signed APK

```sh
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh install
```

This reads deliverables/a02/release.json, installs with adb install -r and opens
the game. It never uninstalls or clears storage. If a key mismatch is reported,
keep the existing install and use the same signer; do not discard the phone data.

## Make source changes, build and install

```sh
cd /home/haiden/bku/mobile
bash tools/s21-demo.sh build
bash tools/s21-demo.sh install
```

Build uses the existing WSL Flutter/JDK/SDK, hosted public config and the two-worker
Gradle limit. Package verification checks APK version/signature and writes the
local APK, SHA256SUMS and release.json. Keep the private signing files for updates.
A clean checkout without them uses the documented development-signer fallback.
Do not run another build or tests concurrently on this workstation.

## Quality checks (sequential)

```sh
cd /home/haiden/bku/mobile
source tools/env-wsl.sh
cd app
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=1
```

## Generic Flutter device run

For a development device visible to Linux Flutter/ADB:

```sh
source tools/env-wsl.sh
cd app
flutter devices
flutter run --release -d DEVICE_ID --dart-define-from-file=config/supabase.hosted.json
```

Replace DEVICE_ID with an actual listed Android ID. On this WSL workstation the
phone is reached through Windows ADB; use s21-demo.sh when flutter devices does
not list it. Avoid running a debug-signed build over the signed physical demo.

## Optional environment overrides

FOREST_ADB selects an existing adb/adb.exe path; FOREST_ADB_PORT defaults to 5067;
FOREST_DEVICE_ID selects one device. No device serial is committed. The helper
keeps Windows ADB separate from WSL compilation and never launches an emulator.

## During the presentation

Use [demo-runbook.md](demo-runbook.md) for the six-minute route,
[oral-defence.md](oral-defence.md) for code explanations,
and acceptance-matrix.csv/test-report.md for evidence. If venue Wi-Fi is unavailable,
use the offline fallback. Avoid live dependency installation and a fresh OTP request
unless specifically asked. The linked session and saved Challenge are already present.

## Live Challenge opponent on the laptop

```sh
python3 tools/challenge-demo.py join
python3 tools/challenge-demo.py finish
python3 tools/challenge-demo.py status
```

Join prompts for the code shown on S21+. Run finish after the phone displays
Verified · pending. [Full sequence and privacy](one-phone-challenge-demo.md).
