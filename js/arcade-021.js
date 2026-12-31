import {refreshHouse} from './house-021.js?v=021';
import {feedback as soundAnswer} from './audio-021.js?v=021';
import {openCafe} from './cafe-021.js?v=021';
import {openPowerArcade} from './power-arcades-021.js?v=021';
import {call} from './api.js?v=004b';
export const ANSWERS=['Параллельны','Перпендикулярны','Пересекаются','Совпадают'];
// n = number of answered questions, including errors and timeouts.
export function questionTime(n){
 n=Math.max(0,n);
 if(n>=99)return 1;
 return .75+9.25*Math.pow(.75/9.25,n/69);
}
export const initialGame=()=>({score:0,lives:3,streak:0,maxStreak:0,correct:0});
export function applyAnswer(s,correct){
 if(s.lives<=0)return s;
 if(!correct)return {...s,lives:s.lives-1,streak:0};
 const streak=s.streak+1,bonus=streak%10===0?20:streak%5===0?10:0;
 return {...s,score:s.score+1+bonus,correct:s.correct+1,streak,maxStreak:Math.max(s.maxStreak,streak)};
}
// Client recognises geometry; server independently scores the submitted choices using hidden keys.
export function lineKind(lines){
 const [a,b]=lines;const ax=a[2]-a[0],ay=a[3]-a[1],bx=b[2]-b[0],by=b[3]-b[1],al=Math.hypot(ax,ay),bl=Math.hypot(bx,by);
 if(al<1||bl<1)throw Error('Invalid line');
 const cross=Math.abs(ax*by-ay*bx)/(al*bl),dot=Math.abs(ax*bx+ay*by)/(al*bl);
 if(cross<.002){const distance=Math.abs(ax*(b[1]-a[1])-ay*(b[0]-a[0]))/al;return distance<.15?4:1;}
 return dot<.002?2:3;
}
export function drawLines(canvas,lines){
 const ctx=canvas.getContext('2d');ctx.clearRect(0,0,canvas.width,canvas.height);
 ctx.save();ctx.scale(canvas.width/320,canvas.height/200);ctx.lineWidth=2.8;ctx.lineCap='round';
 lines.forEach((l,i)=>{ctx.strokeStyle=i===0?'#3979C6':'#D3A22B';ctx.setLineDash(i===0?[]:[7,5]);ctx.beginPath();ctx.moveTo(l[0],l[1]);ctx.lineTo(l[2],l[3]);ctx.stroke();});
 ctx.restore();
}
export function openArcade(el,back,fromRoom=false){
 let active=true,view='catalog',busy=false,run=null,qs=[],answers=[],s=initialGame(),remain=0,last=0,timer=null,prefetch=null,accept=false,info=null,limit=0,statusLoading=false,statusError=false,clockPaused=false,cafeInfo=null,cafeError=false,cafeLoading=false;
 const powerInfo={mail:null,lab:null},powerError={mail:false,lab:false},powerLoading={mail:false,lab:false};
 const alive=()=>active&&el.isConnected;
 const clear=()=>{if(timer!==null){clearInterval(timer);document.removeEventListener('visibilitychange',resetClock);}timer=null;accept=false;};
 const bind=(id,fn)=>{const b=el.querySelector('#'+id);if(b)b.onclick=fn;};
 function leave(){active=false;clear();back();}
 // The catalog is the shared entry point. More games can be placed in the grid.
 function shell(html,playing=false){
  if(!alive())return;
  const backLabel=playing?'Завершить игру':view==='catalog'?(fromRoom?'← В комнату':'← Главная'):'← К играм';
  el.innerHTML=`<section class="panel arcade-shell"><div class="row spread"><button id="arcade-back" class="secondary" ${view==='saving'?'disabled':''}>${backLabel}</button>${view==='catalog'?'':'<span class="muted">Аркада</span>'}</div>${html}<p class="error" id="arcade-error" role="alert"></p></section>`;
  bind('arcade-back',playing?finish:view==='catalog'?leave:()=>{if(!busy&&view!=='saving')catalog();});
 }
 function err(e){const n=el.querySelector('#arcade-error');if(n)n.textContent=e?.message||'Не удалось связаться с сервером.';}
 const example=[[50,150,270,50],[110,10,178,160]];
 const bestLabel=()=>info?'Личный рекорд: '+Number(info.best??0):statusError?'Рекорд недоступен':'Загружаем рекорд…';
 const cafeBest=()=>cafeInfo?'Личный рекорд: '+Number(cafeInfo.best)+(cafeInfo.active?' · Продолжить: '+(Number(cafeInfo.shifts)+1)+(Number(cafeInfo.shifts)<20?'/20':''):''):cafeError?'Рекорд недоступен':'Загружаем рекорд…';
 const powerBest=game=>powerInfo[game]?'Личный рекорд: '+Number(powerInfo[game].best??0)+(powerInfo[game].active?' · Продолжить: '+(game==='lab'?'эксперимент ':'посылка ')+(Number(powerInfo[game].rounds)+1):''):powerError[game]?'Рекорд недоступен':'Загружаем рекорд…';
 const hasStatusError=()=>statusError||cafeError||powerError.mail||powerError.lab;
 async function loadCafeStatus(){
  if(!alive()||cafeLoading)return;
  cafeLoading=true;cafeError=false;
  try{cafeInfo=await call('mathoria_cafe',{p_action:'status'});}catch{cafeError=true;}
  finally{cafeLoading=false;updateStatus();}
 }
 async function loadPowerStatus(game){
  if(!alive()||powerLoading[game])return;
  powerLoading[game]=true;powerError[game]=false;
  try{powerInfo[game]=await call('mathoria_game15',{p_game:game,p_action:'status'});}catch{powerError[game]=true;}
  finally{powerLoading[game]=false;updateStatus();}
 }
 function loadAllStatus(){loadStatus();loadCafeStatus();loadPowerStatus('mail');loadPowerStatus('lab');}
 function power(game){active=false;clear();openPowerArcade(el,()=>openArcade(el,back,fromRoom),game);}
 function cafe(){active=false;clear();openCafe(el,()=>openArcade(el,back,fromRoom));}
 const rewardLabel=()=>info?.reward_today?'✓ Награда сегодня получена':'30 очков — дополнительная порция еды (1 раз в день)';
 function updateStatus(){
  if(!alive()||!['catalog','menu'].includes(view))return;
  const best=el.querySelector('#arcade-best');if(best)best.textContent=bestLabel();
  const reward=el.querySelector('#arcade-reward');if(reward)reward.textContent=rewardLabel();
  if(view==='catalog'){
   const cafeBestNode=el.querySelector('#arcade-cafe-best');if(cafeBestNode)cafeBestNode.textContent=cafeBest();
   for(const game of ['mail','lab']){const node=el.querySelector('#arcade-'+game+'-best');if(node)node.textContent=powerBest(game);}
  }
  const retry=el.querySelector('#arcade-status-retry');if(retry)retry.hidden=!hasStatusError();
 }
 function catalog(){
  if(!alive())return;
  view='catalog';clear();
  shell(`<h2>Аркада</h2><div class="arcade-catalog"><button class="arcade-game-card" id="arcade-lines"><span class="arcade-card-icon"><canvas id="arcade-icon-lines" width="320" height="200" aria-hidden="true"></canvas></span><span class="arcade-card-title">Лисьи маршруты</span><span class="arcade-card-record" id="arcade-best">${bestLabel()}</span></button><button class="arcade-game-card" id="arcade-cafe"><span class="arcade-card-icon cafe-card-icon" aria-hidden="true"><span>🦊</span><span>🍔 🍕 🍩</span></span><span class="arcade-card-title">Лисье кафе</span><span class="arcade-card-record" id="arcade-cafe-best">${cafeBest()}</span></button><button class="arcade-game-card" id="arcade-mail"><span class="arcade-card-icon power-card-icon">📮</span><span class="arcade-card-title">Лисья почта</span><span class="arcade-card-record" id="arcade-mail-best">${powerBest('mail')}</span></button><button class="arcade-game-card" id="arcade-lab"><span class="arcade-card-icon power-card-icon lab-icon">⚗️</span><span class="arcade-card-title">Лисья лаборатория</span><span class="arcade-card-record" id="arcade-lab-best">${powerBest('lab')}</span></button></div><button class="secondary arcade-status-retry" id="arcade-status-retry" ${hasStatusError()?'':'hidden'}>Обновить рекорды</button>`);
  drawLines(el.querySelector('#arcade-icon-lines'),example);
  bind('arcade-lines',menu);bind('arcade-cafe',cafe);bind('arcade-mail',()=>power('mail'));bind('arcade-lab',()=>power('lab'));bind('arcade-status-retry',loadAllStatus);
 }
 function menu(){
  if(!alive()||busy)return;
  view='menu';clear();
  shell(`<h2>Лисьи маршруты</h2><div class="arcade-menu-preview"><canvas id="arcade-example" width="640" height="400" aria-label="Пример расположения прямых"></canvas></div><div class="arcade-menu-stats"><strong id="arcade-best">${bestLabel()}</strong><span id="arcade-reward">${rewardLabel()}</span></div><p>3 жизни. Определи взаимное расположение прямых, даже если их видимые части не соприкасаются.</p><p class="muted">+1 за ответ · +10 за каждые 5 подряд · +20 вместо +10 за каждые 10 подряд.</p><button id="arcade-start" class="wide">Играть</button>`);
  drawLines(el.querySelector('#arcade-example'),example);bind('arcade-start',start);
 }
 async function loadStatus(){
  if(!alive()||statusLoading)return;
  statusLoading=true;statusError=false;updateStatus();
  try{const r=await call('mathoria_arcade',{p_action:'status'});if(alive()&&info===null)info=r;}
  catch{if(alive()&&info===null)statusError=true;}
  finally{statusLoading=false;updateStatus();}
 }
 async function start(){
  if(busy||!alive()||view!=='menu')return;
  busy=true;const b=el.querySelector('#arcade-start'),backButton=el.querySelector('#arcade-back');
  if(b)b.disabled=true;if(backButton)backButton.disabled=true;
  try{
   const r=await call('mathoria_arcade',{p_action:'start'});
   if(!alive())return;
   run=r.id;qs=r.questions;answers=[];s=initialGame();view='game';prefetch=null;gameShell();next();
  }catch(e){if(alive())err(e);if(b?.isConnected)b.disabled=false;if(backButton?.isConnected)backButton.disabled=false;}
  finally{busy=false;}
 }
 function gameShell(){shell(`<div class="arcade-header"><div><span>Очки</span><strong id="arcade-score">0</strong></div><div><span>Серия</span><strong id="arcade-streak">0</strong></div><div><span>Жизни</span><strong id="arcade-lives">❤️❤️❤️</strong></div></div><div class="arcade-time"><i id="arcade-timebar"></i></div><div class="arcade-round"><span id="arcade-question-number">Вопрос 1</span><span class="arcade-time-text" id="arcade-seconds">10,0 с</span></div><div class="arcade-board"><canvas id="arcade-canvas" width="640" height="400" aria-label="Две прямые: синяя сплошная и жёлтая пунктирная"></canvas></div><div class="arcade-answers">${ANSWERS.map((x,i)=>`<button id="arcade-choice-${i+1}" class="arcade-choice a-${i+1}">${x}</button>`).join('')}</div><p id="arcade-feedback" class="arcade-feedback" role="status"></p>`,true);for(let i=1;i<=4;i++)bind('arcade-choice-'+i,()=>choose(i));}
 function update(){if(!alive()||view!=='game')return;el.querySelector('#arcade-score').textContent=s.score;el.querySelector('#arcade-streak').textContent='🔥 '+s.streak;el.querySelector('#arcade-lives').textContent='❤️'.repeat(s.lives)+'♡'.repeat(3-s.lives);const bar=el.querySelector('#arcade-timebar');bar.style.width=(100*Math.max(0,remain)/limit)+'%';bar.classList.toggle('urgent',remain<2);el.querySelector('#arcade-seconds').textContent=Math.max(0,remain).toFixed(1).replace('.',',')+' с';}
 function getMore(){if(prefetch||qs.length>=600)return prefetch;const offset=qs.length;const myRun=run;
  prefetch=call('mathoria_arcade',{p_action:'more',p_run:run,p_offset:offset}).then(r=>{if(alive()&&run===myRun&&qs.length===offset)qs.push(...r.questions);return true;}).catch(()=>false).finally(()=>{if(run===myRun)prefetch=null;});return prefetch;
 }
 async function next(){clear();if(!alive()||view!=='game')return;
  if(s.lives<=0||answers.length>=600){finish();return;}
  if(answers.length>=qs.length){el.querySelector('#arcade-feedback').textContent='Загружаем задания…';const ok=await getMore();if(!alive()||view!=='game')return;if(!ok||answers.length>=qs.length){finish();return;}}
  if(qs.length-answers.length<10)getMore();
  drawLines(el.querySelector('#arcade-canvas'),qs[answers.length].lines);limit=questionTime(answers.length);remain=limit;resetClock();accept=true;el.querySelector('#arcade-question-number').textContent='Вопрос '+(answers.length+1);update();
  document.addEventListener('visibilitychange',resetClock);
  timer=setInterval(()=>{if(!alive()||view!=='game'){clear();return;}tickClock();update();if(remain<=0)choose(0);},50);
 }
 const paused=()=>document.hidden||Boolean(document.querySelector('.break-dialog[open]'));
 function resetClock(){last=performance.now();clockPaused=paused();}
 function tickClock(){const now=performance.now(),isPaused=paused();if(!isPaused&&!clockPaused)remain-=Math.max(0,(now-last)/1000);last=now;clockPaused=isPaused;}
 function choose(choice){if(!accept||!alive()||view!=='game'||paused())return;tickClock();if(remain<=0)choice=0;accept=false;clear();const correct=choice===lineKind(qs[answers.length].lines);soundAnswer(correct);answers.push(choice);s=applyAnswer(s,correct);const fb=el.querySelector('#arcade-feedback');fb.textContent=correct?'✓ Верно':choice===0?'Время вышло · −1 жизнь':'Ошибка · −1 жизнь';fb.className='arcade-feedback '+(correct?'good':'bad');next();}
 async function finish(){if(!alive()||view!=='game')return;clear();await save();}
 async function save(){if(!alive()||!['game','retry'].includes(view))return;view='saving';shell('<h2>Сохраняем результат…</h2>');try{const r=await call('mathoria_arcade',{p_action:'finish',p_run:run,p_answers:answers});if(!alive())return;refreshHouse().catch(()=>{});view='result';info=r;statusError=false;
  shell(`<h2>Игра завершена</h2><div class="arcade-result-score">${Number(r.score)}</div><p style="text-align:center">Очки · Рекорд: ${Number(r.best)} · Лучшая серия: ${Number(r.max_streak)}</p><div class="notice">${r.earned?'🎁 Получена дополнительная порция еды для питомца!':r.reward_today?'Награда на сегодня уже получена.':'Набери 30 очков, чтобы получить сегодняшнюю дополнительную порцию.'}</div><button id="arcade-again" class="wide">Играть снова</button><button id="arcade-leave" class="secondary wide">К выбору игр</button>`);bind('arcade-again',menu);bind('arcade-leave',catalog);
 }catch(e){if(!alive())return;view='retry';shell('<h2>Не удалось сохранить результат</h2><p>Попробуй отправить его ещё раз.</p><button id="arcade-save" class="wide">Повторить</button>');bind('arcade-save',save);err(e);}}
 catalog();loadAllStatus();
}
