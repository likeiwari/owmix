create extension if not exists pgcrypto;
create type public.team_side as enum ('blue','red');
create type public.phase_kind as enum ('waiting','map_vote','hero_blind','hero_sequential','hero_global','captain_draft','complete','ended');
create table public.sessions (
 id uuid primary key default gen_random_uuid(), code text not null unique default upper(substr(encode(gen_random_bytes(5),'hex'),1,6)), name text not null,
 admin_id uuid not null references auth.users(id), team_capacity int not null default 5 check(team_capacity between 1 and 6),
 blue_token text not null unique default encode(gen_random_bytes(24),'hex'), red_token text not null unique default encode(gen_random_bytes(24),'hex'),
 settings jsonb not null default '{"mapCandidates":3,"mapMode":"unique_modes","excludePlayedMaps":true,"mapSeconds":20,"heroMode":"blind","bansPerTeam":2,"votesPerPlayer":2,"maxGlobalPerRole":2,"heroSeconds":30,"mergeDuplicateBans":true,"hideLiveResults":true,"autoFinish":true}'::jsonb,
 phase public.phase_kind not null default 'waiting', phase_state jsonb not null default '{}'::jsonb,
 timer_deadline timestamptz, timer_remaining int, timer_paused boolean not null default false,
 connection_locked boolean not null default false, approval_required boolean not null default false, active boolean not null default true,
 match_number int not null default 1, created_at timestamptz not null default now(), ended_at timestamptz
);
create table public.players (
 id uuid primary key default gen_random_uuid(), session_id uuid not null references public.sessions on delete cascade,
 auth_id uuid not null references auth.users(id), side public.team_side not null, nickname text not null check(length(nickname) between 1 and 24),
 approved boolean not null default true, removed_at timestamptz, last_seen timestamptz not null default now(), unique(session_id,auth_id)
);
create table public.matches (
 id uuid primary key default gen_random_uuid(), session_id uuid not null references public.sessions on delete cascade,
 number int not null, map_id text, map_mode text, blue_bans text[] not null default '{}', red_bans text[] not null default '{}',
 global_bans text[] not null default '{}', created_at timestamptz not null default now(), unique(session_id,number)
);
create table public.votes (
 id uuid primary key default gen_random_uuid(), session_id uuid not null references public.sessions on delete cascade,
 match_number int not null, phase_key text not null, voter_id uuid not null references public.players on delete cascade,
 picks text[] not null default '{}', updated_at timestamptz not null default now(), unique(session_id,match_number,phase_key,voter_id)
);
create table public.action_history (
 id bigint generated always as identity primary key, session_id uuid not null references public.sessions on delete cascade,
 actor_id uuid references auth.users(id), action text not null, payload jsonb not null default '{}', created_at timestamptz not null default now()
);
create table public.map_catalog(id text primary key, name_en text not null, name_ru text not null, mode text not null, image_url text, enabled boolean not null default true, played_count int not null default 0);
create table public.hero_catalog(id text primary key, name_en text not null, name_ru text not null, role text not null check(role in ('Tank','Damage','Support')), image_url text, enabled boolean not null default true, ban_count int not null default 0);

create function public.is_session_member(sid uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from players where session_id=sid and auth_id=auth.uid() and approved and removed_at is null) $$;
create function public.is_session_admin(sid uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from sessions where id=sid and admin_id=auth.uid() and active) $$;
alter table public.sessions enable row level security; alter table public.players enable row level security; alter table public.matches enable row level security; alter table public.votes enable row level security; alter table public.action_history enable row level security; alter table public.map_catalog enable row level security; alter table public.hero_catalog enable row level security;
create policy session_read on sessions for select using (admin_id=auth.uid() or is_session_member(id));
create policy session_admin on sessions for all using (admin_id=auth.uid()) with check (admin_id=auth.uid());
create policy players_read on players for select using (is_session_admin(session_id) or is_session_member(session_id));
create policy players_admin on players for all using (is_session_admin(session_id)) with check (is_session_admin(session_id));
create policy matches_read on matches for select using (is_session_admin(session_id) or is_session_member(session_id));
create policy matches_admin on matches for all using (is_session_admin(session_id)) with check (is_session_admin(session_id));
create policy votes_admin_read on votes for select using (is_session_admin(session_id));
create policy vote_own on votes for select using (exists(select 1 from players p where p.id=voter_id and p.auth_id=auth.uid()));
create policy vote_submit on votes for insert with check (exists(select 1 from players p where p.id=voter_id and p.auth_id=auth.uid() and p.approved and p.removed_at is null) and exists(select 1 from sessions s where s.id=session_id and s.active and s.phase::text=split_part(phase_key,':',1) and not s.timer_paused and (s.timer_deadline is null or s.timer_deadline>now())));
create policy vote_update on votes for update using (exists(select 1 from players p where p.id=voter_id and p.auth_id=auth.uid()) and exists(select 1 from sessions s where s.id=session_id and s.active and not s.timer_paused and (s.timer_deadline is null or s.timer_deadline>now()))) with check (exists(select 1 from players p where p.id=voter_id and p.auth_id=auth.uid()));
create policy history_admin on action_history for select using (is_session_admin(session_id));
create policy catalogs_read on map_catalog for select using (true); create policy heroes_read on hero_catalog for select using (true);
alter publication supabase_realtime add table sessions,players,matches;

create function public.submit_vote(p_session uuid,p_picks text[]) returns void language plpgsql security definer set search_path=public as $$
declare v_player players; v_session sessions; v_limit int; v_phase text;
begin
 select * into v_player from players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null for update;
 if not found then raise exception 'not an approved participant'; end if;
 select * into v_session from sessions where id=p_session and active for update;
 if not found or v_session.timer_paused or (v_session.timer_deadline is not null and v_session.timer_deadline<=now()) then raise exception 'phase is closed'; end if;
 v_phase:=v_session.phase::text;
 if v_phase not in ('map_vote','hero_blind','hero_sequential','hero_global','captain_draft') then raise exception 'voting is not active'; end if;
 v_limit:=case when v_phase='map_vote' then 1 else coalesce((v_session.settings->>'votesPerPlayer')::int,2) end;
 if cardinality(p_picks)>v_limit or cardinality(p_picks)<>(select count(distinct x) from unnest(p_picks) x) then raise exception 'invalid ballot'; end if;
 insert into votes(session_id,match_number,phase_key,voter_id,picks) values(p_session,v_session.match_number,v_phase,v_player.id,p_picks)
 on conflict(session_id,match_number,phase_key,voter_id) do update set picks=excluded.picks,updated_at=now();
end $$;
revoke all on function public.submit_vote(uuid,text[]) from public; grant execute on function public.submit_vote(uuid,text[]) to authenticated;
