import {useCallback,useEffect,useMemo,useState} from 'react';
import {supabase} from './client';
import './competitive.css';

type Side='blue'|'red';
type Player={id:string;nickname:string;side:Side;assigned_role?:string|null;last_seen?:string|null};
type MapItem={id:string;name_ru:string;name_en:string;mode:string;image_url:string|null;voting_mode_group:string|null};
type HeroItem={id:string;name_ru:string;name_en:string;role:string;image_url:string|null};
type Draft={session_id:string;match_number:number;phase:string;phase_version:number;deadline:string|null;paused_remaining:number|null;state:Record<string,unknown>;settings:Record<string,unknown>};
type Ballot={picks:string[];ready:boolean};
type AlliedBallot={playerId:string;nickname:string;picks:string[];ready:boolean};
type Preferred={playerId:string;nickname:string;heroId:string|null;ready:boolean};
type Snapshot={draft:Draft;mapVotes:Record<string,number>;alliedBallots:AlliedBallot[];alliedPreferred:Preferred[];readyCount:number;ownBallot:Ballot|null};
type Ban={slot:number;side:Side;heroId:string|null;effectiveScore?:number};

const labels:Record<string,string>={Waiting:'Ожидание',MapVoting:'Голосование за карту',MapResolving:'Определение карты',MapResult:'Карта выбрана',PreferredHeroSelection:'Предпочитаемый герой',HeroBanVoting:'Голосование за баны',HeroBanResolving:'Определение банов',HeroBanResult:'Герои забанены',DraftCompleted:'Конфигурация матча',Cancelled:'Драфт отменён'};
const roleLabels:Record<string,string>={Tank:'Танк',Damage:'Урон',Support:'Поддержка'};
const modeLabels:Record<string,string>={control:'Контроль',escort:'Сопровождение',hybrid:'Гибрид',push:'Натиск',flashpoint:'Точка возгорания',clash:'Столкновение',assault:'Штурм'};
const asset=(url:string|null|undefined)=>url?import.meta.env.BASE_URL+url.replace(/^\//,''):'';

export default function Competitive({sid,pid,sessionName,players,me}:{sid:string;pid:string;sessionName:string;players:Player[];me:Player}){
 const [snapshot,setSnapshot]=useState<Snapshot|null>(null);
 const [maps,setMaps]=useState<MapItem[]>([]),[heroes,setHeroes]=useState<HeroItem[]>([]);
 const [picks,setPicks]=useState<string[]>([]),[preferred,setPreferred]=useState<string|null>(null);
 const [left,setLeft]=useState(0),[busy,setBusy]=useState(false),[message,setMessage]=useState('');
 const [animationNow,setAnimationNow]=useState(Date.now());
 const [rosterRole,setRosterRole]=useState('Tank'),[roster,setRoster]=useState<Record<string,string[]>>({});
 const load=useCallback(async()=>{
  if(!supabase)return;
  const [sr,mr,hr,rr]=await Promise.all([
   supabase.rpc('competitive_snapshot',{p_session:sid}),
   supabase.from('map_catalog').select('id,name_ru,name_en,mode,image_url,voting_mode_group').eq('competitive_eligible',true),
   supabase.from('hero_catalog').select('id,name_ru,name_en,role,image_url').eq('competitive_eligible',true),
   supabase.from('player_hero_roster').select('role,heroes').eq('player_id',pid)
  ]);
  if(sr.error){setMessage(sr.error.message);return;}
  if(!sr.data)return;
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
 const revealName=revealDone?selectedMap?.name_ru:revealOption==='random'?'Случайная карта':maps.find(x=>x.id===revealOption)?.name_ru;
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
  setBusy(false);if(error)setMessage(error.message);else{setPicks(next);await load();}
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
  setBusy(false);if(error)setMessage(error.message);else{setPreferred(id);await load();}
 };
 const saveRoster=async(role:string,id:string)=>{
  if(!supabase)return;
  const previous=roster[role]||[];
  const next=previous.includes(id)?previous.filter(x=>x!==id):[...previous,id].slice(-3);
  const {error}=await supabase.rpc('set_player_hero_roster',{p_player:pid,p_role:role,p_heroes:next});
  if(error)setMessage(error.message);else setRoster({...roster,[role]:next});
 };
 const hero=(id:string|null)=>heroes.find(x=>x.id===id);
 const online=(player:Player)=>!!player.last_seen&&Date.now()-Date.parse(player.last_seen)<35000;
 const renderMap=(id:string,clickable:boolean)=>{
  const item=maps.find(x=>x.id===id),votes=snapshot?.mapVotes[id]||0;
  return <button key={id} type="button" className={'draft-map-card '+(picks[0]===id&&clickable?'selected':'')} disabled={!clickable||myReady||left===0||busy} onClick={()=>chooseMap(id)}>
   {id==='random'?<div className="draft-map-image random-image">?</div>:<img className="draft-map-image" src={asset(item?.image_url)} alt=""/>}
   <span className="draft-map-body"><strong>{id==='random'?'Случайная карта':item?.name_ru||id}</strong><small>{id==='random'?'Карта вне трёх вариантов':modeLabels[item?.mode||'']||item?.mode}</small>
   <span className="draft-map-count">{votes} голосов · {total?Math.round(votes/total*100):0}%</span></span>
  </button>;
 };
 const renderHeroGrid=(onPick:(id:string)=>void,active:string[],disabled:boolean,onlyRole?:string)=>
  <div className="draft-hero-roles">{(['Tank','Damage','Support'] as const).filter(role=>!onlyRole||role===onlyRole).map(role=><section key={role}><h3>{roleLabels[role]}</h3><div className="draft-hero-grid">{heroes.filter(h=>h.role===role&&!disabledHeroes.includes(h.id)).map(h=><button type="button" key={h.id} className={'draft-hero-card '+(active.includes(h.id)?'selected':'')} disabled={disabled} onClick={()=>onPick(h.id)} title={h.name_ru}>
   <img src={asset(h.image_url)} alt=""/><span>{h.name_ru}</span>{scores[h.id]!==undefined&&d?.phase==='HeroBanVoting'&&<b>{scores[h.id]>0?'+':''}{scores[h.id]}</b>}
  </button>)}</div></section>)}</div>;
 if(!d)return <div className="draft-loading">Загрузка драфта…</div>;
 const standard=(state.heroBans as Ban[]|undefined)||[];
 const lobby=state.lobbyBan as {heroId:string}|null|undefined;
 return <main className="competitive">
  <header className="draft-header"><div className="draft-brand">OW <b>MIX MANAGER</b></div><div>{sessionName} <small>МАТЧ #{d.match_number}</small></div><div className={'draft-self '+me.side}>{me.nickname} · {me.side==='blue'?'СИНИЕ':'КРАСНЫЕ'}</div></header>
  <details className="draft-mobile-roster"><summary>Состав моей команды</summary>{players.filter(p=>p.side===me.side).map(p=><div key={p.id}><i className={online(p)?'online':'offline'}/>{p.nickname} · {roleLabels[p.assigned_role||'']||'роль не назначена'}</div>)}</details>
  <div className="draft-shell"><aside className="draft-roster blue"><h2>СИНЯЯ КОМАНДА</h2>{players.filter(p=>p.side==='blue').map(p=><div key={p.id}><i className={online(p)?'online':'offline'}/>{p.nickname}<small>{roleLabels[p.assigned_role||'']||''}</small></div>)}</aside>
  <section className="draft-stage"><div className="draft-kicker">СОРЕВНОВАТЕЛЬНЫЙ ДРАФТ · {labels[d.phase]||d.phase}</div><h1>{labels[d.phase]||d.phase}</h1>
  {d.deadline||d.paused_remaining!==null?<div className={'draft-timer '+(left<=5?'urgent':'')}>{String(Math.floor(left/60)).padStart(2,'0')}:{String(left%60).padStart(2,'0')}</div>:null}
  {selectedMap&&d.phase!=='MapVoting'&&(d.phase!=='MapResult'||revealDone)&&<div className="draft-selected-map"><img src={asset(selectedMap.image_url)} alt=""/><div><small>ВЫБРАННАЯ КАРТА</small><strong>{selectedMap.name_ru}</strong><span>{modeLabels[selectedMap.mode]||selectedMap.mode}</span></div></div>}
  {d.phase==='Waiting'&&<p>Ожидание запуска драфта администратором.</p>}
  {d.phase==='MapVoting'&&<><p>Выберите карту или пропустите голосование. Голос можно изменить до готовности.</p><div className="draft-map-grid">{mapOptions.map(id=>renderMap(id,true))}</div><div className="draft-actions"><button className="draft-primary" disabled={myReady||busy} onClick={()=>void submit(picks,true)}>Готово</button><button disabled={myReady||busy} onClick={()=>void submit([],true)}>Пропустить</button><span>Готовы: {snapshot?.readyCount}/{players.length}</span></div></>}
  {d.phase==='MapResult'&&<div className={'draft-reveal '+(state.mapMethod==='landslide'?'landslide':'roulette')}><div className="draft-reveal-tag">{state.mapMethod==='landslide'?'УБЕДИТЕЛЬНАЯ ПОБЕДА':'ВЗВЕШЕННЫЙ ВЫБОР'}</div><h2>{revealName}</h2><p>{revealDone?modeLabels[selectedMap?.mode||'']||selectedMap?.mode:'Определяем карту…'}</p><div className="draft-result-bars">{((state.mapCounts as {id:string;votes:number}[])||[]).map(x=><div key={x.id}><span>{x.id==='random'?'Случайная карта':maps.find(m=>m.id===x.id)?.name_ru}</span><b>{x.votes}</b></div>)}</div></div>}
  {d.phase==='PreferredHeroSelection'&&<><p>Предпочитаемый герой снижает его бановый счёт вашей команды на {Number(d.settings.preferredPenalty??5)}. Выбор необязателен.</p>
   <div className="draft-allies">{teamPreferred.map(x=><span key={x.playerId}>{x.nickname}: {hero(x.heroId)?.name_ru||'не выбран'}</span>)}</div>
   {renderHeroGrid(id=>void submitPreferred(preferred===id?null:id),preferred?[preferred]:[],preferredReady||busy||left===0,me.assigned_role||undefined)}
   <div className="draft-actions"><button className="draft-primary" disabled={preferredReady||busy} onClick={()=>void submitPreferred(preferred,true)}>Готово</button></div></>}
  {d.phase==='HeroBanVoting'&&<><p>Выберите до трёх разных героев. Приоритеты дают 7, 5 и 3 очка. Видны только голоса вашей команды.</p>
   <div className="draft-slots">{[0,1,2].map(i=><div key={i} className="draft-slot"><small>ПРИОРИТЕТ {i+1} · +{[7,5,3][i]}</small><strong>{hero(picks[i])?.name_ru||'Выберите героя'}</strong><div><button disabled={myReady||busy||i===0||!picks[i]} onClick={()=>moveHero(i,i-1)} title="Повысить приоритет">↑</button><button disabled={myReady||busy||i>=picks.length-1||!picks[i]} onClick={()=>moveHero(i,i+1)} title="Понизить приоритет">↓</button><button disabled={myReady||busy||!picks[i]} onClick={()=>void submit(picks.filter((_,j)=>j!==i))} title="Убрать">×</button></div></div>)}</div>
   <div className="draft-allies">{teamBallots.map(x=><span key={x.playerId}>{x.nickname}: {x.picks.map(id=>hero(id)?.name_ru||id).join(', ')||'воздержался'}</span>)}</div>
   {renderHeroGrid(chooseHero,picks,myReady||busy||left===0)}
   <div className="draft-actions"><button className="draft-primary" disabled={myReady||busy} onClick={()=>void submit(picks,true)}>Готово</button><button disabled={myReady||busy} onClick={()=>void submit([],false)}>Сбросить</button><button disabled={myReady||busy} onClick={()=>void submit([],true)}>Воздержаться</button><span>Готовы: {snapshot?.readyCount}/{players.length}</span></div></>}
  {d.phase==='HeroBanResult'&&<div className="draft-bans"><h2>ПОРЯДОК БАНОВ</h2><div className="draft-ban-grid">{standard.map(x=><div key={x.slot} className={x.side}><small>#{x.slot} · {x.side==='blue'?'СИНИЕ':'КРАСНЫЕ'}</small>{x.heroId?<><img src={asset(hero(x.heroId)?.image_url)} alt=""/><strong>{hero(x.heroId)?.name_ru}</strong></>:<strong>Нет кандидата</strong>}</div>)}</div><h3>БАН ЛОББИ</h3>{lobby?.heroId?<div className="draft-lobby"><img src={asset(hero(lobby.heroId)?.image_url)} alt=""/><strong>{hero(lobby.heroId)?.name_ru}</strong></div>:<p>Нет дополнительного бана</p>}</div>}
  {d.phase==='DraftCompleted'&&<div className="draft-final"><h2>МАТЧ ГОТОВ</h2><div className="draft-ban-grid">{standard.map(x=><div key={x.slot} className={x.side}>#{x.slot} · {x.heroId?hero(x.heroId)?.name_ru:'—'}</div>)}</div>{lobby?.heroId&&<p>Бан лобби: {hero(lobby.heroId)?.name_ru}</p>}<div className="draft-final-rosters"><section><h3>СИНИЕ</h3>{players.filter(p=>p.side==='blue').map(p=><div key={p.id}>{p.nickname} · {roleLabels[p.assigned_role||'']||'роль не назначена'}</div>)}</section><section><h3>КРАСНЫЕ</h3>{players.filter(p=>p.side==='red').map(p=><div key={p.id}>{p.nickname} · {roleLabels[p.assigned_role||'']||'роль не назначена'}</div>)}</section></div><p>Ожидание администратора</p></div>}
  {d.phase==='Cancelled'&&<p>Администратор отменил драфт.</p>}
  {message&&<p className="draft-error" role="alert">{message}</p>}
  </section><aside className="draft-roster red"><h2>КРАСНАЯ КОМАНДА</h2>{players.filter(p=>p.side==='red').map(p=><div key={p.id}><i className={online(p)?'online':'offline'}/>{p.nickname}<small>{roleLabels[p.assigned_role||'']||''}</small></div>)}</aside></div>
  <details className="draft-profile"><summary>Мой набор предпочитаемых героев</summary><div className="draft-role-tabs">{(['Tank','Damage','Support'] as const).map(role=><button key={role} className={rosterRole===role?'active':''} onClick={()=>setRosterRole(role)}>{roleLabels[role]}</button>)}</div><p>Выберите до трёх героев. Первый будет предложен в драфте.</p>{renderHeroGrid(id=>void saveRoster(rosterRole,id),roster[rosterRole]||[],false,rosterRole)}</details>
 </main>;
}
