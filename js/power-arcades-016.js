import {call} from './api.js?v=004b';
import {renderFormula} from './math-view.js?v=004c';
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const names={mail:'Лисья почта',lab:'Лисья лаборатория'};
// Each new mathematical technique has its own time allowance. The floor is 6 s.
export function mailStage(round){return round<=10?1:round<=20?2:round<=35?3:round<=50?4:round<=70?5:6;}
export function mailTime(round,q){
 // Larger powers get extra reading/calculation time without making early squares slower.
 const extra=q&&q.exponent>=4&&[2,3,7,8].includes(q.base%10)?(q.exponent<=6?2: q.exponent<=10?3:4):0;
 const ranges=[[1,10,15,11],[11,20,11,9],[21,35,9,6],[36,50,11,8],[51,70,14,10],[71,90,12,8],[91,120,8,6]];
 for(const [a,b,x,y] of ranges)if(round<=b)return x+(y-x)*Math.max(0,(round-a)/(b-a))+extra;
 return 6+extra;
}
export const mailLessons={
 2:['Нулевая степень','Любое ненулевое число в нулевой степени равно 1. Не путай показатель 0 с основанием 0.','5^0 → 1; 8^0 → 1'],
 3:['Последняя цифра не меняется','Числа, оканчивающиеся на 0, 1, 5 и 6, при возведении в положительную степень сохраняют последнюю цифру.','5^7 → 5; 6^9 → 6'],
 4:['Две цифры по очереди','У четвёрки последние цифры 4, 6, 4, 6… У девятки — 9, 1, 9, 1… Нечётный показатель даёт первую цифру, чётный — вторую.','4^7 → 4; 9^8 → 1'],
 5:['Цикл из четырёх цифр','У степеней 2 цикл 2, 4, 8, 6; у 3 — 3, 9, 7, 1; у 7 — 7, 9, 3, 1; у 8 — 8, 4, 2, 6. Раздели показатель на 4: остаток 1, 2, 3 или 0 укажет номер цифры (0 — четвёртая).','3^5 → 3; 3^6 → 9'],
 6:['Смотри на последнюю цифру основания','Десятки и сотни не влияют на последнюю цифру степени. Для 23 используй цикл тройки; для 48 — цикл восьмёрки.','23^5 → 3; 48^6 → 4']
};
export function lastDigit(b,n){let v=1;for(let i=0;i<n;i++)v=(v*(b%10))%10;return v;}
export function recipeValue(q,moves){let n=q.start;const used=new Set();if(moves.length<1||moves.length>q.limit)throw Error('Неверное число ингредиентов');for(const id of moves){const c=q.cards.find(x=>x.id===id);if(!c||used.has(id))throw Error('Ингредиент уже использован');used.add(id);if(c.op==='mul')n+=c.e;else if(c.op==='div')n-=c.e;else if(c.op==='pow')n*=c.e;else throw Error('Неизвестная операция');}return n;}
const pow=(b,e)=>String.raw`${b}^{${e}}`;
export function recipeTex(q,moves){let tex=pow(q.base,q.start);for(const id of moves){const c=q.cards.find(x=>x.id===id);if(!c)continue;if(c.op==='mul')tex+=String.raw`\cdot ${pow(q.base,c.e)}`;else if(c.op==='div')tex=String.raw`\frac{${tex}}{${pow(q.base,c.e)}}`;else tex=String.raw`\left(${tex}\right)^{${c.e}}`;}return tex;}
const labels={mul:'Добавить множитель',div:'Разделить смесь',pow:'Возвести смесь в степень'};
export const cardTex=(q,c)=>c.op==='pow'?String.raw`(\ldots)^{${c.e}}`:String.raw`${c.op==='mul'?'\\times':'\\div'}${pow(q.base,c.e)}`;
function read(key){try{return JSON.parse(localStorage.getItem(key));}catch{return null;}}
function write(key,data){try{localStorage.setItem(key,JSON.stringify(data));return true;}catch{return false;}}
function erase(key){try{localStorage.removeItem(key);}catch{}}
export function openPowerArcade(el,back,game){
 const lab=game==='lab',name=names[game];
 let active=true,busy=false,view='menu',state=null,picks=[],left=0,last=0,clockPaused=false,timer=null,draft=null,seenLessons=new Set();
 const alive=()=>active&&el.isConnected,get=id=>el.querySelector('#'+id),bind=(id,fn)=>{const b=get(id);if(b)b.onclick=fn;};
 const paused=()=>document.hidden||Boolean(document.querySelector('.break-dialog[open]'));
 const key=()=>state?.id?'mathoria.powerarcade15.'+state.id:null;
 const round=()=>Number(state.rounds)+1;
 const lessonKey=stage=>key()+'.lesson.'+stage;
 const seenLesson=stage=>seenLessons.has(lessonKey(stage))||read(lessonKey(stage))===true;
 function clear(){if(timer!==null){clearInterval(timer);timer=null;document.removeEventListener('visibilitychange',visibility);window.removeEventListener?.('pagehide',hide);}}
 function tick(){const now=performance.now(),p=paused();if(!p&&!clockPaused)left=Math.max(0,left-(now-last)/1000);last=now;clockPaused=p;}
 function persist(){if(key()&&view==='play'&&!draft)write(key(),{round:round(),picks,left});}
 function visibility(){last=performance.now();clockPaused=paused();persist();}
 function hide(){if(view==='play'){if(!lab)tick();persist();}}
 function leave(){hide();active=false;clear();back();}
 function shell(html,exit=leave,label='← К играм',locked=false){
  if(!alive())return;
  el.innerHTML='<section class="panel power-arcade15"><div class="row spread"><button id="pa-back" class="secondary" '+(locked?'disabled':'')+'>'+label+'</button><span class="muted">Аркада</span></div>'+html+'<p id="pa-error" class="error" role="alert"></p></section>';
  bind('pa-back',exit);
 }
 function error(e){const p=get('pa-error');if(p)p.textContent=e?.message||'Не удалось связаться с сервером.';}
 function fox(text,pose='idle'){return '<div class="pa-fox"><img src="assets/fox/'+pose+'.webp" alt="Лисёнок"><p>'+esc(text)+'</p></div>';}
 function stats(){return '<div class="cafe-meters"><div><span>'+ (lab?'Эксперимент':'Посылка')+'</span><strong id="pa-round">'+round()+'</strong></div><div><span>Очки</span><strong id="pa-score">'+Number(state.score)+'</strong></div><div><span>'+ (lab?'Репутация':'Жизни')+'</span><strong id="pa-lives">'+((lab?'⭐':'❤️').repeat(state.lives)+(lab?'☆':'♡').repeat(3-state.lives))+'</strong></div></div>';}
 function menu(){
  clear();view='menu';draft=null;
  const s=state;
  shell('<h2>'+name+'</h2>'+fox(lab?'Попробуем приготовить магическое зелье.':'Рассортируем посылки по последней цифре!')+'<div class="arcade-menu-stats"><strong>Личный рекорд: '+Number(s?.best??0)+'</strong><span>'+(lab?'Достижение за 20 экспериментов':'Лучшая серия: '+Number(s?.best_streak??0))+'</span></div><p>'+(lab?'Достигни нужной степени: добавляй множители, дели смесь или возводи её в степень. Можно найти разные рецепты. Время не ограничено. После 20 экспериментов игра продолжается.':'Определи последнюю цифру значения степени и отправь посылку в нужную ячейку. Конвейер постепенно ускоряется. Можно использовать циклы последних цифр.')+'</p>'+(s?.active?'<p class="notice">Сохранено: '+Number(s.rounds)+' · очки '+Number(s.score)+(lab?' · звёзды ':' · жизни ')+Number(s.lives)+'</p>':'')+'<button class="wide" id="pa-start">'+(s?.active?'Продолжить · '+(lab?'эксперимент ':'посылка ')+round():'Играть')+'</button>'+(s?.result?'<button class="secondary wide" id="pa-last">Последний результат</button>':''));
  bind('pa-start',start);bind('pa-last',()=>showResult(s.result));
 }
 async function status(){try{const r=await call('mathoria_game15',{p_game:game,p_action:'status'});if(alive()&&view==='menu'&&!busy){state=r;menu();}}catch(e){if(alive()&&view==='menu')error(e);}}
 async function start(){
  if(!alive()||busy||view!=='menu')return;busy=true;get('pa-start').disabled=true;
  try{const r=await call('mathoria_game15',{p_game:game,p_action:'start'});if(!alive())return;state=r;busy=false;if(r.result){showResult(r.result);return;}prepare();}
  catch(e){if(alive()){get('pa-start').disabled=false;error(e);}busy=false;}
 }
 function prepare(){
  clear();if(!alive())return;
  if(state.result){showResult(state.result);return;}
  view='play';draft=null;
  const q=state.question,stored=key()&&read(key()),valid=stored?.round===round();
  picks=valid&&Array.isArray(stored.picks)?stored.picks.filter((x,i,a)=>q.cards?.some(c=>c.id===x)&&a.indexOf(x)===i).slice(0,q.limit):[];
  left=lab?0:valid&&Number.isFinite(stored.left)?Math.max(0,Math.min(mailTime(round(),q),stored.left)):mailTime(round(),q);
  if(valid&&stored.pending!==undefined){draft={round:round(),move:stored.pending,picks:[...picks],left};if(lab)drawLab();submit();return;}
  if(lab)drawLab();else drawMail();
 }
 function lockLab(locked){
  el.querySelectorAll('[data-card]').forEach(b=>{b.disabled=locked||picks.includes(Number(b.dataset.card))||picks.length>=state.question.limit;});
  get('lab-undo').disabled=get('lab-reset').disabled=locked||!picks.length;
  get('lab-brew').disabled=locked||!picks.length;
  get('pa-back').disabled=locked;get('pa-finish').disabled=locked;
 }
 function drawLab(){
  const q=state.question;
  // Keep the same panel, footer and action bar from round to round.
  if(!get('lab-board')){
   shell('<div id="lab-board" class="lab-board">'+stats()+'<div class="pa-fox lab-status"><img id="lab-fox" src="assets/fox/idle.webp" alt="Лисёнок"><p id="lab-feedback" role="status">Собери смесь нужной силы.</p></div><div class="lab-potions"><div><span id="lab-left-label">Твоя смесь</span><div id="lab-left"></div></div><div><span id="lab-right-label">Нужная сила</span><div id="lab-right"></div></div></div><p class="muted lab-instruction" id="lab-instruction"></p><div class="lab-cards" id="lab-cards"></div><div class="lab-recipe"><div class="lab-recipe-main"><strong id="lab-count"></strong><div id="lab-expression"></div><p id="lab-steps" class="muted"></p></div><div class="row lab-recipe-actions"><button class="secondary" id="lab-undo">↶ Отменить</button><button class="secondary" id="lab-reset">Очистить</button></div></div><div id="lab-badges"></div><div class="lab-primary"><button id="lab-brew" class="wide">Проверить зелье</button><button id="pa-next" class="wide" hidden>Следующий эксперимент</button><button id="lab-retry" class="wide" hidden>Повторить отправку</button></div><button id="pa-finish" class="secondary wide">Завершить игру</button></div>',leave,'← Сохранить и выйти');
   bind('lab-undo',()=>{if(view==='play'&&!busy&&!paused()){picks.pop();updateLab();}});
   bind('lab-reset',()=>{if(view==='play'&&!busy&&!paused()){picks=[];updateLab();}});
   bind('lab-brew',()=>answer([...picks]));bind('lab-retry',submit);bind('pa-finish',askFinish);
   bind('pa-next',()=>{if(view==='feedback'&&!busy&&!paused())state.result?showResult(state.result):prepare();});
  }
  get('pa-round').textContent=round();get('pa-score').textContent=Number(state.score);get('pa-lives').textContent='⭐'.repeat(state.lives)+'☆'.repeat(3-state.lives);
  get('lab-fox').src='assets/fox/idle.webp';get('lab-feedback').textContent='Собери смесь нужной силы.';
  get('lab-left-label').textContent='Твоя смесь';get('lab-right-label').textContent='Нужная сила';
  get('lab-left').innerHTML=renderFormula(pow(q.base,q.start));get('lab-right').innerHTML=renderFormula(pow(q.base,q.target));
  get('lab-instruction').textContent='Используй не более '+q.limit+' ингредиентов. Каждый — только один раз. Порядок важен.';
  get('lab-cards').innerHTML=q.cards.map(c=>'<button class="lab-card secondary" data-card="'+c.id+'"><span class="lab-bottle" data-op="'+c.op+'">⚗️</span><small>'+labels[c.op]+'</small>'+renderFormula(cardTex(q,c))+'</button>').join('');
  el.querySelectorAll('[data-card]').forEach(b=>b.onclick=()=>{if(paused()||view!=='play'||busy||b.disabled||picks.length>=q.limit)return;picks.push(Number(b.dataset.card));updateLab();});
  get('lab-badges').innerHTML='';get('pa-error').textContent='';get('lab-brew').hidden=false;get('lab-brew').textContent='Проверить зелье';get('pa-next').hidden=true;get('lab-retry').hidden=true;
  updateLab();
 }
 function updateLab(){
  if(view!=='play'||!alive())return;
  const q=state.question;
  lockLab(false);
  el.querySelectorAll('[data-card]').forEach(b=>b.classList.toggle('selected',picks.includes(Number(b.dataset.card))));
  get('lab-count').textContent='Твой рецепт · '+picks.length+'/'+q.limit;
  get('lab-expression').innerHTML=renderFormula(recipeTex(q,picks));
  get('lab-steps').textContent=picks.length?picks.map(id=>labels[q.cards.find(c=>c.id===id).op]).join(' → '):'Выбери ингредиенты';
  persist();
 }
 function lockMail(locked,lockNav=locked){
  el.querySelectorAll('[data-bin]').forEach(b=>b.setAttribute('aria-disabled',String(locked)));
  get('pa-back').disabled=lockNav;get('pa-finish').disabled=lockNav;
 }
 function drawMail(){
  const q=state.question,rec=state.receipt;
  const label=rec&&Number(rec.round)===Number(state.rounds)?(rec.actual===-1?'Время вышло. ':rec.correct?'✓ Верно! ':'Ошибка. ')+'Последняя цифра: '+rec.expected:'Найди последнюю цифру.';
  // Mount the tall game once. Never replace it with a short loading screen
  // while an answer is checked, or replace the ten answer buttons.
  if(!get('mail-formula')){
   shell(stats()+'<div class="pa-fox mail-feedback-panel"><img id="mail-fox" src="assets/fox/idle.webp" alt="Лисёнок"><div><p id="mail-feedback" role="status"></p><button id="mail-retry" class="secondary" hidden>Повторить отправку</button></div></div><div class="pa-timer"><strong id="mail-clock"></strong><span>До отправления</span></div><div class="arcade-time"><i id="mail-bar"></i></div><div class="mail-conveyor"><div class="mail-parcel" id="mail-parcel"><span>📦</span><div id="mail-formula"></div></div><div id="mail-lesson" class="mail-lesson" hidden></div></div><p class="muted">Выбери ячейку с последней цифрой.</p><div class="mail-bins">'+Array.from({length:10},(_,i)=>'<button data-bin="'+i+'" class="secondary"><span>📬</span><strong>'+i+'</strong></button>').join('')+'</div><p class="pa-streak" id="mail-streak"></p><div id="mail-badges"></div><button class="secondary wide" id="pa-finish">Завершить игру</button>',leave,'← Сохранить и выйти');
   el.querySelectorAll('[data-bin]').forEach(b=>b.onclick=()=>{if(paused()||view!=='play'||busy)return;tick();answer(left<=0?-1:Number(b.dataset.bin));});
   bind('pa-finish',askFinish);bind('mail-retry',submit);
  }
  get('pa-round').textContent=round();get('pa-score').textContent=Number(state.score);get('pa-lives').textContent='❤️'.repeat(state.lives)+'♡'.repeat(3-state.lives);
  get('mail-fox').src='assets/fox/'+(rec?.correct?'happy':'idle')+'.webp';get('mail-feedback').textContent=label;
  get('mail-streak').textContent='🔥 Серия: '+Number(state.streak);
  get('mail-retry').hidden=true;get('pa-error').textContent='';
  get('mail-formula').innerHTML=renderFormula(pow(q.base,q.exponent));
  get('mail-badges').innerHTML=badgeMarkup(rec);
  get('mail-lesson').hidden=true;get('mail-parcel').hidden=false;lockMail(false);
  const currentStage=mailStage(round());
  const stage=currentStage>=2&&!seenLesson(2)?2:currentStage,lesson=mailLessons[stage];
  if(lesson&&!seenLesson(stage)){
   view='lesson';get('mail-parcel').hidden=true;const box=get('mail-lesson');box.hidden=false;
   const [title,body,example]=lesson;
   box.innerHTML='<h3>'+esc(title)+'</h3><p>'+esc(body)+'</p>'+renderFormula(example.replaceAll('→',String.raw`\to`).replaceAll(';',String.raw`\qquad`))+'<button id="mail-lesson-next" class="wide">Продолжить</button>';
   get('mail-clock').textContent='Пауза';get('mail-bar').style.width='100%';lockMail(true,false);
   bind('mail-lesson-next',()=>{if(!alive()||view!=='lesson'||paused())return;seenLessons.add(lessonKey(stage));write(lessonKey(stage),true);view='play';drawMail();});
   return;
  }
  last=performance.now();clockPaused=paused();let savedAt=last;
  const paint=()=>{if(!get('mail-clock'))return;get('mail-clock').textContent=Math.max(0,left).toFixed(1).replace('.',',')+' с';get('mail-bar').style.width=100*left/mailTime(round(),q)+'%';};
  paint();persist();document.addEventListener('visibilitychange',visibility);window.addEventListener?.('pagehide',hide);
  timer=setInterval(()=>{if(!alive()||view!=='play'){clear();return;}tick();paint();if(performance.now()-savedAt>=1000){persist();savedAt=performance.now();}if(left<=0&&!paused())answer(-1);},100);
 }
 function badgeMarkup(rec){return Array.isArray(rec?.badges)&&rec.badges.length?'<p class="notice">🏆 '+rec.badges.map(esc).join(' · ')+'</p>':'';}
 function answer(move){if(!alive()||busy||view!=='play'||draft||paused())return;draft={round:round(),move,picks:[...picks],left};submit();}
 async function submit(){
  if(!draft||busy||!alive())return;
  busy=true;clear();view='saving';const sent=draft,stored=write(key(),{round:sent.round,picks:sent.picks,left:sent.left,pending:sent.move});
  const inlineMail=!lab&&!!get('mail-formula'),inlineLab=lab&&!!get('lab-board');
  if(inlineLab){lockLab(true);get('lab-brew').hidden=false;get('lab-brew').textContent='Проверяем…';get('lab-retry').hidden=true;get('pa-error').textContent='';}
  else if(inlineMail){lockMail(true);get('mail-clock').textContent='Отправляем…';get('mail-retry').hidden=true;get('pa-error').textContent='';}
  else shell('<h2>Сохраняем результат…</h2>',()=>{},'← К играм',true);
  try{const r=await call('mathoria_game15',{p_game:game,p_action:'answer',p_run:state.id,p_round:sent.round,p_move:sent.move});if(!alive())return;
   if(Number(r.rounds)<sent.round)throw Error('Сервер не подтвердил результат');
   const prevKey=key(),d=read(prevKey);if(!d||d.round<=r.rounds)erase(prevKey);state=r;draft=null;busy=false;
   if(lab&&r.receipt?.round===sent.round&&r.rounds===sent.round)feedback(r.receipt);else if(r.result)showResult(r.result);else prepare();
  }catch(e){if(!alive())return;busy=false;draft=sent;view='retry';if(inlineLab){lockLab(true);get('pa-back').disabled=false;get('lab-feedback').textContent=stored?'Ответ сохранён. Повтори отправку.':'Не удалось отправить ответ.';get('lab-brew').hidden=true;get('lab-retry').hidden=false;error(e);return;}if(inlineMail){lockMail(true,false);get('mail-clock').textContent='Пауза';get('mail-feedback').textContent=stored?'Ответ сохранён на устройстве. Повтори отправку.':'Не удалось отправить ответ. Попробуй ещё раз.';get('mail-retry').hidden=false;get('pa-finish').disabled=true;error(e);return;}shell('<h2>Нет подтверждения от сервера</h2><p>'+(stored?'Ответ сохранён на устройстве. Можно вернуться позже.':'Попробуй повторить отправку, пока страница открыта.')+'</p><button class="wide" id="pa-retry">Повторить отправку</button>',leave,'← Сохранить и выйти');bind('pa-retry',submit);error(e);}
 }
 function feedback(rec){
  clear();view='feedback';
  const q=rec.question;
  // No short loading/feedback screen, even if the response arrives slowly.
  if(!get('lab-board')){view='play';drawLab();view='feedback';}
  el.querySelectorAll('[data-card]').forEach(b=>b.disabled=true);
  get('lab-undo').disabled=get('lab-reset').disabled=true;
  get('pa-back').disabled=false;get('pa-finish').disabled=!!state.result;
  get('pa-round').textContent=Number(rec.round);get('pa-score').textContent=Number(state.score);get('pa-lives').textContent='⭐'.repeat(state.lives)+'☆'.repeat(3-state.lives);
  get('lab-fox').src='assets/fox/'+(rec.correct?'happy':'idle')+'.webp';
  get('lab-feedback').textContent=rec.correct?'✓ Эксперимент успешен!':'Сила зелья не совпала.';
  get('lab-left-label').textContent='Получилось';get('lab-right-label').textContent='Нужно';
  get('lab-left').innerHTML=renderFormula(pow(rec.base,rec.actual));get('lab-right').innerHTML=renderFormula(pow(rec.base,rec.expected));
  if(!rec.correct){get('lab-count').textContent='Один из верных рецептов';get('lab-expression').innerHTML=renderFormula(recipeTex(q,rec.solution??[]));get('lab-steps').textContent='Сравни с целью';}
  get('lab-badges').innerHTML=badgeMarkup(rec);
  get('lab-brew').hidden=true;get('lab-retry').hidden=true;get('pa-next').hidden=false;get('pa-next').textContent=state.result?'Итоги игры':'Следующий эксперимент';
  get('pa-error').textContent='';
 }
 function askFinish(){if(typeof window.confirm==='function'&&!window.confirm('Завершить попытку? Пройденные этапы войдут в итог.'))return;finish();}
 async function finish(){
  if(busy||!alive()||!state?.id)return;busy=true;clear();view='saving';shell('<h2>Сохраняем итог…</h2>',()=>{},'← К играм',true);
  try{const r=await call('mathoria_game15',{p_game:game,p_action:'finish',p_run:state.id});if(!alive())return;erase(key());state=r;showResult(r.result);}
  catch(e){if(alive()){view='retry-finish';shell('<h2>Не удалось завершить попытку</h2><p>Пройденные этапы сохранены.</p><button class="wide" id="pa-retry">Повторить</button>',leave,'← Сохранить и выйти');bind('pa-retry',finish);error(e);}}finally{busy=false;}
 }
 function showResult(r){
  if(!r)return;clear();view='result';
  shell(fox('Отличная работа!','happy')+'<h2>Итоги игры</h2><div class="arcade-result-score">'+Number(r.score)+'</div><p class="cafe-center">Личный рекорд: '+Number(r.best)+'</p><div class="cafe-order-table"><div><span>'+ (lab?'Экспериментов':'Посылок')+'</span><strong>'+Number(r.rounds)+'</strong></div><div><span>Верно</span><strong>'+Number(r.correct)+'</strong></div><div><span>Лучшая серия</span><strong>'+Number(r.max_streak)+'</strong></div></div><p class="notice">'+(r.earned?'🎁 Дополнительная порция еды получена!':r.reward_today?'Награда аркад сегодня уже получена.':'30 очков — дополнительная порция еды.')+'</p><button class="wide" id="pa-again">Играть снова</button><button class="secondary wide" id="pa-leave">К выбору игр</button>');
  bind('pa-again',()=>{menu();status();});bind('pa-leave',leave);
 }
 menu();status();
}
