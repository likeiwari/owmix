-- Apply after 008_catalog.sql. All existing sessions, players, votes and matches survive.
create table if not exists public.competitive_drafts (
 session_id uuid primary key references public.sessions(id) on delete cascade,
 match_number int not null, phase text not null default 'Waiting' check (phase in
 ('Waiting','MapVoting','MapResolving','MapResult','PreferredHeroSelection','HeroBanVoting','HeroBanResolving','HeroBanResult','DraftCompleted','Cancelled')),
 workflow boolean not null default true, phase_version int not null default 0,
 deadline timestamptz, paused_remaining int, state jsonb not null default '{}'::jsonb,
 settings jsonb not null default '{"mapSeconds":20,"preferredSeconds":5,"heroSeconds":15,"resultSeconds":5,"landslideThreshold":7,"preferredPenalty":5,"lobbyBan":true,"recentMapExclusion":true,"recentFallback":"error","mapPreferenceWeighting":true}'::jsonb,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.competitive_ballots (
 session_id uuid not null references public.sessions(id) on delete cascade,
 match_number int not null, phase text not null check(phase in ('MapVoting','HeroBanVoting')),
 player_id uuid not null references public.players(id) on delete cascade,
 picks text[] not null default '{}', ready boolean not null default false,
 updated_at timestamptz not null default now(),
 primary key(session_id,match_number,phase,player_id)
);
create table if not exists public.competitive_preferences (
 session_id uuid not null references public.sessions(id) on delete cascade,
 match_number int not null, player_id uuid not null references public.players(id) on delete cascade,
 hero_id text references public.hero_catalog(id), ready boolean not null default false,
 primary key(session_id,match_number,player_id)
);
create table if not exists public.player_hero_roster (
 player_id uuid not null references public.players(id) on delete cascade,
 role text not null check(role in ('Tank','Damage','Support')),
 heroes text[] not null default '{}',
 primary key(player_id,role)
);
alter table public.players add column if not exists assigned_role text check(assigned_role in ('Tank','Damage','Support'));
create table if not exists public.match_participants (
 match_id uuid not null references public.matches(id) on delete cascade,
 player_id uuid not null references public.players(id) on delete cascade,
 primary key(match_id,player_id)
);
create table if not exists public.player_map_priority (
 player_id uuid not null references public.players(id) on delete cascade,
 map_id text not null references public.map_catalog(id),
 priority int not null default 0,
 primary key(player_id,map_id)
);
create index if not exists matches_recent_map_idx on public.matches(session_id,created_at desc);
create index if not exists competitive_ballots_phase_idx on public.competitive_ballots(session_id,match_number,phase);
alter table public.competitive_drafts enable row level security;
alter table public.competitive_ballots enable row level security;
alter table public.competitive_preferences enable row level security;
alter table public.player_hero_roster enable row level security;
alter table public.match_participants enable row level security;
alter table public.player_map_priority enable row level security;
create policy competitive_drafts_read on public.competitive_drafts for select using (public.is_session_admin(session_id) or public.is_session_member(session_id));
create policy competitive_ballots_admin on public.competitive_ballots for select using (public.is_session_admin(session_id));
create policy competitive_preferences_team on public.competitive_preferences for select using (
 public.is_session_admin(session_id) or exists(select 1 from public.players self join public.players other on other.session_id=self.session_id and other.side=self.side
 where self.auth_id=auth.uid() and self.session_id=competitive_preferences.session_id and self.approved and self.removed_at is null and other.id=competitive_preferences.player_id));
create policy player_hero_roster_own on public.player_hero_roster for select using (exists(select 1 from public.players where id=player_id and auth_id=auth.uid()));
create policy match_participants_admin on public.match_participants for select using (exists(select 1 from public.matches m where m.id=match_id and public.is_session_admin(m.session_id)));
create policy player_map_priority_own on public.player_map_priority for select using (exists(select 1 from public.players where id=player_id and auth_id=auth.uid()));
do $$ begin alter publication supabase_realtime add table public.competitive_drafts; exception when duplicate_object then null; end $$;

create or replace function public.competitive_duration(p_settings jsonb,p_key text,p_default int) returns int
language sql immutable as $$ select greatest(5,least(300,coalesce((p_settings->>p_key)::int,p_default))) $$;

create or replace function public.competitive_id_enabled(p_settings jsonb,p_kind text,p_id text) returns boolean
language sql immutable as $$ select not coalesce(p_settings->(case when p_kind='map' then 'disabledMaps' else 'disabledHeroes' end) @> jsonb_build_array(p_id),false) $$;

-- Uses an exponential race (weight = 1 + priority/5) to approximate Blizzard's undisclosed preference weighting.
create or replace function public.competitive_map_candidates(p_session uuid,p_settings jsonb)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_recent text[]; v_pool text[]; v_candidates text[]:='{}'; v_groups text[]:='{}'; v_pick record; v_fallback boolean:=false;
begin
 if coalesce((p_settings->>'recentMapExclusion')::boolean,true) then
  select array_agg(distinct map_id) into v_recent from (
   select m.map_id from public.match_participants mp join public.matches m on m.id=mp.match_id
   join public.players p on p.id=mp.player_id where p.session_id=p_session and p.approved and p.removed_at is null
   and m.created_at>=clock_timestamp()-interval '2 hours' and m.map_id is not null
   and m.id in (select m2.id from public.match_participants mp2 join public.matches m2 on m2.id=mp2.match_id
    where mp2.player_id=p.id and m2.created_at>=clock_timestamp()-interval '2 hours'
    order by m2.created_at desc limit 2)
  ) q;
 end if;
 select array_agg(id) into v_pool from public.map_catalog
 where enabled and competitive_eligible and six_vs_six_eligible and not seasonal_variant and not legacy
 and public.competitive_id_enabled(p_settings,'map',id)
 and (v_recent is null or id<>all(v_recent));
 if coalesce(cardinality(v_pool),0)<3 or (select count(distinct coalesce(voting_mode_group,mode)) from public.map_catalog where id=any(v_pool))<2 then
  if coalesce(p_settings->>'recentFallback','error')<>'relax_recent' then
   raise exception 'Недостаточно карт после исключения недавних. Выберите fallback relax_recent или включите карты.';
  end if;
  v_fallback:=true;
  select array_agg(id) into v_pool from public.map_catalog
   where enabled and competitive_eligible and six_vs_six_eligible and not seasonal_variant and not legacy
   and public.competitive_id_enabled(p_settings,'map',id);
 end if;
 if coalesce(cardinality(v_pool),0)<3 or (select count(distinct coalesce(voting_mode_group,mode)) from public.map_catalog where id=any(v_pool))<2 then
  raise exception 'Для голосования нужны три карты хотя бы из двух групп режимов';
 end if;
 for v_pick in
  select m.id,coalesce(m.voting_mode_group,m.mode) grp from public.map_catalog m
  where m.id=any(v_pool)
  order by -ln(greatest(random(),0.000000001))/(1.0+case when coalesce((p_settings->>'mapPreferenceWeighting')::boolean,true)
   then coalesce((select sum(mp.priority) from public.player_map_priority mp join public.players p on p.id=mp.player_id
    where p.session_id=p_session and p.approved and p.removed_at is null and mp.map_id=m.id),0)/5.0 else 0 end)
 loop
  if cardinality(v_candidates)<2 and v_pick.grp=any(v_groups) then continue; end if;
  v_candidates:=array_append(v_candidates,v_pick.id); v_groups:=array_append(v_groups,v_pick.grp);
  exit when cardinality(v_candidates)=3;
 end loop;
 if cardinality(v_candidates)<3 then
  select array_agg(id) into v_candidates from (
   select id from public.map_catalog where id=any(v_pool)
   order by case when id=any(v_candidates) then 0 else 1 end,random() limit 3
  ) x;
 end if;
 return jsonb_build_object('candidates',to_jsonb(v_candidates),'recentFallbackApplied',v_fallback,
  'randomEnabled',exists(select 1 from public.map_catalog where enabled and competitive_eligible and six_vs_six_eligible
   and not seasonal_variant and not legacy and id<>all(v_candidates) and public.competitive_id_enabled(p_settings,'map',id)));
end $$;

create or replace function public.start_competitive_draft(p_session uuid,p_workflow boolean default true,p_start text default 'MapVoting')
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare s public.sessions; d public.competitive_drafts; v_state jsonb; v_phase text;
begin
 select * into s from public.sessions where id=p_session and admin_id=auth.uid() and active for update;
 if not found then raise exception 'Сессия недоступна'; end if;
 if p_start not in ('MapVoting','PreferredHeroSelection','HeroBanVoting') then raise exception 'Недопустимая фаза'; end if;
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if found and d.match_number=s.match_number and d.phase not in ('Waiting','Cancelled','DraftCompleted') then raise exception 'Драфт уже запущен'; end if;
 if found and d.match_number=s.match_number and d.phase='DraftCompleted' and p_workflow then
  raise exception 'Сначала перейдите к следующему матчу';
 end if;
 v_phase:=p_start;
 v_state:=case when found and d.match_number=s.match_number and p_start='HeroBanVoting' then d.state else '{}'::jsonb end;
 if v_phase='MapVoting' then v_state:=public.competitive_map_candidates(p_session,coalesce(d.settings,'{}'::jsonb)); end if;
 insert into public.competitive_drafts(session_id,match_number,phase,workflow,phase_version,deadline,paused_remaining,state)
 values(p_session,s.match_number,v_phase,p_workflow,coalesce(d.phase_version,0)+1,
 clock_timestamp()+make_interval(secs=>case v_phase when 'MapVoting' then public.competitive_duration(coalesce(d.settings,'{}'::jsonb),'mapSeconds',20)
 when 'PreferredHeroSelection' then public.competitive_duration(coalesce(d.settings,'{}'::jsonb),'preferredSeconds',5)
 else public.competitive_duration(coalesce(d.settings,'{}'::jsonb),'heroSeconds',15) end),null,v_state)
 on conflict(session_id) do update set match_number=excluded.match_number,phase=excluded.phase,workflow=excluded.workflow,
 phase_version=excluded.phase_version,deadline=excluded.deadline,paused_remaining=null,state=excluded.state,updated_at=clock_timestamp()
 returning * into d;
 insert into public.action_history(session_id,actor_id,action,payload) values(p_session,auth.uid(),'start_competitive_draft',jsonb_build_object('phase',v_phase,'workflow',p_workflow));
 return d;
end $$;

create or replace function public.submit_competitive_ballot(p_session uuid,p_picks text[],p_ready boolean default false)
returns void language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; p public.players; v_pick text;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase not in ('MapVoting','HeroBanVoting') or d.deadline is null or d.deadline<=clock_timestamp() then raise exception 'Голосование закрыто'; end if;
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null;
 if not found then raise exception 'Участник недоступен'; end if;
 if exists(select 1 from public.competitive_ballots where session_id=p_session and match_number=d.match_number and phase=d.phase and player_id=p.id and ready) then
  raise exception 'Голос уже подтверждён'; end if;
 if cardinality(p_picks)<> (select count(distinct x) from unnest(p_picks) x) then raise exception 'Повтор в бюллетене'; end if;
 if d.phase='MapVoting' then
  if cardinality(p_picks)>1 then raise exception 'Выберите один вариант'; end if;
  foreach v_pick in array p_picks loop
   if v_pick<>'random' and v_pick<>all(array(select jsonb_array_elements_text(d.state->'candidates'))) then raise exception 'Карта недоступна'; end if;
   if v_pick='random' and not coalesce((d.state->>'randomEnabled')::boolean,false) then raise exception 'Случайная карта недоступна'; end if;
  end loop;
 else
  if cardinality(p_picks)>3 then raise exception 'Не более трёх героев'; end if;
  foreach v_pick in array p_picks loop
   if not exists(select 1 from public.hero_catalog where id=v_pick and enabled and competitive_eligible)
    or not public.competitive_id_enabled(d.settings,'hero',v_pick) then raise exception 'Герой недоступен'; end if;
  end loop;
 end if;
 insert into public.competitive_ballots(session_id,match_number,phase,player_id,picks,ready)
 values(p_session,d.match_number,d.phase,p.id,p_picks,p_ready)
 on conflict(session_id,match_number,phase,player_id) do update set picks=excluded.picks,ready=excluded.ready,updated_at=clock_timestamp();
end $$;

create or replace function public.set_competitive_preferred(p_session uuid,p_hero text,p_ready boolean default false)
returns void language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; p public.players;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase<>'PreferredHeroSelection' or d.deadline is null or d.deadline<=clock_timestamp() then raise exception 'Выбор героя закрыт'; end if;
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null;
 if not found then raise exception 'Участник недоступен'; end if;
 if p_hero is not null and (not exists(select 1 from public.hero_catalog where id=p_hero and enabled and competitive_eligible
  and (p.assigned_role is null or role=p.assigned_role)) or not public.competitive_id_enabled(d.settings,'hero',p_hero)) then raise exception 'Герой недоступен'; end if;
 insert into public.competitive_preferences(session_id,match_number,player_id,hero_id,ready)
 values(p_session,d.match_number,p.id,p_hero,p_ready)
 on conflict(session_id,match_number,player_id) do update set hero_id=excluded.hero_id,ready=excluded.ready;
end $$;

create or replace function public.set_player_hero_roster(p_player uuid,p_role text,p_heroes text[]) returns void
language plpgsql security definer set search_path=public as $$
begin
 if not exists(select 1 from public.players where id=p_player and auth_id=auth.uid() and removed_at is null) then raise exception 'Профиль недоступен'; end if;
 if p_role not in ('Tank','Damage','Support') or cardinality(p_heroes)>3 or cardinality(p_heroes)<>(select count(distinct x) from unnest(p_heroes) x) then raise exception 'Неверный список героев'; end if;
 if exists(select 1 from unnest(p_heroes) x where not exists(select 1 from public.hero_catalog h where h.id=x and h.role=p_role)) then raise exception 'Неверная роль героя'; end if;
 insert into public.player_hero_roster(player_id,role,heroes) values(p_player,p_role,p_heroes)
 on conflict(player_id,role) do update set heroes=excluded.heroes;
end $$;

create or replace function public.touch_competitive_player(p_session uuid) returns void
language plpgsql security definer set search_path=public as $$
begin
 update public.players set last_seen=clock_timestamp() where session_id=p_session and auth_id=auth.uid()
  and approved and removed_at is null;
 if not found then raise exception 'Участник недоступен'; end if;
end $$;

-- Return only aggregate map totals and allied hero ballots. Enemy ballots never enter player payloads.
create or replace function public.competitive_snapshot(p_session uuid) returns jsonb
language plpgsql stable security definer set search_path=public as $$
declare d public.competitive_drafts; p public.players; v_map jsonb; v_allied jsonb; v_preferred jsonb; v_ready int; v_own jsonb;
begin
 select * into d from public.competitive_drafts where session_id=p_session;
 if not found then return null; end if;
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null;
 if not found and not public.is_session_admin(p_session) then raise exception 'Нет доступа'; end if;
 select coalesce(jsonb_object_agg(option_id,votes),'{}'::jsonb) into v_map from (
  select x.option_id,count(b.player_id) votes from
  (select jsonb_array_elements_text(d.state->'candidates') option_id union all select 'random' where coalesce((d.state->>'randomEnabled')::boolean,false)) x
  left join public.competitive_ballots b on b.session_id=p_session and b.match_number=d.match_number and b.phase='MapVoting' and b.picks[1]=x.option_id
  group by x.option_id) q;
 select coalesce(jsonb_agg(jsonb_build_object('playerId',b.player_id,'nickname',pl.nickname,'picks',b.picks,'ready',b.ready)),'[]'::jsonb) into v_allied
 from public.competitive_ballots b join public.players pl on pl.id=b.player_id
 where b.session_id=p_session and b.match_number=d.match_number and b.phase='HeroBanVoting'
 and (public.is_session_admin(p_session) or pl.side=p.side or d.phase in ('HeroBanResult','DraftCompleted'));
 select coalesce(jsonb_agg(jsonb_build_object('playerId',cp.player_id,'nickname',pl.nickname,'heroId',cp.hero_id,'ready',cp.ready)),'[]'::jsonb) into v_preferred
 from public.competitive_preferences cp join public.players pl on pl.id=cp.player_id
 where cp.session_id=p_session and cp.match_number=d.match_number and (public.is_session_admin(p_session) or pl.side=p.side);
 select count(*) into v_ready from public.competitive_ballots b where b.session_id=p_session and b.match_number=d.match_number and b.phase=d.phase and b.ready;
 select to_jsonb(b) into v_own from public.competitive_ballots b where b.session_id=p_session and b.match_number=d.match_number and b.phase=d.phase and b.player_id=p.id;
 return jsonb_build_object('draft',to_jsonb(d),'mapVotes',v_map,'alliedBallots',v_allied,'alliedPreferred',v_preferred,'readyCount',v_ready,'ownBallot',v_own);
end $$;

revoke all on function public.competitive_map_candidates(uuid,jsonb) from public,anon,authenticated;
revoke all on function public.competitive_duration(jsonb,text,int) from public,anon,authenticated;
revoke all on function public.competitive_id_enabled(jsonb,text,text) from public,anon,authenticated;
revoke all on function public.start_competitive_draft(uuid,boolean,text) from public,anon,authenticated;
revoke all on function public.submit_competitive_ballot(uuid,text[],boolean) from public,anon,authenticated;
revoke all on function public.set_competitive_preferred(uuid,text,boolean) from public,anon,authenticated;
revoke all on function public.set_player_hero_roster(uuid,text,text[]) from public,anon,authenticated;
revoke all on function public.touch_competitive_player(uuid) from public,anon,authenticated;
revoke all on function public.competitive_snapshot(uuid) from public,anon,authenticated;
grant execute on function public.start_competitive_draft(uuid,boolean,text),public.submit_competitive_ballot(uuid,text[],boolean),
 public.set_competitive_preferred(uuid,text,boolean),public.set_player_hero_roster(uuid,text,text[]),
 public.touch_competitive_player(uuid),public.competitive_snapshot(uuid) to authenticated;
