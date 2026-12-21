import {useCallback,useEffect,useMemo,useRef,useState} from 'react';
import {supabase} from './client';
import {displayError} from './errors';
import './competitive.css';

type Side='blue'|'red';
type Player={id:string;nickname:string;side:Side;assigned_role?:string|null;last_seen?:string|null};
type MapItem={id:string;name_en:string;mode:string;image_url:string|null;voting_mode_group:string|null};
type HeroItem={id:string;name_en:string;role:string;image_url:string|null};
type Draft={session_id:string;match_number:number;phase:string;phase_version:number;deadline:string|null;paused_remaining:number|null;state:Record<string,unknown>;settings:Record<string,unknown>};
type Ballot={picks:string[];ready:boolean};
type AlliedBallot={playerId:string;nickname:string;picks:string[];ready:boolean};
type Preferred={playerId:string;nickname:string;heroId:string|null;ready:boolean};
type Snapshot={draft:Draft;mapVotes:Record<string,number>;alliedBallots:AlliedBallot[];alliedPreferred:Preferred[];readyCount:number;ownBallot:Ballot|null};
type Ban={slot:number;side:Side;heroId:string|null;effectiveScore?:number};

const labels:Record<string,string>={Waiting:'Waiting',MapVoting:'Map Voting',MapResolving:'Resolving Map',MapResult:'Map Selected',PreferredHeroSelection:'Preferred Hero',HeroBanVoting:'Hero Ban Voting',HeroBanResolving:'Resolving Bans',HeroBanResult:'Heroes Banned',DraftCompleted:'Match Configuration',Cancelled:'Draft Cancelled'};
const roleLabels:Record<string,string>={Tank:'Tank',Damage:'Damage',Support:'Support'};
const modeLabels:Record<string,string>={control:'Control',escort:'Escort',hybrid:'Hybrid',push:'Push',flashpoint:'Flashpoint',clash:'Clash',assault:'Assault'};
const asset=(url:string|null|undefined)=>url?import.meta.env.BASE_URL+url.replace(/^\//,''):'';

export default function Competitive({sid,pid,sessionName,players,me}:{sid:string;pid:string;sessionName:string;players:Player[];me:Player}){
 const [snapshot,setSnapshot]=useState<Snapshot|null>(null);
 const [maps,setMaps]=useState<MapItem[]>([]),[heroes,setHeroes]=useState<HeroItem[]>([]);
 const [picks,setPicks]=useState<string[]>([]),[preferred,setPreferred]=useState<string|null>(null);
 const [left,setLeft]=useState(0),[busy,setBusy]=useState(false),[message,setMessage]=useState('');
 const [animationNow,setAnimationNow]=useState(Date.now());
 const [rosterRole,setRosterRole]=useState('Tank'),[roster,setRoster]=useState<Record<string,string[]>>({});
 const loadSerial=useRef(0);
 const load=useCallback(async()=>{
  if(!supabase)return;
  const serial=++loadSerial.current;
  const [sr,mr,hr,rr]=await Promise.all([
   supabase.rpc('competitive_snapshot',{p_session:sid}),
   supabase.from('map_catalog').select('id,name_en,mode,image_url,voting_mode_group').eq('competitive_eligible',true),
   supabase.from('hero_catalog').select('id,name_en,role,image_url').eq('competitive_eligible',true),
   supabase.from('player_hero_roster').select('role,heroes').eq('player_id',pid)
  ]);
  if(serial!==loadSerial.current)return;
  if(sr.error){setMessage(displayError(sr.error));return;}
  if(!sr.data){setSnapshot(null);setPicks([]);setPreferred(null);return;}
  const data=sr.data as Snapshot;setSnapshot(data);setPicks(data.ownBallot?.picks||[]);
  setPreferred(data.alliedPreferred.find(x=>x.playerId===pid)?.heroId||null);
  setMaps((mr.data||[]) as MapItem[]);setHeroes((hr.data||[]) as HeroItem[]);
  const next:Record<string,string[]>={};for(const row of rr.data||[])next[row.role]=row.heroes;
  setRoster(next);
 },[sid,pid]);
 useEffect(()=>{
  if(!supabase)return;
  void load();
  void supabase.rpc('touch_competitive_player',{p_session:sid});
  const channel=supabase.channel('competitive-'+sid+'-'+pid).on('postgres_changes',{event:'*',schema:'public',table:'competitive_drafts',filter:'session_id=eq.'+sid},()=>void load()).subscribe();
  const poll=setInterval(()=>void load(),3000);
  const heartbeat=setInterval(()=>void supabase!.rpc('touch_competitive_player',{p_session:sid}),15000);
  return()=>{clearInterval(poll);clearInterval(heartbeat);void supabase!.removeChannel(channel);};
 },[sid,pid,load]);
 useEffect(()=>{
  const tick=()=>setLeft(snapshot?.draft.deadline?Math.max(0,Math.ceil((Date.parse(snapshot.draft.deadline)-Date.now())/1000)):snapshot?.draft.paused_remaining||0);
  tick();const timer=setInterval(tick,250);return()=>clearInterval(timer);
 },[snapshot]);
 useEffect(()=>{
  if(left<1||left>5||!['MapVoting','PreferredHeroSelection','HeroBanVoting'].includes(snapshot?.draft.phase||''))return;
  try{
   const context=new AudioContext(),oscillator=context.createOscillator(),gain=context.createGain();
   oscillator.type='sine';oscillator.frequency.value=left===1?950:650;gain.gain.value=0.035;
   oscillator.connect(gain);gain.connect(context.destination);oscillator.start();oscillator.stop(context.currentTime+0.12);
   oscillator.onended=()=>void context.close();
  }catch{/* Audio requires a prior browser gesture on some devices. */}
 },[left,snapshot?.draft.phase]);
 useEffect(()=>{
  if(snapshot?.draft.phase!=='MapResult')return;
  const timer=setInterval(()=>setAnimationNow(Date.now()),100);
  return()=>clearInterval(timer);
 },[snapshot?.draft.phase]);
 const d=snapshot?.draft, state:Record<string,unknown>=d?.state||{};
 const disabledHeroes=Array.isArray(d?.settings.disabledHeroes)?d!.settings.disabledHeroes as string[]:[];
 const selectedMap=maps.find(x=>x.id===state.mapWinner);
 const total=Object.values(snapshot?.mapVotes||{}).reduce((a,b)=>a+b,0);
 const candidateIds=(state.candidates as string[]|undefined)||[];
 const mapOptions=[...candidateIds,...(state.randomEnabled?['random']:[])];
 const revealElapsed=state.mapResolvedAt?Math.max(0,animationNow-Date.parse(String(state.mapResolvedAt))):3000;
 const revealDone=state.mapMethod==='landslide'||revealElapsed>=2400;
 const revealOption=revealDone?String(state.mapOption||''):mapOptions[Math.floor(revealElapsed/120)%Math.max(1,mapOptions.length)];
 const revealName=revealDone?selectedMap?.name_en:revealOption==='random'?'Random Map':maps.find(x=>x.id===revealOption)?.name_en;
 const myReady=!!snapshot?.ownBallot?.ready;
 const preferredReady=!!snapshot?.alliedPreferred.find(x=>x.playerId===pid)?.ready;
 const teamBallots=snapshot?.alliedBallots||[];
 const teamPreferred=snapshot?.alliedPreferred||[];
 const scores=useMemo(()=>{
  const out:Record<string,number>={};
  for(const b of teamBallots)b.picks.forEach((id,i)=>out[id]=(out[id]||0)+[7,5,3][i]);
  for(const p of teamPreferred)if(p.heroId)out[p.heroId]=(out[p.heroId]||0)-Number(d?.settings.preferredPenalty||5);
  return out;
 },[teamBallots,teamPreferred,d?.settings.preferredPenalty]);
 const submit=async(next:string[],ready=false)=>{
  if(!supabase||busy)return;setBusy(true);setMessage('');
  const {error}=await supabase.rpc('submit_competitive_ballot',{p_session:sid,p_picks:next,p_ready:ready});
  setBusy(false);if(error)setMessage(displayError(error));else{setPicks(next);await load();}
 };
 const chooseMap=(id:string)=>{if(!myReady)void submit([id]);};
 const chooseHero=(id:string)=>{
  if(myReady)return;
  const next=picks.includes(id)?picks.filter(x=>x!==id):picks.length<3?[...picks,id]:[...picks.slice(0,2),id];
  void submit(next);
 };
 const moveHero=(from:number,to:number)=>{
  if(myReady||to<0||to>=picks.length)return;
  const next=[...picks];[next[from],next[to]]=[next[to],next[from]];void submit(next);
 };
 const submitPreferred=async(id:string|null,ready=false)=>{
  if(!supabase||busy)return;setBusy(true);setMessage('');
  const {error}=await supabase.rpc('set_competitive_preferred',{p_session:sid,p_hero:id,p_ready:ready});
  setBusy(false);if(error)setMessage(displayError(error));else{setPreferred(id);await load();}
 };
 const saveRoster=async(role:string,id:string)=>{
  if(!supabase)return;
  const previous=roster[role]||[];
  const next=previous.includes(id)?previous.filter(x=>x!==id):[...previous,id].slice(-3);
  const {error}=await supabase.rpc('set_player_hero_roster',{p_player:pid,p_role:role,p_heroes:next});
  if(error)setMessage(displayError(error));else setRoster({...roster,[role]:next});
 };
 const hero=(id:string|null)=>heroes.find(x=>x.id===id);
 const online=(player:Player)=>!!player.last_seen&&Date.now()-Date.parse(player.last_seen)<35000;
 const renderMap=(id:string,clickable:boolean)=>{
  const item=maps.find(x=>x.id===id),votes=snapshot?.mapVotes[id]||0;
  return <button key={id} type="button" className={'draft-map-card '+(picks[0]===id&&clickable?'selected':'')} disabled={!clickable||myReady||busy} onClick={()=>chooseMap(id)}>
   {id==='random'?<div className="draft-map-image random-image">?</div>:<img className="draft-map-image" src={asset(item?.image_url)} alt=""/>}
   <span className="draft-map-body"><strong>{id==='random'?'Random Map':item?.name_en||id}</strong><small>{id==='random'?'A map outside the three choices':modeLabels[item?.mode||'']||item?.mode}</small>
   <span className="draft-map-count">{votes} votes · {total?Math.round(votes/total*100):0}%</span></span>
  </button>;
 };
 const renderHeroGrid=(onPick:(id:string)=>void,active:string[],disabled:boolean,onlyRole?:string)=>
  <div className="draft-hero-roles">{(['Tank','Damage','Support'] as const).filter(role=>!onlyRole||role===onlyRole).map(role=><section key={role}><h3>{roleLabels[role]}</h3><div className="draft-hero-grid">{heroes.filter(h=>h.role===role&&!disabledHeroes.includes(h.id)).map(h=><button type="button" key={h.id} className={'draft-hero-card '+(active.includes(h.id)?'selected':'')} disabled={disabled} onClick={()=>onPick(h.id)} title={h.name_en}>
   <img src={asset(h.image_url)} alt=""/><span>{h.name_en}</span>{scores[h.id]!==undefined&&d?.phase==='HeroBanVoting'&&<b>{scores[h.id]>0?'+':''}{scores[h.id]}</b>}
  </button>)}</div></section>)}</div>;
 if(!d)return <div className="draft-loading">Loading draft…</div>;
 const showBans=d.phase==='HeroBanResult'||d.phase==='DraftCompleted';
 const standard=showBans?(state.heroBans as Ban[]|undefined)||[]:[];
 const lobby=showBans?state.lobbyBan as {heroId:string}|null|undefined:null;
 return <main className="competitive">
  <header className="draft-header"><div className="draft-brand">OW <b>MIX MANAGER</b></div><div>{sessionName} <small>MATCH #{d.match_number}</small></div><div className={'draft-self '+me.side}>{me.nickname} · {me.side==='blue'?'BLUE':'RED'}</div></header>
  <details className="draft-mobile-roster"><summary>My Team Roster</summary>{players.filter(p=>p.side===me.side).map(p=><div key={p.id}><i className={online(p)?'online':'offline'}/>{p.nickname} · {roleLabels[p.assigned_role||'']||'role unassigned'}</div>)}</details>
  <div className="draft-shell"><aside className="draft-roster blue"><h2>BLUE TEAM</h2>{players.filter(p=>p.side==='blue').map(p=><div key={p.id}><i className={online(p)?'online':'offline'}/>{p.nickname}<small>{roleLabels[p.assigned_role||'']||''}</small></div>)}</aside>
  <section className="draft-stage"><div className="draft-kicker">COMPETITIVE DRAFT · {labels[d.phase]||d.phase}</div><h1>{labels[d.phase]||d.phase}</h1>
  {d.deadline||d.paused_remaining!==null?<div className={'draft-timer '+(left<=5?'urgent':'')}>{String(Math.floor(left/60)).padStart(2,'0')}:{String(left%60).padStart(2,'0')}</div>:null}
  {selectedMap&&d.phase!=='MapVoting'&&(d.phase!=='MapResult'||revealDone)&&<div className="draft-selected-map"><img src={asset(selectedMap.image_url)} alt=""/><div><small>SELECTED MAP</small><strong>{selectedMap.name_en}</strong><span>{modeLabels[selectedMap.mode]||selectedMap.mode}</span></div></div>}
  {d.phase==='Waiting'&&<p>Waiting for the admin to start the draft.</p>}
  {d.phase==='MapVoting'&&<><p>Choose a map or pass. You can change your vote until you are ready.</p><div className="draft-map-grid">{mapOptions.map(id=>renderMap(id,true))}</div><div className="draft-actions"><button className="draft-primary" disabled={myReady||busy} onClick={()=>void submit(picks,true)}>Ready</button><button disabled={myReady||busy} onClick={()=>void submit([],true)}>Pass</button><span>Ready: {snapshot?.readyCount}/{players.length}</span></div></>}
  {d.phase==='MapResult'&&<div className={'draft-reveal '+(state.mapMethod==='landslide'?'landslide':'roulette')}><div className="draft-reveal-tag">{state.mapMethod==='landslide'?'LANDSLIDE':'WEIGHTED DRAW'}</div><h2>{revealName}</h2><p>{revealDone?modeLabels[selectedMap?.mode||'']||selectedMap?.mode:'Resolving map…'}</p><div className="draft-result-bars">{((state.mapCounts as {id:string;votes:number}[])||[]).map(x=><div key={x.id}><span>{x.id==='random'?'Random Map':maps.find(m=>m.id===x.id)?.name_en}</span><b>{x.votes}</b></div>)}</div></div>}
  {d.phase==='PreferredHeroSelection'&&<><p>A preferred hero reduces your team ban score for that hero by {Number(d.settings.preferredPenalty??5)}. Selection is optional.</p>
   <div className="draft-allies">{teamPreferred.map(x=><span key={x.playerId}>{x.nickname}: {hero(x.heroId)?.name_en||'not selected'}</span>)}</div>
   {renderHeroGrid(id=>void submitPreferred(preferred===id?null:id),preferred?[preferred]:[],preferredReady||busy,me.assigned_role||undefined)}
   <div className="draft-actions"><button className="draft-primary" disabled={preferredReady||busy} onClick={()=>void submitPreferred(preferred,true)}>Ready</button></div></>}
  {d.phase==='HeroBanVoting'&&<><p>Choose up to three distinct heroes. Priorities give 7, 5 and 3 points. Only allied votes are visible.</p>
   <div className="draft-slots">{[0,1,2].map(i=><div key={i} className="draft-slot"><small>PRIORITY {i+1} · +{[7,5,3][i]}</small><strong>{hero(picks[i])?.name_en||'Choose a hero'}</strong><div><button disabled={myReady||busy||i===0||!picks[i]} onClick={()=>moveHero(i,i-1)} title="Move up">↑</button><button disabled={myReady||busy||i>=picks.length-1||!picks[i]} onClick={()=>moveHero(i,i+1)} title="Move down">↓</button><button disabled={myReady||busy||!picks[i]} onClick={()=>void submit(picks.filter((_,j)=>j!==i))} title="Remove">×</button></div></div>)}</div>
   <div className="draft-allies">{teamBallots.map(x=><span key={x.playerId}>{x.nickname}: {x.picks.map(id=>hero(id)?.name_en||id).join(', ')||'abstained'}</span>)}</div>
   {renderHeroGrid(chooseHero,picks,myReady||busy)}
   <div className="draft-actions"><button className="draft-primary" disabled={myReady||busy} onClick={()=>void submit(picks,true)}>Ready</button><button disabled={myReady||busy} onClick={()=>void submit([],false)}>Reset</button><button disabled={myReady||busy} onClick={()=>void submit([],true)}>Abstain</button><span>Ready: {snapshot?.readyCount}/{players.length}</span></div></>}
  {d.phase==='HeroBanResult'&&<div className="draft-bans"><h2>BAN ORDER</h2><div className="draft-ban-grid">{standard.map(x=><div key={x.slot} className={x.side}><small>#{x.slot} · {x.side==='blue'?'BLUE':'RED'}</small>{x.heroId?<><img src={asset(hero(x.heroId)?.image_url)} alt=""/><strong>{hero(x.heroId)?.name_en}</strong></>:<strong>No candidate</strong>}</div>)}</div><h3>LOBBY BAN</h3>{lobby?.heroId?<div className="draft-lobby"><img src={asset(hero(lobby.heroId)?.image_url)} alt=""/><strong>{hero(lobby.heroId)?.name_en}</strong></div>:<p>No additional ban</p>}</div>}
  {d.phase==='DraftCompleted'&&<div className="draft-final"><h2>MATCH READY</h2><div className="draft-ban-grid">{standard.map(x=><div key={x.slot} className={x.side}>#{x.slot} · {x.heroId?hero(x.heroId)?.name_en:'—'}</div>)}</div>{lobby?.heroId&&<p>Lobby Ban: {hero(lobby.heroId)?.name_en}</p>}<div className="draft-final-rosters"><section><h3>BLUE</h3>{players.filter(p=>p.side==='blue').map(p=><div key={p.id}>{p.nickname} · {roleLabels[p.assigned_role||'']||'role unassigned'}</div>)}</section><section><h3>RED</h3>{players.filter(p=>p.side==='red').map(p=><div key={p.id}>{p.nickname} · {roleLabels[p.assigned_role||'']||'role unassigned'}</div>)}</section></div><p>Waiting for Admin</p></div>}
  {d.phase==='Cancelled'&&<p>The admin cancelled the draft.</p>}
  {message&&<p className="draft-error" role="alert">{message}</p>}
  </section><aside className="draft-roster red"><h2>RED TEAM</h2>{players.filter(p=>p.side==='red').map(p=><div key={p.id}><i className={online(p)?'online':'offline'}/>{p.nickname}<small>{roleLabels[p.assigned_role||'']||''}</small></div>)}</aside></div>
  <details className="draft-profile"><summary>My Preferred Hero Roster</summary><div className="draft-role-tabs">{(['Tank','Damage','Support'] as const).map(role=><button key={role} className={rosterRole===role?'active':''} onClick={()=>setRosterRole(role)}>{roleLabels[role]}</button>)}</div><p>Choose up to three heroes. The first is suggested in the draft.</p>{renderHeroGrid(id=>void saveRoster(rosterRole,id),roster[rosterRole]||[],false,rosterRole)}</details>
 </main>;
}
