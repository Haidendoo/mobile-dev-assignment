# Gameplay input during timer checkpoints — 3 December 2026

Version 0.4.11+15 fixes input cancellation during clock-only autosaves in campaign
and Challenge play. A physical offline L03 sequence on 0.4.10 accepted five of
six intended swipes. That observation alone does not identify the timing cause;
two controlled regressions reproduced a lost move and a cancelled active swipe
while a checkpoint write was deliberately held open.

The ViewModel retains the existing exclusive storage writer. Input arriving
while a timer-only save is pending waits for that save, then rechecks paused,
solved and error state before changing the board. The UI uses `inputBusy` so a
clock-only write does not disable an active swipe. Other action writes retain
their existing busy behavior. Pause and failed writes still prevent a waiting
move from changing the acknowledged board. Challenge actions retain their trace
and session checks.

## Verification

- Both added campaign/gesture regressions failed against the original behavior
  with an expected one-step move remaining at zero.
- All 124 host tests passed after the fix; analysis was clean.
- Additional tests cover Pause and storage failure during a campaign checkpoint,
  and checkpoint/pause behavior in Challenge play.
- The signed hosted release built and installed as an update on S21+ with
  versionCode 15 / versionName 0.4.11. No app data was cleared.
- The preserved L03 attempt completed offline at 19 steps; all nine remaining
  swipes outside the map were accepted. Restart reopened cached rankings.
  Reconnect upload is pending; see
  [the structured device record](s21-offline-verification.json).

These tests verify controlled asynchronous behavior. They do not establish
physical input-latency percentiles or replace the remaining performance checks.
