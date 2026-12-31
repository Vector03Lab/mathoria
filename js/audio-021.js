// Device-local preferences. Sound is opt-in, and never plays in scored work.
export const AUDIO_KEY='mathoria.audio.v1';
export const DEFAULT_PREFS=Object.freeze({enabled:false,music:true,effects:true,musicVolume:.25,effectsVolume:.55});
export function normalizePrefs(raw={}){
 const result={...DEFAULT_PREFS};
 for(const k of ['enabled','music','effects'])if(typeof raw?.[k]==='boolean')result[k]=raw[k];
 for(const k of ['musicVolume','effectsVolume'])if(Number.isFinite(raw?.[k]))result[k]=Math.min(1,Math.max(0,raw[k]));
 return result;
}
export function trackForScene(scene,winter=false){
 return scene==='menu'?(winter?'winter':'menu'):['room','study','arcade'].includes(scene)?scene:null;
}
const defaultContext=()=>{const C=globalThis.AudioContext||globalThis.webkitAudioContext;return C?new C():null;};
const defaultURL=track=>new URL('../assets/audio/'+track+'.mp3',import.meta.url).href;
export function createAudioEngine({makeContext=defaultContext,fetcher=(url)=>fetch(url),storage,trackURL=defaultURL,onChange=()=>{}}={}){
 let prefs={...DEFAULT_PREFS};try{prefs=normalizePrefs(JSON.parse(storage?.getItem(AUDIO_KEY)||'null'));}catch{}
 let scene='silent',winter=false,visible=true,ctx=null,musicBus=null,fxBus=null,current=null,pending=null,mEpoch=0,fEpoch=0,effect=null,effectTier=0,resuming=null;
 const cache=new Map();
 const snapshot=()=>({...prefs});
 function updateMix(){
  if(!ctx)return;
  musicBus.gain.value=prefs.musicVolume*(effect?.node?.buffer?.duration?0.32:1);
  fxBus.gain.value=prefs.effectsVolume;
 }
 function stopNode(node){if(!node)return;node.onended=null;try{node.stop();}catch{}try{node.disconnect();}catch{}}
 const positions=new Map();
 let fading=null;
 const clock=()=>ctx?.currentTime||0;
 function release(source){
  if(!source)return;
  const {node,track,start,offset,until,bus}=source;
  positions.set(track,(offset+Math.max(0,Math.min(clock(),until??Infinity)-start))%node.buffer.duration);
  stopNode(node);try{bus.disconnect();}catch{}
 }
 function stopMusic(){mEpoch++;pending=null;release(fading);fading=null;release(current);current=null;}
 function transition(buffer,track){
  release(fading);fading=null;
  const node=ctx.createBufferSource(),bus=ctx.createGain(),start=clock(),offset=positions.get(track)||0;
  node.buffer=buffer;node.loop=true;node.connect(bus);bus.connect(musicBus);
  const cross=current&&typeof bus.gain.linearRampToValueAtTime==='function';
  if(cross){
   const old=fading=current,g=old.bus.gain;
   const volume=g.value;g.cancelScheduledValues(start);g.setValueAtTime(volume,start);
   old.until=start+1.5;g.linearRampToValueAtTime(0,old.until);
   old.node.onended=()=>{if(fading===old){release(old);fading=null;}};
   old.node.stop(old.until);
   bus.gain.setValueAtTime(0,start);bus.gain.linearRampToValueAtTime(1,start+1.5);
  }else release(current);
  current=null;node.start(0,offset);current={node,bus,start,offset,track};
 }
 function reset(){stopMusic();stopEffect();positions.clear();scene='silent';}
 // Short non-musical interface cues synthesized locally.
 function cue(kind){
  const length=kind==='badge'?.58:.19,rate=ctx.sampleRate;
  const buffer=ctx.createBuffer(1,Math.ceil(rate*length),rate),data=buffer.getChannelData(0);
  for(let i=0;i<data.length;i++){
   const t=i/rate,u=t/length;
   const phase=2*Math.PI*t*(kind==='no'?310-80*u:kind==='yes'?620+210*u:860+290*u);
   data[i]=.36*Math.min(1,t*120)*Math.pow(1-u,2)*(Math.sin(phase)+.32*Math.sin(phase*2.03));
  }
  return buffer;
 }
 function stopEffect(){fEpoch++;stopNode(effect?.node);effect=null;effectTier=0;updateMix();}
 function load(track){
  if(cache.has(track)){const hit=cache.get(track);cache.delete(track);cache.set(track,hit);return hit;}
  const p=Promise.resolve().then(()=>fetcher(trackURL(track))).then(r=>{if(!r.ok)throw Error('Audio unavailable');return r.arrayBuffer();}).then(b=>ctx.decodeAudioData(b)).catch(e=>{cache.delete(track);throw e;});
  cache.set(track,p);
  // Limit decoded music memory on phones; tiny reward clips may remain cached.
  const songs=[...cache.keys()].filter(k=>!k.startsWith('reward-'));
  while(songs.length>2)cache.delete(songs.shift());return p;
 }
 const allowed=()=>visible&&prefs.enabled&&scene!=='silent';
 const wanted=()=>allowed()&&prefs.music&&prefs.musicVolume>0?trackForScene(scene,winter):null;
 async function refresh(){
  const track=wanted();
  if(!track){stopMusic();return false;}
  if(!ctx||ctx.state!=='running')return false;
  if(current?.track===track){if(pending){mEpoch++;pending=null;}return true;}if(pending===track)return true;
  const ticket=++mEpoch;pending=track;
  try{
   const buffer=await load(track);
   if(ticket!==mEpoch||wanted()!==track||ctx.state!=='running')return false;
   transition(buffer,track);return true;
  }catch{if(ticket===mEpoch)stopMusic();return false;}finally{if(ticket===mEpoch)pending=null;}
 }
 function activate(){
  if(!allowed()||(!wanted()&&(!prefs.effects||prefs.effectsVolume===0)))return Promise.resolve(false);
  try{
   if(!ctx){const c=makeContext();if(!c)return Promise.resolve(false);const m=c.createGain(),f=c.createGain();m.connect(c.destination);f.connect(c.destination);ctx=c;musicBus=m;fxBus=f;updateMix();}
   if(ctx.state==='running')return refresh();
   if(resuming)return resuming;
   // resume must be invoked in the user's actual gesture, not after an await.
   resuming=Promise.resolve(ctx.resume()).then(()=>refresh()).catch(()=>false).finally(()=>{resuming=null;});
   return resuming;
  }catch{return Promise.resolve(false);}
 }
 function setPrefs(patch){
  prefs=normalizePrefs({...prefs,...patch});try{storage?.setItem(AUDIO_KEY,JSON.stringify(prefs));}catch{}
  updateMix();if(!prefs.enabled||!prefs.music||prefs.musicVolume===0)stopMusic();if(!prefs.enabled||!prefs.effects||prefs.effectsVolume===0)stopEffect();onChange(snapshot());return refresh();
 }
 function setScene(next,season=false){
  if(scene===next&&winter===season)return refresh();
  const changed=scene!==next;scene=next;winter=season;if(changed)stopEffect();
  return refresh();
 }
 function setVisible(on){
  if(visible===!!on)return Promise.resolve(false);
  visible=!!on;
  if(!visible){stopMusic();stopEffect();return Promise.resolve(false);}
  return ctx?activate():Promise.resolve(false);
 }
 async function playReward(tier){
  const kind=['yes','no','badge'].includes(tier)?tier:null;
  if(kind)tier=kind==='badge'?.9:.5;
  if((!kind&&(!Number.isInteger(tier)||tier<1||tier>5))||!allowed()||!prefs.effects||prefs.effectsVolume===0||ctx?.state!=='running'||effectTier>=tier)return false;
  stopEffect();const ticket=fEpoch;effectTier=tier;
  try{
   const buffer=kind?cue(kind):await load('reward-t'+tier);
   if(ticket!==fEpoch||!allowed()||!prefs.effects||prefs.effectsVolume===0||ctx.state!=='running')return false;
   const node=ctx.createBufferSource();node.buffer=buffer;node.connect(fxBus);
   effect={node};updateMix();node.onended=()=>{if(ticket===fEpoch){effect=null;effectTier=0;updateMix();try{node.disconnect();}catch{}}};node.start();return true;
  }catch{return false;}finally{if(ticket===fEpoch&&!effect){effectTier=0;updateMix();}}
 }
 return {reset,snapshot,setPrefs,setScene,setVisible,activate,playReward,ready:()=>ctx?.state==='running'};
}
let engine=null,student=false,scene='silent',seasonNow=()=>false,controls=null;
export function installAudio(isWinter=()=>false){
 if(engine)return;
 seasonNow=isWinter;let storage;try{storage=globalThis.localStorage;}catch{}
 controls=document.getElementById?.('audio-controls')||null;
 const el=id=>document.getElementById?.(id);
 const paint=p=>{
  const button=el('audio-toggle');if(!button)return;
  button.textContent=p.enabled?'🔊':'🔇';button.setAttribute('aria-pressed',String(p.enabled));button.title=p.enabled?'Выключить звук':'Включить звук';button.setAttribute('aria-label',button.title);
  for(const key of ['music','effects']){const check=el('audio-'+key);if(check)check.checked=p[key];const slider=el('audio-'+key+'-volume');if(slider){slider.value=String(Math.round(p[key+'Volume']*100));slider.disabled=!p[key];}const val=el('audio-'+key+'-value');if(val)val.textContent=Math.round(p[key+'Volume']*100)+'%';}
 };
 engine=createAudioEngine({storage,onChange:paint});paint(engine.snapshot());engine.setVisible(!document.hidden);
 const toggle=el('audio-toggle');if(toggle)toggle.onclick=()=>{engine.setPrefs({enabled:!engine.snapshot().enabled});engine.activate();};
 for(const key of ['music','effects']){
  const check=el('audio-'+key);if(check)check.onchange=()=>{engine.setPrefs({[key]:check.checked});engine.activate();};
  const slider=el('audio-'+key+'-volume');if(slider)slider.oninput=()=>{engine.setPrefs({[key+'Volume']:Number(slider.value)/100});engine.activate();};
 }
 const preview=el('audio-preview');
 if(preview)preview.onclick=()=>{
  const p=engine.snapshot(),info=el('audio-info');
  if(!p.enabled||!p.effects||!p.effectsVolume||scene==='silent'){info.textContent=scene==='silent'?'В этом режиме звук отключён.':'Включи звук и эффекты, проверь громкость.';return;}
  info.textContent='';const choice=el('audio-sample').value;
  engine.activate().then(()=>engine.playReward(Number(choice)||choice));
 };
 const unlock=()=>{if(student&&engine.snapshot().enabled)engine.activate();};
 document.addEventListener('click',unlock,true);document.addEventListener('keydown',unlock,true);
 const settings=el('audio-settings');
 if(settings){
  document.addEventListener('click',e=>{if(settings.open&&!settings.contains(e.target))settings.open=false;});
  document.addEventListener('keydown',e=>{if(e.key==='Escape'&&settings.open){settings.open=false;settings.querySelector('summary')?.focus();}});
 }
 document.addEventListener('visibilitychange',()=>{engine.setVisible(!document.hidden);if(!document.hidden)soundScene(scene);});
 globalThis.addEventListener?.('pagehide',()=>engine.setVisible(false));globalThis.addEventListener?.('pageshow',()=>engine.setVisible(!document.hidden));
 const timer=setInterval(()=>{if(student&&scene==='menu')soundScene(scene);},60000);timer?.unref?.();
}
export function soundStudent(on){
 student=!!on;if(!student)engine?.reset();if(controls){controls.hidden=!student;if(!student){const settings=document.getElementById?.('audio-settings');if(settings)settings.open=false;}}
 if(!student)soundScene('silent');
}
export function soundScene(next){
 scene=next;engine?.setScene(student?scene:'silent',student&&scene==='menu'&&seasonNow());
}
export function playReward(tier){return engine?.playReward(tier)??Promise.resolve(false);}

export function feedback(ok,badge=false){return playReward(badge?'badge':ok?'yes':'no');}
