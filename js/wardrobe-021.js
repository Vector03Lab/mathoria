import {call} from './api.js?v=004b';
import {winterActive,syncDay} from './winter-021.js?v=021';
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const slotNames={head:'Головные уборы',neck:'Аксессуары',body:'Одежда',tail:'Украшения хвоста'};
let account=null,cache=null,epoch=0,queue=Promise.resolve(),dockObserver=null;
export const hatHTML=()=>'<span class="santa-hat" aria-hidden="true"><i></i><b></b><em></em></span>';
export const equippedHat=s=>Boolean(s?.items?.some(i=>i.asset==='santa_hat'&&i.owned&&i.equipped));
export const activeEvent=s=>s?.events?.find(e=>e.id==='winter_2027'&&e.active);
export function eventProgress(event){
 const target=Math.max(1,Number(event?.required_days)||3);
 const value=event?.earned?target:Math.min(target,Math.max(0,Number(event?.current)||0));
 return {value,target};
}
function applyOutfit(){
 if(typeof document!=='undefined')document.body.classList.toggle('coat-on',!!cache?.items?.some(i=>i.asset==='santa_coat'&&i.owned&&i.equipped));
 if(typeof document!=='undefined')document.body.classList.toggle('fox-hat-equipped',equippedHat(cache));
}
function ensureDockHat(){
 const touch=document.querySelector('#pet-dock .fox-touch');
 if(touch&&!touch.querySelector('.santa-hat'))touch.insertAdjacentHTML('beforeend',hatHTML());
}
export function setWardrobeAccount(id){
 const next=id||null;
 if(next!==account){account=next;cache=null;++epoch;queue=Promise.resolve();applyOutfit();}
 if(typeof document!=='undefined'&&!dockObserver&&typeof MutationObserver!=='undefined'){
  const dock=document.querySelector('#pet-dock');
  if(dock){dockObserver=new MutationObserver(ensureDockHat);dockObserver.observe(dock,{childList:true,subtree:true});ensureDockHat();}
 }
}
export function wardrobeState(){return cache;}
export function wardrobeRequest(action='status',item=null){
 if(!account)return Promise.reject(new Error('Войди в аккаунт.'));
 const generation=epoch;
 const task=queue.catch(()=>{}).then(async()=>{
  if(generation!==epoch)throw new Error('Сессия изменилась.');
  const r=await call('mathoria_wardrobe19',{p_action:action,p_item:item});
  if(generation!==epoch)throw new Error('Сессия изменилась.');
  if(!Array.isArray(r?.items)||!Array.isArray(r?.events))throw new Error('Не удалось загрузить гардероб.');
  syncDay(r.today);cache=r;applyOutfit();return r;
 });
 queue=task;return task;
}
function steps(event){
 const {value,target}=eventProgress(event);
 return `<div class="winter-steps" role="progressbar" aria-label="Новогодняя серия" aria-valuemin="0" aria-valuemax="${target}" aria-valuenow="${value}">${Array.from({length:target},(_,i)=>`<span class="${i<value?'done':''}">${i<value?'✓':i+1}</span>`).join('')}<strong>${value} / ${target} дн.</strong></div>`;
}
const dateLabel=d=>new Date(d+'T12:00:00Z').toLocaleDateString('ru-RU',{day:'numeric',month:'long',timeZone:'UTC'});
const dates=e=>e?.id==='winter_2027'?dateLabel(e.starts_on)+' — '+dateLabel(e.ends_on):`${esc(e?.starts_on)} — ${esc(e?.ends_on)}`;
const todayDone=e=>e?.completed_today&&e.active;
export function paintWinterEvent(host,state,actions,{loading=false,error=false}={}){
 if(!host)return;
 const e=activeEvent(state);
 if((!e&&!winterActive())||(!e&&!loading&&!error)){host.hidden=true;host.innerHTML='';return;}
 host.hidden=false;
 if(!e){
  host.innerHTML=`<div class="winter-event-art"><img width="115" style="max-width:100%" src="assets/fox/sleigh21.webp" alt="Сани с оленями"></div><div class="winter-event-copy"><small>31 декабря — 29 января</small><h2>Новогоднее приключение</h2><p>${error?'Не удалось загрузить серию.':'Проверяем твою серию…'}</p>${error?'<button type="button" id="winter-retry">Повторить</button>':''}</div>`;
  const b=host.querySelector('#winter-retry');if(b)b.onclick=actions.retry;
  return;
 }
 host.innerHTML=`<div class="winter-event-art"><img width="115" style="max-width:100%" src="assets/fox/sleigh21.webp" alt="Сани с оленями"></div><div class="winter-event-copy"><small>${dates(e)}</small><h2>Новогоднее приключение</h2><p>${e.earned?'Костюм и сани твои! Шуба и шапочка в гардеробе, сани в коллекции транспорта.':'Заверши по 5 задач дня три дня подряд и получи костюм Деда Мороза и сани с оленями. Результат не важен.'}</p>${steps(e)}${e.earned?'<button type="button" id="winter-action">Открыть гардероб</button>':todayDone(e)?'<p class="winter-today">✓ Сегодня засчитано. Возвращайся завтра!</p>':'<button type="button" id="winter-action">Выполнить задачи дня</button>'}</div>`;
 const b=host.querySelector('#winter-action');if(b)b.onclick=e.earned?actions.wardrobe:actions.daily;
}
export function openWardrobe(el,back){
 let active=true,busy=false,loading=true,error='',data=wardrobeState();
 const alive=()=>active&&el.isConnected&&el.querySelector('.wardrobe-panel');
 function draw(){
  if(!active||!el.isConnected)return;
  const items=data?.items??[],events=data?.events??[];
  const event=activeEvent(data);
  const owned=items.filter(i=>i.owned).length;
  const sections=Object.entries(items.reduce((a,i)=>{(a[i.slot]??=[]).push(i);return a;},Object.create(null)));
  const cards=sections.map(([slot,list])=>`<section class="wardrobe-slot"><h3>${esc(slotNames[slot]??slot)}</h3><div class="wardrobe-grid">${list.map(i=>{
   const ev=events.find(e=>e.id===i.event_id);
   const art=i.asset==='santa_hat'?hatHTML():i.asset==='santa_coat'?'<span class="coat-swatch"></span>':'<span class="wardrobe-generic">🎁</span>';
   const status=i.owned?(i.equipped?'Надето':'В коллекции'):(ev?.active?'Заверши новогоднее событие':'Событие завершено');
   return `<article class="wardrobe-card ${i.equipped?'selected':''}"><div class="wardrobe-item-art ${i.owned?'':'locked'}">${art}${!i.owned?'<span class="wardrobe-lock" aria-label="Закрыто">🔒</span>':''}</div><strong>${esc(i.title)}</strong><small>${status}</small>${!i.owned&&ev?.active?steps(ev):''}<button type="button" data-item="${esc(i.id)}" data-action="${i.equipped?'unequip':'equip'}" class="${i.equipped?'secondary':''}" ${!i.owned||busy||loading?'disabled':''}>${i.owned?(i.equipped?'Снять':'Надеть'):'Не получено'}</button></article>`;
  }).join('')}</div></section>`).join('');
  el.innerHTML=`<section class="panel wardrobe-panel"><button class="secondary" id="wardrobe-back">← Назад</button><h2>Гардероб лисёнка</h2><div class="wardrobe-preview"><div class="wardrobe-preview-fox fox-costume"><img src="assets/fox/idle.webp" alt="Твой лисёнок">${hatHTML()}</div><div><h3>Твой образ</h3><p>${owned? 'В коллекции: '+owned : 'Здесь будут твои наряды.'}</p><p class="muted">Полученные вещи остаются навсегда.</p></div></div>${event&&!event.earned?`<div class="wardrobe-event-note"><strong>Новогоднее приключение</strong><p>Заверши по 5 задач дня три дня подряд (любой результат). ${dates(event)}.</p>${steps(event)}</div>`:''}${loading?'<p class="muted">Загрузка гардероба…</p>':''}${error?`<p class="error" role="alert">${esc(error)}</p><button id="wardrobe-retry" class="secondary" ${busy?'disabled':''}>Повторить</button>`:''}${cards||(!loading&&!error?'<p class="muted">Пока нет доступных нарядов.</p>':'')}</section>`;
  el.querySelector('#wardrobe-back').onclick=()=>{active=false;back();};
  const retry=el.querySelector('#wardrobe-retry');if(retry)retry.onclick=()=>request('status');
  el.querySelectorAll('[data-item]').forEach(b=>b.onclick=()=>request(b.dataset.action,b.dataset.item));
 }
 async function request(action,item){
  if(busy||!active)return;busy=true;error='';loading=action==='status';draw();
  try{const result=await wardrobeRequest(action,item);if(alive())data=result;}
  catch(e){if(alive())error=e?.message||'Не удалось загрузить гардероб.';}
  finally{busy=false;loading=false;if(alive())draw();}
 }
 draw();request('status');
}
