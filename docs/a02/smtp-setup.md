# Hosted SMTP setup for the demo — 2 December 2026

Status: the user configured Gmail SMTP on 2 December. The SMTP host/port and
OTP templates were verified through the Management API. The user received both messages and verified Link email and Sign in on the S21+.
Same-ID ownership and session restoration passed. [Acceptance record](hosted-email-acceptance.md) The existing hosted APK already supports guest linking and six-digit
email sign-in. SMTP is configured in Supabase; its password does not belong in
the app, Dart defines, repository or chat.

## Option for a small course demo: Gmail SMTP

If a personal Gmail account is available, its SMTP service can be configured with
an app password. A dedicated project mailbox keeps the sender identity separate.
Google requires 2-Step Verification for creating app passwords. Organization,
Advanced Protection or security-key-only accounts may not expose this option.
See [Google app-password requirements](https://support.google.com/accounts/answer/185833?hl=en).

1. Open the Google Account's Security settings and enable 2-Step Verification if
   needed. Open [App passwords](https://myaccount.google.com/apppasswords), create
   an entry named Forest Sokoban SMTP and copy the generated app password.
2. Open the Supabase project, then Authentication → Email → SMTP settings (the
   exact menu grouping may vary). Enable custom SMTP and enter the fields below.
3. Save the configuration. Enter the app password directly in the Supabase SMTP
   password field; it is distinct from the normal Google account password.

| Field | Value |
|---|---|
| Sender email | The Gmail address used for SMTP authentication |
| Sender name | Forest Sokoban |
| Host | smtp.gmail.com |
| Port | 587 |
| Username | The full Gmail address |
| Password | The generated Google app password |

Port 587 uses STARTTLS. Port 465 uses implicit TLS and can be used if required by
the provider/client setup. [Google SMTP addresses and ports](https://developers.google.com/workspace/gmail/imap/imap-smtp)
[Supabase Google SMTP notes](https://supabase.com/kb/troubleshooting/using-google-smtp-with-supabase-custom-smtp-ZZzU4Y)

This is a low-volume course-demo option. For a public release, use a transactional
email provider with an authenticated sending domain and review its delivery and
sending limits. [Supabase SMTP configuration](https://supabase.com/docs/guides/auth/auth-smtp)

## Match the game's OTP contract

After SMTP saves successfully, set both Magic Link and Change Email Address
email templates to the contents of `supabase/templates/code.html`. The English
message contains `{{ .Token }}` so the recipient enters a code in the app.
[Supabase template variables](https://supabase.com/docs/guides/auth/auth-email-templates)

Keep the approved six-digit OTP length, 600-second expiry, required email
verification, secure email changes, Anonymous Sign-ins and Manual Linking.
Do not disable confirmation to work around delivery errors. Retain the existing
send/resend cooldown and review the SMTP/email rate limit before repeated tests.

## Verify on the S21+

1. More → Profile → Link email. Use a real inbox that is not already linked to a
   different account. Receive the code and verify it in the app.
2. Confirm the hosted guest keeps the same identity and previous scores/room
   access after linking. Record success without publishing credentials or codes.
3. Request sign-in for that linked address and verify the new code. Test an
   invalid code, the resend cooldown and expired-code behavior separately.
4. A new unlinked email should use Link email first; Sign in is for recovering an
   existing linked account. Do not treat a nonexistent-account error as SMTP failure.

Check spam and Supabase Auth logs for a failed delivery. If Google returns a
credential error, verify the full username, matching sender and generated app
password. If App passwords is unavailable, use an eligible mailbox or another
SMTP provider; do not disable account protection. For another deployment, accept delivery only after a real inbox and the APK
complete this walkthrough.
