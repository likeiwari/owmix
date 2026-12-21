-- OW Mix Draft: run this complete script once in Supabase SQL Editor.

-- Database/migrations/001_initial.sql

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


-- Database/seed_catalog.sql

-- Run in Supabase SQL Editor after reviewing/updating the JSON catalogs.
insert into public.map_catalog(id,name_en,name_ru,mode,image_url,enabled)
select id,en,ru,mode,image,true from jsonb_to_recordset('[
 {"id":"kings-row","en":"King''s Row","ru":"Королевский путь","mode":"Hybrid","image":"/assets/maps/kings-row.jpg"},
 {"id":"rialto","en":"Rialto","ru":"Риальто","mode":"Escort","image":"/assets/maps/rialto.jpg"},
 {"id":"lijiang-tower","en":"Lijiang Tower","ru":"Башня Лицзян","mode":"Control","image":"/assets/maps/lijiang-tower.jpg"},
 {"id":"colosseo","en":"Colosseo","ru":"Колизей","mode":"Push","image":"/assets/maps/colosseo.jpg"},
 {"id":"midtown","en":"Midtown","ru":"Мидтаун","mode":"Hybrid","image":"/assets/maps/midtown.jpg"},
 {"id":"route-66","en":"Route 66","ru":"Трасса 66","mode":"Escort","image":"/assets/maps/route-66.jpg"}
]'::jsonb) as x(id text,en text,ru text,mode text,image text)
on conflict(id) do nothing;
insert into public.hero_catalog(id,name_en,name_ru,role,image_url,enabled)
select id,en,ru,role,'/assets/heroes/'||id||'.png',true from jsonb_to_recordset('[
 {"id":"dva","en":"D.Va","ru":"D.Va","role":"Tank"},{"id":"doomfist","en":"Doomfist","ru":"Кулак Смерти","role":"Tank"},
 {"id":"junker-queen","en":"Junker Queen","ru":"Королева Стервятников","role":"Tank"},{"id":"orisa","en":"Orisa","ru":"Ориса","role":"Tank"},
 {"id":"mauga","en":"Mauga","ru":"Мауга","role":"Tank"},{"id":"reinhardt","en":"Reinhardt","ru":"Райнхардт","role":"Tank"},
 {"id":"ashe","en":"Ashe","ru":"Эш","role":"Damage"},{"id":"cassidy","en":"Cassidy","ru":"Кэссиди","role":"Damage"},
 {"id":"echo","en":"Echo","ru":"Эхо","role":"Damage"},{"id":"genji","en":"Genji","ru":"Гэндзи","role":"Damage"},
 {"id":"tracer","en":"Tracer","ru":"Трейсер","role":"Damage"},{"id":"widowmaker","en":"Widowmaker","ru":"Роковая вдова","role":"Damage"},
 {"id":"ana","en":"Ana","ru":"Ана","role":"Support"},{"id":"kiriko","en":"Kiriko","ru":"Кирико","role":"Support"},
 {"id":"lucio","en":"Lúcio","ru":"Лусио","role":"Support"},{"id":"mercy","en":"Mercy","ru":"Ангел","role":"Support"},
 {"id":"moira","en":"Moira","ru":"Мойра","role":"Support"},{"id":"zenyatta","en":"Zenyatta","ru":"Дзенъятта","role":"Support"}
]'::jsonb) as x(id text,en text,ru text,role text)
on conflict(id) do nothing;


-- Database/migrations/002_map_voting.sql

-- Apply after 001_initial.sql and seed_catalog.sql.
create or replace function public.start_map_vote(p_session uuid) returns public.sessions
language plpgsql security definer set search_path=public as $$
declare s public.sessions; pool jsonb; n int; unique_modes boolean;
begin
 select * into s from public.sessions where id=p_session and admin_id=auth.uid() and active for update;
 if not found then raise exception 'session unavailable'; end if;
 n:=greatest(2,least(10,coalesce((s.settings->>'mapCandidates')::int,3)));
 unique_modes:=coalesce(s.settings->>'mapMode','unique_modes')='unique_modes';
 if unique_modes then
   select jsonb_agg(to_jsonb(x)) into pool from (
     select id,name_en,mode,image_url from (
       select distinct on (mode) id,name_en,mode,image_url from public.map_catalog
       where enabled and (not coalesce((s.settings->>'excludePlayedMaps')::boolean,true) or id not in
         (select map_id from public.matches where session_id=p_session and map_id is not null))
       order by mode,random()
     ) chosen order by random() limit n
   ) x;
 else
   select jsonb_agg(to_jsonb(x)) into pool from (
     select id,name_en,mode,image_url from public.map_catalog
     where enabled and (not coalesce((s.settings->>'excludePlayedMaps')::boolean,true) or id not in
       (select map_id from public.matches where session_id=p_session and map_id is not null))
     order by random() limit n
   ) x;
 end if;
 if coalesce(jsonb_array_length(pool),0)<2 then raise exception 'insufficient maps; enable more maps or reset played map history'; end if;
 update public.sessions set phase='map_vote',phase_state=jsonb_build_object('pool',pool),
 timer_deadline=clock_timestamp()+make_interval(secs=>greatest(5,least(300,coalesce((s.settings->>'mapSeconds')::int,20)))),
 timer_remaining=null,timer_paused=false where id=p_session returning * into s;
 insert into public.action_history(session_id,actor_id,action,payload) values(p_session,auth.uid(),'start_map_vote',jsonb_build_object('pool',pool));
 return s;
end $$;

create or replace function public.submit_vote(p_session uuid,p_picks text[]) returns void
language plpgsql security definer set search_path=public as $$
declare p public.players; s public.sessions; pick text;
begin
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null for update;
 if not found then raise exception 'participant unavailable'; end if;
 select * into s from public.sessions where id=p_session and active for update;
 if not found or s.phase<>'map_vote' or s.timer_paused or s.timer_deadline<=clock_timestamp() then raise exception 'voting is closed'; end if;
 if cardinality(p_picks)<>1 then raise exception 'select exactly one map'; end if;
 pick:=p_picks[1];
 if not exists(select 1 from jsonb_array_elements(s.phase_state->'pool') x where x->>'id'=pick) then raise exception 'map is not a candidate'; end if;
 insert into public.votes(session_id,match_number,phase_key,voter_id,picks)
 values(p_session,s.match_number,'map_vote',p.id,p_picks)
 on conflict(session_id,match_number,phase_key,voter_id) do update set picks=excluded.picks,updated_at=clock_timestamp();
end $$;

create or replace function public.finish_map_vote(p_session uuid) returns public.sessions
language plpgsql security definer set search_path=public as $$
declare s public.sessions; result jsonb; winner text; total int;
begin
 select * into s from public.sessions where id=p_session and active for update;
 if not found or s.phase<>'map_vote' then raise exception 'map voting is not active'; end if;
 if auth.uid() is distinct from s.admin_id and (s.timer_paused or s.timer_deadline>clock_timestamp()) then raise exception 'voting has not expired'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'name_en',c.name_en,'mode',c.mode,'image_url',c.image_url,'votes',c.votes)),'[]'::jsonb),
        sum(c.votes) into result,total
 from (select x->>'id' id,x->>'name_en' name_en,x->>'mode' mode,x->>'image_url' image_url,
   (select count(*) from public.votes v where v.session_id=p_session and v.match_number=s.match_number and v.phase_key='map_vote' and v.picks[1]=x->>'id') votes
   from jsonb_array_elements(s.phase_state->'pool') x) c;
 select r->>'id' into winner from jsonb_array_elements(result) r order by (r->>'votes')::int desc,random() limit 1;
 if winner is null then raise exception 'no map candidates'; end if;
 insert into public.matches(session_id,number,map_id,map_mode) values(p_session,s.match_number,winner,(select mode from public.map_catalog where id=winner))
 on conflict(session_id,number) do update set map_id=excluded.map_id,map_mode=excluded.map_mode;
 update public.map_catalog set played_count=played_count+1 where id=winner;
 update public.sessions set phase='complete',phase_state=jsonb_build_object('pool',s.phase_state->'pool','result',result,'winner',winner,'total',coalesce(total,0)),
   timer_deadline=null,timer_remaining=0,timer_paused=false where id=p_session returning * into s;
 insert into public.action_history(session_id,actor_id,action,payload) values(p_session,auth.uid(),'finish_map_vote',jsonb_build_object('winner',winner));
 return s;
end $$;

revoke all on function public.start_map_vote(uuid) from public;
revoke all on function public.finish_map_vote(uuid) from public;
grant execute on function public.start_map_vote(uuid) to authenticated;
grant execute on function public.finish_map_vote(uuid) to authenticated;

-- Ballots may only be changed through submit_vote, which validates the phase and candidate pool.
revoke insert, update, delete on public.votes from public, anon, authenticated;
