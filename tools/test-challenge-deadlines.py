"""Check deadline/row-lock boundaries on the loopback Supabase test stack.

This deliberately holds only temporary test rooms. It exercises the trusted SQL
finalizer directly; Edge replay is covered separately. No hosted URL is accepted.
"""

import hashlib
import json
import os
from pathlib import Path
import subprocess
from urllib.error import HTTPError
from urllib.request import Request, urlopen
import uuid


API = "http://127.0.0.1:55321"
PSQL = ["docker", "exec", "-i", "supabase_db_forest-sokoban", "psql",
        "-v", "ON_ERROR_STOP=1", "-U", "postgres", "-Atq"]


def main():
    config = json.loads(subprocess.check_output(
        [os.environ.get("SUPABASE_CLI", ".toolchains/supabase/supabase"), "status", "-o", "json"],
        stderr=subprocess.DEVNULL))
    assert config["API_URL"] == API, "Only the existing loopback test stack is supported."
    public = {"apikey": config.get("PUBLISHABLE_KEY") or config["ANON_KEY"]}
    service = {**public, "Authorization": "Bearer " + config["SERVICE_ROLE_KEY"]}
    users, checks = [], []

    def call(path, body, headers, expected=200):
        request = Request(API + path, json.dumps(body).encode(),
                          {"Content-Type": "application/json", **headers})
        try:
            with urlopen(request, timeout=15) as response:
                status, result = response.status, json.load(response)
        except HTTPError as error:
            status, result = error.code, json.load(error)
        assert status == expected, (path, status, expected, result.get("message"))
        return result

    def rpc(name, payload, headers, expected=200):
        return call("/rest/v1/rpc/" + name, payload, headers, expected)

    def sql(statement):
        return subprocess.check_output(PSQL, input=statement, text=True, timeout=15).strip()

    def passed(name):
        checks.append(name)
        print("PASS", name, flush=True)

    def guest():
        result = call("/auth/v1/signup", {}, public)
        user = str(uuid.UUID(result["user"]["id"]))
        users.append(user)
        return {**public, "Authorization": "Bearer " + result["access_token"]}

    def create(join=True):
        room = rpc("create_challenge", {
            "p_request_id": str(uuid.uuid4()), "p_level_id": "L01", "p_level_version": 1,
        }, a)
        room_id = str(uuid.UUID(room["room_id"]))
        if join:
            rpc("join_challenge", {"p_invite_code": room["invite_code"]}, b)
        return room, room_id

    def lock_until_expired(room_id, column, action):
        assert column in {"play_deadline", "join_deadline"}
        holder = subprocess.Popen(PSQL, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.PIPE, text=True)
        try:
            holder.stdin.write(
                f"begin; select room_id from forest_private.challenge_rooms "
                f"where room_id='{room_id}'::uuid for update; select 'LOCKED'; "
                f"select pg_sleep(1.5); update forest_private.challenge_rooms "
                f"set {column}=clock_timestamp()-interval '1 millisecond' "
                f"where room_id='{room_id}'::uuid; commit;\n")
            holder.stdin.close()
            # The marker follows acquisition of the row lock, not a timing guess.
            for _ in range(3):
                if holder.stdout.readline().strip() == "LOCKED":
                    break
            else:
                raise AssertionError("Could not acquire the fixture row lock")
            result = action()
            assert holder.wait(timeout=10) == 0, holder.stderr.read()
            return result
        finally:
            if holder.poll() is None:
                holder.terminate()
                holder.wait(timeout=10)

    def payload(room_id):
        actions = [{"type": "move", "direction": "R"}] * 2
        canonical = {"actions": [{"direction": "R", "type": "move"}] * 2, "room_id": room_id}
        return {
            "p_actor": users[0], "p_room_id": room_id, "p_submission_id": str(uuid.uuid4()),
            "p_digest": hashlib.sha256(json.dumps(canonical, separators=(",", ":")).encode()).hexdigest(),
            "p_actions": actions, "p_verified_steps": 2,
        }

    try:
        a, b = guest(), guest()
        _, room_id = create()
        submission = payload(room_id)
        context = rpc("challenge_submission_context", {
            k: v for k, v in submission.items() if k not in {"p_actions", "p_verified_steps"}
        }, service)
        assert context["level_id"] == "L01"
        result = lock_until_expired(room_id, "play_deadline", lambda: rpc(
            "finalize_challenge", submission, service, expected=410))
        assert result["message"] == "SUBMISSION_TOO_LATE"
        assert sql(f"select count(*) from forest_private.challenge_receipts where room_id='{room_id}'") == "0"
        passed("finalization rechecks the deadline after waiting for the room lock")

        room, room_id = create(join=False)
        result = lock_until_expired(room_id, "join_deadline", lambda: rpc(
            "join_challenge", {"p_invite_code": room["invite_code"]}, b, expected=410))
        assert result["message"] == "ROOM_EXPIRED"
        assert sql(f"select opponent_id is null from forest_private.challenge_rooms where room_id='{room_id}'") == "t"
        passed("join rechecks expiry after waiting and does not fill a late slot")

        _, room_id = create()
        submission = payload(room_id)
        receipt = rpc("finalize_challenge", submission, service)
        duplicate = lock_until_expired(room_id, "play_deadline", lambda: rpc(
            "finalize_challenge", submission, service))
        assert duplicate["status"] == "duplicate"
        assert duplicate["verified_at"] == receipt["verified_at"]
        assert sql(f"select count(*) from forest_private.challenge_receipts where room_id='{room_id}'") == "1"
        passed("an accepted receipt survives a lock wait crossing the deadline")
    finally:
        if users:
            ids = ",".join("'%s'::uuid" % str(uuid.UUID(user)) for user in users)
            sql(f"""begin;
                delete from forest_private.challenge_receipts where owner_id in ({ids});
                delete from forest_private.challenge_rooms where host_id in ({ids});
                delete from forest_private.challenge_limits where owner_id in ({ids});
                delete from forest_private.player_profiles where user_id in ({ids});
                delete from auth.users where id in ({ids}); commit;""")
            passed("removed only the deadline-test identities and fixtures")
    Path(".toolchains/supabase/deadline-verification.json").write_text(
        json.dumps({"scope": "loopback PostgreSQL row locks and trusted finalizer", "checks": checks}, indent=2) + "\n")


if __name__ == "__main__":
    main()
