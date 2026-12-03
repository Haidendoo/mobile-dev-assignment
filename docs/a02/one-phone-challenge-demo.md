# Live Challenge with one Android phone

Use S21+ as the first player and a separate anonymous HTTPS API identity on the
laptop as the opponent. This demonstrates the real Auth/RPC/Edge workflow; it is
not a two-Android-UI test. No admin key, SMTP or second phone is required.

## Repeat during the demo

1. Phone: More → Challenge → Create room. Keep L01 / First Steps and create it.
2. Read the eight-character invite code from the room screen.
3. In the VS Code WSL terminal, from the repository root:

```sh
python3 tools/challenge-demo.py join
```

Enter the code when prompted. Alternatively:

```sh
python3 tools/challenge-demo.py join PHONE_CODE
```

Replace PHONE_CODE with the real code; do not copy a code from a previous room.

4. Phone: Refresh → Open puzzle → Resume. Swipe right twice.
5. Phone: Verify result. Expect **Verified · pending**: the server accepted the
   phone's legal solution and is waiting for the other participant.
6. Laptop:

```sh
python3 tools/challenge-demo.py finish
```

The helper submits the bundled canonical solution through the real Edge verifier.
It saves the submission ID and exact payload before sending, so Retry is safe.
For L01 both players use two steps; the expected outcome is draw.

7. Phone: Refresh result. Expect **Verified · draw**. Back to room shows completed;
   Review saved attempt restores the verified result.
8. Optional duplicate demonstration:

```sh
python3 tools/challenge-demo.py finish
python3 tools/challenge-demo.py status
```

The repeated finish returns duplicate with the same accepted steps. No new phone
build or background process is needed. Challenge attempts are separate from the
saved campaign; Heartwood Passage was not replaced by this walkthrough.

## State and limits

The helper uses only app/config/supabase.hosted.json's public configuration.
Private guest credentials and room-bound UUID/payload state are saved under
ignored .toolchains/supabase/demo-opponent.json with owner-only permissions.
Do not commit/share that file or delete it to retry a pending submission.
A later join can use the same API guest for a new phone-created room. The guest
and these completed rooms are retained as demo history; no existing player data
is cleaned up. Timed-out requests should be retried with the same private state.

If the phone reaches the result first, show pending before running finish. If
Internet fails, keep the saved attempt and use the already verified room for a
fallback. The helper intentionally automates the second player's canonical moves
for demonstration and labels itself as an API client.

[Recorded live result](one-phone-challenge-verification.json) ·
[Phone pending](s21-live-challenge-pending.png) ·
[Phone draw](s21-live-challenge-draw.png)
