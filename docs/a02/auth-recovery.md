# Auth reconnect recovery — 0.4.13+17

An earlier S21+ run showed public rankings recover after a long offline interval
while private best/upload remained unavailable until process restart. Source
inspection found an unbounded HTTP transport under the shared SDK token-refresh
future. Controlled tests reproduce the stalled-header/body and shared-refresh
paths; they do not establish that every original device failure had this cause.

## Change

`DeadlineHttpClient` bounds actual Auth HTTP headers and response-body completion
to ten seconds and closes the request's client on timeout. A fresh connection
pool is used for each request. It does not replay requests or create a new user;
GoTrue still controls refresh-token retries, rotation and permanent-invalid-token
behavior. The SDK may retry a transient failure within its own bounded backoff
window; ten seconds describes one HTTP request, not the entire SDK retry window.

The score publisher services an explicit Flush/Retry arriving while an older
request fails. UUID, payload and owner binding remain unchanged. No polling or
background sync was added. An absent user/session cannot publish another owner's
bound queue. Temporary network errors do not delete local progress or credentials.

## Evidence

- Real loopback HTTP tests cover stalled headers and stalled bodies; a subsequent
  request succeeds with the same wrapper.
- A real GoTrue SDK fixture starts expired, shares an in-flight refresh between
  two callers, loses one connection and recovers the same owner without restarting.
- A queued score retried during a failed request sends the identical payload/ID
  and ends synced after a valid ACK.
- All 130 host tests and analysis passed. [Full results](test-report.md)
- Exact committed source 7e43efa built from a clean archive. The delivery was
  re-signed with the existing project key. [Build record](submission-build.json)
- Physical S21+ follow-up passed: public cached rankings remained available
  without an active network; after reconnect, Refresh restored private best in
  the same Android process. Profile remained linked, Heartwood Passage remained
  available through Continue, and original Wi-Fi/mobile-data settings were restored.
- No new campaign attempt was created and no phone token expiry was forced. The
  expired-token case is proven by the controlled SDK fixture, not by a forced
  phone expiry. [Structured physical result](s21-auth-recovery.json)
