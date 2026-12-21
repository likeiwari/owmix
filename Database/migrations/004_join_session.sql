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
