import {call} from './api.js?v=004b';
import {feedback} from './audio-021.js?v=021';
import {kazakhstanDay} from './winter-021.js?v=021';
const slots={rug:'Ковёр',bed:'Лежанка',wall:'Вид из окна',decor:'Гирлянда'};
const safe=s=>String(s).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
let epoch=0,state=null,queue=Promise.resolve(),enabled=false,heartbeat=null,loading=null;
export function stopHouse(){
 enabled=false;epoch++;state=null;queue=Promise.resolve();loading=null;
 clearInterval(heartbeat);
}
export function startHouse(){
 stopHouse();enabled=true;
 refreshHouse().catch(()=>{});
 heartbeat=setInterval(()=>{if(!document.hidden&&state?.today!==kazakhstanDay())refreshHouse().catch(()=>{});},60000);
 heartbeat?.unref?.();
}
if(typeof document!=='undefined')document.addEventListener('visibilitychange',()=>{
 if(enabled&&!document.hidden)refreshHouse().catch(()=>{});
});
export function refreshHouse(action='status',item=null){
 if(!enabled)return Promise.reject(Error('Сессия завершена'));
 if(action==='status'&&loading)return loading;
 const id=epoch;
 const work=queue.catch(()=>{}).then(async()=>{
  if(id!==epoch)throw Error('Сессия завершена');
  const r=await call('mathoria_house21',{p_action:action,p_item:item});
  if(id!==epoch||!Array.isArray(r?.goods)||!Array.isArray(r.awards))throw Error('Данные недоступны');
  const old=state;state=r;
  if(old&&r.awards.some(a=>a.earned&&!old.awards.some(b=>b.id===a.id&&b.earned)))feedback(true,true);
  return r;
 });
 queue=work;loading=work;
 const done=()=>{if(loading===work)loading=null;};work.then(done,done);
 return work;
}
function art(goods){
 return goods.filter(g=>g.placed&&g.slot in slots).map(g=>'design-'+safe(g.id)).join(' ');
}
export function paintRoom(el){
 const room=el.querySelector('.pet-scene'),garage=el.querySelector('#garage21');
 if(!state)return;
 for(const g of state.goods)if(room&&g.slot in slots)room.classList.toggle('design-'+g.id,g.placed);
 if(garage)garage.textContent=state.garage?'Гараж':'Гараж · '+state.days+'/30';
}
export function openHouse(el,back,garage){
 let live=true,busy=false,error='';
 const alive=()=>live&&el.isConnected&&el.querySelector('#house21');
 function render(){
  if(!live||!el.isConnected)return;
  const goods=state?.goods||[],vehicles=goods.filter(g=>g.slot==='vehicle');
  const count=state?.awards.filter(a=>a.category==='arcade'&&a.earned).length||0;
  const button=g=>'<button class="'+(g.placed?'':'secondary')+'" data-good="'+safe(g.id)+'" aria-pressed="'+g.placed+'" '+(busy||!g.owned?'disabled':'')+'>'+safe(g.title)+(g.placed?' · Убрать':'')+'</button>';
  let html='';
  if(state&&!garage){
   html='<div class="pet-scene preview21 '+art(goods)+'"><div class="pet-window"></div><div class="pet-bed"></div><div class="pet-rug"></div></div>';
   for(const [slot,title] of Object.entries(slots))html+='<div class="pick21"><strong>'+title+'</strong><div class="row">'+goods.filter(g=>g.slot===slot).map(button).join('')+'</div></div>';
  }else if(state){
   const shown=vehicles.find(g=>g.placed&&g.owned);
   if(!state.garage)html='<h3>Ещё '+(30-state.days)+' дн. до открытия</h3><p>Заходи в Mathoria в разные дни. Перерывы не сбросят прогресс.</p><progress max="30" value="'+state.days+'"></progress><b>'+state.days+' / 30 дней</b>';
   else html='<div class="bay21">'+(shown?'<img alt="'+safe(shown.title)+'" src="assets/fox/'+(shown.id==='car21'?'car21':'sleigh21')+'.webp">':'<strong>Свободное место</strong>')+'</div>';
   html+='<h3>Коллекция транспорта</h3>'+vehicles.map(g=>'<div class="pick21"><div><strong>'+safe(g.title)+'</strong><small>'+(g.owned?'В коллекции':g.id==='car21'?'Аркадные достижения · '+Math.min(count,7)+' / 7':'Новогоднее приключение · 2027')+'</small></div>'+(state.garage&&g.owned?button({...g,title:g.placed?'Выбрано':'Поставить'}):'')+'</div>').join('');
  }
  el.innerHTML='<section class="panel" id="house21"><button id="house-back" class="secondary">← В комнату</button><h2>'+(garage?'Гараж':'Интерьер')+'</h2>'+html+(error?'<p role="alert">Не удалось обновить данные.</p><button id="retry21">Повторить</button>':busy?'<small role="status">Обновляем…</small>':'')+'</section>';
  el.querySelector('#house-back').onclick=()=>{live=false;back();};
  el.querySelectorAll('[data-good]').forEach(b=>b.onclick=()=>{
   const g=goods.find(x=>x.id===b.dataset.good);
   if(g?.owned&&!busy)update(g.placed?'remove':'place',g.id);
  });
  const retry=el.querySelector('#retry21');if(retry)retry.onclick=()=>update();
 }
 async function update(action,item){
  busy=true;error='';render();
  try{await refreshHouse(action,item);}catch{error='error';}
  busy=false;if(alive())render();
 }
 update();
}
