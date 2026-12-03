# Oral defence notes

1. **What does the app solve?** Short offline-friendly puzzle sessions: move one
   tile at a time and push every Light Seed onto a restoration altar.
2. **Architecture?** Flutter View → ChangeNotifier ViewModel → pure Dart rules and
   repositories → SQLite or Supabase. Constructor injection enables isolated tests.
3. **Patterns?** MVVM for presentation; Repository for data access; Observer through
   ChangeNotifier; snapshot history for Undo; durable outbox for eventual upload.
4. **Why SQLite?** Durable offline state and a transaction covering progress/best,
   score outbox and save removal. UI acknowledges a change after commit.
5. **Undo/time?** A successful Undo costs one step and restores board history;
   time never rewinds. Pause/background stops active time. Server deadlines do not stop.
6. **What happens offline?** Campaign/story/audio/save work locally; results remain
   pending. Explicit startup/Refresh/Retry publishes when online. There is no
   background sync or campaign cloud-progress recovery promise.
7. **What prevents duplicate scores?** A fixed submission UUID and payload, pinned
   owner, server uniqueness and accepted/duplicate ACK before marking synced.
8. **Why can public rankings work while private calls fail?** Public reads need no
   user JWT; private reads/writes require a valid session. The final fix bounds
   actual Auth sockets and services Retry after an older failed request.
9. **Auth recovery fix?** Close an HTTP request after ten seconds, including a
   stalled response body; use a fresh connection for each attempt. GoTrue retains
   refresh-token retry/rotation rules. Do not recreate the user or clear the session.
10. **Security?** HTTPS, OS-backed session storage, public publishable key only in
    app config, authenticated owner checks/RLS and private signing/admin material.
11. **Casual vs verified?** Campaign ranking accepts client result metrics and is
    labelled Unverified. Challenge replays the trace on the server and derives steps.
12. **Challenge deadlines?** Server time and atomic transactions decide admission
    and acceptance. A pending offline solution is not yet a verified server result.
13. **Testing?** 130 host tests plus local/hosted HTTP and physical S21+ evidence.
    Host tests cover rules, storage, viewmodels, layout/navigation and Auth transport;
    they do not prove physical timing, TalkBack or two-phone behavior.
14. **Limits?** No haptics or campaign cloud sync in scope. Archive visual refinement
    and several NFR/manual cases remain incomplete. Report these honestly.
15. **Why Flutter?** One small Android UI/codebase, testable Dart rules and native
    audio integration; an extra game engine is unnecessary for these tile boards.
16. **What did each member write?** Use confirmed entries in contributions-and-ai.md;
    explain actual work and disclose AI assistance instead of claiming inferred authorship.

Open the implementation while explaining: app/lib/domain/puzzle.dart,
app/lib/viewmodels/campaign_view_model.dart, app/lib/data/campaign_repository.dart,
app/lib/data/score_publisher.dart, app/lib/data/deadline_http_client.dart and the
Supabase migrations/functions. Both members should follow a move and score end-to-end.
