import {useCallback,useEffect,useRef,useState} from 'react';
import {Route,Routes,useParams} from 'react-router-dom';
import {supabase} from './client';
import Competitive from './Competitive';
import {displayError} from './errors';

type Session={id:string;code:string;name:string;phase:string;phase_state:Record<string,unknown>;timer_deadline:string|null;timer_remaining:number|null;timer_paused:boolean;match_number:number;active:boolean};
type Player={id:string;nickname:string;side:'blue'|'red';approved:boolean;removed_at:string|null;assigned_role?:string|null;last_seen?:string|null};
type Match={map_id:string|null;map_mode:string|null;blue_bans:string[];red_bans:string[];global_bans:string[]};
type Item={id:string;name_en:string;mode?:string;role?:string;image_url?:string|null;votes?:number};
const phases:Record<string,string>={waiting:'Waiting for Admin',map_vote:'Map Voting',hero_blind:'Hero Bans',complete:'Voting Complete',ended:'Session Ended'};

function Join(){
  const {code,token}=useParams();
  const [name,setName]=useState(''),[error,setError]=useState(''),[busy,setBusy]=useState(false),[pending,setPending]=useState(false);
  useEffect(()=>{
    if(!pending||!supabase)return;
    const timer=setInterval(async()=>{
      const {data}=await supabase!.rpc('join_session',{p_code:code,p_token:token,p_nickname:name.trim()});
      if(data?.[0]?.approved)location.hash='#/play/'+code;
    },5000);
    return()=>clearInterval(timer);
  },[pending,code,token,name]);
  const join=async(e:React.FormEvent)=>{
    e.preventDefault();if(!supabase)return setError('Site is not configured yet.');
    setBusy(true);setError('');
    try{
      const {data:existing}=await supabase.auth.getSession();
      if(!existing.session){const {error}=await supabase.auth.signInAnonymously();if(error)throw error;}
      const {data,error:joinError}=await supabase.rpc('join_session',{p_code:code,p_token:token,p_nickname:name.trim()});
      if(joinError)throw joinError;
      const participant=data?.[0];if(!participant)throw new Error('Could not join the session.');
      localStorage.setItem('ow-player-'+code,participant.player_id);
      localStorage.setItem('ow-session-'+code,participant.session_id);
      if(participant.approved)location.hash='#/play/'+code;else setPending(true);
    }catch(x){setError(displayError(x));}
    finally{setBusy(false);}
  };
  return <main className="join"><header className="brand">OW <b>MIX MANAGER</b></header><form className="join-card" onSubmit={join}><div className="eyebrow">JOIN MATCH</div><h1>{pending?'Waiting for Approval':'Enter Your In-Game Name'}</h1><p>{pending?'An admin must approve your request.':'Your invite link assigns your team.'}</p>{!pending&&<><input value={name} onChange={e=>setName(e.target.value)} maxLength={24} minLength={1} placeholder="For example, Player#1234" required/><button disabled={busy}>{busy?'Connecting…':'Join Match'}</button></>}{error&&<div className="error">{error}</div>}</form></main>;
}

function Play(){
  const {code}=useParams(),sid=localStorage.getItem('ow-session-'+code),pid=localStorage.getItem('ow-player-'+code);
  const [session,setSession]=useState<Session|null>(null),[player,setPlayer]=useState<Player|null>(null),[players,setPlayers]=useState<Player[]>([]),[match,setMatch]=useState<Match|null>(null),[catalog,setCatalog]=useState<Item[]>([]),[selected,setSelected]=useState<string[]>([]),[left,setLeft]=useState(0),[note,setNote]=useState(''),[error,setError]=useState('');
  const [draftMatch,setDraftMatch]=useState<number|null>(null);
  const loadSerial=useRef(0);
  const load=useCallback(async()=>{
    if(!supabase||!sid||!pid)return;
    const serial=++loadSerial.current;
    const [sr,pr,rr,mr,dr]=await Promise.all([
      supabase.from('session_public').select('id,code,name,phase,phase_state,timer_deadline,timer_remaining,timer_paused,match_number,active').eq('id',sid).eq('code',code).maybeSingle(),
      supabase.from('players').select('id,nickname,side,approved,removed_at,assigned_role,last_seen').eq('id',pid).maybeSingle(),
      supabase.from('players').select('id,nickname,side,approved,removed_at,assigned_role,last_seen').eq('session_id',sid).is('removed_at',null),
      supabase.from('matches').select('map_id,map_mode,blue_bans,red_bans,global_bans').eq('session_id',sid).order('number',{ascending:false}).limit(1).maybeSingle(),
      supabase.from('competitive_drafts').select('match_number').eq('session_id',sid).maybeSingle()
    ]);
    if(serial!==loadSerial.current)return;
    if(sr.error||pr.error){setError(displayError(sr.error||pr.error));return;}
    if(!sr.data||!pr.data){setError('Session unavailable or access revoked.');return;}
    const next=sr.data as Session;setSession(next);setPlayer(pr.data as Player);setPlayers((rr.data||[]) as Player[]);setMatch(mr.data as Match|null);setDraftMatch(dr.data?.match_number||null);setError('');
    const {data:vote}=await supabase.from('votes').select('picks').eq('session_id',sid).eq('match_number',next.match_number).eq('phase_key',next.phase).eq('voter_id',pid).maybeSingle();
    if(serial!==loadSerial.current)return;
    setSelected(vote?.picks||[]);
    if(next.phase==='complete'){
      const [maps,heroes]=await Promise.all([supabase.from('map_catalog').select('id,name_en,mode,image_url'),supabase.from('hero_catalog').select('id,name_en,image_url')]);
      setCatalog([...(maps.data||[]),...(heroes.data||[])] as Item[]);
    }
  },[sid,pid,code]);
  useEffect(()=>{
    if(!supabase||!sid||!pid)return;
    void load();
    const channel=supabase.channel('player-'+sid+'-'+pid).on('postgres_changes',{event:'*',schema:'public',table:'session_public',filter:'id=eq.'+sid},()=>void load()).on('postgres_changes',{event:'*',schema:'public',table:'players',filter:'session_id=eq.'+sid},()=>void load()).subscribe();
    const refresh=setInterval(()=>void load(),5000);
    return()=>{clearInterval(refresh);void supabase!.removeChannel(channel);};
  },[sid,pid,load]);
  useEffect(()=>{const tick=()=>setLeft(session?.timer_paused?session.timer_remaining||0:session?.timer_deadline?Math.max(0,Math.ceil((Date.parse(session.timer_deadline)-Date.now())/1000)):0);tick();const id=setInterval(tick,250);return()=>clearInterval(id);},[session]);
  const vote=async(id:string)=>{
    if(!supabase||!session||!sid)return;
    const limit=session.phase==='map_vote'?1:Number(session.phase_state.vote_limit||2);
    const next=session.phase==='map_vote'?[id]:selected.includes(id)?selected.filter(x=>x!==id):[...selected,id];
    if(next.length>limit){setNote('Select at most '+limit+' heroes.');return;}
    const {error:voteError}=await supabase.rpc('submit_vote',{p_session:sid,p_picks:next});
    if(voteError)setNote(displayError(voteError));else{setSelected(next);setNote('Vote saved.');}
  };
  if(!supabase)return <main className="center">Site is not configured.</main>;
  if(!sid||!pid)return <main className="center">Open your team invitation link.</main>;
  if(error)return <main className="center error">{error}</main>;
  if(!session||!player)return <main className="center">Connecting to match…</main>;
  if(player.removed_at||!player.approved)return <main className="center">{player.removed_at?'You were removed from the session.':'Waiting for admin approval…'}</main>;
  if(session.active&&draftMatch===session.match_number)return <Competitive key={sid+'-'+session.match_number} sid={sid} pid={pid} sessionName={session.name} players={players} me={player}/>;
  const pool=(session.phase_state.pool as Item[]|undefined)||[];
  const label=(id:string)=>catalog.find(x=>x.id===id)?.name_en||pool.find(x=>x.id===id)?.name_en||id;
  const mapResult=(session.phase_state.result as Item[]|undefined)||[];
  return <main className="play"><header className="top"><div className="brand">OW <b>MIX DRAFT</b></div><div className="match">{session.name} <span>MATCH #{session.match_number}</span></div><div className="identity"><i className={player.side}/>{player.nickname}</div></header><section className="arena"><aside className="roster blue"><h2>BLUE TEAM</h2>{players.filter(p=>p.side==='blue').map(p=><div key={p.id} className="member">{p.nickname}{p.id===pid&&<small>YOU</small>}</div>)}</aside><article className="stage"><div className="eyebrow">CURRENT PHASE</div><h1>{phases[session.active?session.phase:'ended']||session.phase}</h1>{!session.active?<p>This invitation link is no longer valid.</p>:session.phase==='waiting'?<p>Waiting for the next phase.</p>:session.phase==='complete'?<div className="summary"><div className="summary-map"><div className="eyebrow">SELECTED MAP</div><h2>{match?.map_id?label(match.map_id):'Not selected yet'}</h2><p>{match?.map_mode||''}</p></div><div className="summary-bans"><section><h3>BLUE BANS</h3>{match?.blue_bans?.length?match.blue_bans.map(id=><div key={id} className="ban">🚫 {label(id)}</div>):<p>None yet</p>}</section><section><h3>RED BANS</h3>{match?.red_bans?.length?match.red_bans.map(id=><div key={id} className="ban">🚫 {label(id)}</div>):<p>None yet</p>}</section></div>{mapResult.length>0&&<div className="vote-results">{mapResult.map(x=><div key={x.id}>{label(x.id)} <strong>{x.votes} votes</strong></div>)}</div>}</div>:<><div className={'timer '+(left<=5?'urgent':'')}>{String(Math.floor(left/60)).padStart(2,'0')}:{String(left%60).padStart(2,'0')}</div><p>{session.timer_paused?'Voting paused':selected.length?'Your vote is saved · '+selected.length+' selected':'Choose an option'}</p><div className={'options '+(session.phase==='map_vote'?'maps':'heroes')}>{pool.map(x=><button key={x.id} disabled={session.timer_paused} className={selected.includes(x.id)?'option chosen':'option'} onClick={()=>void vote(x.id)}><b>{x.name_en}</b><small>{x.mode||x.role||''}</small></button>)}</div><p className="note" role="status">{note}</p></>}</article><aside className="roster red"><h2>RED TEAM</h2>{players.filter(p=>p.side==='red').map(p=><div key={p.id} className="member">{p.nickname}{p.id===pid&&<small>YOU</small>}</div>)}</aside></section></main>;
}

export default function App(){return <Routes><Route path="/join/:code/:token" element={<Join/>}/><Route path="/play/:code" element={<Play/>}/><Route path="*" element={<main className="center">OW Mix Manager — open your team invitation link.</main>}/></Routes>}
