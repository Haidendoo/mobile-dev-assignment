"""Verify the hosted game with two temporary guests; remove only their fixtures.

Run from the repository root after `supabase login` and deployment. The CLI
management credential is used for inspecting migrations and fixture cleanup.
No emails are sent, and existing player identities and records are preserved.
"""

import argparse
import json
import os
from pathlib import Path
import re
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
        return call(
            f"/v1/projects/{ref}/database/query",
            {"query": query},
            {"Authorization": "Bearer " + token},
            expected=201,
            api="https://api.supabase.com",
        )

    def passed(name):
        checks.append(name)
        print("PASS", name, flush=True)

    def guest():
        data = call("/auth/v1/signup", {})
        users.append(str(uuid.UUID(data["user"]["id"])))
        assert data["user"]["is_anonymous"]
        return {**public, "Authorization": "Bearer " + data["access_token"]}

    def rpc(name, body, headers=None):
        return call("/rest/v1/rpc/" + name, body, headers)

    level = {"p_level_id": "L01", "p_level_version": 1}
    try:
        audit = sql("select version from supabase_migrations.schema_migrations order by version")
        versions = [r["version"] for r in audit]
        assert versions == ["20261118000100", "20261129000100", "20261129000200"]
        tables = sql(
            "select relname,relrowsecurity from pg_class c "
            "join pg_namespace n on n.oid=c.relnamespace "
            "where n.nspname='forest_private' and c.relkind='r' order by relname"
        )
        assert len(tables) == 6 and all(r["relrowsecurity"] for r in tables)
        passed("three migrations and RLS on all six private tables")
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
        assert rpc("get_level_stats", level)["finishes"] == before["finishes"] + 1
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
    assert after == before
    passed("public activity returned to its pre-test values")
    report = {"project_ref": ref, "url": base, "checks": checks, "migration_versions": versions}
    evidence = Path(".toolchains/supabase/hosted-verification.json")
    evidence.parent.mkdir(parents=True, exist_ok=True)
    evidence.write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    main()
