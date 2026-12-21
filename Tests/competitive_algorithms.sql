do $$
declare counts jsonb:='[{"id":"a","votes":7},{"id":"b","votes":3},{"id":"c","votes":1},{"id":"random","votes":1}]'::jsonb;
 decision jsonb; n int:=20000; hits int:=0;
begin
 decision:=public.competitive_weighted_pick(counts,0.1,7);
 if decision->>'option'<>'a' or decision->>'method'<>'weighted' then raise exception 'Weighted pick failed'; end if;
 if public.competitive_weighted_pick(counts,0.6,7)->>'option'<>'b' then raise exception 'Weighted boundary failed'; end if;
 if public.competitive_weighted_pick(counts,0.99,7)->>'option'<>'random' then raise exception 'Random option failed'; end if;
 if public.competitive_weighted_pick('[{"id":"a","votes":9},{"id":"b","votes":2},{"id":"c","votes":1},{"id":"random","votes":0}]',0.99,7)->>'method'<>'landslide' then raise exception 'Landslide failed'; end if;
 if public.competitive_weighted_pick('[{"id":"a","votes":8},{"id":"b","votes":2},{"id":"c","votes":1},{"id":"random","votes":1}]',0.99,7)->>'method'='landslide' then raise exception 'False landslide'; end if;
 if public.competitive_weighted_pick('[{"id":"a","votes":0},{"id":"b","votes":0}]',0.75,7)->>'option'<>'b' then raise exception 'Abstain fallback failed'; end if;
 select count(*) into hits from generate_series(1,n) where public.competitive_weighted_pick(counts,random(),7)->>'option'='a';
 if abs(hits::numeric/n-7.0/12)>0.025 then raise exception 'Statistical sample out of range: %/%',hits,n; end if;
 raise notice 'Weighted roulette passed: %/% = %',hits,n,hits::numeric/n;
end $$;

do $$
declare admin_id uuid:=gen_random_uuid(); user_id uuid; s uuid; player record; i int; d public.competitive_drafts;
begin
 insert into auth.users(id) values(admin_id);
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 insert into public.sessions(name,admin_id,team_capacity) values('Hero algorithm test',admin_id,6) returning id into s;
 for i in 1..12 loop
  insert into auth.users default values returning id into user_id;
  insert into public.players(session_id,auth_id,side,nickname)
  values(s,user_id,case when i<=6 then 'blue'::public.team_side else 'red'::public.team_side end,'Hero '||i);
 end loop;
 d:=public.start_competitive_draft(s,false,'HeroBanVoting');
 insert into public.competitive_preferences(session_id,match_number,player_id,hero_id)
 select s,d.match_number,id,'winston' from public.players where session_id=s and side='blue' limit 1;
 for player in select * from public.players where session_id=s loop
  perform set_config('request.jwt.claim.sub',player.auth_id::text,true);
  if player.side='blue' then perform public.submit_competitive_ballot(s,array['winston','reinhardt','tracer'],true);
  else perform public.submit_competitive_ballot(s,array['ana','mercy','tracer'],true); end if;
 end loop;
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 d:=public.advance_competitive_draft(s,true);
 if d.state->>'firstTeam'<>'red' then raise exception 'Preferred penalty or first-team priority failed: %',d.state->>'firstTeam'; end if;
 if (d.state->'lobbyBan'->>'heroId') is distinct from 'tracer' then raise exception 'Lobby Ban failed: %',d.state->'lobbyBan'; end if;
 if jsonb_array_length(d.state->'heroBans')<>4 then raise exception 'Snake slots failed'; end if;
 if (select count(distinct x->>'heroId') from jsonb_array_elements(d.state->'heroBans') x)<>4 then raise exception 'Duplicate standard bans'; end if;
 raise notice 'Hero snake and Lobby Ban passed: %',d.state->'globalBans';
end $$;
