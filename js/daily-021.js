import {refreshHouse} from './house-021.js?v=021';
import {wardrobeRequest,activeEvent,eventProgress,wardrobeState} from './wardrobe-021.js?v=021';
import {playReward} from './audio-021.js?v=021';
import {winterActive} from './winter-021.js?v=021';
import {call} from './api.js?v=004b';
import {renderFormula} from './math-view.js?v=004c';
import {renderStimulus} from './statistics-011b.js';
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const topics=['Мир степеней','Большие и малые числа','Одночлены','Многочлены','Разложение на множители','Статистика','Разность квадратов','Квадрат суммы и разности','Куб суммы и разности','Сумма и разность кубов'];
import katex from '../vendor/katex.js';
// Keep ordinary parentheses so KaTeX can break between terms on small screens.
function option(o){
 if(!o?.formula)return esc(o?.text);
 const tex=o.formula.replace(/\\(?:left|right)/g,'');
 try{return '<span class="formula-block"><span class="formula-scroll">'+katex.renderToString(tex,{displayMode:true,trust:false})+'</span></span>';}catch{return renderFormula(o.formula);}
}
const streaks=s=>`<div class="daily-streaks"><div><strong>🔥 ${Number(s?.current??0)}</strong><span>Серия идеальных дней</span></div><div><strong>${Number(s?.best??0)}</strong><span>Лучшая серия</span></div></div>`;
export const validChoice=(choice,q)=>Number.isInteger(choice)&&choice>=1&&choice<=(q?.options?.length??0);
const questionHTML=(q,interactive=false)=>`<p class="muted">${esc(topics[Number(q.topic)-1]??'Повторение')}</p><h3 class="power-question">${esc(q.question)}</h3>${q.formula?renderFormula(q.formula):''}${renderStimulus(q,interactive)}`;
export function openDaily(el,back){
 let state=null,active=true,busy=false;
 const alive=()=>active&&el.isConnected;
 const bind=(id,fn)=>{const b=el.querySelector('#'+id);if(b)b.onclick=fn;};
 function shell(html){if(!alive())return;el.innerHTML=`<section class="panel daily-shell"><button class="secondary" id="daily-back">← Главная</button><h2 class="daily-title">Задачи дня</h2>${html}<p class="error" id="daily-error" role="alert"></p></section>`;bind('daily-back',()=>{active=false;back();});}
 async function request(action,args={}){if(busy||!alive())return;busy=true;const controls=[...el.querySelectorAll('button,input')].map(b=>[b,b.disabled]);controls.forEach(([b])=>b.disabled=true);try{const r=await call('mathoria_daily',{p_action:action,...args});if(alive()){const justFinished=action==='answer'&&!state?.finished&&r.finished;state=r;draw(justFinished);}}catch(e){if(alive())el.querySelector('#daily-error').textContent=e.message||'Не удалось загрузить задания.';}finally{busy=false;controls.forEach(([b,disabled])=>{if(b.isConnected)b.disabled=disabled;});}}
 function eventResult(justFinished=false){
  const host=el.querySelector('#daily-winter-result');if(!host)return;
  const before=activeEvent(wardrobeState());
  wardrobeRequest().then(data=>{
   if(!alive()||!host.isConnected||el.querySelector('#daily-winter-result')!==host)return;
   const event=activeEvent(data);if(!event||(!event.earned&&!event.completed_today))return;
   if(justFinished&&before?.earned===false&&event.earned&&event.completed_today){host.classList.add('gift21');playReward(4);}
   const {value,target}=eventProgress(event);
   host.hidden=false;
   host.innerHTML=event.earned
    ? '<strong>🎁 '+(before?.earned?'Костюм и сани уже в коллекции!':'Костюм Деда Мороза и сани получены!')+'</strong><p>Наряд в гардеробе, сани в коллекции транспорта.</p>'
    : '<strong>❄ Новогоднее приключение · '+value+' из '+target+' дней</strong><p>Сегодняшние задачи засчитаны. Загляни завтра!</p>';
  }).catch(()=>{});
 }
 function draw(justFinished=false){
  if(state.finished){if(justFinished)refreshHouse().catch(()=>{});const perfect=Number(state.score)===5;shell(`<div class="daily-score">${Number(state.score)}/5</div><h3 style="text-align:center">${perfect?'Идеальный день!':'Сегодняшняя попытка завершена'}</h3><p class="muted">Следующий набор заданий будет доступен завтра.</p>${streaks(state.streak)}<div id="daily-winter-result" class="wardrobe-event-note" hidden></div><div class="daily-review"><h3>Разбор заданий</h3>${(state.review??[]).map((q,i)=>`<article><strong>${i+1}. ${q.correct?'✓ Верно':'× Ошибка'}</strong>${questionHTML(q)}<div>Твой ответ: ${option(q.options?.[Number(q.chosen)-1])}</div>${!q.correct?`<p>Правильный ответ: <strong>${option(q.options?.[Number(q.answer)-1])}</strong></p>`:''}<p class="muted">${esc(q.explanation)}</p></article>`).join('')}</div><button class="wide secondary" id="daily-home">На главную</button>`);bind('daily-home',()=>{active=false;back();});eventResult(justFinished);return;}
  if(!state.id){shell(`<div class="notice">5 заданий из разных пройденных тем. Одна попытка в сутки. Без подсказок. Ответы и разбор — после всех пяти задач.</div>${streaks(state.streak)}<p>Для продолжения серии реши все пять правильно. Выходные не прерывают серию.</p><button class="wide" id="daily-start">Начать</button>`);bind('daily-start',()=>request('start'));return;}
  const q=state.question;if(!q){shell('<p>Не удалось получить задание.</p><button id="daily-retry">Повторить</button>');bind('daily-retry',()=>request('status'));return;}
  shell(`<div class="question-progress"><strong>Задание ${Number(state.count)+1} из 5</strong><span class="muted">Без подсказок</span></div><div class="answer-track daily-progress">${Array.from({length:5},(_,i)=>`<span class="${i<state.count?'study-answered':''}">${i<state.count?'•':'·'}</span>`).join('')}</div><div class="question-area">${questionHTML(q,true)}<form id="daily-answer"><div class="stat-choices">${q.options.map((o,i)=>`<label><input type="radio" required name="daily-choice" value="${i+1}"><span>${option(o)}</span></label>`).join('')}</div><button type="submit" class="wide">${state.count===4?'Завершить':'Подтвердить ответ'} →</button></form></div>`);
  el.querySelectorAll('[data-data-index]').forEach(b=>b.onclick=()=>{const marked=b.getAttribute('aria-pressed')!=='true';b.setAttribute('aria-pressed',String(marked));b.classList.toggle('marked',marked);});
  el.querySelector('#daily-answer').onsubmit=e=>{e.preventDefault();const choice=Number(e.target.querySelector('input:checked')?.value);if(validChoice(choice,q))request('answer',{p_attempt:state.id,p_question:q.id,p_choice:choice});};
 }
 shell('<p>Загрузка…</p><button id="daily-retry" class="secondary">Повторить</button>');bind('daily-retry',()=>request('status'));request('status');
}
export async function teacherDaily(el){
 if(!el)return;
 el.innerHTML='<h2>Задачи дня</h2><p class="muted">Результаты, серии идеальных дней и активность за 30 дней.</p><label for="daily-class">Класс</label><select id="daily-class"><option value="">Все классы</option></select><div id="daily-report">Загрузка…</div><button class="secondary" id="daily-refresh">Обновить</button>';
 const sel=el.querySelector('#daily-class'),report=el.querySelector('#daily-report');let rows=[];
 function show(){report.innerHTML=rows.filter(r=>!sel.value||r.class_name===sel.value).map(r=>`<div class="daily-teacher-row"><strong>${esc(r.login)} · ${esc(r.class_name)}</strong><p>Сегодня: ${r.state==='finished'?Number(r.score)+'/5':r.state==='in_progress'?'В процессе ('+Number(r.answered)+'/5)':'Не начал'}</p><p class="muted">Серия: ${Number(r.streak?.current??0)} · Рекорд: ${Number(r.streak?.best??0)} · Завершено за 30 дней: ${Number(r.completed_30)}</p></div>`).join('')||'Нет данных в назначенных классах.';}
 async function load(){try{rows=await call('mathoria_teacher_daily');const old=sel.value;sel.innerHTML='<option value="">Все классы</option>'+[...new Set(rows.map(r=>r.class_name))].map(c=>`<option value="${esc(c)}">${esc(c)}</option>`).join('');sel.value=old;show();}catch{report.textContent='Не удалось загрузить результаты.';}}
 sel.onchange=show;el.querySelector('#daily-refresh').onclick=load;await load();
}
