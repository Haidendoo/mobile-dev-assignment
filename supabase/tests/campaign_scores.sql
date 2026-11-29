-- Run in a disposable test database as postgres, after the migration.
-- All fixtures are rolled back, even when a check fails.
begin;
-- Test-only versions isolate this transaction from local multiplayer test data.
insert into forest_private.level_versions values
  ('L01', 9001), ('L02', 9001), ('L06', 9002), ('L12', 9002);
insert into auth.users(id) values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');

set local role anon;
do $$
begin
  assert not has_function_privilege(current_user, 'public.get_my_level_best(text,integer)', 'execute');
  assert public.get_level_stats('L02', 9001) = '{"players":0,"finishes":0}';
  assert public.get_leaderboard('L02', 9001)->'entries' = '[]'::jsonb, 'empty board';
  begin
    perform public.get_leaderboard('L01', 3);
    raise exception 'unknown version accepted';
  exception when sqlstate 'PT404' then assert sqlerrm = 'LEVEL_NOT_FOUND';
  end;
  assert not has_function_privilege(current_user, 'public.submit_score(uuid,text,integer,integer,integer)', 'execute');
end $$;

set local role authenticated;
do $$
declare
  first_id uuid := gen_random_uuid();
  second_id uuid := gen_random_uuid();
  receipt jsonb;
  retry jsonb;
  board jsonb;
begin
  assert not has_schema_privilege(current_user, 'forest_private', 'usage');
  begin
    perform public.submit_score(first_id, 'L01', 9001, 2, 300);
    raise exception 'missing user accepted';
  exception when sqlstate 'PT401' then assert sqlerrm = 'AUTH_REQUIRED';
  end;
  perform set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', true);
  receipt := public.submit_score(first_id, 'L01', 9001, 3, 200);
  assert receipt->>'status' = 'accepted' and (receipt->>'is_personal_best')::boolean;
  perform public.submit_score(second_id, 'L01', 9001, 2, 300);
  retry := public.submit_score(first_id, 'L01', 9001, 3, 200);
  assert retry->>'status' = 'duplicate' and retry->>'received_at' = receipt->>'received_at';
  assert not (retry->>'is_personal_best')::boolean, 'best must be re-evaluated';
  begin
    perform public.submit_score(first_id, 'L01', 9001, 10, 1);
    raise exception 'changed UUID payload accepted';
  exception when sqlstate 'PT409' then assert sqlerrm = 'IDEMPOTENCY_CONFLICT';
  end;
  begin
    perform public.submit_score(gen_random_uuid(), 'L01', 9001, 0, 0);
    raise exception 'zero steps accepted';
  exception when sqlstate 'PT400' then assert sqlerrm = 'INVALID_ARGUMENT';
  end;
  perform set_config('request.jwt.claim.sub', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', true);
  assert public.get_my_level_best('L01', 9001) = '{"best":null}';
  receipt := public.submit_score(first_id, 'L01', 9001, 2, 299);
  assert receipt->>'status' = 'accepted', 'separate owner reusing UUID';
  perform public.submit_score(gen_random_uuid(), 'L06', 9002, 1, 1);
  assert public.get_level_stats('L01', 9001) = '{"players":2,"finishes":3}';
  assert public.get_my_level_best('L01', 9001) = '{"best":{"steps":2,"elapsed_ms":299}}';
  board := public.get_leaderboard('L01', 9001);
  assert jsonb_array_length(board->'entries') = 2;
  assert board#>>'{entries,0,elapsed_ms}' = '299';
  assert board#>>'{entries,1,elapsed_ms}' = '300';
  assert board#>>'{entries,1,rank}' = '2';
  assert board#>>'{entries,0,display_name}' ~ '^Guest-[0-9A-F]{10}$';
  assert (board#>'{entries,0}') - array['rank','display_name','steps','elapsed_ms'] = '{}'::jsonb;
end $$;

reset role;
-- Twenty-one additional accounts with the same pair exercise the public cap.
insert into auth.users(id) select md5('rank-player-' || n)::uuid from generate_series(1,21) n;
set local role authenticated;
do $$
declare
  n integer;
  entries jsonb;
begin
  for n in 1..21 loop
    perform set_config('request.jwt.claim.sub', md5('rank-player-' || n)::uuid::text, true);
    perform public.submit_score(gen_random_uuid(), 'L12', 9002, 5, 100);
  end loop;
  assert public.get_my_level_best('L12', 9002) = '{"best":{"steps":5,"elapsed_ms":100}}';
  entries := public.get_leaderboard('L12', 9002)->'entries';
  assert jsonb_array_length(entries) = 20 and entries#>>'{19,rank}' = '20';
  assert entries = (public.get_leaderboard('L12', 9002)->'entries');
end $$;
rollback;
