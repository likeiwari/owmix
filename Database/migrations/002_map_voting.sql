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
