import {kazakhstanDay} from './winter-021.js?v=021';
import {hatHTML,paintWinterEvent,wardrobeState,wardrobeRequest} from './wardrobe-021.js?v=021';
import {call} from './api.js?v=004b';
import {stages} from './rules.js?v=004b';
export const routeNames=Object.freeze({'algebra-1-1':'Мир степеней','algebra-1-3':'Одночлены','algebra-2-4':'Статистика','algebra-3-1':'Формулы сокращённого умножения',"algebra-3-f1":"Разность квадратов","algebra-3-f2":"Квадрат суммы и разности","algebra-3-f3":"Куб суммы и разности","algebra-3-f4":"Сумма и разность кубов"});
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export function homeProgress(stage){const s=Math.min(9,Math.max(1,Number.isFinite(Number(stage))?Math.trunc(Number(stage)):1));return {stage:s,completed:s-1,percent:(s-1)*12.5,rank:s===9?'Все лиги пройдены':stages[s-1][0]};}
export function dailyLabel(d){if(!d)return '5 заданий из разных тем';if(d.state==='finished')return 'Сегодня выполнено';if(d.state==='in_progress')return 'Пройдено '+Number(d.count??0)+' из 5';return '5 заданий ждут тебя';}
export function mountHome(el,actions,{demo=false,wait=null}={}){
 let state=null,loading=!demo,winterLoading=!demo,winterError=false;
 el.innerHTML='<div class="student-home" id="student-home"></div>';
 const host=el.querySelector('#student-home');
 const alive=()=>host.isConnected&&el.querySelector('#student-home')===host;
 function paintEvent(){if(alive())paintWinterEvent(host.querySelector('#winter-event'),wardrobeState(),{daily:actions.daily,wardrobe:actions.wardrobe,retry:loadWardrobe},{loading:winterLoading,error:winterError});}
 function loadWardrobe(){if(demo)return;winterLoading=true;winterError=false;paintEvent();wardrobeRequest().then(()=>{winterLoading=false;paintEvent();}).catch(()=>{winterLoading=false;winterError=true;paintEvent();});}

 function paint(){
  if(!host.isConnected||el.querySelector('#student-home')!==host)return;
  const route=Object.prototype.hasOwnProperty.call(routeNames,state?.route)?state.route:null;
  const p=homeProgress(route==='algebra-3-1'?1:state?.stage);
  const d=state?.daily;const pet=state?.pet;
  host.innerHTML=`<section class="home-journey"><div class="home-map-icon" aria-hidden="true">🗺️</div><div class="home-journey-body"><p class="home-kicker">Приключения</p><h2>${esc(route?routeNames[route]:'Твой путь к математике')}</h2>${route==='algebra-3-1'?'<p>Выбери одно из четырёх приключений</p>':route?`<p>${p.stage===9?'Все лиги пройдены':'Текущая лига: '+esc(p.rank)}</p><div class="home-progress" role="progressbar" aria-label="Пройдено лиг" aria-valuemin="0" aria-valuemax="8" aria-valuenow="${p.completed}"><i style="width:${p.percent}%"></i></div><p class="home-progress-label">Пройдено ${p.completed} из 8 лиг</p>`:'<p>Выбери мир и начни своё приключение</p>'}<button id="continue-adventure" class="home-continue" ${demo||loading?'disabled':''}>${route==='algebra-3-1'?'К выбору формулы':route?(p.stage===9?'Повторить приключение':'Продолжить приключение'):loading?'Загрузка…':'Начать приключение'} →</button><button class="home-all" id="training">Все приключения →</button></div></section>
  <section class="winter-event" id="winter-event" hidden></section>
  <button type="button" id="daily" class="home-daily home-interactive" ${demo?'disabled':''}><span class="home-daily-icon" aria-hidden="true">🔥</span><span class="home-card-copy"><strong>Задачи дня</strong><span>${esc(dailyLabel(d))}</span>${d?`<small>Серия: ${Number(d.streak?.current??0)} · Рекорд: ${Number(d.streak?.best??0)}</small>`:''}</span>${d?.state==='finished'?`<b class="home-score">${Number(d.score)}/5</b>`:'<span class="home-arrow" aria-hidden="true">›</span>'}</button>
  <div class="home-play-grid"><button class="home-pet home-interactive" id="pet-room" ${demo?'disabled':''}><span class="home-fox-costume fox-costume"><img src="assets/fox/idle.webp" alt="" width="80" height="80">${hatHTML()}</span><span class="home-card-copy"><strong>Мой питомец</strong><span>${pet?.adopted?'Загляни в комнату':pet?'Тебя ждёт подарок':'Комната лисёнка'}</span></span><span class="home-arrow" aria-hidden="true">›</span></button><button id="arcade" class="home-interactive home-arcade" ${demo?'disabled':''}><span class="home-arcade-icon" aria-hidden="true">🎮</span><span class="home-card-copy"><strong>Аркада</strong><span>Мини-игры</span></span><span class="home-arrow" aria-hidden="true">›</span></button></div>
  <div class="home-secondary"><button id="exam" class="home-interactive" ${demo?'disabled':''}><span class="home-mode-icon" aria-hidden="true">📋</span><strong>Мой результат</strong><span>10 заданий · 25 минут</span></button><button id="walk" class="home-interactive" ${demo?'disabled':''}><span class="home-mode-icon" aria-hidden="true">🧭</span><strong>Прогулка по знаниям</strong><span>Повторение четверти</span></button></div>`;
  host.querySelector('#continue-adventure').onclick=()=>actions.continue(route||'algebra-1-1',route&&p.stage<=8?p.stage:null);
  host.querySelector('#training').onclick=actions.all;
  host.querySelector('#daily').onclick=actions.daily;
  host.querySelector('#pet-room').onclick=actions.pet;
  host.querySelector('#arcade').onclick=actions.arcade;
  host.querySelector('#exam').onclick=()=>actions.study('exam');
  host.querySelector('#walk').onclick=()=>actions.study('walk');
  if(!demo)paintEvent();
 }
 paint();
 if(!demo){loadWardrobe();const timer=setInterval(()=>{if(!alive()){clearInterval(timer);return;}if(!document.hidden&&wardrobeState()?.today!==kazakhstanDay()&&!winterLoading)loadWardrobe();},60000);timer?.unref?.();}
 if(!demo)Promise.resolve(wait).catch(()=>{}).then(()=>call('mathoria_home')).then(r=>{state=r;loading=false;paint();}).catch(()=>{loading=false;paint();});
}
