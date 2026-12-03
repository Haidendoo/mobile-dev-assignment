# Hosted email core-flow acceptance — 2 December 2026

The actual signed 0.4.10+14 APK on the Samsung Galaxy S21+ completed Gmail SMTP
email linking and same-account OTP sign-in. The user confirmed receipt in the
real inbox and entered both codes directly in the APK. No OTP, inbox address,
SMTP password or user token is included in the evidence.

## Observed checks

| Check | Result |
|---|---|
| Guest → linked email | Passed; the original Auth ID remained unchanged and the user became non-anonymous with confirmed email. |
| Duplicate account prevention | Exactly one Auth account matched the linked inbox after both operations. |
| Owned records | The same account retained eight campaign receipts, one Challenge room and one Challenge receipt. |
| Sign in using a new email code | User confirmed success; the server recorded a new sign-in event for that same Auth ID. |
| Immediate Resend | The APK showed the resend cooldown message. No bypass of the timer was attempted. |
| Incomplete code | A three-digit test value was rejected locally. Only that known test value was cleared before the user entered the real code. |
| Process restart | Profile restored Email verified / Linked account and kept Link email unavailable. Home retained Continue for Two Deliveries. |
| Linked-session private best | The original L01 personal best loaded through the authenticated API: 2 steps / 2.423 seconds. |
| Linked-session Challenge | My Rooms returned the original completed L01 draw, and Review restored its accepted two-step attempt. |
| Public presentation | The existing generated guest display name remained unchanged; email was not exposed in the ranking row. |

The SMTP provider and both OTP templates were configured and read back earlier.
The approved six-digit, 600-second code policy, required verification and secure
email changes remained enabled. Neither the APK nor the API contract changed.
[Sanitized structured evidence](hosted-email-verification.json)

## Scope limits

This is real-inbox delivery plus linking and sign-in on the existing S21+ install.
A different linked-account switch, clean-install/new-device recovery and waiting
for a real ten-minute code expiry were not physically exercised in this pass.
Local Mailpit, client and unit tests retain their existing negative-case coverage.
Restoring the linked session is functional evidence, not a complete OS Keystore
security assessment.

AI assisted with configuration inspection, the guarded device tests and this
report. User inbox confirmation and code entry were performed by the user.
