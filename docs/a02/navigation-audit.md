# Navigation and UX audit — 1 December 2026

The user reported being trapped between the leaderboard and its level picker.
Version 0.4.4 addresses the missing exit and reviews the other active screen
families against their handlers. Existing Figma artwork is retained; the new
Menu button provides a functional exit on ranking screens.

## Findings and changes

- The leaderboard had only Refresh and Choose level. The picker returned to
  that leaderboard, which provided no visible path to the menu. Both now have
  an always-available Menu button that opens More. Picker Back still returns
  to the selected leaderboard; Menu exits directly from either screen.
- Android Back previously sent most screens straight Home, while visible Back
  followed other routes. Both now use the same parent routing. Gameplay Back
  pauses first; Back again from the pause view returns Home with the save kept.
- Ranking rows now leave room for the Menu button. The exit remains usable
  during loading, empty results, error, offline, cached and populated states.
- Leaving rankings invalidates the pending load. A late response cannot change
  the destination screen. Opening a Challenge puzzle checks that the user is
  still in its room before navigating after an asynchronous restore.
- A Challenge room without a snapshot now offers My Rooms alongside its error.
- The Create Challenge puzzle dropdown overflowed with long level names in a
  narrow panel. It now expands to the panel width and truncates the selected
  text to one line without pushing its arrow or controls out of bounds.
- Unimplemented prototype controls (PoC Overview and guide Recovery examples)
  are hidden from the active menu/guide. Existing demo-only error and ending
  preview controls remain hidden. No game or server requirements were removed.

## Screen mapping reviewed

| Screen family | Entry | Visible exit / Android Back |
|---|---|---|
| Home | Launch, pause Home, World Map Home | More opens menu; Android Back may close app |
| More | Home More, ranking Menu | Back → Home |
| World Map | Home Play, More Chapters, completion Levels | Home → Home; Android Back → Home |
| Chapter cards and chapter locks | World Map chapter | World Map / Android Back → World Map |
| Campaign gameplay | Card, Continue, next/replay | Pause → Resume/Home; Android Back pauses first, then Home |
| Campaign completion | Winning move | Levels → World Map, Replay → same level, Next → next available level |
| Leaderboard, all data states | More Leaderboard, picker selection | Menu → More; Android Back → More |
| Ranking level picker | Leaderboard Choose level | Back → leaderboard; Menu → More; Android Back → leaderboard |
| Guide and details | More How to Play, More rules | Details Back → guide; guide Back → More |
| Settings | More Settings | Back / Android Back → More |
| Profile | More Profile | Back / Android Back → More |
| Email/OTP forms | Profile Link email or Sign in | Cancel / Android Back → Profile; successful verification → Profile |
| Challenge Hub | More Challenge | Back / Android Back → More |
| Create, Join and My Rooms | Challenge Hub | Cancel/Back / Android Back → Hub |
| Challenge room | Create, Join, My Rooms selection | My Rooms / Android Back → My Rooms |
| Challenge puzzle and result | Room Open puzzle / Review | Back to room / Android Back → room; separate attempt is saved |
| Story Archive | World Map Story Archive | World Map / Android Back → World Map |
| Story viewer | Chapter intro, pending story, Archive replay | Next/Skip follow the persisted destination; Android Back uses Skip |
| Confirmations | Restart or replacement | Confirm applies the action; Cancel or Android Back cancels |

This table records handler review. It does not claim that every row has completed
physical-device acceptance. Existing story/account/Challenge tests cover their
main flows; the new navigation tests specifically cover escape and back behavior.

## Regression coverage

`app/test/navigation_audit_test.dart` covers the reported two-screen cycle in
six ranking states, both direct Menu exits, hardware Back, menu leaf screens,
guide detail return, late ranking completion after exit, and campaign pause/save
preservation. Ranking states are exercised at 640×360 using the real view model
and an in-memory repository, with no production data changes.

`app/test/challenge_widget_test.dart` additionally checks Create/Join/My Rooms
return paths using visible controls and Android Back, and the missing-room exit.
The complete host suite also retains existing checks for confirmation dialogs,
email cancellation, story return destinations and independent Challenge saves.

Analysis reported no issues and all **92 host tests passed**, including twelve
new navigation/Challenge regressions.

## Android verification

The hosted debug APK 0.4.4 was installed as an update on the existing API 37
emulator. SQLite comparisons confirmed the saved campaign, progress and score
rows were unchanged. These runtime paths passed:

- Leaderboard → Choose level → Back → Menu → More.
- Leaderboard → Choose level → Menu → More.
- Android Back from picker → leaderboard → More.

[Leaderboard exit](navigation-leaderboard-emulator.png) ·
[Picker exit](navigation-picker-emulator.png)

The emulator briefly returned unavailable UI-automation hierarchies during
startup; fresh hierarchy retries subsequently completed the walkthrough.
This is not physical-device timing or startup acceptance.

## Remaining acceptance work

Custom SMTP and real hosted email delivery remain pending. The Samsung S21+
still needs a complete release walkthrough, startup measurements, physical audio
review, enlarged-text/TalkBack checks and two-device Challenge acceptance.
Challenge deadline-race stress tests and remote CI verification remain pending.
This navigation fix does not mark the entire A02 submission accepted.

AI assisted with the audit, fixes, regression tests and documentation.


## Physical-device follow-up — 2 December 2026

The 0.4.8 candidate keeps the reviewed routes and replaces the campaign stage
with a maximally fitted centered square-cell map below a top toolbar. Swipes
work outside the map, excluding the toolbar. Level clear appears over the same
completed board; pending chapter story waits for a result action. Analysis and
106 host tests passed. [Physical-device feedback and acceptance](s21-acceptance.md)
records which checks were observed and which remain pending.


## Challenge result review — 0.4.10, 2 December 2026

Challenge puzzle → Verify result → Refresh result now shows the latest room
outcome without modifying the original verified receipt. Back to room refreshes
the selected room; Review saved attempt restores its cached final outcome.
Closed unfinished attempts expose a read-only view and Back to room. The shared
square-map stage accepts margin swipes and separates top-toolbar gestures.
[Tests and physical walkthrough scope](challenge-acceptance.md)


## Single-device campaign route evidence — 2 December 2026

The S21+ passed gameplay → Pause, Restart → Cancel/Confirm, Android Home →
process restart → Continue, and Resume → restored Undo. The nonzero board,
3-step counter, paused 02:18 timer and Undo history survived process restart.
L03 additionally confirmed that pushing two adjacent crates is blocked without
incrementing Steps. [Full observations and limits](single-device-acceptance.md)
