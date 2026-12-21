-- Server resolution and scheduler. Requires 009_competitive_draft.sql.
create or replace function public.competitive_weighted_pick(p_counts jsonb,p_roll double precision,p_threshold int default 7)
returns jsonb language plpgsql immutable as $$
declare v_item jsonb; v_total int:=0; v_top int:=0; v_second int:=0; v_cursor int:=0; v_index int:=0;
 v_option text; v_method text;
begin
 if p_roll<0 or p_roll>=1 or jsonb_array_length(p_counts)=0 then raise exception 'Invalid roulette input'; end if;
 for v_item in select value from jsonb_array_elements(p_counts) loop
  if (v_item->>'votes')::int<0 then raise exception 'Negative vote count'; end if;
  v_total:=v_total+(v_item->>'votes')::int;
  if (v_item->>'votes')::int>v_top then v_second:=v_top;v_top:=(v_item->>'votes')::int;
  elsif (v_item->>'votes')::int>v_second then v_second:=(v_item->>'votes')::int; end if;
 end loop;
 if v_total>0 and v_top-v_second>=p_threshold then
  select x->>'id' into v_option from jsonb_array_elements(p_counts) x order by (x->>'votes')::int desc limit 1;
  v_method:='landslide';
 elsif v_total=0 then
  v_index:=floor(p_roll*jsonb_array_length(p_counts))::int;
  v_option:=p_counts->v_index->>'id';v_method:='uniform_abstain';
 else
  for v_item in select value from jsonb_array_elements(p_counts) loop
   v_cursor:=v_cursor+(v_item->>'votes')::int;
   if p_roll*v_total<v_cursor then v_option:=v_item->>'id';exit;end if;
  end loop;
  v_method:='weighted';
 end if;
 return jsonb_build_object('option',v_option,'method',v_method,'total',v_total);
end $$;

create or replace function public.resolve_competitive_map(p_session uuid) returns public.competitive_drafts
language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_counts jsonb; v_total int;
 v_option text; v_winner text; v_roll double precision; v_hidden_roll double precision; v_decision jsonb; v_method text;
 v_match uuid; v_hidden text[];
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase<>'MapVoting' then raise exception 'Голосование по картам не активно'; end if;
 if not public.is_session_admin(p_session) and (d.deadline is null or d.deadline>clock_timestamp()) then raise exception 'Время голосования не истекло'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'votes',q.votes) order by q.ord),'[]'::jsonb) into v_counts
 from (select opt.id,opt.ord,count(b.player_id)::int votes from
  (select value #>> '{}' id,ord from jsonb_array_elements(d.state->'candidates') with ordinality x(value,ord)
   union all select 'random',4 where coalesce((d.state->>'randomEnabled')::boolean,false)) opt
  left join public.competitive_ballots b on b.session_id=p_session and b.match_number=d.match_number
   and b.phase='MapVoting' and b.picks[1]=opt.id
  group by opt.id,opt.ord) q;
 v_roll:=random();
 v_decision:=public.competitive_weighted_pick(v_counts,v_roll,coalesce((d.settings->>'landslideThreshold')::int,7));
 v_option:=v_decision->>'option';v_method:=v_decision->>'method';v_total:=(v_decision->>'total')::int;
 if v_option='random' then
  select array_agg(id) into v_hidden from public.map_catalog
  where enabled and competitive_eligible and six_vs_six_eligible and not seasonal_variant and not legacy
   and id<>all(array(select jsonb_array_elements_text(d.state->'candidates')))
   and public.competitive_id_enabled(d.settings,'map',id);
  if coalesce(cardinality(v_hidden),0)=0 then raise exception 'Нет скрытых карт для Random Map'; end if;
  v_hidden_roll:=random();v_winner:=v_hidden[1+floor(v_hidden_roll*cardinality(v_hidden))::int];
 else v_winner:=v_option; end if;
 if v_winner is null then raise exception 'Не удалось определить карту'; end if;
 insert into public.matches(session_id,number,map_id,map_mode)
 values(p_session,d.match_number,v_winner,(select mode from public.map_catalog where id=v_winner))
 on conflict(session_id,number) do update set map_id=excluded.map_id,map_mode=excluded.map_mode returning id into v_match;
 insert into public.match_participants(match_id,player_id)
 select v_match,id from public.players where session_id=p_session and approved and removed_at is null on conflict do nothing;
 update public.map_catalog set played_count=played_count+1 where id=v_winner;
 insert into public.player_map_priority(player_id,map_id,priority)
 select b.player_id,b.picks[1],1 from public.competitive_ballots b
 where b.session_id=p_session and b.match_number=d.match_number and b.phase='MapVoting'
  and cardinality(b.picks)=1 and b.picks[1] not in ('random',v_winner)
 on conflict(player_id,map_id) do update set priority=least(100,public.player_map_priority.priority+1);
 update public.competitive_drafts set phase='MapResult',phase_version=phase_version+1,
  deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'resultSeconds',5)),paused_remaining=null,
  state=d.state||jsonb_build_object('mapCounts',v_counts,'mapTotal',v_total,'mapOption',v_option,'mapWinner',v_winner,
    'mapMethod',v_method,'mapRoll',v_roll,'hiddenRoll',v_hidden_roll,'mapResolvedAt',clock_timestamp()),updated_at=clock_timestamp()
 where session_id=p_session returning * into d;
 insert into public.action_history(session_id,action,payload) values(p_session,'competitive_map_result',jsonb_build_object('map',v_winner,'method',v_method,'roll',v_roll));
 return d;
end $$;

create or replace function public.resolve_competitive_hero(p_session uuid) returns public.competitive_drafts
language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_first public.team_side; v_other public.team_side; v_order public.team_side[];
 v_side public.team_side; v_candidate record; v_slot int; v_bans text[]:='{}'; v_blue text[]:='{}'; v_red text[]:='{}';
 v_role_count int; v_standard jsonb:='[]'::jsonb; v_lobby jsonb:='null'::jsonb; v_penalty int;
 v_match uuid;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase<>'HeroBanVoting' then raise exception 'Голосование по героям не активно'; end if;
 if not public.is_session_admin(p_session) and (d.deadline is null or d.deadline>clock_timestamp()) then raise exception 'Время голосования не истекло'; end if;
 v_penalty:=coalesce((d.settings->>'preferredPenalty')::int,5);
 create temp table if not exists ow_competitive_scores (
  side public.team_side,hero_id text,role text,positive int,positive_voters int,unique_voters int,
  effective int, tie_roll double precision) on commit drop;
 truncate ow_competitive_scores;
 insert into ow_competitive_scores(side,hero_id,role,positive,positive_voters,unique_voters,effective,tie_roll)
 with positive as (
  select p.side,x.hero_id,sum(case x.ord when 1 then 7 when 2 then 5 else 3 end)::int score,
   count(distinct b.player_id)::int positive_voters
  from public.competitive_ballots b join public.players p on p.id=b.player_id
  cross join lateral unnest(b.picks) with ordinality x(hero_id,ord)
  where b.session_id=p_session and b.match_number=d.match_number and b.phase='HeroBanVoting'
  group by p.side,x.hero_id
 ), unique_lobby as (
  select hero_id,sum(positive_voters)::int voters from positive group by hero_id
 ), preferred as (
  select p.side,cp.hero_id,count(*)::int choices from public.competitive_preferences cp
  join public.players p on p.id=cp.player_id where cp.session_id=p_session and cp.match_number=d.match_number
  and cp.hero_id is not null group by p.side,cp.hero_id
 )
 select pos.side,pos.hero_id,h.role,pos.score,pos.positive_voters,u.voters,
  pos.score-coalesce(pref.choices,0)*v_penalty,random()
 from positive pos join public.hero_catalog h on h.id=pos.hero_id and h.enabled and h.competitive_eligible
  and public.competitive_id_enabled(d.settings,'hero',h.id)
 join unique_lobby u on u.hero_id=pos.hero_id
 left join preferred pref on pref.side=pos.side and pref.hero_id=pos.hero_id;
 select side into v_first from (
  select side,max(effective) score from ow_competitive_scores group by side
  order by score desc,random() limit 1) q;
 if v_first is null then v_first:='blue'; end if;
 v_other:=case when v_first='blue' then 'red'::public.team_side else 'blue'::public.team_side end;
 v_order:=array[v_first,v_other,v_other,v_first];
 for v_slot in 1..4 loop
  v_side:=v_order[v_slot];
  select sc.* into v_candidate from ow_competitive_scores sc
  where sc.side=v_side and sc.hero_id<>all(v_bans)
   and (select count(*) from unnest(v_bans) banned join public.hero_catalog h on h.id=banned where h.role=sc.role)<2
  order by sc.effective desc,sc.unique_voters desc,sc.tie_roll desc limit 1;
  if found then
   v_bans:=array_append(v_bans,v_candidate.hero_id);
   if v_side='blue' then v_blue:=array_append(v_blue,v_candidate.hero_id); else v_red:=array_append(v_red,v_candidate.hero_id); end if;
   v_standard:=v_standard||jsonb_build_array(jsonb_build_object('slot',v_slot,'side',v_side,'heroId',v_candidate.hero_id,
    'effectiveScore',v_candidate.effective,'positiveScore',v_candidate.positive));
  else
   v_standard:=v_standard||jsonb_build_array(jsonb_build_object('slot',v_slot,'side',v_side,'heroId',null));
  end if;
 end loop;
 if coalesce((d.settings->>'lobbyBan')::boolean,true) then
  select sc.hero_id,sum(sc.effective)::int combined_effective,sum(sc.positive)::int combined_positive,
   max(sc.unique_voters)::int unique_voters into v_candidate
  from ow_competitive_scores sc where sc.hero_id<>all(v_bans)
  group by sc.hero_id having count(distinct sc.side)=2 and sum(sc.effective)>=10
  order by combined_effective desc,unique_voters desc,random() limit 1;
  if found then
   v_bans:=array_append(v_bans,v_candidate.hero_id);
   v_lobby:=jsonb_build_object('heroId',v_candidate.hero_id,'effectiveScore',v_candidate.combined_effective,
    'positiveScore',v_candidate.combined_positive);
  end if;
 end if;
 insert into public.matches(session_id,number,blue_bans,red_bans,global_bans)
 values(p_session,d.match_number,v_blue,v_red,v_bans)
 on conflict(session_id,number) do update set blue_bans=excluded.blue_bans,red_bans=excluded.red_bans,global_bans=excluded.global_bans
 returning id into v_match;
 insert into public.match_participants(match_id,player_id) select v_match,id from public.players
 where session_id=p_session and approved and removed_at is null on conflict do nothing;
 update public.hero_catalog set ban_count=ban_count+1 where id=any(v_bans);
 update public.competitive_drafts set phase='HeroBanResult',phase_version=phase_version+1,
  deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'resultSeconds',5)),paused_remaining=null,
  state=d.state||jsonb_build_object('heroBans',v_standard,'lobbyBan',v_lobby,'firstTeam',v_first,
   'globalBans',to_jsonb(v_bans),'heroResolvedAt',clock_timestamp()),updated_at=clock_timestamp()
 where session_id=p_session returning * into d;
 insert into public.action_history(session_id,action,payload) values(p_session,'competitive_hero_result',jsonb_build_object('bans',v_bans));
 return d;
end $$;

create or replace function public.advance_competitive_draft(p_session uuid,p_force boolean default false)
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_ready int; v_players int; v_map jsonb;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found then raise exception 'Драфт не найден'; end if;
 if p_force and not public.is_session_admin(p_session) then raise exception 'Только администратор может пропустить фазу'; end if;
 if d.deadline is null then return d; end if;
 if not p_force and d.deadline>clock_timestamp() then
  if d.phase in ('MapVoting','HeroBanVoting') then
   select count(*) into v_players from public.players where session_id=p_session and approved and removed_at is null;
   select count(*) into v_ready from public.competitive_ballots where session_id=p_session and match_number=d.match_number and phase=d.phase and ready;
  elsif d.phase='PreferredHeroSelection' then
   select count(*) into v_players from public.players where session_id=p_session and approved and removed_at is null;
   select count(*) into v_ready from public.competitive_preferences where session_id=p_session and match_number=d.match_number and ready;
  end if;
  if v_players=0 or v_ready<v_players then return d; end if;
 end if;
 case d.phase
 when 'MapVoting' then return public.resolve_competitive_map(p_session);
 when 'MapResult' then
  if d.workflow then
   update public.competitive_drafts set phase='PreferredHeroSelection',phase_version=phase_version+1,
    deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'preferredSeconds',5)),updated_at=clock_timestamp()
    where session_id=p_session returning * into d;
   insert into public.competitive_preferences(session_id,match_number,player_id,hero_id)
   select p_session,d.match_number,p.id,r.heroes[1] from public.players p
   join public.player_hero_roster r on r.player_id=p.id and r.role=p.assigned_role
   where p.session_id=p_session and p.approved and p.removed_at is null and cardinality(r.heroes)>0
   on conflict(session_id,match_number,player_id) do nothing;
  else
   update public.competitive_drafts set phase='DraftCompleted',phase_version=phase_version+1,deadline=null,updated_at=clock_timestamp()
    where session_id=p_session returning * into d;
  end if;
 when 'PreferredHeroSelection' then
  update public.competitive_drafts set phase='HeroBanVoting',phase_version=phase_version+1,
   deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'heroSeconds',15)),updated_at=clock_timestamp()
   where session_id=p_session returning * into d;
 when 'HeroBanVoting' then return public.resolve_competitive_hero(p_session);
 when 'HeroBanResult' then
  update public.competitive_drafts set phase='DraftCompleted',phase_version=phase_version+1,deadline=null,updated_at=clock_timestamp()
   where session_id=p_session returning * into d;
 else return d;
 end case;
 return d;
end $$;

create or replace function public.control_competitive_draft(p_session uuid,p_action text,p_amount int default 0,p_value text default null)
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_state jsonb; v_old text; v_bans jsonb; v_standard jsonb;
 v_side text; v_blue text[]; v_red text[]; v_global text[]; v_role text; v_role_count int;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or not public.is_session_admin(p_session) then raise exception 'Нет доступа'; end if;
 case p_action
 when 'pause' then
  if d.deadline is not null then update public.competitive_drafts set paused_remaining=greatest(0,ceil(extract(epoch from d.deadline-clock_timestamp()))::int),deadline=null where session_id=p_session returning * into d; end if;
 when 'resume' then
  if d.paused_remaining is not null then update public.competitive_drafts set deadline=clock_timestamp()+make_interval(secs=>d.paused_remaining),paused_remaining=null where session_id=p_session returning * into d; end if;
 when 'extend' then
  if p_amount between -300 and 300 and p_amount<>0 then
   update public.competitive_drafts set deadline=case when deadline is null then null else greatest(clock_timestamp(),deadline+make_interval(secs=>p_amount)) end,
    paused_remaining=case when paused_remaining is null then null else greatest(0,paused_remaining+p_amount) end where session_id=p_session returning * into d;
  end if;
 when 'skip' then
  if d.deadline is null then update public.competitive_drafts set deadline=clock_timestamp() where session_id=p_session; end if;
  return public.advance_competitive_draft(p_session,true);
 when 'restart' then
  if d.phase not in ('MapVoting','PreferredHeroSelection','HeroBanVoting') then raise exception 'Эту фазу нельзя перезапустить'; end if;
  delete from public.competitive_ballots where session_id=p_session and match_number=d.match_number and phase=d.phase;
  if d.phase='PreferredHeroSelection' then delete from public.competitive_preferences where session_id=p_session and match_number=d.match_number; end if;
  if d.phase='MapVoting' then v_state:=public.competitive_map_candidates(p_session,d.settings);
  else v_state:=d.state; end if;
  update public.competitive_drafts set state=v_state,phase_version=phase_version+1,paused_remaining=null,
   deadline=clock_timestamp()+make_interval(secs=>case d.phase when 'MapVoting' then public.competitive_duration(d.settings,'mapSeconds',20)
    when 'PreferredHeroSelection' then public.competitive_duration(d.settings,'preferredSeconds',5)
    else public.competitive_duration(d.settings,'heroSeconds',15) end) where session_id=p_session returning * into d;
 when 'cancel' then
  update public.competitive_drafts set phase='Cancelled',phase_version=phase_version+1,deadline=null,paused_remaining=null where session_id=p_session returning * into d;
 when 'map_override' then
  if d.phase not in ('MapResult','PreferredHeroSelection','HeroBanVoting','HeroBanResult','DraftCompleted') then raise exception 'Сначала определите карту'; end if;
  if not exists(select 1 from public.map_catalog where id=p_value and enabled and competitive_eligible) then raise exception 'Карта недоступна'; end if;
  v_old:=d.state->>'mapWinner';
  update public.matches set map_id=p_value,map_mode=(select mode from public.map_catalog where id=p_value) where session_id=p_session and number=d.match_number;
  if v_old is distinct from p_value then
   update public.map_catalog set played_count=greatest(0,played_count-1) where id=v_old;
   update public.map_catalog set played_count=played_count+1 where id=p_value;
  end if;
  update public.competitive_drafts set state=state||jsonb_build_object('mapWinner',p_value,'mapMethod','admin_override') where session_id=p_session returning * into d;
 when 'hero_override' then
  if d.phase not in ('HeroBanResult','DraftCompleted') or p_amount not between 1 and 5 then raise exception 'Баны ещё не определены'; end if;
  if p_value is not null and not exists(select 1 from public.hero_catalog where id=p_value and enabled and competitive_eligible) then raise exception 'Герой недоступен'; end if;
  v_standard:=d.state->'heroBans';
  if p_amount<=4 then
   v_old:=v_standard->(p_amount-1)->>'heroId';
   v_side:=v_standard->(p_amount-1)->>'side';
  else v_old:=d.state->'lobbyBan'->>'heroId'; end if;
  if p_value is not null and p_value is distinct from v_old and
   exists(select 1 from jsonb_array_elements_text(d.state->'globalBans') x where x=p_value) then raise exception 'Герой уже забанен'; end if;
  if p_amount<=4 and p_value is not null then
   select role into v_role from public.hero_catalog where id=p_value;
   select count(*) into v_role_count from jsonb_array_elements(v_standard) x join public.hero_catalog h on h.id=x->>'heroId'
    where h.role=v_role and (x->>'slot')::int<>p_amount;
   if v_role_count>=2 then raise exception 'Лимит стандартных банов для роли достигнут'; end if;
   v_standard:=jsonb_set(v_standard,array[(p_amount-1)::text,'heroId'],to_jsonb(p_value));
  elsif p_amount<=4 then
   v_standard:=jsonb_set(v_standard,array[(p_amount-1)::text,'heroId'],'null'::jsonb);
  end if;
  if p_amount=5 then
   v_state:=d.state||jsonb_build_object('lobbyBan',case when p_value is null then 'null'::jsonb else jsonb_build_object('heroId',p_value,'manual',true) end);
  else v_state:=d.state||jsonb_build_object('heroBans',v_standard); end if;
  select array_agg(x->>'heroId') filter(where x->>'heroId' is not null and x->>'side'='blue'),
   array_agg(x->>'heroId') filter(where x->>'heroId' is not null and x->>'side'='red') into v_blue,v_red
  from jsonb_array_elements(v_state->'heroBans') x;
  select array_agg(id) into v_global from (
   select x->>'heroId' id from jsonb_array_elements(v_state->'heroBans') x where x->>'heroId' is not null
   union all select v_state->'lobbyBan'->>'heroId' where v_state->'lobbyBan'->>'heroId' is not null
  ) q;
  v_state:=v_state||jsonb_build_object('globalBans',to_jsonb(coalesce(v_global,'{}'::text[])));
  update public.matches set blue_bans=coalesce(v_blue,'{}'),red_bans=coalesce(v_red,'{}'),global_bans=coalesce(v_global,'{}')
   where session_id=p_session and number=d.match_number;
  if v_old is distinct from p_value then
   update public.hero_catalog set ban_count=greatest(0,ban_count-1) where id=v_old;
   update public.hero_catalog set ban_count=ban_count+1 where id=p_value;
  end if;
  update public.competitive_drafts set state=v_state where session_id=p_session returning * into d;
 else raise exception 'Неизвестная команда';
 end case;
 insert into public.action_history(session_id,actor_id,action,payload) values(p_session,auth.uid(),'competitive_control',jsonb_build_object('action',p_action,'amount',p_amount,'value',p_value));
 return d;
end $$;

create or replace function public.set_competitive_settings(p_session uuid,p_settings jsonb) returns public.competitive_drafts
language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts;
begin
 if not public.is_session_admin(p_session) then raise exception 'Нет доступа'; end if;
 if not (p_settings ?| array['mapSeconds','preferredSeconds','heroSeconds','resultSeconds','landslideThreshold','preferredPenalty','lobbyBan','recentMapExclusion','recentFallback','mapPreferenceWeighting']) then raise exception 'Нет допустимых настроек'; end if;
 insert into public.competitive_drafts(session_id,match_number,settings)
 select id,match_number,p_settings from public.sessions where id=p_session
 on conflict(session_id) do update set settings=public.competitive_drafts.settings||excluded.settings,updated_at=clock_timestamp()
 returning * into d;
 return d;
end $$;

create or replace function public.set_competitive_catalog_enabled(p_session uuid,p_kind text,p_id text,p_enabled boolean)
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; s public.sessions; v_key text; v_ids text[]; v_disabled jsonb;
begin
 select * into s from public.sessions where id=p_session and admin_id=auth.uid() and active for update;
 if not found then raise exception 'Нет доступа'; end if;
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found then
  insert into public.competitive_drafts(session_id,match_number) values(p_session,s.match_number) returning * into d;
 end if;
 if d.phase not in ('Waiting','DraftCompleted','Cancelled') then raise exception 'Каталог можно менять между драфтами'; end if;
 if p_kind='map' then
  if not exists(select 1 from public.map_catalog where id=p_id) then raise exception 'Карта не найдена'; end if;
  v_ids:=array[p_id];v_key:='disabledMaps';
 elsif p_kind='mode' then
  select array_agg(id) into v_ids from public.map_catalog where mode=p_id;
  if v_ids is null then raise exception 'Режим не найден'; end if;
  v_key:='disabledMaps';
 elsif p_kind='hero' then
  if not exists(select 1 from public.hero_catalog where id=p_id) then raise exception 'Герой не найден'; end if;
  v_ids:=array[p_id];v_key:='disabledHeroes';
 else raise exception 'Неизвестный тип каталога'; end if;
 select coalesce(jsonb_agg(distinct id),'[]'::jsonb) into v_disabled from (
  select jsonb_array_elements_text(coalesce(d.settings->v_key,'[]'::jsonb)) id
  union all select unnest(v_ids) where not p_enabled
 ) q where not (p_enabled and id=any(v_ids));
 update public.competitive_drafts set settings=jsonb_set(settings,array[v_key],v_disabled,true),updated_at=clock_timestamp()
  where session_id=p_session returning * into d;
 return d;
end $$;

create or replace function public.process_expired_phases() returns int
language plpgsql security definer set search_path=public as $$
declare phase_row record; finished int:=0;
begin
 for phase_row in select id,phase from public.sessions where active and phase in ('map_vote','hero_blind')
  and not timer_paused and timer_deadline<=clock_timestamp() loop
  begin
   if phase_row.phase='map_vote' then perform public.finish_map_vote(phase_row.id);
   else perform public.finish_hero_vote(phase_row.id); end if;
   finished:=finished+1;
  exception when others then
   insert into public.action_history(session_id,action,payload) values(phase_row.id,'auto_finalize_error',jsonb_build_object('error',SQLERRM));
  end;
 end loop;
 for phase_row in select d.session_id from public.competitive_drafts d join public.sessions s on s.id=d.session_id
  where s.active and d.deadline is not null and d.phase in ('MapVoting','MapResult','PreferredHeroSelection','HeroBanVoting','HeroBanResult') loop
  begin
   perform public.advance_competitive_draft(phase_row.session_id,false);
   finished:=finished+1;
  exception when others then
   insert into public.action_history(session_id,action,payload) values(phase_row.session_id,'competitive_tick_error',jsonb_build_object('error',SQLERRM));
  end;
 end loop;
 return finished;
end $$;

revoke all on function public.competitive_weighted_pick(jsonb,double precision,int),public.resolve_competitive_map(uuid),public.resolve_competitive_hero(uuid),public.advance_competitive_draft(uuid,boolean),
 public.process_expired_phases() from public,anon,authenticated;
revoke all on function public.control_competitive_draft(uuid,text,int,text),public.set_competitive_settings(uuid,jsonb),
 public.set_competitive_catalog_enabled(uuid,text,text,boolean) from public,anon,authenticated;
grant execute on function public.control_competitive_draft(uuid,text,int,text),public.set_competitive_settings(uuid,jsonb),
 public.set_competitive_catalog_enabled(uuid,text,text,boolean) to authenticated;
