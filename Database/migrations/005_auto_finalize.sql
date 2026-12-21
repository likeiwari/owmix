-- Finalize expired phases in PostgreSQL even when every client is disconnected.
create extension if not exists pg_cron with schema pg_catalog;

create or replace function public.process_expired_phases() returns int
language plpgsql security definer set search_path=public as $$
declare phase_row record; finished int:=0;
begin
  for phase_row in
    select id,phase from public.sessions
    where active and phase in ('map_vote','hero_blind') and not timer_paused
      and timer_deadline<=clock_timestamp()
  loop
    begin
      if phase_row.phase='map_vote' then
        perform public.finish_map_vote(phase_row.id);
      else
        perform public.finish_hero_vote(phase_row.id);
      end if;
      finished:=finished+1;
    exception when others then
      insert into public.action_history(session_id,action,payload)
        values(phase_row.id,'auto_finalize_error',jsonb_build_object('error',SQLERRM));
    end;
  end loop;
  return finished;
end $$;

revoke all on function public.process_expired_phases() from public,anon,authenticated;
select cron.schedule('ow-mix-finalize-expired','5 seconds','select public.process_expired_phases()');
