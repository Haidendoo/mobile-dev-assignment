# A02 submission checklist — 9 December 2026

## Ready

- [x] Final signed **0.5.3+21** APK: `deliverables/a02/Forest-Sokoban-0.5.3.apk`.
- [x] Version, checksum and v2 signature verified; updated S21+ without clearing data.
- [x] App source `702ebec`; [source CI](https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/48335981811) passed formatting, analysis, 140 host tests, Deno checks and an Android build from checkout.
- [x] Original account restored; campaign L01 retained 3 steps/00:04 through account switching and APK updates.
- [x] All 12 physical campaign solutions, chapter unlocks, 5/4/3 completion stars and ending/recovery tested on 0.5.1; versioned final 0.5.2 smoke checks recorded.
- [x] Real two-email link/sign-in and separate campaign/Daily/room ownership verified.
- [x] Daily offline solve/recovery/reconnect; exact 172-step/85949ms result and one receipt after Retry.
- [x] Real S21+/API-opponent Challenge verified draw; online/cached leaderboard and Menu exits checked.
- [x] User confirmed audible menu music and button SFX; independent audio preferences and native background behavior verified.
- [x] Final 0.5.3 pause menus reviewed on S21+; full normal Daily action list visible. Local 31 focused interaction tests and 19 final spacing tests passed in addition to the full suite.
- [x] README, API migrations/functions, change log, requirement/manual-test matrix and versioned evidence in the repository.
- [x] One English demo guide: `docs/a02/demo-runbook.md`.
- [x] Names/IDs and AI assistance scope recorded in `contributions-and-ai.md`.

## Files to submit

1. Upload **Forest-Sokoban-0.5.3.apk** as the installable Android application.
   If the course portal rejects APK extensions, follow its allowed ZIP/Drive-link
   format; the APK inside must remain the exact verified 0.5.3 file.
2. Include the repository link and branch `feat/campaign-score-backend` so the
   assessor can read source and reproduce the build using README instructions.
3. Include or link the test report/evidence, demo guide and team/AI declaration
   if the portal asks for supporting documents. Do not substitute an APK for
   required source, README or contribution evidence.
4. Submit through the course’s stated portal and naming convention. No Play Store
   or App Store publication is required by the supplied rubric.

## Team actions before submission

- [ ] Both members fill **actual contributions and reviews** in `contributions-and-ai.md`; placeholders are not a declaration of completed work.
- [ ] Rehearse the demo and explain the implementation each member presents.
- [ ] Verify any course-specific declaration and asset-credit requirements.
- [ ] Charge the S21+, check sound and Internet, and keep an offline APK copy.

## Honest acceptance limits

Actual midnight Daily rollover and real OTP expiry were not waited out. A second
physical Android client was unavailable; Challenge used a real API participant.
Fresh-install physical reset was avoided to preserve existing user data. Full
TalkBack/contrast/font-scale coverage and quantified performance thresholds remain
separate acceptance work. Optional Archive thumbnails/chapter filtering remain
incomplete. See `s21-052-acceptance.md` and `pause-menu.md` for version-specific scope.

Do not uninstall or clear the user’s phone for a demo. Local campaign saves are
per identity on this installation, with no cross-device campaign synchronization.
Campaign works offline; hosted online features require Internet and an available
Supabase project. No laptop or USB cable is required after installation.
