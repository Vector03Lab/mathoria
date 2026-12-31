import {openHouse,refreshHouse,paintRoom} from './house-021.js?v=021';
import {hatHTML,openWardrobe,wardrobeRequest} from './wardrobe-021.js?v=021';
import {openAchievements} from './achievements-015.js';
import {call} from './api.js?v=004b';
export const petAges=['Малыш','Лисёнок','Подросток','Юный лис','Взрослый лис'];
export function petGrowth(days){const age=Math.max(0,Math.floor(Number(days)||0));const level=Math.min(4,Math.floor(age/42));return {level,label:petAges[level],next:level===4?null:42*(level+1)-age,scale:[1,1.12,1.24,1.4,1.6][level]};}
const src=pose=>'assets/fox/'+pose+'.webp';
const reactions={ear:['blink','Почесал ушко!'],head:['happy','Приятно!'],play:['jump','Вот это прыжок!'],feed:['happy','Спасибо за угощение!']};
export function openPetRoom(el,back,onArcade){
 let active=true,busy=false,state=null,poseTimer=0,blinkTimer=0,tailSide=false,collection=null,zoomTimer=0,collectionLoading=false;
 const alive=()=>active&&el.isConnected;
 const clear=()=>{clearTimeout(poseTimer);clearTimeout(blinkTimer);clearTimeout(zoomTimer);};
 function leave(){active=false;clear();document.body.classList.remove('pet-room-open');back();}
 function bind(id,fn){const b=el.querySelector('#'+id);if(b)b.onclick=fn;}
 function shell(body){if(!alive())return;clear();el.innerHTML=`<section class="panel pet-room"><div class="row spread"><button id="room-back" class="secondary">← Главная</button><span class="muted">Мой питомец</span></div>${body}<p class="error" id="room-error" role="alert"></p></section>`;bind('room-back',leave);}
 function err(e){const n=el.querySelector('#room-error');if(n)n.textContent=e.message||'Не удалось связаться с сервером.';}
 async function request(action,then=null){
  if(busy||!alive())return;busy=true;const locked=[...el.querySelectorAll('button')].filter(b=>b.id!=='room-back').map(b=>[b,b.disabled]);locked.forEach(([b])=>b.disabled=true);
  try{const r=await call('mathoria_pet',{p_action:action});if(!alive())return;state=r;draw();if(then)react(then);}
  catch(e){if(alive())err(e);}finally{busy=false;locked.forEach(([b,d])=>{if(b.isConnected)b.disabled=d;});}
 }
 function setPose(im,pose){im.src=src(pose);const tail=im.parentElement.querySelector('.room-tail-layer');if(tail)tail.src=src(pose);im.parentElement.dataset.pose=pose;}
 function scheduleBlink(){clearTimeout(blinkTimer);if(!alive()||document.hidden||matchMedia('(prefers-reduced-motion: reduce)').matches)return;blinkTimer=setTimeout(()=>{if(!alive()||document.hidden)return;const im=el.querySelector('#room-fox');if(!im)return;setPose(im,'blink');poseTimer=setTimeout(()=>{if(alive()&&im.isConnected){setPose(im,'idle');scheduleBlink();}},180);},5500+Math.random()*4000);}
 function react(kind){
  if(!alive())return;const im=el.querySelector('#room-fox'),b=el.querySelector('#room-message');if(!im||!b)return;clear();
  let [pose,msg]=reactions[kind]||reactions.head;
  setPose(im,pose);b.textContent=msg;const fox=im.parentElement;fox.dataset.reaction='';if(!matchMedia('(prefers-reduced-motion: reduce)').matches){void fox.offsetWidth;fox.dataset.reaction=kind;}
  poseTimer=setTimeout(()=>{if(alive()&&im.isConnected){setPose(im,'idle');fox.dataset.reaction='';b.textContent='';scheduleBlink();}},1600);
 }
 function flipTail(){const fox=el.querySelector('.room-fox-holder');if(!fox)return;tailSide=!tailSide;fox.dataset.tail=tailSide?'right':'left';}
 function playArcade(){if(!alive())return;if(typeof onArcade!=='function'){err(new Error('Аркада не загрузилась. Обнови страницу.'));return;}active=false;clear();document.body.classList.remove('pet-room-open');onArcade();}
 function updateShelf(){const b=el.querySelector('#room-achievements');if(b&&collection){const n=collection.filter(x=>x.earned).length;const count=b.querySelector('.shelf-count');if(count)count.textContent=n+' / '+collection.length;const icon=b.querySelector('.shelf-trophy');if(icon)icon.textContent=n?'🏆':'📚';}}
 async function loadCollection(){if(collectionLoading||collection)return;collectionLoading=true;try{const r=await call('mathoria_achievements15');if(alive()&&Array.isArray(r)){collection=r;updateShelf();}}catch{}finally{collectionLoading=false;}}
 function cabinet(){if(!alive())return;clear();const b=el.querySelector('#room-achievements');if(b)b.disabled=true;const scene=el.querySelector('.pet-scene');if(scene)scene.classList.add('zoom-to-shelf');const show=()=>{if(alive())openAchievements(el,draw,collection);};if(matchMedia('(prefers-reduced-motion: reduce)').matches)show();else zoomTimer=setTimeout(show,280);}
 function wardrobe(){if(!alive())return;clear();openWardrobe(el,draw);}
 function draw(){
  if(!state?.adopted){shell(`<div class="pet-welcome"><h2>Твой новый спутник</h2><div class="pet-gift" aria-hidden="true"><span></span></div><p>Открой подарок и познакомься с лисёнком.</p><button class="wide" id="adopt-pet">Открыть подарок</button><button class="secondary" id="room-wardrobe">Гардероб</button><button class="secondary" id="garage21">Гараж</button></div>`);bind('garage21',()=>openHouse(el,draw,true));bind('adopt-pet',()=>request('adopt','head'));bind('room-wardrobe',wardrobe);return;}
  const growth=petGrowth(state.age_days);const food=Number(state.food??0);
  shell(`<div class="pet-room-heading"><h2>Комната лисёнка</h2><span class="pet-age-tag">${growth.label}</span></div><div class="pet-scene" aria-label="Комната питомца"><div class="pet-window" aria-hidden="true"><i></i><i></i></div><button class="pet-shelf achievement-shelf" id="room-achievements" aria-label="Шкаф достижений"><span class="shelf-trophy">🏆</span><span class="shelf-label">Достижения</span><small class="shelf-count"></small></button><button type="button" class="room-wardrobe" id="room-wardrobe" aria-label="Открыть гардероб"><span class="wardrobe-door" aria-hidden="true"></span><strong>Гардероб</strong></button><div class="pet-rug" aria-hidden="true"></div><div class="pet-bed" aria-hidden="true"></div><div class="pet-bowl" aria-hidden="true"></div><div class="room-fox-holder fox-costume" data-pose="idle" data-tail="${tailSide?'right':'left'}" style="--room-growth:${growth.scale}"><img class="room-tail-layer" src="assets/fox/idle.webp" alt="" aria-hidden="true" draggable="false"><img id="room-fox" src="${src('idle')}" alt="Лисёнок" draggable="false">${hatHTML()}<button class="fox-zone fox-ear" id="touch-ear" aria-label="Почесать ушко"></button><button class="fox-zone fox-head" id="touch-head" aria-label="Погладить лисёнка"></button><button class="fox-zone fox-tail" id="touch-tail" aria-label="Потрогать хвост"></button></div><div class="room-speech" id="room-message" role="status"></div></div>
  <div class="pet-care"><div class="pet-care-info"><strong>Запас еды: ${food}</strong><span>${food?'Доступные порции на сегодня':state.bonus_today?'Следующая порция завтра':'Дополнительную порцию можно получить в аркаде'}</span></div><button id="feed-pet" ${food<=0?'disabled':''}>${food?'Покормить':'Еды нет'}</button><button class="secondary" id="play-pet">Поиграть</button></div>
  <div class="house-links"><button id="design21" class="secondary">Интерьер</button><button id="garage21" class="secondary">Гараж</button></div><div class="pet-age-info"><strong>${Number(state.age_days)} дн. вместе</strong><span>${growth.next===null?'Лисёнок вырос! Можно продолжать путешествие вместе.':'До следующего взросления — '+growth.next+' дн.'}</span><div class="home-progress" aria-label="Взросление" role="progressbar" aria-valuemin="0" aria-valuemax="4" aria-valuenow="${growth.level}"><i style="width:${growth.level*25}%"></i></div></div><p class="muted pet-note">Лисёнок всегда будет в порядке, даже если ты не заходишь. Нажми на ушко, голову или хвост.</p>`);
  paintRoom(el);
  for(const id of ['design21','garage21'])bind(id,()=>{clear();openHouse(el,draw,id==='garage21');});
  bind('touch-ear',()=>react('ear'));bind('touch-head',()=>react('head'));bind('touch-tail',flipTail);bind('feed-pet',()=>request('feed','feed'));bind('play-pet',playArcade);bind('room-achievements',cabinet);bind('room-wardrobe',wardrobe);updateShelf();loadCollection();el.querySelectorAll('.fox-zone').forEach(b=>b.addEventListener('click',e=>{if(e.detail>0)b.blur();}));scheduleBlink();
 }
 document.body.classList.add('pet-room-open');shell('<p>Загрузка комнаты…</p><button id="room-retry" class="secondary">Повторить</button>');bind('room-retry',()=>request('status'));request('status');refreshHouse().then(()=>{if(alive())paintRoom(el);}).catch(()=>{});wardrobeRequest().catch(()=>{});
}
