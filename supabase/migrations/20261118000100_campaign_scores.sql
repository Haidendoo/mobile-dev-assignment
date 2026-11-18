-- The only client-facing objects are the two public RPCs.
create schema forest_private;
revoke all on schema forest_private from public, anon, authenticated;

create table forest_private.level_versions (
  level_id text not null,
  level_version integer not null check (level_version > 0),
  primary key (level_id, level_version)
);
insert into forest_private.level_versions values
  ('L01',1), ('L02',1), ('L03',1), ('L04',1), ('L05',1), ('L06',2),
  ('L07',2), ('L08',2), ('L09',2), ('L10',2), ('L11',2), ('L12',2);

create table forest_private.player_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null unique default
    ('Guest-' || upper(left(replace(gen_random_uuid()::text, '-', ''), 10))),
  created_at timestamptz not null default clock_timestamp()
);
create table forest_private.score_receipts (
  user_id uuid not null references forest_private.player_profiles on delete cascade,
  submission_id uuid not null,
  level_id text not null,
  level_version integer not null,
  steps integer not null check (steps between 1 and 100000),
  elapsed_ms integer not null check (elapsed_ms between 0 and 86400000),
  received_at timestamptz not null default clock_timestamp(),
  primary key (user_id, submission_id),
  foreign key (level_id, level_version) references forest_private.level_versions
);
create index score_level_personal_best on forest_private.score_receipts
  (level_id, level_version, user_id, steps, elapsed_ms, received_at, submission_id);

alter table forest_private.level_versions enable row level security;
alter table forest_private.player_profiles enable row level security;
alter table forest_private.score_receipts enable row level security;
revoke all on all tables in schema forest_private from public, anon, authenticated;

create function forest_private.require_level(p_level_id text, p_level_version integer)
returns void language plpgsql stable set search_path = '' as $$
begin
  if p_level_id is null or p_level_version is null or p_level_version < 1 then
    raise sqlstate 'PT400' using message = 'INVALID_ARGUMENT';
  end if;
  if not exists (select from forest_private.level_versions
                 where level_id = p_level_id and level_version = p_level_version) then
    raise sqlstate 'PT404' using message = 'LEVEL_NOT_FOUND';
  end if;
end;
$$;

create function public.submit_score(
  p_submission_id uuid, p_level_id text, p_level_version integer,
  p_steps integer, p_elapsed_ms integer
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  owner_id uuid := auth.uid();
  receipt forest_private.score_receipts;
  disposition text := 'accepted';
  best_id uuid;
begin
  if owner_id is null then
    raise sqlstate 'PT401' using message = 'AUTH_REQUIRED';
  end if;
  if p_submission_id is null or p_steps is null or p_elapsed_ms is null
      or p_steps not between 1 and 100000 or p_elapsed_ms not between 0 and 86400000 then
    raise sqlstate 'PT400' using message = 'INVALID_ARGUMENT';
  end if;
  perform forest_private.require_level(p_level_id, p_level_version);

  -- A random display-name collision can be retried independently of the receipt.
  loop
    begin
      insert into forest_private.player_profiles(user_id) values (owner_id)
        on conflict (user_id) do nothing;
      exit;
    exception when unique_violation then
      null;
    end;
  end loop;
  insert into forest_private.score_receipts
    (user_id, submission_id, level_id, level_version, steps, elapsed_ms)
    values (owner_id, p_submission_id, p_level_id, p_level_version, p_steps, p_elapsed_ms)
    on conflict (user_id, submission_id) do nothing returning * into receipt;
  if not found then
    select * into strict receipt from forest_private.score_receipts
      where user_id = owner_id and submission_id = p_submission_id;
    if (receipt.level_id, receipt.level_version, receipt.steps, receipt.elapsed_ms)
        is distinct from (p_level_id, p_level_version, p_steps, p_elapsed_ms) then
      raise sqlstate 'PT409' using message = 'IDEMPOTENCY_CONFLICT',
        detail = 'The same submission ID was used with different data.';
    end if;
    disposition := 'duplicate';
  end if;
  select submission_id into best_id from forest_private.score_receipts
    where user_id = owner_id and level_id = p_level_id and level_version = p_level_version
    order by steps, elapsed_ms, received_at, submission_id limit 1;
  return jsonb_build_object('submission_id', receipt.submission_id, 'status', disposition,
    'received_at', receipt.received_at, 'is_personal_best', receipt.submission_id = best_id);
end;
$$;

create function public.get_leaderboard(p_level_id text, p_level_version integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  entries jsonb;
begin
  perform forest_private.require_level(p_level_id, p_level_version);
  with personal_bests as (
    select distinct on (user_id) user_id, steps, elapsed_ms, received_at, submission_id
    from forest_private.score_receipts
    where level_id = p_level_id and level_version = p_level_version
    order by user_id, steps, elapsed_ms, received_at, submission_id
  ), top_scores as (
    select *, row_number() over w as rank from personal_bests
    window w as (order by steps, elapsed_ms, received_at, submission_id, user_id)
    order by rank limit 20
  )
  select coalesce(jsonb_agg(jsonb_build_object('rank', s.rank, 'display_name', p.display_name,
    'steps', s.steps, 'elapsed_ms', s.elapsed_ms) order by s.rank), '[]'::jsonb)
    into entries from top_scores s join forest_private.player_profiles p using (user_id);
  return jsonb_build_object('level_id', p_level_id, 'level_version', p_level_version,
    'generated_at', statement_timestamp(), 'entries', entries);
end;
$$;

revoke all on function public.submit_score(uuid,text,integer,integer,integer) from public, anon, authenticated;
grant execute on function public.submit_score(uuid,text,integer,integer,integer) to authenticated;
revoke all on function public.get_leaderboard(text,integer) from public, anon, authenticated;
grant execute on function public.get_leaderboard(text,integer) to anon, authenticated;
