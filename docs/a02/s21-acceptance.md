# Samsung Galaxy S21+ acceptance — 2 December 2026

## Device and artifact

The user connected the physical demo phone over USB and authorized Windows ADB.
The release APK was installed successfully. No previous game installation was
found; app data was not cleared. First launch was observed with airplane mode enabled and Wi-Fi disabled.
The app reached Home without an online account. The user then completed L02
offline; its result showed 14 steps, 00:09 and an upload-pending state.

| Field | Observed value |
|---|---|
| Manufacturer / model | Samsung / SM-G996N (user's Galaxy S21+) |
| Android / API | Android 15 / API 35 |
| OS build | AP3A.240905.015.A2.G996NKSSBHYK5 |
| Security patch | 2025-11-01 |
| ABI | arm64-v8a |
| Physical display | 1080×2400 pixels |
| Density | 450 dpi |
| Kernel MemTotal | 7,373,724 kB |
| Initial app | edu.hcmut.forest_sokoban, 0.4.4, version code 8 |
| APK configuration | Signed release with hosted Supabase configuration |
| APK SHA-256 | b0c5daad0937e079df5878615be79c32a64cd1312d420a02e81997ab8a008ea7 |
| Package flags | HAS_CODE, ALLOW_CLEAR_USER_DATA; DEBUGGABLE absent |
| Requested permissions | INTERNET and app-specific signature receiver permission |

The package requests no location, camera, microphone, contacts or shared-storage
permissions. This is a manifest/package inspection, not full security acceptance.

## Test sequence

1. First launch offline, intro and L01 completion without an online account.
2. Movement, blocked moves, pushes, Undo cost and Restart confirmation.
3. Pause/background, process restart and Continue with nonzero progress/history.
4. Physical listening, independent Music/SFX controls and background silence.
5. Menu, chapter, guide, settings, profile and ranking exit paths.
6. Restore connectivity, publish the offline result, retry and inspect rankings.
7. Challenge operations and a second participant on the emulator or another phone.
8. Release startup measurements, layout, enlarged text and accessibility.

The initial activity launch was COLD with TotalTime 1057 ms and WaitTime 1069 ms.
These are Android activity launch measurements from one run, not a 95th-percentile
Home-interactivity benchmark. [Offline first-launch screenshot](s21-first-launch.png)

The attempted scripted Undo/Restart walkthrough stopped when the game was no
longer foreground. It is not recorded as passed. Further testing paused after
the user reported letterboxing, a small swipe area and missing button sounds.
Manual cases remain pending until their expected behavior is observed. Hosted OTP email still requires SMTP.
Do not equate activity launch timing with complete startup acceptance or emulator
checks with physical-device results.


## Feedback corrections in 0.4.5

- Native Android immersive mode hides system bars with transient edge-swipe
  access. The scene uses the full viewport and extends the existing forest
  illustration into the margins, retaining the reference control layout.
- Campaign swipes are accepted across the left 75% of the scene, with the Undo
  hit area and right-side controls excluded. A single gesture owner prevents
  duplicate moves; board accessibility actions remain available.
- A shared UI feedback scope reaches Figma controls, saved Home, native buttons
  and route dialogs. UI clicks respect foreground state and the saved SFX switch
  and volume, including Resume while gameplay audio is paused.
- The supplied 103 ms menu click was normalized from approximately 0.20 to 0.80
  peak without clipping or changing its format/duration. A short pending click
  can be replayed once its SoundPool sample finishes loading.

Analysis and all 96 host tests passed. Physical visual, touch and listening
acceptance for these corrections requires the updated release on the S21+.


## Actual map enlargement in 0.4.6

The user rejected 0.4.5 because the map itself still occupied the small reference
rectangle. The clarified requirement is larger visible tiles and board, not only
more gesture coverage. The campaign stage now fits the square-cell map into the
landscape height and moves HUD and controls to a right-hand rail. Pause, Undo
and Restart retain 48 dp minimum height and remain visible at 1.3x text.

All 102 host tests passed, including six actual rendered-grid size checks across
three chapters and two landscape sizes. The 0.4.6 signed hosted release was
installed as an update. Its Activity launch reported 464 ms while the phone was
locked; that sample is excluded from startup/interactivity acceptance. The user
has been asked to unlock the device and inspect the new map before acceptance.


## User-selected full-width layout and completion flow in 0.4.7

The 0.4.6 side rail was not the requested layout. The user chose to show every map
cell, stretch cell widths to fill the horizontal viewport, and place controls and
information in a top toolbar. Player and crate sprites retain their proportions.
The six geometry cases now check full width below that toolbar, rectangular cell
spacing and original sprite aspect ratios rather than square cells.

The user also reported an awkward Level clear transition. The result now reveals
in place above the completed board after push feedback finishes, with a stable
score-status row. Pending chapter story waits for an explicit result action.
Analysis and all 104 host tests passed. The new candidate requires a physical
layout and victory-flow retest before acceptance.

The user was observed completing L08 offline on 0.4.6 with 39 steps in 00:27 and
an upload-pending result. [Observed result](s21-offline-L08-result.png)


## Latest decision: centered square map in 0.4.8

The user rejected the stretched cells from 0.4.7 and requested the previous square
shape, centered and enlarged as much as possible, with gestures also accepted
outside the map. The candidate now fits the complete square-cell grid beneath
a 56 dp top toolbar; both empty side margins are interactive. Existing save data,
level definitions, fullscreen presentation, button SFX and the smoother Level
clear overlay are retained.

Analysis and all 106 host tests passed. Eight measured layouts cover four levels
across two landscape sizes at 1.3x text. They verify square cells, maximum fitting
size, centering and accessible toolbar bounds. Gesture checks cover both margins,
the map, toolbar exclusion, Undo and pause. Final visual/touch/listening acceptance
on the physical S21+ remains pending the user's feedback.


The signed 0.4.8 release update installed successfully on the S21+ using the
existing signer without uninstalling or clearing data. Package inspection
confirmed version name 0.4.8 and version code 12. APK SHA-256:
`21b8259928dadd0959f98de26f926735635821ae1d4df4402f7b9455176d1fcb`.

After the update, the foreground UI exposed the preserved L09 campaign attempt
(49 steps and 1/3 goals) with the new top toolbar. A screenshot attempt overlapped
user navigation, so no gameplay-layout screenshot from that attempt is retained
or treated as physical visual acceptance. No moves were injected during this
inspection.


## Online follow-up and 0.4.9 — 2 December 2026

The user provisionally accepted the centered square-cell map and requested
continued online/backend work. Wi-Fi was enabled with user authorization.
The hosted L01 leaderboard displayed the phone account's personal best of
2 steps / 2.423 seconds. This observes a real phone-to-hosted read and publication;
full multi-level retry, cache and two-device Challenge acceptance is still pending.

Release 0.4.9+13 installed successfully without uninstalling or clearing data.
Its signature verified and all 113 host tests passed. It adds persisted room-list
pages, stale-account callback guards, readable Challenge errors and bounded
ranking loads. [Detailed online evidence](online-hardening.md)

The updated 0.4.9 app fetched the expected empty My Rooms list. After backend
fixture cleanup, refreshing the leaderboard showed one real player and one
finish, with the same 2-step / 2.423-second personal best.
[Physical 0.4.9 leaderboard evidence](s21-hosted-leaderboard.png)


## Challenge verification on 0.4.10

The real APK created L01, retained its hosted guest and room across the update,
solved using two outside-map swipes, and received server verification. A separate
HTTP guest completed the same room; Refresh result displayed a draw. Both
verified counts were 2. The phone's accepted attempt and final outcome restored
through Review saved attempt after process restart, without replaying.
[Detailed scope and evidence](challenge-acceptance.md)

This is a physical APK plus a hosted API partner. It does not claim a completed
two-Android-device walkthrough or a physical offline/reconnect test.


## Hosted email core flow

The user received and directly entered real Gmail codes for guest linking and
same-account sign-in. Backend checks confirmed one account, the original Auth ID,
confirmed email and preserved record counts. Linked Profile and the original
personal-best/Challenge APIs worked after process restart. The local L03 Continue
entry remained present. Resend cooldown and short-code validation passed.
[Evidence and untested negative/new-device cases](hosted-email-acceptance.md)
