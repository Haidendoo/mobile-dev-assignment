# A02 verification report — final demo candidate

## Pause UI patch — 0.5.3, 9 December 2026

The full 140-test suite passed after the shared-menu redesign; 31 focused
interaction tests passed after excluding background controls, followed by 19
focused tests for the final spacing refinement. Analysis clean. Signed final
candidate installed on S21+; campaign save retained 3 steps/00:04 and the full
normal Daily action list is visible. [Pause evidence](pause-053-verification.json)
records the exact source, local checks, screenshots and separate CI status.
The versioned full functional walkthrough below remains unchanged.


## Final physical candidate — 0.5.2+20, 9 December 2026

[Final source CI](https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/48328730483)
passed analysis, formatting,140 Flutter tests, Deno checks and an Android build.
The signed release installed as an update on the S21+; source and checksum are
in the [build manifest](s21-052-build.json).

[Versioned physical report](s21-052-acceptance.md) records all 12 boards and 264
reference actions on 0.5.1, twelve stars/chapter unlocks, ending/recovery, actual
email linking and original-account restoration, Daily offline/retry with exact
85949ms, and the real phone/API-opponent Challenge draw. Final 0.5.2 smoke checks
cover its ending label, data preservation, independent/persisted audio, native
background audio, populated rankings, guide and picker Menu exit. The user
confirmed audible music/SFX. Phone is restored to the original account and save.

Three defects were found and corrected; the report distinguishes versions and
remaining actual-midnight/OTP-expiry, accessibility, performance and second-phone
limits. The following sections preserve earlier version-specific evidence.


## 9 December extension — 0.5.0+18

138 host tests passed with one worker, including account snapshot isolation,
legacy migration/rollback, Logout confirmation, daily persistence/retry and two
landscape sizes at enlarged text. Analysis clean. Deno verified 120 deterministic,
distinct solvable dates and type-checked the daily Edge function. Hosted daily
submit/replay/idempotency/ownership checks passed; fixture removed.
[Contract and mapping](account-daily.md) · [Hosted evidence](daily-hosted-verification.json)

Signed 0.5.0 APK built successfully in 96.2 seconds; its signing certificate matches
the previous release. [Build manifest](account-daily-build.json).
New physical account switching/Daily and actual midnight acceptance remain pending.
The following older candidate report retains its version-specific evidence.


Candidate source: 0.4.13+17, commit 7e43efa. The updated A01 v1.1-r1 report is the
baseline: 27 Must, four Should refinements, two excluded Could and 21 NFRs.

- Flutter analysis: passed. [Output](final-analysis.txt)
- Host tests: **130 passed**, one test worker, 32 seconds. [Output](final-host-tests.txt)
- New Auth regression: stalled response headers and stalled bodies time out;
  the next call succeeds using the same transport wrapper.
- Actual GoTrue SDK fixture: an expired session recovers in the same client after
  a hung connection; two concurrent refresh callers preserve the original owner.
- Score publisher: an explicit Retry during a failing request gets a new pass
  with the identical submission ID/payload and owner. No polling was introduced.
- Exact source clean-build and signed S21+ update passed. Physical same-process reconnect passed after unlock: private Refresh, linked
  Profile, network restoration and the existing save were retained. See
  [build](submission-build.json) and [Auth recovery](auth-recovery.md).

[Full requirement/AC/component/test/evidence matrix](acceptance-matrix.csv)
contains **54 rows**: 29 FRs, four Should refinements and 21 NFRs. A linked test
file does not imply every clause of an AC passed on a phone. Implementation,
automated coverage and physical acceptance remain distinct. Explicit local_score_client.dart/local_challenge_client.dart suites have separate
historical local-backend evidence and are not counted in the default 130 tests.
The separate
[manual checklist](manual-tests.csv) retains scenario-level physical limits.

## Existing real-device and service evidence

Campaign controls, Undo, Restart and saved nonzero history passed on S21+.
Real Gmail linking/sign-in retained the same identity and existing records.
An offline L03 completion survived process restart and uploaded exactly one new
receipt; repeated Refresh did not duplicate it. A S21+ Challenge was verified
against a second HTTP participant and restored its draw. This is not a
second-Android-device walkthrough. Leaderboard 0.4.12 was reviewed physically. A fresh live 0.4.13 L01 Challenge
also completed on S21+ with a separate API opponent: pending → draw, two verified
steps each, duplicate API retry and saved-result review passed.
[Live walkthrough](one-phone-challenge-demo.md).

## Remaining acceptance

Full useful-Home/input/audio/room timing, production TalkBack/contrast, physical
whole-campaign first launch and ending, different-account/real OTP expiry,
Challenge offline/clock-skew and a second Android client remain partial/pending.
Archive thumbnails/chapter filtering are incomplete; no approved Should deferral
is fabricated. Team contribution/review and AI declarations need confirmation.
