import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';

serve(async request => {
  if (request.headers.get('x-cron-secret') !== Deno.env.get('CRON_SECRET')) return new Response('unauthorized', { status: 401 });
  const db = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const { data: sessions, error } = await db.from('sessions').select('id').eq('active', true).eq('phase', 'map_vote')
    .eq('timer_paused', false).lt('timer_deadline', new Date().toISOString());
  if (error) return Response.json({ error: error.message }, { status: 500 });
  const results = await Promise.all((sessions || []).map(s => db.rpc('finish_map_vote', { p_session: s.id })));
  return Response.json({ finalized: results.filter(r => !r.error).length, errors: results.filter(r => r.error).map(r => r.error?.message) });
});
