# Leaderboard presentation update — 3 December 2026

Version 0.4.12+16 replaces the oversized empty-state composition with a compact
ranking layout. It reuses the bundled Dusk forest illustration, cream/gold/green
palette and app typography. A level/personal-best card sits beside aligned
rank/player/steps/time columns; first place has a gold accent. Loading, empty,
error and cached/offline states retain Refresh, Choose level and Menu exits.
Times retain millisecond precision. Long player names truncate visually while
row semantics retain the full name and result. Menus use the existing routes
and button-click feedback; the ranking APIs and ordering are unchanged.

## Verification

- Analysis passed and all 126 host tests passed.
- Two new layout checks scroll all 20 results at 640×360 and 853×384 with 1.3x
  text and long names, then exercise all three header actions.
- Existing navigation checks cover loading, empty, error, offline, cached and
  populated rankings and ensure Menu and the picker exit correctly.
- The signed release built in 99.3 seconds and installed as 0.4.12 / code 16
  on S21+ without clearing game data. The physical screen was inspected for
  column alignment, personal-best visibility and control spacing.
  [S21+ screenshot](s21-leaderboard-0412.png)

## Workstation limits

Gradle uses a 2 GB Java heap and at most two workers, with parallel projects and
persistent daemons disabled. Kotlin compilation shares the Gradle process.
These settings reduce concurrent memory pressure alongside VS Code. The bounded
release build passed; for future full host tests use
`flutter test --concurrency=1`. Tests and release assembly run sequentially.
