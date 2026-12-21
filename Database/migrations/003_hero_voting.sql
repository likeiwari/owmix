create or replace function public.start_hero_vote(p_session uuid) returns public.sessions
language plpgsql security definer set search_path=public as $$
declare s public.sessions; pool jsonb; duration int;
begin
  select * into s from public.sessions where id=p_session and admin_id=auth.uid() and active for update;
  if not found then raise exception 'session unavailable'; end if;
  select jsonb_agg(to_jsonb(h) order by h.role,h.name_en) into pool
  from (select id,name_en,role,image_url from public.hero_catalog where enabled) h;
  if coalesce(jsonb_array_length(pool),0)<2 then raise exception 'enable at least two heroes'; end if;
  duration:=greatest(5,least(300,coalesce((s.settings->>'heroSeconds')::int,30)));
  update public.sessions set phase='hero_blind',
    phase_state=jsonb_build_object('pool',pool,'vote_limit',coalesce((s.settings->>'votesPerPlayer')::int,2)),
    timer_deadline=clock_timestamp()+make_interval(secs=>duration),timer_remaining=null,timer_paused=false
    where id=p_session returning * into s;
  insert into public.action_history(session_id,actor_id,action) values(p_session,auth.uid(),'start_hero_vote');
  return s;
end $$;

create or replace function public.submit_vote(p_session uuid,p_picks text[]) returns void
language plpgsql security definer set search_path=public as $$
declare p public.players; s public.sessions; pick text; vote_limit int;
begin
  select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null for update;
  if not found then raise exception 'participant unavailable'; end if;
  select * into s from public.sessions where id=p_session and active for update;
  if not found or s.phase not in ('map_vote','hero_blind') or s.timer_paused or s.timer_deadline<=clock_timestamp() then
    raise exception 'voting is closed';
  end if;
  vote_limit:=case when s.phase='map_vote' then 1 else greatest(1,least(10,coalesce((s.settings->>'votesPerPlayer')::int,2))) end;
  if (s.phase='map_vote' and cardinality(p_picks)<>1) or cardinality(p_picks)>vote_limit or
    cardinality(p_picks)<>(select count(distinct value) from unnest(p_picks) value) then raise exception 'invalid ballot'; end if;
  foreach pick in array p_picks loop
    if not exists(select 1 from jsonb_array_elements(s.phase_state->'pool') x where x->>'id'=pick) then
      raise exception 'candidate is unavailable';
    end if;
  end loop;
  insert into public.votes(session_id,match_number,phase_key,voter_id,picks)
    values(p_session,s.match_number,s.phase::text,p.id,p_picks)
    on conflict(session_id,match_number,phase_key,voter_id) do update set picks=excluded.picks,updated_at=clock_timestamp();
end $$;

create or replace function public.finish_hero_vote(p_session uuid) returns public.sessions
language plpgsql security definer set search_path=public as $$
declare s public.sessions; v_side public.team_side; candidate record; blue text[]:='{}'; red text[]:='{}'; all_bans text[]:='{}';
        team_bans text[]; bans_limit int; role_limit int; role_count int;
begin
  select * into s from public.sessions where id=p_session and active for update;
  if not found or s.phase<>'hero_blind' then raise exception 'hero voting is not active'; end if;
  if auth.uid() is distinct from s.admin_id and (s.timer_paused or s.timer_deadline>clock_timestamp()) then
    raise exception 'voting has not expired';
  end if;
  bans_limit:=greatest(1,least(10,coalesce((s.settings->>'bansPerTeam')::int,2)));
  role_limit:=greatest(1,least(10,coalesce((s.settings->>'maxGlobalPerRole')::int,2)));
  foreach v_side in array array['blue'::public.team_side,'red'::public.team_side] loop
    team_bans:='{}';
    for candidate in
      select h.id,h.role,count(*) as votes from public.votes v
      join public.players p on p.id=v.voter_id
      cross join lateral unnest(v.picks) pick
      join public.hero_catalog h on h.id=pick
      where v.session_id=p_session and v.match_number=s.match_number and v.phase_key='hero_blind' and p.side=v_side
      group by h.id,h.role order by votes desc,random()
    loop
      exit when cardinality(team_bans)>=bans_limit;
      select count(*) into role_count from public.hero_catalog h where h.id=any(all_bans) and h.role=candidate.role;
      if candidate.id<>all(all_bans) and role_count>=role_limit then continue; end if;
      team_bans:=array_append(team_bans,candidate.id);
      if candidate.id<>all(all_bans) then all_bans:=array_append(all_bans,candidate.id); end if;
    end loop;
    if v_side='blue' then blue:=team_bans; else red:=team_bans; end if;
  end loop;
  insert into public.matches(session_id,number,blue_bans,red_bans,global_bans)
    values(p_session,s.match_number,blue,red,all_bans)
    on conflict(session_id,number) do update set blue_bans=excluded.blue_bans,red_bans=excluded.red_bans,global_bans=excluded.global_bans;
  update public.hero_catalog set ban_count=ban_count+1 where id=any(all_bans);
  update public.sessions set phase='complete',phase_state=jsonb_build_object('pool',s.phase_state->'pool',
    'blueBans',blue,'redBans',red,'globalBans',all_bans),timer_deadline=null,timer_remaining=0,timer_paused=false
    where id=p_session returning * into s;
  insert into public.action_history(session_id,actor_id,action,payload)
    values(p_session,auth.uid(),'finish_hero_vote',jsonb_build_object('blueBans',blue,'redBans',red));
  return s;
end $$;

revoke all on function public.start_hero_vote(uuid) from public;
revoke all on function public.finish_hero_vote(uuid) from public;
grant execute on function public.start_hero_vote(uuid) to authenticated;
grant execute on function public.finish_hero_vote(uuid) to authenticated;
