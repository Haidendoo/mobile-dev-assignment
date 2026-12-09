"""Verify the hosted game with two temporary guests; remove only their fixtures.

Run from the repository root after `supabase login` and deployment. The CLI
management credential is used for inspecting migrations and fixture cleanup.
No emails are sent, and existing player identities and records are preserved.
"""

import argparse
import concurrent.futures
from datetime import datetime, timezone
import http.client
import json
import os
from pathlib import Path
import re
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", default="app/config/supabase.hosted.json")
    args = parser.parse_args()
    config = json.loads(Path(args.config).read_text())
    base = config["SUPABASE_URL"].rstrip("/")
    host = urllib.parse.urlparse(base)
    if host.scheme != "https" or not re.fullmatch(r"[a-z]{20}\.supabase\.co", host.netloc):
        parser.error("Expected the HTTPS endpoint of a hosted Supabase project.")
    ref = host.netloc.split(".")[0]
    token = os.environ.get("SUPABASE_ACCESS_TOKEN")
    if not token:
        token = (Path.home() / ".supabase/access-token").read_text().strip()
    public = {"apikey": config["SUPABASE_PUBLISHABLE_KEY"]}
    users, checks = [], []

    def call(path, body=None, headers=None, expected=200, api=base):
        request = urllib.request.Request(
            api + path,
            data=None if body is None else json.dumps(body).encode(),
            headers={"Content-Type": "application/json", **(public if headers is None else headers)},
        )
        try:
            with urllib.request.urlopen(request, timeout=35) as response:
                code, data = response.status, json.load(response)
        except urllib.error.HTTPError as error:
            code, data = error.code, json.load(error)
        assert code == expected, (path, code, expected)
        return data

    def sql(query):
        # Every SQL statement in this verifier is a read, a deterministic update
        # to our fixture, or an idempotent fixture delete. Retry only transport
        # failures here; do not blindly retry anonymous signup or arbitrary RPCs.
        for attempt in range(3):
            try:
                return call(
                    f"/v1/projects/{ref}/database/query",
                    {"query": query},
                    {"Authorization": "Bearer " + token},
                    expected=201,
                    api="https://api.supabase.com",
                )
            except (urllib.error.URLError, http.client.RemoteDisconnected, TimeoutError):
                if attempt == 2:
                    raise
                time.sleep(1)

    def passed(name):
        checks.append(name)
        print("PASS", name, flush=True)

    def guest():
        data = call("/auth/v1/signup", {})
        users.append(str(uuid.UUID(data["user"]["id"])))
        assert data["user"]["is_anonymous"]
        return {**public, "Authorization": "Bearer " + data["access_token"]}

    def rpc(name, body, headers=None, expected=200):
        return call("/rest/v1/rpc/" + name, body, headers, expected)

    level = {"p_level_id": "L01", "p_level_version": 1}
    try:
        audit = sql("select version from supabase_migrations.schema_migrations order by version")
        versions = [r["version"] for r in audit]
        expected_versions = sorted(p.name.split('_', 1)[0] for p in Path('supabase/migrations').glob('*.sql'))
        assert set(expected_versions).issubset(versions)
        tables = sql(
            "select relname,relrowsecurity from pg_class c "
            "join pg_namespace n on n.oid=c.relnamespace "
            "where n.nspname='forest_private' and c.relkind='r' order by relname"
        )
        required_tables = {'daily_levels', 'daily_receipts'}
        assert len(tables) >= 8 and required_tables.issubset({r['relname'] for r in tables})
        assert all(r["relrowsecurity"] for r in tables)
        passed("all repository migrations applied and RLS enabled on private tables")
        assert call("/auth/v1/settings")["external"]["anonymous_users"] is True
        before = rpc("get_level_stats", level)
        assert isinstance(rpc("get_leaderboard", level)["entries"], list)
        a, b = guest(), guest()
        passed("hosted anonymous Auth through the public key")
        payload = {
            "p_submission_id": str(uuid.uuid4()), **level,
            "p_steps": 2, "p_elapsed_ms": 1000,
        }
        assert rpc("submit_score", payload, a)["status"] == "accepted"
        assert rpc("submit_score", payload, a)["status"] == "duplicate"
        assert rpc("get_my_level_best", level, a)["best"] == {"steps": 2, "elapsed_ms": 1000}
        assert rpc("get_my_level_best", level, b)["best"] is None
        assert any(e["steps"] == 2 and e["elapsed_ms"] == 1000
                   for e in rpc("get_leaderboard", level)["entries"])
        assert rpc("get_level_stats", level)["finishes"] >= before["finishes"] + 1
        own_receipts = sql(f"select count(*) as total from forest_private.score_receipts "
                           f"where user_id='{users[0]}'::uuid")
        assert own_receipts[0]["total"] == 1
        passed("score write, duplicate retry, rankings, activity and personal-best isolation")
        create = {"p_request_id": str(uuid.uuid4()), **level}
        room = rpc("create_challenge", create, a)
        assert rpc("create_challenge", create, a) == room
        assert rpc("join_challenge", {"p_invite_code": room["invite_code"]}, b)["status"] == "active"
        assert len(rpc("list_my_challenges", {}, a)["rooms"]) == 1
        passed("Challenge create, duplicate create, join and list")
        edge = "/functions/v1/submit-challenge"
        attempt = {
            "room_id": room["room_id"], "submission_id": str(uuid.uuid4()),
            "actions": [{"type": "move", "direction": "R"}] * 2,
        }
        call(edge, attempt, expected=401)
        first = call(edge, attempt, a)
        assert first["verified_steps"] == 2 and first["status"] == "accepted"
        second = call(edge, {**attempt, "submission_id": str(uuid.uuid4())}, b)
        assert second["outcome"] == "draw" and second["room_status"] == "completed"
        assert call(edge, attempt, a)["status"] == "duplicate"
        assert rpc("get_challenge_status", {"p_room_id": room["room_id"]}, a)["outcome"] == "draw"
        passed("Edge user auth, two verified solutions, draw and duplicate receipt")

        # These rooms belong only to the temporary guests recorded above.
        simultaneous_create = {**create, "p_request_id": str(uuid.uuid4())}
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            pair = list(pool.map(lambda _: rpc("create_challenge", simultaneous_create, a), range(2)))
        assert pair[0] == pair[1]
        concurrent_room = pair[0]
        rpc("join_challenge", {"p_invite_code": concurrent_room["invite_code"]}, b)
        concurrent_attempt = {**attempt, "room_id": concurrent_room["room_id"],
                              "submission_id": str(uuid.uuid4())}
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            receipts = list(pool.map(lambda _: call(edge, concurrent_attempt, a), range(2)))
        assert sorted(r["status"] for r in receipts) == ["accepted", "duplicate"]
        assert receipts[0]["verified_at"] == receipts[1]["verified_at"]
        call(edge, {**concurrent_attempt, "submission_id": str(uuid.uuid4())}, b)
        passed("concurrent identical create and submission keep one immutable receipt")

        simultaneous_room = rpc("create_challenge", {**create, "p_request_id": str(uuid.uuid4())}, a)
        rpc("join_challenge", {"p_invite_code": simultaneous_room["invite_code"]}, b)
        def finish(headers):
            return call(edge, {**attempt, "room_id": simultaneous_room["room_id"],
                               "submission_id": str(uuid.uuid4())}, headers)
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            outcomes = list(pool.map(finish, [a, b]))
        assert all(r["status"] == "accepted" for r in outcomes)
        assert rpc("get_challenge_status", {"p_room_id": simultaneous_room["room_id"]}, a)["outcome"] == "draw"
        passed("simultaneous player finalization produces a consistent draw")

        for _ in range(3):
            racing = rpc("create_challenge", {**create, "p_request_id": str(uuid.uuid4())}, a)
            def race(operation):
                if operation == "join":
                    result = rpc("join_challenge", {"p_invite_code": racing["invite_code"]}, b)
                    return "join", result
                result = rpc("cancel_challenge", {"p_room_id": racing["room_id"]}, a)
                return "cancel", result
            def race_result(operation):
                try:
                    return race(operation)[0]
                except AssertionError as error:
                    assert error.args[0][1] == 409, error
                    return None
            with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
                winners = [v for v in pool.map(race_result, ["join", "cancel"]) if v]
            assert len(winners) == 1
            snapshot = rpc("get_challenge_status", {"p_room_id": racing["room_id"]}, a)
            assert snapshot["status"] == ("active" if winners[0] == "join" else "canceled")
        passed("three concurrent join-versus-cancel rounds preserve exactly one outcome")

        # Change only our room's deadline; accepted receipts must remain recoverable.
        room_id = str(uuid.UUID(concurrent_room["room_id"]))
        sql(f"update forest_private.challenge_rooms set play_deadline=clock_timestamp()-interval '1 second' "
            f"where room_id='{room_id}'::uuid and host_id='{users[0]}'::uuid")
        recovered = call(edge, concurrent_attempt, a)
        assert recovered["status"] == "duplicate"
        assert recovered["verified_at"] == receipts[0]["verified_at"]
        late_room = rpc("create_challenge", {**create, "p_request_id": str(uuid.uuid4())}, a)
        rpc("join_challenge", {"p_invite_code": late_room["invite_code"]}, b)
        late_id = str(uuid.UUID(late_room["room_id"]))
        sql(f"update forest_private.challenge_rooms set play_deadline=clock_timestamp()-interval '1 second' "
            f"where room_id='{late_id}'::uuid and host_id='{users[0]}'::uuid")
        late = call(edge, {**attempt, "room_id": late_id, "submission_id": str(uuid.uuid4())}, a, expected=410)
        assert late["message"] == "SUBMISSION_TOO_LATE"
        passed("expired new submission rejected while an accepted receipt still recovers")
    finally:
        if users:
            ids = ",".join("'%s'::uuid" % str(uuid.UUID(uid)) for uid in users)
            sql(f"""begin;
                delete from forest_private.challenge_receipts where owner_id in ({ids});
                delete from forest_private.challenge_rooms where host_id in ({ids});
                delete from forest_private.challenge_limits where owner_id in ({ids});
                delete from forest_private.score_receipts where user_id in ({ids});
                delete from forest_private.player_profiles where user_id in ({ids});
                delete from auth.users where id in ({ids});
                commit;""")
            passed("removed only the new verification guests and their fixtures")

    after = rpc("get_level_stats", level)
    # Other real players may finish while verification runs; never require a
    # global counter to remain frozen or delete their data to restore a fixture.
    assert after["finishes"] >= before["finishes"]
    passed("fixture cleanup completed without resetting real player activity")
    report = {"project_ref": ref, "url": base, "checks": checks, "migration_versions": versions,
              "verified_at": datetime.now(timezone.utc).isoformat()}
    evidence = Path(".toolchains/supabase/hosted-verification.json")
    evidence.parent.mkdir(parents=True, exist_ok=True)
    evidence.write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    main()
