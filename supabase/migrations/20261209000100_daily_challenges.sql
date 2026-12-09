create table forest_private.daily_levels (
 day date primary key,
 map jsonb not null,
 fingerprint text not null unique,
 created_at timestamptz not null default clock_timestamp()
);
create table forest_private.daily_receipts (
 owner_id uuid not null references auth.users(id) on delete cascade,
 submission_id uuid not null,
 day date not null references forest_private.daily_levels,
 digest text not null,
 steps integer not null check (steps between 1 and 5000),
 elapsed_ms integer not null check (elapsed_ms between 0 and 86400000),
 received_at timestamptz not null default clock_timestamp(),
 primary key(owner_id,submission_id)
);
alter table forest_private.daily_levels enable row level security;
alter table forest_private.daily_receipts enable row level security;
revoke all on forest_private.daily_levels,forest_private.daily_receipts from public,anon,authenticated;
create function public.daily_context(p_day date default null) returns jsonb
 language plpgsql security definer set search_path='' as $$
declare d date:=coalesce(p_day,(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date); result jsonb;
begin
 if d > (clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date then raise sqlstate 'PT400' using message='FUTURE_DAY';end if;
 select jsonb_build_object('day',day,'map',map,'fingerprint',fingerprint,
 'server_day',(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date,
 'closes_at',((day+1)::timestamp at time zone 'Asia/Ho_Chi_Minh')) into result from forest_private.daily_levels where day=d;
 return coalesce(result,jsonb_build_object('day',d,'map',null,'server_day',(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date));
end $$;
create function public.publish_daily(p_day date,p_map jsonb,p_fingerprint text) returns jsonb
 language plpgsql security definer set search_path='' as $$
begin
 if p_day<>(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date then raise sqlstate 'PT400' using message='INVALID_DAY';end if;
 insert into forest_private.daily_levels(day,map,fingerprint) values(p_day,p_map,p_fingerprint) on conflict(day) do nothing;
 return public.daily_context(p_day);
end $$;
create function public.accept_daily(p_actor uuid,p_submission_id uuid,p_day date,p_digest text,p_steps integer,p_elapsed_ms integer) returns jsonb
 language plpgsql security definer set search_path='' as $$
declare old forest_private.daily_receipts;
begin
 perform pg_advisory_xact_lock(hashtextextended(p_actor::text||p_submission_id::text,0));
 select * into old from forest_private.daily_receipts where owner_id=p_actor and submission_id=p_submission_id;
 if found then
  if old.day<>p_day or old.digest<>p_digest or old.steps<>p_steps or old.elapsed_ms<>p_elapsed_ms then raise sqlstate 'PT409' using message='IDEMPOTENCY_CONFLICT';end if;
  return jsonb_build_object('status','duplicate','submission_id',p_submission_id,'verified_steps',old.steps);
 end if;
 if p_day<>(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date then raise sqlstate 'PT410' using message='DAILY_CLOSED';end if;
 insert into forest_private.player_profiles(user_id) values(p_actor) on conflict(user_id) do nothing;
 insert into forest_private.daily_receipts values(p_actor,p_submission_id,p_day,p_digest,p_steps,p_elapsed_ms,clock_timestamp());
 return jsonb_build_object('status','accepted','submission_id',p_submission_id,'verified_steps',p_steps);
end $$;
create function public.get_daily_leaderboard(p_day date default null) returns jsonb
 language sql stable security definer set search_path='' as $$
 with best as (select distinct on(owner_id) * from forest_private.daily_receipts
 where day=coalesce(p_day,(statement_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date)
 order by owner_id,steps,elapsed_ms,received_at,submission_id), ranked as(
 select row_number() over(order by steps,elapsed_ms,received_at,submission_id) rank,b.* from best b)
 select jsonb_build_object('day',coalesce(p_day,(statement_timestamp() at time zone 'Asia/Ho_Chi_Minh')::date),
 'entries',coalesce((select jsonb_agg(jsonb_build_object('rank',r.rank,'display_name',p.display_name,'steps',r.steps,'elapsed_ms',r.elapsed_ms) order by r.rank)
 from (select * from ranked order by rank limit 20) r join forest_private.player_profiles p on p.user_id=r.owner_id),'[]'::jsonb))
 $$;
revoke all on function public.daily_context(date),public.publish_daily(date,jsonb,text),public.accept_daily(uuid,uuid,date,text,integer,integer),public.get_daily_leaderboard(date) from public,anon,authenticated;
grant execute on function public.daily_context(date),public.get_daily_leaderboard(date) to anon,authenticated,service_role;
grant execute on function public.publish_daily(date,jsonb,text),public.accept_daily(uuid,uuid,date,text,integer,integer) to service_role;
create index daily_rank_lookup on forest_private.daily_receipts(day,owner_id,steps,elapsed_ms,received_at);
