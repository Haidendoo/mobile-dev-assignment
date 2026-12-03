# S21+ offline score acceptance — 3 December 2026

Device: Samsung Galaxy S21+ / SM-G996N, Android 15 / API 35. The cache snapshot
was first checked on 0.4.10+14; completion and process restart used the signed
0.4.11+15 update. App data was preserved throughout.

## Passed

- Wi-Fi was disabled and Android reported no active default network. The sampled
  airplane-mode setting was `0`; these results establish disconnected operation,
  rather than a verified airplane-mode setting.
- Leaderboard showed Offline, the saved timestamp and the original L01 row.
  [Cache screenshot](s21-offline-ranking.png)
- Continue restored L03 paused at ten acknowledged steps. Resume and nine legal
  swipes outside the map (`DRUULLDLU`) completed it at 19 steps / 05:55.
- The result showed Saved on this device and Upload pending · Tap to retry.
  [Offline result](s21-offline-result.png)
- One explicit retry while disconnected kept the result pending.
- After force-stop and restart, Home offered Play rather than Continue for the
  completed attempt; offline cached rankings still opened.
- A read-only server query still returned exactly the eight original receipts,
  with every original receipt retained. The offline result had not uploaded.

## Reconnect result

The user restored Wi-Fi and Android reported an active default network. Public
rankings refreshed, but Auth-dependent personal best/publication did not recover
in that same process during the observed retries. Profile still showed Email
verified / Linked account. After an online force-stop and restart, the personal
best read succeeded and the queue uploaded exactly one new L03/v1 receipt:
**19 steps / 355744 ms**. All eight original receipts remained present.

This proves the score outbox survived process restart and publication eventually
succeeded. It does not establish immediate Auth recovery in the original offline
process. For tomorrow's demo, if public rankings work but personal data remains
unavailable, reopen the app with network enabled, then Refresh.

Two additional explicit online Refresh operations kept exactly nine server
receipts with the same IDs: eight original results and this one new offline
completion. No duplicate was created. Rankings timeout/error and
physical Challenge offline retry remain separate cases. No app database was
cleared or score fixture inserted to simulate the physical result.

[Structured record](s21-offline-verification.json)
[Timer-save input regression discovered during this run](checkpoint-input.md)
