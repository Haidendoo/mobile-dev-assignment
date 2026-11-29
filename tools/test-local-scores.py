"""Exercise the A01 score and guest-link contracts against the local Supabase stack."""
import concurrent.futures
import json
import os
from pathlib import Path
import re
import subprocess
import time
import uuid
from urllib.error import HTTPError
from urllib.request import Request, urlopen


API = "http://127.0.0.1:55321"
MAIL = "http://127.0.0.1:55324"


def request(url, method="GET", body=None, headers=None, expected=200):
    data = None if body is None else json.dumps(body).encode()
    req = Request(url, data, {"Content-Type": "application/json", **(headers or {})}, method=method)
    try:
        with urlopen(req, timeout=15) as response:
            status, raw = response.status, response.read()
    except HTTPError as error:
        status, raw = error.code, error.read()
    if status != expected:
        # Avoid logging access tokens, verification codes, or full provider messages.
        code = json.loads(raw).get("code") if raw.startswith(b"{") else None
        raise AssertionError(f"{method} {url} returned {status} ({code}), expected {expected}")
    return json.loads(raw) if raw else None


def verification_code(address, subject):
    for _ in range(30):
        for mail in request(f"{MAIL}/api/v1/messages")["messages"]:
            if mail["Subject"] != subject or address not in [x["Address"] for x in mail["To"]]:
                continue
            message = request(f"{MAIL}/api/v1/message/{mail['ID']}")
            match = re.search(r"<strong>([0-9]{6})</strong>", message["HTML"])
            if match:
                return match[1]
        time.sleep(1)
    raise AssertionError("The local test inbox did not receive the expected code")


def main():
    status = subprocess.check_output(
        [os.environ.get("SUPABASE_CLI", "supabase"), "status", "-o", "json"],
        text=True, stderr=subprocess.DEVNULL,
    )
    local = json.loads(status)
    assert local["API_URL"] == API, "Expected the Forest Sokoban local stack"
    public = {"apikey": local.get("PUBLISHABLE_KEY") or local["ANON_KEY"]}
    guest = request(f"{API}/auth/v1/signup", "POST", {}, public)
    owner = guest["user"]["id"]
    assert guest["user"]["is_anonymous"]
    headers = {**public, "Authorization": "Bearer " + guest["access_token"]}
    submit = f"{API}/rest/v1/rpc/submit_score"
    board = f"{API}/rest/v1/rpc/get_leaderboard"
    level = {"p_level_id": "L01", "p_level_version": 1}
    score = {**level, "p_submission_id": str(uuid.uuid4()), "p_steps": 2, "p_elapsed_ms": 3200}
    stats = f"{API}/rest/v1/rpc/get_level_stats"
    personal = f"{API}/rest/v1/rpc/get_my_level_best"
    request(personal, "POST", level, public, 401)
    assert request(personal, "POST", level, headers) == {"best": None}
    request(stats, "POST", {**level, "p_level_version": -1}, public, 400)
    request(stats, "POST", {**level, "p_level_id": "unknown"}, public, 404)
    request(submit, "POST", score, public, 401)
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        pair = list(pool.map(lambda _: request(submit, "POST", score, headers), range(2)))
    assert sorted(r["status"] for r in pair) == ["accepted", "duplicate"]
    assert pair[0]["received_at"] == pair[1]["received_at"]
    conflict = request(submit, "POST", {**score, "p_steps": 3}, headers, 409)
    assert conflict["message"] == "IDEMPOTENCY_CONFLICT"
    assert request(board, "POST", level, public)["entries"]
    assert request(personal, "POST", level, headers) == {"best": {"steps": 2, "elapsed_ms": 3200}}
    counts = request(stats, "POST", level, public)
    assert counts["finishes"] >= counts["players"] >= 1
    print("PASS public level activity and authenticated personal best", flush=True)
    root = Path(__file__).resolve().parents[1]
    levels = json.loads((root / "app/assets/data/levels.json").read_text())["levels"]
    for item in levels:
        ranking = request(board, "POST", {"p_level_id": item["id"], "p_level_version": item["version"]}, public)
        assert (ranking["level_id"], ranking["level_version"]) == (item["id"], item["version"])
    print("PASS anonymous session, concurrent submission, duplicate receipt, conflict and public ranking", flush=True)

    address = f"score-{uuid.uuid4().hex}@example.test"
    request(f"{API}/auth/v1/user", "PUT", {"email": address}, headers)
    code = verification_code(address, "Link your Forest Sokoban account")
    linked = request(f"{API}/auth/v1/verify", "POST", {"email": address, "token": code, "type": "email_change"}, public)
    linked_headers = {**public, "Authorization": "Bearer " + linked["access_token"]}
    user = request(f"{API}/auth/v1/user", headers=linked_headers)
    assert user["id"] == owner and user["email"] == address and user["email_confirmed_at"] and not user["is_anonymous"]
    print("PASS manual email-change OTP retains the guest ID", flush=True)

    request(f"{API}/auth/v1/otp", "POST", {"email": address, "create_user": False}, public)
    code = verification_code(address, "Sign in to Forest Sokoban")
    session = request(f"{API}/auth/v1/verify", "POST", {"email": address, "token": code, "type": "email"}, public)
    assert session["user"]["id"] == owner
    recovered = {**public, "Authorization": "Bearer " + session["access_token"]}
    assert request(submit, "POST", score, recovered)["status"] == "duplicate"
    print("PASS passwordless recovery owns the original score")


if __name__ == "__main__":
    main()
