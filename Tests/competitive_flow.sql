do $$
declare admin_id uuid:=gen_random_uuid(); s uuid; p record; d public.competitive_drafts;
 candidates text[]; i int:=0; v text; bans jsonb;
begin
 insert into auth.users(id) values(admin_id);
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 insert into public.sessions(name,admin_id,team_capacity) values('Scratch competitive test',admin_id,6) returning id into s;
 for i in 1..12 loop
  insert into auth.users default values returning id into v;
  insert into public.players(session_id,auth_id,side,nickname)
  values(s,v::uuid,case when i<=6 then 'blue'::public.team_side else 'red'::public.team_side end,'Player '||i);
 end loop;
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 d:=public.start_competitive_draft(s,true,'MapVoting');
 candidates:=array(select jsonb_array_elements_text(d.state->'candidates'));
 if cardinality(candidates)<>3 or candidates[1]=candidates[2] then raise exception 'candidate generation failed'; end if;
 i:=0;
 for p in select * from public.players where session_id=s order by nickname loop
  i:=i+1;perform set_config('request.jwt.claim.sub',p.auth_id::text,true);
  perform public.submit_competitive_ballot(s,array[case when i<=7 then candidates[1] when i<=10 then candidates[2] when i=11 then candidates[3] else 'random' end],true);
 end loop;
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 d:=public.advance_competitive_draft(s,true);
 if d.phase<>'MapResult' or d.state->>'mapMethod'<>'weighted' then raise exception 'map result failed: %',d.state; end if;
 d:=public.control_competitive_draft(s,'map_override',0,candidates[2]);
 if d.state->>'mapWinner'<>candidates[2] then raise exception 'map override failed'; end if;
 d:=public.advance_competitive_draft(s,true);
 if d.phase<>'PreferredHeroSelection' then raise exception 'preferred phase failed'; end if;
 d:=public.advance_competitive_draft(s,true);
 if d.phase<>'HeroBanVoting' then raise exception 'hero phase failed'; end if;
 for p in select * from public.players where session_id=s loop
  perform set_config('request.jwt.claim.sub',p.auth_id::text,true);
  if p.side='blue' then perform public.submit_competitive_ballot(s,array['ana','mercy','tracer'],true);
  else perform public.submit_competitive_ballot(s,array['winston','tracer','kiriko'],true); end if;
 end loop;
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 d:=public.advance_competitive_draft(s,true);
 if d.phase<>'HeroBanResult' or jsonb_array_length(d.state->'heroBans')<>4 then raise exception 'hero result failed: %',d.state; end if;
 d:=public.control_competitive_draft(s,'hero_override',1,'widowmaker');
 if d.state->'heroBans'->0->>'heroId'<>'widowmaker' then raise exception 'hero override failed'; end if;
 d:=public.advance_competitive_draft(s,true);
 if d.phase<>'DraftCompleted' then raise exception 'completion failed'; end if;
 if (select count(*) from public.match_participants mp join public.matches m on m.id=mp.match_id where m.session_id=s)<>12 then raise exception 'participants lost'; end if;
 update public.sessions set match_number=match_number+1,phase='waiting',phase_state='{}'::jsonb
 where id=s;
 d:=public.start_competitive_draft(s,true,'MapVoting');
 if d.match_number<>2 or d.state ?| array['heroBans','lobbyBan','globalBans','mapWinner'] then
  raise exception 'new match retained old draft results: %',d.state;
 end if;
 if (select count(*) from public.competitive_ballots where session_id=s and match_number=2)<>0 then
  raise exception 'new match retained old ballots';
 end if;
 if (select count(*) from public.matches where session_id=s and number=1)<>1 then
  raise exception 'previous match history was lost';
 end if;
 raise notice 'Competitive flow and new-match reset passed for session %',s;
end $$;
