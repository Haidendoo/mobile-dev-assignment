-- Aggregate public activity and the caller's personal best for a versioned board.
create function public.get_level_stats(p_level_id text, p_level_version integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform forest_private.require_level(p_level_id, p_level_version);
  return (select jsonb_build_object('players', count(distinct user_id), 'finishes', count(*))
    from forest_private.score_receipts
    where level_id = p_level_id and level_version = p_level_version);
end;
$$;

create function public.get_my_level_best(p_level_id text, p_level_version integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  owner_id uuid := auth.uid();
  best jsonb;
begin
  if owner_id is null then raise sqlstate 'PT401' using message = 'AUTH_REQUIRED'; end if;
  perform forest_private.require_level(p_level_id, p_level_version);
  select jsonb_build_object('steps', steps, 'elapsed_ms', elapsed_ms) into best
    from forest_private.score_receipts
    where user_id = owner_id and level_id = p_level_id and level_version = p_level_version
    order by steps, elapsed_ms, received_at, submission_id limit 1;
  return jsonb_build_object('best', best);
end;
$$;

revoke all on function public.get_level_stats(text,integer), public.get_my_level_best(text,integer)
  from public, anon, authenticated;
grant execute on function public.get_level_stats(text,integer) to anon, authenticated;
grant execute on function public.get_my_level_best(text,integer) to authenticated;
