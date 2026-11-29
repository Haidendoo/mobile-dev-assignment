create table forest_private.challenge_rooms (
  room_id uuid primary key default gen_random_uuid(),
  host_id uuid not null references auth.users(id),
  opponent_id uuid references auth.users(id),
  request_id uuid not null,
  invite_code text not null unique,
  level_id text not null check (level_id in ('L01','L02','L03','L04','L05')),
  level_version integer not null check (level_version = 1),
  created_at timestamptz not null default clock_timestamp(),
  join_deadline timestamptz not null,
  play_deadline timestamptz,
  canceled boolean not null default false,
  unique(host_id,request_id),
  check (opponent_id is distinct from host_id),
  foreign key(level_id,level_version) references forest_private.level_versions
);
create index challenge_opponent on forest_private.challenge_rooms(opponent_id,created_at,room_id);
create index challenge_host on forest_private.challenge_rooms(host_id,created_at,room_id);

create table forest_private.challenge_receipts (
  owner_id uuid not null references auth.users(id),
  submission_id uuid not null,
  room_id uuid not null references forest_private.challenge_rooms,
  digest text not null,
  actions jsonb not null,
  verified_steps integer not null check (verified_steps between 1 and 5000),
  verified_at timestamptz not null default clock_timestamp(),
  primary key(owner_id,submission_id),
  unique(room_id,owner_id)
);
create table forest_private.challenge_limits (
  owner_id uuid not null references auth.users(id),
  operation text not null,
  minute timestamptz not null,
  calls integer not null,
  primary key(owner_id,operation)
);
alter table forest_private.challenge_rooms enable row level security;
alter table forest_private.challenge_receipts enable row level security;
alter table forest_private.challenge_limits enable row level security;
revoke all on all tables in schema forest_private from public,anon,authenticated;

create function forest_private.challenge_limit(actor uuid, op text, maximum integer)
returns void language plpgsql set search_path='' as $$
declare count_calls integer;
begin
  if actor is null then raise sqlstate 'PT401' using message='AUTH_REQUIRED'; end if;
  insert into forest_private.challenge_limits values(actor,op,date_trunc('minute',clock_timestamp()),1)
  on conflict(owner_id,operation) do update set
    minute=excluded.minute,
    calls=case when challenge_limits.minute=excluded.minute then challenge_limits.calls+1 else 1 end
  returning calls into count_calls;
  if count_calls>maximum then raise sqlstate 'PT429' using message='RATE_LIMITED'; end if;
end $$;

create function forest_private.challenge_profile(actor uuid)
returns void language plpgsql set search_path='' as $$
begin
  loop
    begin
      insert into forest_private.player_profiles(user_id) values(actor)
        on conflict(user_id) do nothing;
      return;
    exception when unique_violation then null;
    end;
  end loop;
end $$;

create function forest_private.challenge_snapshot(room uuid, actor uuid)
returns jsonb language plpgsql stable set search_path='' as $$
declare
  r forest_private.challenge_rooms;
  mine integer;
  theirs integer;
  state text;
  outcome text := 'pending';
  winner text;
  entries jsonb;
begin
  select * into r from forest_private.challenge_rooms where room_id=room;
  if not found or actor is null or actor not in (r.host_id,coalesce(r.opponent_id,r.host_id)) then
    raise sqlstate 'PT404' using message='ROOM_NOT_FOUND';
  end if;
  select verified_steps into mine from forest_private.challenge_receipts where room_id=room and owner_id=actor;
  select verified_steps into theirs from forest_private.challenge_receipts where room_id=room and owner_id<>actor;
  state := case
    when r.canceled then 'canceled'
    when r.opponent_id is null and clock_timestamp()>=r.join_deadline then 'expired'
    when r.opponent_id is null then 'waiting'
    when mine is not null and theirs is not null then 'completed'
    when clock_timestamp()>=r.play_deadline then 'expired'
    else 'active' end;
  if state='canceled' then outcome:='canceled';
  elsif state in ('completed','expired') then
    if mine is null and theirs is null then outcome:='no_winner';
    elsif mine=theirs then outcome:='draw';
    elsif theirs is null or (mine is not null and mine<theirs) then outcome:='win'; winner:='self';
    else outcome:='loss'; winner:='opponent';
    end if;
  end if;
  select jsonb_agg(jsonb_build_object(
    'role',case when u.id=actor then 'self' else 'opponent' end,
    'display_name',p.display_name,'state',case when v.owner_id is null then 'pending' else 'verified' end,
    'verified_steps',v.verified_steps) order by (u.id=actor) desc)
  into entries from auth.users u join forest_private.player_profiles p on p.user_id=u.id
    left join forest_private.challenge_receipts v on v.owner_id=u.id and v.room_id=room
    where u.id in (r.host_id,r.opponent_id);
  return jsonb_build_object('room_id',r.room_id,'status',state,'level_id',r.level_id,
    'level_version',r.level_version,'server_time',clock_timestamp(),
    'join_deadline',r.join_deadline,'play_deadline',r.play_deadline,
    'participants',entries,'outcome',outcome,'winner',winner)
    || case when state='waiting' and actor=r.host_id then jsonb_build_object('invite_code',r.invite_code) else '{}'::jsonb end;
end $$;

create function public.create_challenge(p_request_id uuid,p_level_id text,p_level_version integer)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); r forest_private.challenge_rooms; moment timestamptz;
begin
  if actor is null then raise sqlstate 'PT401' using message='AUTH_REQUIRED'; end if;
  if p_request_id is null or p_level_id is null or p_level_id not in ('L01','L02','L03','L04','L05') or p_level_version is distinct from 1 then
    raise sqlstate 'PT400' using message='INVALID_ARGUMENT';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(actor::text||p_request_id::text,0));
  select * into r from forest_private.challenge_rooms where host_id=actor and request_id=p_request_id;
  if found then
    if (r.level_id,r.level_version) is distinct from (p_level_id,p_level_version) then
      raise sqlstate 'PT409' using message='IDEMPOTENCY_CONFLICT';
    end if;
  else
    perform forest_private.challenge_limit(actor,'create',10);
    perform forest_private.challenge_profile(actor);
    moment:=clock_timestamp();
    loop
      begin
        insert into forest_private.challenge_rooms(host_id,request_id,invite_code,level_id,level_version,created_at,join_deadline)
          values(actor,p_request_id,upper(left(replace(gen_random_uuid()::text,'-',''),8)),
            p_level_id,p_level_version,moment,moment+interval '24 hours') returning * into r;
        exit;
      exception when unique_violation then null;
      end;
    end loop;
  end if;
  return jsonb_build_object('room_id',r.room_id,'invite_code',r.invite_code,'status','waiting',
    'level_id',r.level_id,'level_version',r.level_version,'server_time',r.created_at,'join_deadline',r.join_deadline);
end $$;

create function public.join_challenge(p_invite_code text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); r forest_private.challenge_rooms;
begin
  perform forest_private.challenge_limit(actor,'join',30);
  if p_invite_code is null or p_invite_code !~ '^[A-Z0-9]{8}$' then
    raise sqlstate 'PT400' using message='INVALID_ARGUMENT';
  end if;
  select * into r from forest_private.challenge_rooms where invite_code=p_invite_code for update;
  if not found then raise sqlstate 'PT404' using message='INVALID_INVITE_CODE'; end if;
  if actor=r.host_id then raise sqlstate 'PT409' using message='SELF_JOIN'; end if;
  if actor=r.opponent_id then return forest_private.challenge_snapshot(r.room_id,actor); end if;
  if r.canceled then raise sqlstate 'PT409' using message='ROOM_NOT_WAITING'; end if;
  if r.opponent_id is not null then raise sqlstate 'PT409' using message='ROOM_FULL'; end if;
  if clock_timestamp()>=r.join_deadline then raise sqlstate 'PT410' using message='ROOM_EXPIRED'; end if;
  perform forest_private.challenge_profile(actor);
  update forest_private.challenge_rooms set opponent_id=actor,play_deadline=clock_timestamp()+interval '24 hours' where room_id=r.room_id;
  return forest_private.challenge_snapshot(r.room_id,actor);
end $$;

create function public.get_challenge_status(p_room_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
  perform forest_private.challenge_limit(auth.uid(),'read',120);
  return forest_private.challenge_snapshot(p_room_id,auth.uid());
end $$;

create function public.cancel_challenge(p_room_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); r forest_private.challenge_rooms;
begin
  perform forest_private.challenge_limit(actor,'cancel',30);
  select * into r from forest_private.challenge_rooms where room_id=p_room_id and host_id=actor for update;
  if not found then raise sqlstate 'PT404' using message='ROOM_NOT_FOUND'; end if;
  if r.canceled then return forest_private.challenge_snapshot(r.room_id,actor); end if;
  if r.opponent_id is not null then raise sqlstate 'PT409' using message='ROOM_NOT_WAITING'; end if;
  if clock_timestamp()>=r.join_deadline then raise sqlstate 'PT410' using message='ROOM_EXPIRED'; end if;
  update forest_private.challenge_rooms set canceled=true where room_id=r.room_id;
  return forest_private.challenge_snapshot(r.room_id,actor);
end $$;

create function public.list_my_challenges(p_cursor text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid(); boundary forest_private.challenge_rooms; rows jsonb; next_key text;
begin
  perform forest_private.challenge_limit(actor,'list',60);
  if p_cursor is not null then
    if length(p_cursor) not between 1 and 512 then
      raise sqlstate 'PT400' using message='INVALID_ARGUMENT';
    end if;
    begin
      select * into boundary from forest_private.challenge_rooms
        where room_id=convert_from(decode(p_cursor,'base64'),'UTF8')::uuid and actor in (host_id,opponent_id);
    exception when others then raise sqlstate 'PT400' using message='INVALID_ARGUMENT'; end;
    if boundary.room_id is null then raise sqlstate 'PT400' using message='INVALID_ARGUMENT'; end if;
  end if;
  with page as (
    select * from forest_private.challenge_rooms r
    where actor in (host_id,opponent_id)
      and (p_cursor is null or (r.created_at,r.room_id)<(boundary.created_at,boundary.room_id))
    order by created_at desc,room_id desc limit 21
  ), numbered as (select *,row_number() over(order by created_at desc,room_id desc) n from page)
  select coalesce(jsonb_agg(
    (forest_private.challenge_snapshot(room_id,actor) - array['participants','invite_code','server_time'])
      || jsonb_build_object('created_at',created_at) order by n) filter(where n<=20),'[]'::jsonb),
    case when max(n)>20 then encode(convert_to((array_agg(room_id order by n))[20]::text,'UTF8'),'base64') end
  into rows,next_key from numbered;
  return jsonb_build_object('rooms',rows,'server_time',clock_timestamp(),'next_cursor',next_key);
end $$;

-- Server-role gateways used only by the Edge Function after verified user auth.
create function public.challenge_submission_context(p_actor uuid,p_room_id uuid,p_submission_id uuid,p_digest text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r forest_private.challenge_rooms; receipt forest_private.challenge_receipts; snapshot jsonb;
begin
  snapshot:=forest_private.challenge_snapshot(p_room_id,p_actor);
  select * into receipt from forest_private.challenge_receipts where owner_id=p_actor and submission_id=p_submission_id;
  if found then
    if receipt.room_id<>p_room_id or receipt.digest<>p_digest then raise sqlstate 'PT409' using message='IDEMPOTENCY_CONFLICT'; end if;
    return jsonb_build_object('receipt',jsonb_build_object(
      'submission_id',receipt.submission_id,'status','duplicate','verification','solved',
      'verified_steps',receipt.verified_steps,'verified_at',receipt.verified_at,
      'room_status',snapshot->'status','outcome',snapshot->'outcome','winner',snapshot->'winner'));
  end if;
  if exists(select from forest_private.challenge_receipts where owner_id=p_actor and room_id=p_room_id) then
    raise sqlstate 'PT409' using message='ALREADY_SUBMITTED';
  end if;
  perform forest_private.challenge_limit(p_actor,'submit',30);
  select * into r from forest_private.challenge_rooms where room_id=p_room_id;
  if r.play_deadline is not null and clock_timestamp()>=r.play_deadline then raise sqlstate 'PT410' using message='SUBMISSION_TOO_LATE'; end if;
  if snapshot->>'status'<>'active' then raise sqlstate 'PT409' using message='ROOM_NOT_ACTIVE'; end if;
  return jsonb_build_object('level_id',r.level_id,'level_version',r.level_version);
end $$;

create function public.finalize_challenge(p_actor uuid,p_room_id uuid,p_submission_id uuid,p_digest text,p_actions jsonb,p_verified_steps integer)
returns jsonb language plpgsql security definer set search_path='' as $$
declare context jsonb; receipt forest_private.challenge_receipts; snapshot jsonb;
begin
  -- Same-owner submissions to different rooms with a reused key must serialize.
  perform pg_advisory_xact_lock(hashtextextended(p_actor::text||p_submission_id::text,0));
  perform 1 from forest_private.challenge_rooms where room_id=p_room_id for update;
  context:=public.challenge_submission_context(p_actor,p_room_id,p_submission_id,p_digest);
  if context ? 'receipt' then return context->'receipt'; end if;
  if p_verified_steps is null or p_verified_steps not between 1 and 5000 or jsonb_array_length(p_actions)<>p_verified_steps then
    raise sqlstate 'PT422' using message='INVALID_TRACE';
  end if;
  -- Deadline is checked after all locks and immediately before the durable insert.
  if clock_timestamp()>=(select play_deadline from forest_private.challenge_rooms where room_id=p_room_id) then
    raise sqlstate 'PT410' using message='SUBMISSION_TOO_LATE';
  end if;
  insert into forest_private.challenge_receipts values(
    p_actor,p_submission_id,p_room_id,p_digest,p_actions,p_verified_steps,clock_timestamp()) returning * into receipt;
  snapshot:=forest_private.challenge_snapshot(p_room_id,p_actor);
  return jsonb_build_object('submission_id',receipt.submission_id,'status','accepted',
    'verification','solved','verified_steps',receipt.verified_steps,'verified_at',receipt.verified_at,
    'room_status',snapshot->'status','outcome',snapshot->'outcome','winner',snapshot->'winner');
end $$;

revoke all on function public.create_challenge(uuid,text,integer), public.join_challenge(text),
  public.get_challenge_status(uuid), public.cancel_challenge(uuid), public.list_my_challenges(text)
  from public,anon,authenticated;
grant execute on function public.create_challenge(uuid,text,integer), public.join_challenge(text),
  public.get_challenge_status(uuid), public.cancel_challenge(uuid), public.list_my_challenges(text) to authenticated;
revoke all on function public.challenge_submission_context(uuid,uuid,uuid,text),
  public.finalize_challenge(uuid,uuid,uuid,text,jsonb,integer) from public,anon,authenticated;
grant execute on function public.challenge_submission_context(uuid,uuid,uuid,text),
  public.finalize_challenge(uuid,uuid,uuid,text,jsonb,integer) to service_role;
