// Seasonal presentation only; reward eligibility is always decided by Supabase.
export const WINTER_START='2026-12-31';
export const WINTER_END='2027-01-09';
export function kazakhstanDay(date=new Date()){
 // Kazakhstan observes UTC+5. Format without relying on the device's local zone.
 return new Date(date.getTime()+5*60*60*1000).toISOString().slice(0,10);
}
export function winterActive(day=kazakhstanDay()){return day>=WINTER_START&&day<=WINTER_END;}
let started=false;
export function installWinter(){
 if(started||typeof document==='undefined')return;started=true;
 const sync=()=>{
  const on=winterActive();document.body.classList.toggle('winter-season',on);
  let layer=document.getElementById('winter-snowfall');
  if(!on){layer?.remove();return;}
  if(layer)return;
  layer=document.createElement('div');layer.id='winter-snowfall';layer.setAttribute('aria-hidden','true');
  // Fixed deterministic positions avoid layout movement, expensive DOM updates and randomness.
  layer.innerHTML=Array.from({length:22},(_,i)=>{
   const x=(i*37+7)%100,sz=8+(i*7)%16,dur=12+(i*3)%13,delay=-(i*7%21);
   return `<span style="--snow-x:${x}%;--snow-size:${sz}px;--snow-time:${dur}s;--snow-delay:${delay}s">${i%3===0?'❄':'•'}</span>`;
  }).join('');
  document.body.appendChild(layer);
 };
 sync();setInterval(sync,60000);document.addEventListener('visibilitychange',()=>{if(!document.hidden)sync();});
}
