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
