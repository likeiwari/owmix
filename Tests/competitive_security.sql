grant usage on schema public,auth to authenticated;
grant select on all tables in schema public to authenticated;
grant execute on function auth.uid() to authenticated;

do $$
declare admin_id uuid:=gen_random_uuid(); blue_user uuid:=gen_random_uuid(); red_user uuid:=gen_random_uuid();
 s uuid; blue_player uuid; red_player uuid; d public.competitive_drafts;
begin
 insert into auth.users(id) values(admin_id),(blue_user),(red_user);
 perform set_config('request.jwt.claim.sub',admin_id::text,true);
 insert into public.sessions(name,admin_id) values('Security test',admin_id) returning id into s;
 insert into public.players(session_id,auth_id,side,nickname) values(s,blue_user,'blue','Blue tester') returning id into blue_player;
 insert into public.players(session_id,auth_id,side,nickname) values(s,red_user,'red','Red tester') returning id into red_player;
 d:=public.start_competitive_draft(s,false,'HeroBanVoting');
 insert into public.competitive_ballots(session_id,match_number,phase,player_id,picks)
 values(s,d.match_number,'HeroBanVoting',blue_player,array['ana']),(s,d.match_number,'HeroBanVoting',red_player,array['tracer']);
end $$;

select s.id as test_sid,p.auth_id as test_user from public.sessions s
join public.players p on p.session_id=s.id and p.side='blue'
where s.name='Security test' order by s.created_at desc limit 1 \gset
set role authenticated;
select set_config('request.jwt.claim.sub',:'test_user',false);
select set_config('test.sid',:'test_sid',false);
do $$
declare snapshot jsonb;
begin
 if (select count(*) from public.competitive_ballots where session_id=current_setting('test.sid')::uuid)<>0 then raise exception 'Direct ballot leak'; end if;
 snapshot:=public.competitive_snapshot(current_setting('test.sid')::uuid);
 if jsonb_array_length(snapshot->'alliedBallots')<>1 then raise exception 'Enemy ballot leak: %',snapshot->'alliedBallots'; end if;
 if snapshot->'alliedBallots'->0->'picks'->>0<>'ana' then raise exception 'Wrong allied ballot'; end if;
 raise notice 'RLS and hidden enemy ballots passed';
end $$;
reset role;
