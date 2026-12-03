# Forest Sokoban — Android demo candidate

Candidate: **0.4.13+16**, Android 10+, landscape. Device checked: Samsung Galaxy
S21+ (Android 15). The APK uses the configured hosted Supabase backend for online
features; campaign, stories, settings and pending scores work locally.

- APK: `Forest-Sokoban-0.4.13.apk` (local delivery artifact; excluded from Git).
- Checksum: `SHA256SUMS`; artifact metadata: `release.json`.
- Launch/install/build: `bash tools/s21-demo.sh open|install|build` from repo root.
- [Six-minute demo and fallback](../../docs/a02/demo-runbook.md).
- [Build and signing instructions](../../docs/a02/android-release.md).
- [Current evidence and limits](../../docs/a02/checkpoint.md).

Install the APK on the teacher's Android device and allow this one installation
source if prompted. An existing copy signed with another key cannot be updated
in place; use a separate test installation or keep its data until removal is
intentionally approved. No Supabase dashboard login or developer SDK is needed
for normal use. Keep the backend available for online features.

This directory is a demo candidate, not a claim that every rubric acceptance
case has passed. Member names, actual contribution/AI declarations and final
submission metadata must be supplied by the team.
