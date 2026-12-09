# S21+ acceptance — 9 December 2026

Final APK: **0.5.2+20**, Samsung Galaxy S21+ **SM-G996N**, Android **15 / API 35**,
landscape 2400×1080. Install used the existing signing key and preserved app data.
Original and second identities are anonymized below; no email, token or OTP is
included. The user entered real email codes directly on the phone.

## Version scope

| Version | Actual checks |
| --- | --- |
| 0.5.0 | Original campaign recovery; confirmed/canceled logout; Daily download, movement/Undo/restart; offline solve/recovery/pending upload; casual offline cache. Physical Daily restore/upload revealed zero-time defect. |
| 0.5.1 | Corrected Daily exact time/idempotency; first anonymous guest Level Clear preserved; linked second email; all 12 physical boards and 264 canonical swipes; chapter unlocks and 12 stars; ending replay/recovery; real phone/API-opponent verified Challenge draw; campaign/Daily/room identity isolation. |
| 0.5.2 | Signed update and Continue retained; corrected ending accessible label; independent audio controls and preference recovery; native background audio; guide and online rankings; picker Menu exit; second-account logout and original-account sign-in checks. |

The final patch changes the ending accessible label and version only relative
to 0.5.1. Game rules and account/Daily fixes tested on 0.5.1 are unchanged.
[Final source CI](https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/48328730483)
passed analysis, formatting, 140 Flutter tests, daily generator/type checks and an
Android build. Local 0.5.2 analysis and all six existing story tests also passed.

## Physical outcomes

| Area | Observation | Result |
| --- | --- | --- |
| Existing save | Original L01 player column 5 / row 2, 3 steps and 00:04 returned unchanged after process termination | Passed |
| Guest logout | Cancel retained linked profile; confirm opened a separate fresh guest save with no Continue | Passed |
| Chapter locks | Fresh guest chapter 2 showed 0/5 and named missing levels instead of inheriting original progress | Passed |
| First online guest | L01 two-swipe win retained result actions and published score after anonymous ownership adoption | Passed |
| Email link | User verified second email; its existing L01 star remained and original campaign was not imported | Passed |
| Full campaign | All twelve boards solved on the second identity with bundled reference action counts | Passed |
| Chapter progress | Chapters opened in order; completed card counts were 5, 4 and 3 | Passed |
| Ending | Evergreen Restored unlocked; replay restored the exact first dialogue line after process restart and completed via Next/Finish | Passed |
| Independent save | Second identity retained unfinished L02 at one step; original identity’s unfinished L01 was kept separately | Passed |
| Daily offline | Cached board and eight-action attempt restored offline after force-stop; full solution completed offline in 172 actions | Passed |
| Daily retry | Offline Submit stayed pending; reconnect published exactly 172 steps  / 85.949 s; repeat Submit retained one receipt | Passed after fix |
| Daily identity | Second identity started Daily at zero rather than seeing the original solved attempt | Passed |
| Casual cache | Wi-Fi and mobile data disabled showed cached rankings and explicit offline state | Passed |
| Online ranking | Populated rankings loaded; Choose level → Menu returned to More without a navigation loop | Passed |
| Challenge | Phone-created L01 joined by public API participant; both two-step results verified; final draw and saved-room navigation worked | Passed |
| Room isolation | Second identity’s My Rooms was empty despite original identity’s existing rooms | Passed |
| Audio settings | Music/SFX mute independently; music-off survived restart; original on/on and 95%/100% app volumes restored | Passed |
| Audio lifecycle | Android monitor showed one started music player foregrounded, zero backgrounded, one after resume | Passed |
| Hearing check | User confirmed both menu music and button effects are audible | Passed |
| Original sign-in | User verified original email; original L01 column 5 / row 2, 3 steps, 00:04 and solved Daily 172 steps  / 85.949 s restored exactly | Passed |
| Ending label | Final APK accessibility hierarchy reports Evergreen Restored instead of Locked | Passed |
| Permissions | Final release requests INTERNET and its app-scoped receiver permission; no dangerous Android permission | Passed |
| Tracked secrets | Credential-format scan of tracked text found no secret-key/CLI-token/credentialed PostgreSQL URL matches | Passed; limited scan |

Reference action counts: L01=2, L02=6, L03=10, L04=12, L05=25, L06=21,
L07=24, L08=31, L09=35, L10=34, L11=23, L12=41. These are known valid
solutions, not claims of shortest solutions. Swipes were sent to the background
outside the map, exercising the requested wide interaction area throughout.
Original campaign server receipts stayed **30**; the second identity owns its
own **12** campaign receipts. Daily and Challenge results are stored separately.

The phone was left at **Home on the original verified account**, with Continue
available. Original network and Music/SFX preferences were restored. The second
verified account retains its own 12 stars and unfinished L02 at one step on this device.

No app-scoped crash-buffer entry was found after the test-start snapshot. This
is an observed test-window result, not a claim that crashes are impossible.

## Defects found and corrected

1. **Daily elapsed time:** restored action replay rebuilt an Attempt with 0 time
   while the UI timer base retained 85 seconds. Direct Submit therefore sent 0.
   Restore now applies the persisted time to the immutable Attempt too. A seeded
   exact-time regression failed before correction and passes afterward. Physical
   receipt and leaderboard now agree on **85949 ms**.
2. **First guest win:** ownership adoption reloaded an unchanged campaign
   projection and cleared the live completed Attempt. The store now reports a
   reload only when active tables were actually replaced. Regression and physical
   first-guest win both pass.
3. **Ending accessible label:** its visual text reflected availability while the
   accessibility name stayed Locked. 0.5.2 binds both to the same availability.

Cleanup removed only the zero-time Daily receipt created during this run, after
verifying this identity initially had zero Daily receipts. The normal background
checkpoint retained its genuine measured time; the fixed APK then resubmitted
that same actual 172-action solution with 85949 ms. No pre-existing player receipt
or account was deleted. The verified second email remains a usable test account.

## Evidence and remaining limits

- [Structured device report](s21-052-verification.json), [final release manifest](../../deliverables/a02/release.json).
- [Daily pending offline](s21-daily-offline-050.png), [fixed daily ranking](s21-daily-leaderboard-051.png).
- [Verified Challenge draw](s21-challenge-draw-051.png), [first guest win](s21-guest-clear-051.png).
- [Ending](s21-ending-051.png), [completed world map](s21-campaign-all-complete-051.png).
- [Host tests](s21-051-tests.txt), [analysis](s21-051-analysis.txt), [11 hosted regression checks](s21-051-hosted-regression.json).

No real midnight crossing or ten-minute OTP expiry was waited out. A second
physical Android client was unavailable; the Challenge opponent used real public
APIs. Fresh-install physical testing was not destructive to the owner’s existing
installation. Full TalkBack/contrast/font-scaling and quantitative performance
threshold sampling remain separate acceptance work. Optional Archive thumbnails
and chapter filtering are still incomplete. Functional walkthroughs, reference
solutions and a limited secret-pattern scan do not establish competition-grade
anti-cheat or a comprehensive security audit.
