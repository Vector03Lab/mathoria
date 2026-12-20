import {call} from './api.js?v=004b';
const FOODS=[['🍔','Бургер'],['🍕','Пицца'],['🍩','Пончик'],['🥗','Салат']];
const FOOD=id=>FOODS[id-1];
export function fraction(p){
 let a=p,b=100;while(b){const r=a%b;a=b;b=r;}return [p/a,100/a];
}
// Public stimuli contain enough information to solve each task, never the private key.
export function cafeNeed(q){
 const n=Array(q.kitchen.length).fill(0);
 if(q.mode==='tickets'){for(const id of q.orders)n[id-1]++;return n;}
 let missing=-1;
 for(const {id,value} of q.entries){
  if(value===null){missing=id-1;continue;}
  n[id-1]=['percent','ratio'].includes(q.mode)?q.total*value/100:value;
 }
 if(missing>=0)n[missing]=q.total-n.reduce((a,b)=>a+b,0);
 if(n.some(x=>!Number.isInteger(x)||x<0)||n.reduce((a,b)=>a+b,0)!==q.total)throw Error('Не удалось прочитать заказы.');
 return n;
}
export function scoreShift(q,stock){
 const need=cafeNeed(q);
 const served=stock.reduce((sum,n,i)=>sum+Math.min(n,need[i]),0);
 const perfect=served===q.total;return {served,perfect,score:served+(perfect?5:0)};
}
function valueMarkup(q,v,shift){
 if(v===null)return '<strong class="cafe-missing">?</strong>';
 if(q.mode==='percent')return v+'%';
 if(q.mode==='ratio'){
  if(shift%2===0)return String(v/100).replace('.',',');
  const [a,b]=fraction(v);return '<span class="cafe-fraction"><span>'+a+'</span><span>'+b+'</span></span>';
 }
 return String(v);
}
function drawPolygon(canvas,q){
 const c=canvas.getContext('2d'),w=canvas.width,h=canvas.height;
 c.clearRect(0,0,w,h);c.save();
 c.scale(w/360,h/220);
 const max=Math.max(...q.entries.map(e=>e.value)),step=max>12?2:1,top=Math.ceil(max/step)*step;
 const y=n=>183-155*n/top,x=id=>35+id*75;
 c.font='12px system-ui';c.textAlign='right';c.textBaseline='middle';
 for(let i=0;i<=top;i+=step){c.strokeStyle='#e5deec';c.beginPath();c.moveTo(35,y(i));c.lineTo(340,y(i));c.stroke();c.fillStyle='#625a75';c.fillText(String(i),29,y(i));}
 c.strokeStyle='#625a75';c.beginPath();c.moveTo(35,20);c.lineTo(35,183);c.lineTo(342,183);c.stroke();c.fillStyle='#625a75';c.fillText('n',25,13);
 c.textAlign='center';c.fillText('x',350,200);
 for(const {id} of q.entries)c.fillText(String(id),x(id),200);
 c.strokeStyle='#57418b';c.lineWidth=2.5;c.beginPath();q.entries.forEach((e,i)=>i?c.lineTo(x(e.id),y(e.value)):c.moveTo(x(e.id),y(e.value)));c.stroke();
 c.fillStyle='#57418b';for(const e of q.entries){c.beginPath();c.arc(x(e.id),y(e.value),4,0,Math.PI*2);c.fill();}
 c.restore();
}
const trick='<div class="cafe-trick"><img src="assets/fox/happy.webp" alt="Лисёнок"><div><strong>Хитрость лисёнка</strong><p>30% от 20 = 20% от 30 = 6.<br>16% от 25 = 25% от 16 = 4.<br>18% от 50 = 50% от 18 = 9.</p><p>Процент и число можно поменять местами, если так считать проще.</p></div></div>';
export function openCafe(el,back){
 let active=true,view='intro',busy=false,run=null,qs=[],answers=[],stock=[],score=0,lives=3,perfect=0,guests=0,remaining=0,last=0,clockPaused=false,timer=null,animation=null,info=null,statusError=false;
 const alive=()=>active&&el.isConnected;
 const get=id=>el.querySelector('#'+id);
 const bind=(id,fn)=>{const b=get(id);if(b)b.onclick=fn;};
 const paused=()=>document.hidden||!!document.querySelector('.break-dialog[open]');
 function resetClock(){last=performance.now();clockPaused=paused();}
 function clear(){if(timer!==null){clearInterval(timer);document.removeEventListener('visibilitychange',resetClock);}timer=null;if(animation!==null)clearInterval(animation);animation=null;}
 function leave(){active=false;clear();back();}
 function shell(html,label='← К играм',fn=leave,disabled=false){
  if(!alive())return;
  el.innerHTML='<section class="panel cafe-shell"><div class="row spread"><button class="secondary" id="cafe-back" '+(disabled?'disabled':'')+'>'+label+'</button><span class="muted">Аркада</span></div>'+html+'<p class="error" id="cafe-error" role="alert"></p></section>';
  bind('cafe-back',fn);
 }
 function err(e){if(get('cafe-error'))get('cafe-error').textContent=e?.message||'Не удалось связаться с сервером.';}
 function scene(msg,pose='idle'){return '<div class="cafe-scene"><div class="cafe-window" aria-hidden="true"></div><div class="cafe-shelf" aria-hidden="true"><i>🍔</i><i>🍕</i><i>🍩</i></div><img class="cafe-fox" src="assets/fox/'+pose+'.webp" alt="Лисёнок"><p id="cafe-speech">'+msg+'</p></div>';}
 function meters(round){return '<div class="cafe-meters"><div><span>Смена</span><strong>'+round+'/20</strong></div><div><span>Очки</span><strong>'+score+'</strong></div><div><span>Репутация</span><strong id="cafe-stars">'+('⭐'.repeat(lives)+'☆'.repeat(3-lives))+'</strong></div></div>';}
 function intro(){
  if(!alive())return;view='intro';clear();
  shell('<h2>Лисье кафе</h2>'+scene('Подготовим кафе к приходу гостей!')+'<div class="arcade-menu-stats"><strong id="cafe-best">'+(info?'Личный рекорд: '+Number(info.best):statusError?'Рекорд недоступен':'Загружаем рекорд…')+'</strong><span id="cafe-achievement">'+(info?.perfect_done?'🏆 Все 20 смен без ошибок':'Достижение: 20 идеальных смен')+'</span></div><p>Готовь блюда по предварительным заказам. Подсчитай нужные порции и открой кафе. За каждую отлично проведённую смену — 5 дополнительных очков. Если хотя бы один гость не получит заказ, потеряешь звезду.</p><p class="muted">20 смен · 3 звезды · от простого подсчёта к процентам, долям и полигонам.</p><p class="muted">30 очков — дополнительная порция еды (общая награда аркад, 1 раз в день).</p><button class="wide" id="cafe-start">Начать смену</button>');
  bind('cafe-start',start);
 }
 async function loadStatus(){
  try{const r=await call('mathoria_cafe',{p_action:'status'});if(!alive()||info!==null)return;info=r;if(view==='intro'){get('cafe-best').textContent='Личный рекорд: '+Number(r.best);get('cafe-achievement').textContent=r.perfect_done?'🏆 Все 20 смен без ошибок':'Достижение: 20 идеальных смен';}}
  catch{if(alive()){statusError=true;if(view==='intro')get('cafe-best').textContent='Рекорд недоступен';}}
 }
 async function start(){
  if(busy||!alive()||view!=='intro')return;busy=true;const b=get('cafe-start'),backb=get('cafe-back');b.disabled=true;backb.disabled=true;
  try{const r=await call('mathoria_cafe',{p_action:'start'});if(!alive())return;
   if(!Array.isArray(r.questions)||r.questions.length!==20)throw Error('Не удалось загрузить 20 смен.');
   r.questions.forEach(cafeNeed);run=r.id;qs=r.questions;answers=[];lives=3;score=0;perfect=0;guests=0;next();
  }catch(e){if(alive()){err(e);b.disabled=false;backb.disabled=false;}}finally{busy=false;}
 }
 function next(){
  clear();if(!alive())return;
  if(lives<=0||answers.length>=20){finish();return;}
  if(answers.length===6){view='lesson';shell('<h2>Хитрость с процентами</h2>'+trick+'<button class="wide" id="cafe-lesson-next">Применить в кафе</button>','Завершить игру',finish);bind('cafe-lesson-next',prepare);return;}
  prepare();
 }
 function prepare(){
  if(!alive())return;clear();view='prep';
  const q=qs[answers.length],shift=answers.length+1;
  stock=Array(q.kitchen.length).fill(0);
  const orderTitle={tickets:'Предварительные заказы',absolute:'Абсолютная частота (n)',percent:'Относительная частота (w, %)',ratio:'Относительная частота (w)',missing:'Таблица частот',polygon:'Полигон частот'}[q.mode];
  let orders=q.mode==='tickets'?'<div class="cafe-tickets">'+q.orders.map(id=>'<div aria-label="'+FOOD(id)[1]+'">'+FOOD(id)[0]+'</div>').join('')+'</div>':q.mode==='polygon'?'<div class="cafe-graph"><canvas id="cafe-polygon" width="720" height="440" aria-label="Полигон абсолютных частот: '+q.entries.map(e=>'x '+e.id+', n '+e.value).join('; ')+'"></canvas><div class="cafe-legend">'+q.entries.map(({id})=>'<span>'+id+' — '+FOOD(id)[0]+' '+FOOD(id)[1]+'</span>').join('')+'</div></div>':'<div class="cafe-order-table">'+q.entries.map(e=>'<div><span>'+FOOD(e.id)[0]+' '+FOOD(e.id)[1]+'</span><strong>'+valueMarkup(q,e.value,shift)+'</strong></div>').join('')+'</div>';
  shell(meters(shift)+scene('Гостей: '+q.total+'. Приготовь нужное количество каждого блюда.')+'<div class="cafe-timer"><span>До открытия</span><strong id="cafe-seconds">'+q.time+' с</strong></div><div class="arcade-time"><i id="cafe-timebar"></i></div><div class="cafe-orders"><h3>'+orderTitle+'</h3>'+orders+'</div><div class="cafe-kitchen"><div class="row spread"><h3>Кухня</h3><strong id="cafe-stock">0 / '+q.total+'</strong></div>'+q.kitchen.map(id=>'<div class="cafe-foodrow"><span class="cafe-food"><b>'+FOOD(id)[0]+'</b>'+FOOD(id)[1]+'</span><button class="secondary" data-minus="'+id+'" aria-label="Убрать '+FOOD(id)[1]+'">−</button><input class="cafe-portion" id="cafe-portion-'+id+'" inputmode="numeric" type="text" maxlength="2" value="0" aria-label="Порций: '+FOOD(id)[1]+'"><button data-plus="'+id+'" aria-label="Приготовить '+FOOD(id)[1]+'">+</button></div>').join('')+'<button class="wide" id="cafe-open">Открыть кафе</button><button class="secondary wide" id="cafe-clear">Очистить кухню</button><p class="muted">Можно нажимать + и − или вводить количество порций.</p></div>','Завершить игру',finish);
  if(q.mode==='polygon')drawPolygon(get('cafe-polygon'),q);
  el.querySelectorAll('[data-minus]').forEach(b=>b.onclick=()=>adjust(+b.dataset.minus,-1));
  el.querySelectorAll('[data-plus]').forEach(b=>b.onclick=()=>adjust(+b.dataset.plus,1));
  for(const id of q.kitchen){const input=get('cafe-portion-'+id);input.onfocus=()=>input.select();input.oninput=()=>{
    if(view!=='prep')return;const raw=input.value;if(raw===''){stock[id-1]=0;refresh(id);return;}
    if(!/^\d{1,2}$/.test(raw)){input.value=stock[id-1];return;}
    const others=stock.reduce((a,b)=>a+b,0)-stock[id-1];stock[id-1]=Math.min(Number(raw),q.total-others);refresh();};
   input.onblur=()=>{if(view==='prep')input.value=stock[id-1];};input.onkeydown=e=>{if(e.key==='Enter'&&!get('cafe-open').disabled){e.preventDefault();serve();}};
  }
  bind('cafe-open',()=>serve());bind('cafe-clear',()=>{if(view==='prep'){stock.fill(0);refresh();}});refresh();
  remaining=q.time;resetClock();document.addEventListener('visibilitychange',resetClock);
  timer=setInterval(()=>{if(!alive()||view!=='prep'){clear();return;}tickClock();updateClock(q);if(remaining<=0&&!paused())serve(true);},100);
 }
 function tickClock(){const now=performance.now(),p=paused();if(!p&&!clockPaused)remaining-=Math.max(0,(now-last)/1000);last=now;clockPaused=p;}
 function updateClock(q){get('cafe-seconds').textContent=Math.max(0,Math.ceil(remaining))+' с';const bar=get('cafe-timebar');bar.style.width=100*Math.max(0,remaining)/q.time+'%';bar.classList.toggle('urgent',remaining<6);}
 function adjust(id,delta){if(view!=='prep'||paused())return;const q=qs[answers.length],sum=stock.reduce((a,b)=>a+b,0);if(delta>0&&sum>=q.total||delta<0&&stock[id-1]===0)return;stock[id-1]+=delta;refresh();}
 function refresh(skip=null){const q=qs[answers.length],sum=stock.reduce((a,b)=>a+b,0);get('cafe-stock').textContent=sum+' / '+q.total;for(const id of q.kitchen){if(id!==skip)get('cafe-portion-'+id).value=stock[id-1];el.querySelector('[data-minus="'+id+'"]').disabled=stock[id-1]===0;el.querySelector('[data-plus="'+id+'"]').disabled=sum>=q.total;}get('cafe-open').disabled=sum!==q.total;}
 function serve(timeout=false){
  if(!alive()||view!=='prep'||paused())return;
  tickClock();if(!timeout&&remaining>0&&stock.reduce((a,b)=>a+b,0)!==qs[answers.length].total)return;
  clear();view='serving';
  const q=qs[answers.length],need=cafeNeed(q),given=stock.slice(),result=scoreShift(q,given);
  answers.push(given);score+=result.score;guests+=result.served;if(result.perfect)perfect++;else lives--;
  // Display guests in a short aggregate service animation (no 50 individual timers).
  shell(meters(answers.length)+scene('Кафе открыто! Обслуживаю гостей.','happy')+'<div class="cafe-service"><h3>Посетители</h3>'+q.kitchen.map(id=>'<div class="cafe-service-row"><span>'+FOOD(id)[0]+' '+FOOD(id)[1]+'</span><div class="home-progress"><i id="cafe-service-'+id+'" style="width:0%"></i></div><strong id="cafe-served-'+id+'">0 / '+need[id-1]+'</strong></div>').join('')+'<button class="secondary wide" id="cafe-skip">Посмотреть итог смены</button></div>','Завершить игру',finish);
  let progress=0;bind('cafe-skip',()=>shiftResult(q,given,result,need));
  animation=setInterval(()=>{if(!alive()||view!=='serving'){clear();return;}if(paused())return;progress+=.2;for(const id of q.kitchen){const v=Math.floor(Math.min(given[id-1],need[id-1])*Math.min(1,progress));get('cafe-service-'+id).style.width=(100*v/need[id-1])+'%';get('cafe-served-'+id).textContent=v+' / '+need[id-1];}if(progress>=1)shiftResult(q,given,result,need);},180);
 }
 function shiftResult(q,given,result,need){
  if(!alive()||view!=='serving')return;clear();view='shift-result';
  shell(meters(answers.length)+scene(result.perfect?'Все гости довольны!':'Разберёмся с заказами и попробуем ещё.','happy')+'<h2 class="cafe-center">'+(result.perfect?'Идеальная смена!':'Смена завершена')+'</h2><div class="arcade-result-score">'+result.served+'/'+q.total+'</div><p class="cafe-center">Обслужено гостей · +'+result.score+' очков'+(result.perfect?' (включая бонус 5)':' · −1 звезда')+'</p><div class="cafe-order-table">'+q.kitchen.map(id=>'<div class="'+(given[id-1]===need[id-1]?'cafe-good':'cafe-miss')+'"><span>'+FOOD(id)[0]+' '+FOOD(id)[1]+'</span><strong>'+given[id-1]+' / '+need[id-1]+'</strong></div>').join('')+'</div><p class="muted">Приготовлено / требовалось</p><button class="wide" id="cafe-next">'+(lives<=0||answers.length>=20?'Итоги игры':'Следующая смена')+'</button>','Завершить игру',finish);
  bind('cafe-next',next);
 }
 async function finish(){
  if(!alive()||!['prep','serving','shift-result','lesson','retry'].includes(view))return;
  clear();view='saving';shell('<h2>Сохраняем работу кафе…</h2>','← К играм',()=>{},true);
  try{const r=await call('mathoria_cafe',{p_action:'finish',p_run:run,p_answers:answers});if(!alive())return;view='result';info=r;
   shell(scene('Спасибо за игру!','happy')+'<h2 class="cafe-center">Итоги кафе</h2><div class="arcade-result-score">'+Number(r.score)+'</div><p class="cafe-center">Очки · Личный рекорд: '+Number(r.best)+'</p><div class="cafe-order-table"><div><span>Обслужено гостей</span><strong>'+Number(r.guests)+'</strong></div><div><span>Идеальных смен</span><strong>'+Number(r.perfect)+' / 20</strong></div><div><span>Репутация</span><strong>'+('⭐'.repeat(Number(r.lives))+'☆'.repeat(3-Number(r.lives)))+'</strong></div></div>'+(r.perfect===20?'<p class="notice">🏆 Достижение: 20 идеальных смен!</p>':'')+'<p class="notice">'+(r.earned?'🎁 Получена дополнительная порция еды для питомца!':r.reward_today?'Награда аркад на сегодня уже получена.':'Набери 30 очков для дополнительной порции еды.')+'</p><button id="cafe-again" class="wide">Играть снова</button><button id="cafe-leave" class="secondary wide">К выбору игр</button>');bind('cafe-again',intro);bind('cafe-leave',leave);
  }catch(e){if(!alive())return;view='retry';shell('<h2>Не удалось сохранить результат</h2><p>Попробуй отправить его ещё раз.</p><button class="wide" id="cafe-retry">Повторить</button>');bind('cafe-retry',finish);err(e);}
 }
 intro();loadStatus();
}
