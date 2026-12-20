import {call} from './api.js?v=004b';
export const ANSWERS=['Параллельны','Перпендикулярны','Пересекаются','Совпадают'];
export const questionTime=n=>3+7*Math.pow(.94,Math.max(0,n));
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
 let active=true,view='menu',busy=false,run=null,qs=[],answers=[],s=initialGame(),remain=0,last=0,timer=null,prefetch=null,accept=false,info=null,limit=0;
 const alive=()=>active&&el.isConnected;
 const clear=()=>{if(timer!==null)clearInterval(timer);timer=null;accept=false;};
 const bind=(id,fn)=>{const b=el.querySelector('#'+id);if(b)b.onclick=fn;};
 function leave(){active=false;clear();back();}
 function shell(html,playing=false){if(!alive())return;el.innerHTML=`<section class="panel arcade-shell"><div class="row spread"><button id="arcade-back" class="secondary">${playing?'Завершить игру':fromRoom?'← В комнату':'← Главная'}</button><span class="muted">Аркада</span></div>${html}<p class="error" id="arcade-error" role="alert"></p></section>`;bind('arcade-back',playing?finish:leave);}
 function err(e){const n=el.querySelector('#arcade-error');if(n)n.textContent=e?.message||'Не удалось связаться с сервером.';}
 function menu(){view='menu';clear();shell(`<h2>Прямые</h2><div class="arcade-menu-preview"><canvas id="arcade-example" width="640" height="400" aria-label="Пример расположения прямых"></canvas></div><div class="arcade-menu-stats"><strong>Личный рекорд: ${Number(info?.best??0)}</strong><span>${info?.reward_today?'✓ Награда сегодня получена':'30 очков — дополнительная порция еды (1 раз в день)'}</span></div><p>3 жизни. Определи взаимное расположение прямых, даже если их видимые части не соприкасаются. Таймер начинается с 10 секунд и плавно ускоряется.</p><p class="muted">+1 за ответ · +10 за каждые 5 подряд · +20 вместо +10 за каждые 10 подряд.</p><button id="arcade-start" class="wide" ${busy?'disabled':''}>Играть</button>`);drawLines(el.querySelector('#arcade-example'),[[50,150,270,50],[110,10,178,160]]);bind('arcade-start',start);}
 async function loadMenu(){menu();try{info=await call('mathoria_arcade',{p_action:'status'});if(alive()&&view==='menu'&&!busy)menu();}catch(e){if(alive()&&view==='menu')err(e);}}
 async function start(){if(busy||!alive())return;busy=true;const b=el.querySelector('#arcade-start');if(b)b.disabled=true;
 try{const r=await call('mathoria_arcade',{p_action:'start'});if(!alive())return;run=r.id;qs=r.questions;answers=[];s=initialGame();view='game';prefetch=null;gameShell();next();}
 catch(e){err(e);if(b?.isConnected)b.disabled=false;}finally{busy=false;}}
 function gameShell(){shell(`<div class="arcade-header"><div><span>Очки</span><strong id="arcade-score">0</strong></div><div><span>Серия</span><strong id="arcade-streak">0</strong></div><div><span>Жизни</span><strong id="arcade-lives">❤️❤️❤️</strong></div></div><div class="arcade-time"><i id="arcade-timebar"></i></div><div class="arcade-time-text" id="arcade-seconds">10,0 с</div><div class="arcade-board"><canvas id="arcade-canvas" width="640" height="400" aria-label="Две прямые: синяя сплошная и жёлтая пунктирная"></canvas></div><div class="arcade-answers">${ANSWERS.map((x,i)=>`<button id="arcade-choice-${i+1}" class="arcade-choice a-${i+1}">${x}</button>`).join('')}</div><p id="arcade-feedback" class="arcade-feedback" role="status"></p>`,true);for(let i=1;i<=4;i++)bind('arcade-choice-'+i,()=>choose(i));}
 function update(){if(!alive()||view!=='game')return;el.querySelector('#arcade-score').textContent=s.score;el.querySelector('#arcade-streak').textContent='🔥 '+s.streak;el.querySelector('#arcade-lives').textContent='❤️'.repeat(s.lives)+'♡'.repeat(3-s.lives);const bar=el.querySelector('#arcade-timebar');bar.style.width=(100*Math.max(0,remain)/limit)+'%';bar.classList.toggle('urgent',remain<2);el.querySelector('#arcade-seconds').textContent=Math.max(0,remain).toFixed(1).replace('.',',')+' с';}
 function getMore(){if(prefetch||qs.length>=600)return prefetch;const offset=qs.length;const myRun=run;
  prefetch=call('mathoria_arcade',{p_action:'more',p_run:run,p_offset:offset}).then(r=>{if(alive()&&run===myRun&&qs.length===offset)qs.push(...r.questions);return true;}).catch(()=>false).finally(()=>{if(run===myRun)prefetch=null;});return prefetch;
 }
 async function next(){clear();if(!alive()||view!=='game')return;
  if(s.lives<=0||answers.length>=600){finish();return;}
  if(answers.length>=qs.length){el.querySelector('#arcade-feedback').textContent='Загружаем задания…';const ok=await getMore();if(!alive()||view!=='game')return;if(!ok||answers.length>=qs.length){finish();return;}}
  if(qs.length-answers.length<10)getMore();
  drawLines(el.querySelector('#arcade-canvas'),qs[answers.length].lines);limit=questionTime(s.correct);remain=limit;last=performance.now();accept=true;update();
  timer=setInterval(()=>{if(!alive()||view!=='game'){clear();return;}const now=performance.now();if(!document.hidden&&!document.querySelector('.break-dialog[open]'))remain-=Math.min(1,(now-last)/1000);last=now;update();if(remain<=0)choose(0);},50);
 }
 function choose(choice){if(!accept||view!=='game'||document.querySelector('.break-dialog[open]'))return;accept=false;clear();const correct=choice===lineKind(qs[answers.length].lines);answers.push(choice);s=applyAnswer(s,correct);const fb=el.querySelector('#arcade-feedback');fb.textContent=correct?'✓ Верно':choice===0?'Время вышло · −1 жизнь':'Ошибка · −1 жизнь';fb.className='arcade-feedback '+(correct?'good':'bad');next();}
 async function finish(){if(!alive()||view==='saving'||view==='result')return;view='saving';clear();shell('<h2>Сохраняем результат…</h2>');bind('arcade-back',()=>{});await save();}
 async function save(){if(!alive())return;view='saving';try{const r=await call('mathoria_arcade',{p_action:'finish',p_run:run,p_answers:answers});if(!alive())return;view='result';info=r;
  shell(`<h2>Игра завершена</h2><div class="arcade-result-score">${Number(r.score)}</div><p style="text-align:center">Очки · Рекорд: ${Number(r.best)} · Лучшая серия: ${Number(r.max_streak)}</p><div class="notice">${r.earned?'🎁 Получена дополнительная порция еды для питомца!':r.reward_today?'Награда на сегодня уже получена.':'Набери 30 очков, чтобы получить сегодняшнюю дополнительную порцию.'}</div><button id="arcade-again" class="wide">Играть снова</button><button id="arcade-leave" class="secondary wide">${fromRoom?'Вернуться в комнату':'На главную'}</button>`);bind('arcade-again',menu);bind('arcade-leave',leave);
 }catch(e){if(!alive())return;view='retry';shell('<h2>Не удалось сохранить результат</h2><p>Попробуй отправить его ещё раз.</p><button id="arcade-save" class="wide">Повторить</button>');bind('arcade-save',save);err(e);}}
 loadMenu();
}
