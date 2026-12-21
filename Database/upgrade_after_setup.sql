-- OW Mix Draft: run this upgrade if setup.sql was already run before join and cron support were added.

-- Database/migrations/004_join_session.sql

-- Server-side invite validation and team assignment; replaces the undeployed join Edge Function.
create or replace function public.join_session(p_code text,p_token text,p_nickname text)
returns table(session_id uuid,player_id uuid,side public.team_side,approved boolean)
language plpgsql security definer set search_path=public as $$
declare s public.sessions; p public.players; chosen_side public.team_side; used_slots int;
begin
  if auth.uid() is null then raise exception 'authentication required'; end if;
  if p_nickname is null or length(btrim(p_nickname)) not between 1 and 24 then raise exception 'invalid nickname'; end if;
  select * into s from public.sessions where code=upper(p_code) and active for update;
  if not found then raise exception 'session unavailable'; end if;
  chosen_side:=case when p_token=s.blue_token then 'blue'::public.team_side
                    when p_token=s.red_token then 'red'::public.team_side else null end;
  if chosen_side is null then raise exception 'invalid invite'; end if;
  select * into p from public.players where players.session_id=s.id and auth_id=auth.uid() for update;
  if found then
    if p.removed_at is not null then raise exception 'participant removed'; end if;
    if p.side<>chosen_side then raise exception 'team change forbidden'; end if;
    update public.players set nickname=btrim(p_nickname),last_seen=clock_timestamp()
      where id=p.id returning * into p;
  else
    if s.connection_locked then raise exception 'new connections are locked'; end if;
    select count(*) into used_slots from public.players where players.session_id=s.id
      and players.side=chosen_side and removed_at is null;
    if used_slots>=s.team_capacity then raise exception 'team is full'; end if;
    insert into public.players(session_id,auth_id,side,nickname,approved)
      values(s.id,auth.uid(),chosen_side,btrim(p_nickname),not s.approval_required)
      returning * into p;
  end if;
  return query select s.id,p.id,p.side,p.approved;
end $$;

revoke all on function public.join_session(text,text,text) from public;
grant execute on function public.join_session(text,text,text) to authenticated;


-- Database/migrations/005_auto_finalize.sql

-- Finalize expired phases in PostgreSQL even when every client is disconnected.
create extension if not exists pg_cron with schema pg_catalog;

create or replace function public.process_expired_phases() returns int
language plpgsql security definer set search_path=public as $$
declare phase_row record; finished int:=0;
begin
  for phase_row in
    select id,phase from public.sessions
    where active and phase in ('map_vote','hero_blind') and not timer_paused
      and timer_deadline<=clock_timestamp()
  loop
    begin
      if phase_row.phase='map_vote' then
        perform public.finish_map_vote(phase_row.id);
      else
        perform public.finish_hero_vote(phase_row.id);
      end if;
      finished:=finished+1;
    exception when others then
      insert into public.action_history(session_id,action,payload)
        values(phase_row.id,'auto_finalize_error',jsonb_build_object('error',SQLERRM));
    end;
  end loop;
  return finished;
end $$;

revoke all on function public.process_expired_phases() from public,anon,authenticated;
select cron.schedule('ow-mix-finalize-expired','5 seconds','select public.process_expired_phases()');


-- Database/migrations/006_public_session_state.sql

-- Keep invitation tokens private while allowing players to watch session changes.
create table if not exists public.session_public (
  id uuid primary key references public.sessions(id) on delete cascade,
  code text not null, name text not null, phase public.phase_kind not null,
  phase_state jsonb not null, timer_deadline timestamptz, timer_remaining int,
  timer_paused boolean not null, match_number int not null, active boolean not null
);

create or replace function public.sync_session_public() returns trigger
language plpgsql security definer set search_path=public as $$
begin
  insert into public.session_public(id,code,name,phase,phase_state,timer_deadline,timer_remaining,timer_paused,match_number,active)
  values(new.id,new.code,new.name,new.phase,new.phase_state,new.timer_deadline,new.timer_remaining,new.timer_paused,new.match_number,new.active)
  on conflict(id) do update set code=excluded.code,name=excluded.name,phase=excluded.phase,
    phase_state=excluded.phase_state,timer_deadline=excluded.timer_deadline,
    timer_remaining=excluded.timer_remaining,timer_paused=excluded.timer_paused,
    match_number=excluded.match_number,active=excluded.active;
  return new;
end $$;

drop trigger if exists sessions_public_sync on public.sessions;
create trigger sessions_public_sync after insert or update on public.sessions
for each row execute function public.sync_session_public();
insert into public.session_public(id,code,name,phase,phase_state,timer_deadline,timer_remaining,timer_paused,match_number,active)
select id,code,name,phase,phase_state,timer_deadline,timer_remaining,timer_paused,match_number,active from public.sessions
on conflict(id) do nothing;

alter table public.session_public enable row level security;
create policy member_session_read on public.session_public for select using(public.is_session_member(id));
grant select on public.session_public to authenticated;
drop policy if exists session_read on public.sessions;

do $$ begin
  if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='session_public') then
    alter publication supabase_realtime add table public.session_public;
  end if;
end $$;

-- Database/migrations/007_fix_hero_finalize.sql
-- Fix ambiguous PL/pgSQL team variable that prevented hero votes from finishing.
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

revoke all on function public.finish_hero_vote(uuid) from public;
grant execute on function public.finish_hero_vote(uuid) to authenticated;

