# Single-device release acceptance — 2 December 2026

The user deferred SMTP and testing requiring another phone/number. These checks
use the existing Samsung Galaxy S21+ and signed release 0.4.10+14. The installation,
hosted identity, campaign progress and verified Challenge remain present.

## Android cold Activity launches

Twenty successful COLD launches were measured with `am start -S -W` on the
physical SM-G996N, Android 15 / API 35. The device was unlocked and the app was
foreground before the test. No app data, OS caches or device settings were reset.
The first launch followed the prior interactive game session; subsequent launches
used force-stop with a 0.5-second interval after Android's launch wait returned.
This is an existing-install, repeated process-cold run, not first-install startup.

| Measurement | Observed milliseconds |
|---|---:|
| Minimum | 232 |
| Median | 252 |
| p95, nearest rank over 20 samples | 304 |
| Maximum | 644 |
| Successful samples at most 3000 ms | 20 / 20 |

[Raw samples and device build](s21-startup-samples.json)

These are Android Activity display timings. They do not measure when the full
Home view, bundled illustration and actions become ready. NFR-01's full useful-
Home acceptance remains pending, as do move latency and gameplay frame-time
percentiles. Android distinguishes initial display from fully drawn interactive
content. [Android startup measurement guidance](https://developer.android.com/topic/performance/issues/launch-time)

Reproduce with the game open and the device unlocked:

```sh
python3 tools/measure-android-startup.py --adb adb --device ANDROID_DEVICE_ID
```

For WSL → Windows ADB, supply that executable path and the existing ADB port.
The helper aborts if the device locks or another app becomes foreground, records
no device serial in its output, and never sends lock-screen input.

## Clean source build gate

An isolated `git archive` export of commit 6621e61 built successfully using the
README's locked dependency resolution and hosted release command. No ignored
keystore, key.properties, prior app build or app .dart_tool directory was copied
into the source export. The existing WSL SDKs and external dependency caches were
reused. Gradle release assembly took 100.2 seconds.

The resulting APK was 59,388,017 bytes and its v2 signature verified. It uses the
README's development-signer fallback when no private submission signer is present.
It was not installed over the S21+ candidate. The submission APK remains the
existing privately signed 0.4.10 build with SHA-256 d45d9e2306ba263beb9e8517d8533fc96e99e6c83fb8a871d72888a9696198e3.
[Clean-build evidence](clean-build-verification.json)

## Package inspection

Installed package inspection confirmed version 0.4.10 / code 14, minimum API 29,
target API 36 and no DEBUGGABLE flag. The APK requests INTERNET and the app-specific
receiver permission; it requests no camera, location, microphone, contacts or
shared-storage access. No .jks, .keystore, key.properties or .env files were found
among APK entries. This is manifest/archive inspection, not a complete secret or
security audit. [Structured observations](s21-package-inspection.json)

## Campaign and offline checks

The physical L01 walkthrough passed floor/wall behavior, one-crate pushing,
Undo's step cost and non-rewinding time, paused timer stability, background plus
process restart with a nonzero board/history, and both Restart branches.

The initial QA attempt was observed at zero moves, and one acknowledged upward
floor move was already present before the guarded runner continued. At the wall,
Steps stayed at 1. Undo restored the start position and changed Steps to 2 without
rewinding elapsed time. A push then produced 3 steps. Pause froze the displayed
time at 02:18. Backgrounding, force-stop, restart and Continue restored that same
paused board, player and time. Resume → Undo produced 4 steps, proving history
was retained. Cancel Restart kept the board and 4 steps; confirming Restart and
immediately pausing showed 0 steps and 00:00 at the initial position.
[Structured campaign observations](s21-campaign-verification.json)

On L03, the setup L,L,U,R,R aligned both crates. Another R was blocked: Steps
remained 5 and the player stayed at displayed column 4 / row 4. The test attempt
was left paused. [Double-crate observations](s21-two-crate-verification.json) ·
[Physical screenshot](s21-two-crate-block.png)

The final network probe still reported airplane mode off and Wi-Fi on. Offline
score publication/reconnect was not run in this pass and remains pending the
requested device mode change. The existing campaign progress/best records and
verified Challenge were not reset. M-02 through M-05 now have S21+ evidence; the
Undo case uses an expanded sequence documenting its actual counters rather than
claiming the exact abbreviated sequence in the checklist was replayed.

## Test-runner maintenance

The existing clean-install integration runner referenced old text widgets for
Figma chapter/level cards and omitted the chapter intro. It now uses the current
semantics labels and skips the optional fresh chapter intro before selecting L01.
The runner must be executed on an isolated clean test installation. It is not
installed over this phone's existing signed release or treated as having passed
merely because the source was updated. Physical walkthrough evidence is separate.

AI assisted with the helper, test maintenance and this report.
