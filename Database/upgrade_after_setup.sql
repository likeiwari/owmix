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
