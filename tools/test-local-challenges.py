"""Exercise the challenge contract against the loopback Supabase stack."""
import concurrent.futures
import json
import os
import subprocess
import uuid
from urllib.request import Request, urlopen
from urllib.error import HTTPError

API = "http://127.0.0.1:55321"
def main():
    config = json.loads(subprocess.check_output(
        [os.environ.get("SUPABASE_CLI", ".toolchains/supabase/supabase"), "status", "-o", "json"],
        stderr=subprocess.DEVNULL))
    public = {"apikey": config.get("PUBLISHABLE_KEY") or config["ANON_KEY"]}
    def call(path, body, headers, expected=200):
        req = Request(API + path, json.dumps(body).encode(), {"content-type":"application/json", **headers})
        try:
            with urlopen(req, timeout=25) as response:
                code, result = response.status, json.load(response)
        except HTTPError as error:
            code, result = error.code, json.load(error)
        assert code == expected, (path, code, result.get("message"), expected)
        return result
    def guest():
        user = call("/auth/v1/signup", {}, public)
        return {**public, "Authorization":"Bearer " + user["access_token"]}, user["user"]["id"]
    a, aid = guest()
    b, bid = guest()
    c, cid = guest()
    def rpc(name, body, headers=a, expected=200):
        return call("/rest/v1/rpc/"+name, body, headers, expected)
    def create():
        return rpc("create_challenge", {"p_request_id":str(uuid.uuid4()),"p_level_id":"L01","p_level_version":1})
    payload = {"p_request_id":str(uuid.uuid4()),"p_level_id":"L01","p_level_version":1}
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        pair = list(pool.map(lambda _:rpc("create_challenge",payload), range(2)))
    assert pair[0] == pair[1]
    room = pair[0]
    rpc("create_challenge", {**payload,"p_level_id":"L02"}, expected=409)
    rpc("join_challenge",{"p_invite_code":room["invite_code"]},expected=409)
    rpc("get_challenge_status",{"p_room_id":room["room_id"]},c,404)
    def join(headers):
        try:
            return headers, rpc("join_challenge",{"p_invite_code":room["invite_code"]},headers)
        except AssertionError as error:
            assert error.args[0][1] == 409
            return headers, None
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        joined = list(pool.map(join,[b,c]))
    assert sum(result is not None for _,result in joined) == 1
    opponent = next(headers for headers,result in joined if result)
    snapshot = rpc("join_challenge",{"p_invite_code":room["invite_code"]},opponent)
    assert snapshot["status"] == "active" and len(snapshot["participants"]) == 2
    print("PASS duplicate-safe create, membership and concurrent join",flush=True)
    edge = "/functions/v1/submit-challenge"
    actions = [{"type":"move","direction":"R"}]*2
    submission = {"room_id":room["room_id"],"submission_id":str(uuid.uuid4()),"actions":actions}
    call(edge,submission,public,401)
    call(edge,submission,{"apikey":public["apikey"],"Authorization":"Bearer "+config["SERVICE_ROLE_KEY"]},401)
    call(edge,{**submission,"owner_id":aid},a,400)
    call(edge,{**submission,"actions":[{"type":"undo"}]},a,422)
    call(edge,{**submission,"actions":[{"type":"move","direction":"U"}]*2},a,422)
    call(edge,{**submission,"actions":actions+[{"type":"move","direction":"R"}]},a,422)
    call(edge,{**submission,"actions":actions*2501},a,413)
    rpc("finalize_challenge",{"p_actor":aid,"p_room_id":room["room_id"],"p_submission_id":str(uuid.uuid4()),
        "p_digest":"fake","p_actions":actions,"p_verified_steps":2},a,403)
    outsider = c if opponent==b else b
    call(edge,submission,outsider,404)
    call(edge,{**submission,"actions":[{"type":"move","direction":"R","padding":"x"*270000}]},a,413)
    receipt = call(edge,submission,a)
    assert receipt["status"] == "accepted" and receipt["verified_steps"] == 2
    other = {**submission,"submission_id":str(uuid.uuid4()),"actions":[
        {"type":"move","direction":"U"},{"type":"move","direction":"D"},*actions]}
    result = call(edge,other,opponent)
    assert result["outcome"] == "loss" and result["room_status"] == "completed"
    def sql(statement):
        subprocess.run(["docker","exec","-i","supabase_db_forest-sokoban","psql","-v","ON_ERROR_STOP=1","-U","postgres","-q"],
            input=statement,text=True,check=True,stdout=subprocess.DEVNULL)
    sql(f"update forest_private.challenge_rooms set play_deadline=clock_timestamp()-interval '1 minute' where room_id='{room['room_id']}';")
    duplicate = call(edge,submission,a)
    assert duplicate["status"] == "duplicate" and duplicate["verified_at"] == receipt["verified_at"]
    call(edge,{**submission,"actions":other["actions"]},a,409)
    assert rpc("get_challenge_status",{"p_room_id":room["room_id"]})["outcome"] == "win"
    print("PASS user-only Edge auth, replay validation, server winner and expired duplicate receipt",flush=True)
    assert rpc("create_challenge",payload) == room
    tied = create()
    rpc("join_challenge",{"p_invite_code":tied["invite_code"]},opponent)
    call(edge,{**submission,"room_id":tied["room_id"],"submission_id":str(uuid.uuid4())},a)
    draw = call(edge,{**submission,"room_id":tied["room_id"],"submission_id":str(uuid.uuid4())},opponent)
    assert draw["outcome"] == "draw" and draw["winner"] is None
    single = create()
    rpc("join_challenge",{"p_invite_code":single["invite_code"]},opponent)
    single_payload = {**submission,"room_id":single["room_id"],"submission_id":str(uuid.uuid4())}
    single_receipt = call(edge,single_payload,a)
    sql(f"update forest_private.challenge_rooms set play_deadline=clock_timestamp()-interval '1 minute' where room_id='{single['room_id']}';")
    assert rpc("get_challenge_status",{"p_room_id":single["room_id"]})["outcome"] == "win"
    assert rpc("get_challenge_status",{"p_room_id":single["room_id"]},opponent)["outcome"] == "loss"
    assert call(edge,single_payload,a)["verified_at"] == single_receipt["verified_at"]
    empty = create()
    rpc("join_challenge",{"p_invite_code":empty["invite_code"]},opponent)
    sql(f"update forest_private.challenge_rooms set play_deadline=clock_timestamp()-interval '1 minute' where room_id='{empty['room_id']}';")
    assert rpc("get_challenge_status",{"p_room_id":empty["room_id"]})["outcome"] == "no_winner"
    call(edge,{**submission,"room_id":empty["room_id"],"submission_id":str(uuid.uuid4())},a,410)
    canceled = create()
    status = rpc("cancel_challenge",{"p_room_id":canceled["room_id"]})
    assert status["outcome"] == "canceled"
    assert rpc("cancel_challenge",{"p_room_id":canceled["room_id"]})["status"] == "canceled"
    rpc("join_challenge",{"p_invite_code":canceled["invite_code"]},opponent,409)
    expired = create()
    sql(f"update forest_private.challenge_rooms set join_deadline=clock_timestamp()-interval '1 minute' where room_id='{expired['room_id']}';")
    rpc("join_challenge",{"p_invite_code":expired["invite_code"]},opponent,410)
    listing = rpc("list_my_challenges",{})
    assert len(listing["rooms"]) >= 4
    assert rpc("list_my_challenges",{},c if opponent==b else b)["rooms"] == []
    sql(f"""insert into forest_private.challenge_rooms(host_id,request_id,invite_code,level_id,level_version,join_deadline)
      select '{aid}',gen_random_uuid(),upper(left(replace(gen_random_uuid()::text,'-',''),8)),
        'L01',1,clock_timestamp()+interval '24 hours' from generate_series(1,21);""")
    page=rpc("list_my_challenges",{})
    assert len(page["rooms"])==20 and page["next_cursor"]
    next_page=rpc("list_my_challenges",{"p_cursor":page["next_cursor"]})
    assert not set(r["room_id"] for r in page["rooms"]) & set(r["room_id"] for r in next_page["rooms"])
    print("PASS draw, one-result expiry, late submission, cancel retry and owner-scoped pagination",flush=True)

if __name__ == "__main__":
    main()
