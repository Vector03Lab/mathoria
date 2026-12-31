import {refreshHouse} from './house-021.js?v=021';
import {feedback as soundAnswer} from './audio-021.js?v=021';
import {worlds} from './worlds-018.js?v=018';
import {algebraContent} from './algebra-content-014.js';
import {fsuRoute,fsuContent} from './fsu-content-017a.js?v=017a';
import {call} from './api.js?v=004b';
import {stages} from './rules.js?v=004b';
import {templates,templateIndex,pathD,emblem} from './path.js?v=004b';
import {adventures} from './adventures.js?v=004b';
import {renderFormula} from './math-view.js?v=004c';
import {petReact} from './pet.js?v=007';
import {mountReflection} from './reflection-018.js?v=018';
export const statRoute='algebra-2-4';
export const statRanks=[
 ['Вариационные ряды','Выборка и совокупность','Упорядочиваем данные','Варианты и объём выборки'],
 ['Абсолютная частота','Считаем повторения','Читаем частоты','Находим пропуск'],
 ['Относительная частота','Доля и дробь','Десятичные дроби и проценты','Связь доли и частоты'],
 ['Сбор и представление данных','Из ряда в таблицу','Читаем данные по условию','Обновляем таблицу'],
 ['Таблица частот','Проверяем объём выборки','Связываем абсолютную и относительную частоты','Ищем несогласованные данные'],
 ['Полигон частот','Читаем координаты','Строим полигон','Анализируем полигон'],
 ['Анализ информации','Доля по условию','Сравнение частот','Обоснованные выводы'],
 ['Комплексные задачи','Выборки и частоты','Таблицы и графики','Интерпретация данных']
];
const percentComic=()=>`<div class="stat-percent-comic"><div><img src="assets/fox/idle.webp" alt="Лисёнок"><p>Мне нужно приготовить 18% от 50 заказов. Как посчитать быстрее?</p></div><div><img src="assets/fox/happy.webp" alt="Лисёнок"><p>Поменяю местами процент и число: 50% от 18 — это 9!</p></div><p class="stat-percent-rule">a% от b = b% от a. Например, 16% от 25 = 25% от 16 = 4.</p></div>`;
const statLessons=[
 ['Генеральная совокупность — все объекты исследования. Случайная выборка — часть этих объектов, отобранная случайным образом. Например, 10 случайно выбранных учеников из параллели.','В вариационном ряду числа записывают по неубыванию. Например, 3, 1, 3, 2 превращаются в 1, 2, 3, 3.','Варианта обозначается x. В выборке 1, 2, 2, 4 объём равен 4, а различных вариант три: 1, 2, 4.'],
 ['Абсолютная частота n показывает, сколько раз встретилась варианта x. В ряду 1, 3, 3, 4 для x = 3 абсолютная частота n = 2.','Чтобы найти объём выборки N, сложи все абсолютные частоты n. Например, 2 + 3 + 4 = 9.','Чтобы восстановить пропущенную частоту, вычти известные частоты из объёма. Например, 10 − 2 − 5 = 3.'],
 ['Относительная частота w — отношение абсолютной частоты n к объёму выборки N. Например, при n = 3 и N = 12 получаем w = 0,25.','Относительная частота w = 0,25 означает 25%. Чтобы выразить w в процентах, умножь долю на 100%.','Если объём выборки равен 20, а w = 30% = 0,3, абсолютная частота n = 20 · 0,3 = 6.'],
 ['Собери значения в таблицу: для каждой варианты посчитай её повторения. Например, из 1, 1, 2 получаем частоты 2 и 1.','Выбери нужные варианты и сложи их абсолютные частоты.','Если в выборку добавили число 5 два раза, увеличь абсолютную частоту варианты 5 на 2.'],
 ['Сумма абсолютных частот должна равняться объёму выборки. Например, 4 + 5 + 2 = 11, а не 10.','Сумма относительных частот равна 1, или 100%. Если объём выборки равен 10, то w = 20% = 0,2 и n = 2.','Для каждой варианты проверяй соответствие n и w. Например, при объёме выборки 20 и n = 4 получаем w = 0,2 = 20%.'],
 ['На полигоне горизонтальная ось x показывает варианты, вертикальная ось n — абсолютные частоты. Точка (2; 5) означает, что число 2 встретилось 5 раз.','Поставь точки по данным таблицы. Например, для варианты 3 с частотой 4 отметь (3; 4), затем соедини соседние точки.','Высоты всех точек дают абсолютные частоты. Их сумма равна объёму выборки.'],
 ['Найди подходящие варианты, сложи их частоты и раздели на объём. Например, 6 из 20 — это 30%.','Сравни частоты, а не сами варианты. Если частоты 7 и 4, разница равна 3.','Вывод должен следовать из данных. Выборка не позволяет утверждать, что все другие группы обязательно дадут такой же результат.'],
 ['Перечитай данные: определи объём, варианты, абсолютные и относительные частоты.','Сверяй таблицы с графиками: каждой варианте соответствует одна частота. Проверяй суммы.','Отвечай на поставленный вопрос: сравнивай частоты, доли и реальные ограничения выборки.']
];
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const needFor=(s,step)=>step===4?stages[s-1][1]:3;
const resumeKey=id=>'mathoria.power.resume.'+id+'.'+statRoute;
const routeKey=id=>'mathoria.route.'+id;
const points=templates[templateIndex(statRoute,Object.values(adventures).flat().map(a=>a.id))].map(([x,y])=>[x,9+(y-8)*78/83]);
const validInt=n=>Number.isInteger(n)&&n>=0&&n<=100;
function graphMarkup({x=[],f=[],max},interactive=false){
 if(x.length!==4||!x.every(validInt)||(!interactive&&(f.length!==4||!f.every(validInt))))return '';
 const upper=interactive?Number(max):Math.max(...f)+1;
 if(!Number.isInteger(upper)||upper<1||upper>30)return '';
 const W=350,H=222,L=40,R=22,T=18,B=42,dx=(W-L-R)/(x.length-1),dy=(H-T-B)/upper;
 const px=i=>L+i*dx,py=n=>H-B-n*dy;
 const vgrid=x.map((v,i)=>`<line x1="${px(i)}" x2="${px(i)}" y1="${T}" y2="${H-B}" class="stat-gridline"/><text x="${px(i)}" y="${H-B+17}" text-anchor="middle">${v}</text>`).join('');
 const hgrid=Array.from({length:upper+1},(_,i)=>`<line x1="${L}" x2="${W-R}" y1="${py(i)}" y2="${py(i)}" class="stat-gridline"/><text x="${L-8}" y="${py(i)+4}" text-anchor="end">${i}</text>`).join('');
 return `<svg class="stat-graph" viewBox="0 0 ${W} ${H}" role="img" aria-label="${interactive?'Поле построения полигона':'Полигон частот'}: x — варианта, n — абсолютная частота"><text x="${L}" y="11" class="stat-axis-label">n</text>${hgrid}${vgrid}<path class="stat-axes" d="M${L} ${T}V${H-B}H${W-R+8}"/><text x="${W-R}" y="${H-7}" text-anchor="end" class="stat-axis-label">x</text><g class="stat-polyline">${interactive?'':polyline(f)}</g></svg>`;
 function polyline(values){return `<polyline points="${values.map((v,i)=>px(i)+','+py(v)).join(' ')}" fill="none" stroke="#57418b" stroke-width="2.8"/>${values.map((v,i)=>`<circle cx="${px(i)}" cy="${py(v)}" r="4.5" fill="#57418b"/>`).join('')}`;}
}
export function toggleIndex(indices,index,length){
 if(!Number.isInteger(index)||index<0||index>=length)return indices;
 return indices.includes(index)?indices.filter(i=>i!==index):[...indices,index];
}
export const selectedValues=(data,indices)=>indices.map(i=>data[i]).join(' ');
export function validNumericAnswer(answer,unit){
 const value=String(answer).trim();
 const number=/^[+-]?\d{1,8}([.,]\d{1,8})?$/;
 if(unit==='percent')return number.test(value.replace(/\s*%$/,''));
 if(unit==='ratio'&&/^\d{1,8}\s*\/\s*\d{1,8}$/.test(value))return Number(value.split('/')[1])!==0;
 return number.test(value);
}
export function renderStimulus(q,interactive=false){
 const data=q?.stimulus??{};let html='';
 if(Array.isArray(data.data))html+=`<div class="stat-data" aria-label="Данные выборки">${data.data.map((n,i)=>interactive?`<button type="button" class="stat-token" data-data-index="${i}" aria-pressed="false" aria-label="Число ${esc(n)}, позиция ${i+1}">${esc(n)}</button>`:`<span>${esc(n)}</span>`).join('')}</div>`;
 if(data.table){const table=data.table, ratio=table.r_unit==='ratio', rows=[['x','Варианта',table.x],['n','Абсолютная частота',table.f],...(Array.isArray(table.r)?[[ratio?'w':'w, %',ratio?'Относительная частота':'Относительная частота, %',table.r]]:[])];html+=`<div class="stat-table-wrap"><table class="stat-table"><tbody>${rows.map(([name,meaning,arr])=>`<tr><th scope="row" title="${meaning}" aria-label="${name} — ${meaning}">${name}</th>${arr.map(n=>`<td>${n===null?'<strong class="stat-missing">?</strong>':esc(String(n).replace('.',','))}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;}
 if(data.graph)html+=graphMarkup(data.graph);
 return html;
}
function optionsMarkup(q){return `<div class="stat-choices">${(q.options??[]).map((o,i)=>`<label><input type="radio" name="stat-choice" value="${i+1}" required><span>${o.formula?renderFormula(o.formula).replace('tabindex="0"','tabindex="-1"'):esc(o.text)}</span></label>`).join('')}</div>`;}
function plotMarkup(q){
 const p=q.stimulus.plot;
 return `<div class="stat-plot">${graphMarkup(p,true)}<div class="stat-plot-selects">${p.x.map((x,i)=>`<label>${esc(x)}<select data-point="${i}" aria-label="Абсолютная частота варианты ${esc(x)}" required><option value="">?</option>${Array.from({length:p.max+1},(_,n)=>`<option value="${n}">${n}</option>`).join('')}</select></label>`).join('')}</div><p class="muted">Выбери высоты; точки соединятся автоматически.</p></div>`;
}
function updatePlot(box,q){
 const vals=[...box.querySelectorAll('[data-point]')].map(x=>x.value===''?null:Number(x.value));
 const x=i=>40+i*(350-40-22)/3, y=n=>180-n*(222-18-42)/q.stimulus.plot.max;
 const segments=vals.map((v,i)=>i&&v!==null&&vals[i-1]!==null?`<line x1="${x(i-1)}" y1="${y(vals[i-1])}" x2="${x(i)}" y2="${y(v)}" stroke="#57418b" stroke-width="2.8"/>`:'').join('');
 box.querySelector('.stat-polyline').innerHTML=segments+vals.map((v,i)=>v===null?'':`<circle cx="${x(i)}" cy="${y(v)}" r="4.5" fill="#57418b"/>`).join('');
}
export function correctMarkup(r){
 const q=r.question??{};
 if(q.format==='choice'){const o=q.options?.[Number(r.answer)-1];return o?.formula?renderFormula(o.formula):`<strong>${esc(o?.text??r.answer)}</strong>`;}
 if(q.format==='plot')return graphMarkup({x:q.stimulus.plot.x,f:String(r.answer).split(' ').map(Number)});
 return `<strong>${esc(String(r.answer).replace('.',','))}${q.answer_unit==='percent'?'%':''}</strong>`;
}
export function statistics(el,back,profileId,resume=null){return adventure(el,back,profileId,resume,statRoute);}
export async function adventure(el,back,profileId,resume=null,route=statRoute){
 const isStat=route===statRoute,content=isStat?{title:'Статистика',ranks:statRanks,lessons:statLessons}:route===fsuRoute?fsuContent:worlds[route]??algebraContent[route];
 if(!content)throw Error('Неизвестное приключение');
 const points=templates[templateIndex(route.replace('algebra-3-f','algebra-3-'),Object.values(adventures).flat().map(a=>a.id))].map(([x,y])=>[x,9+(y-8)*78/83]);
 const key='mathoria.power.resume.'+profileId+(route==='algebra-1-1'?'':'.'+route);
 const rpc=isStat?'mathoria_statistics':'mathoria_algebra14';
 let progress={stage:1,step:1},stage=1,step=1,state=null,busy=false,active=true,view='map',draft=null;
 el.onkeydown=e=>{if(e.key==='Enter'&&e.repeat)e.preventDefault();};
 const alive=()=>active&&el.isConnected;
 const setResume=()=>{try{sessionStorage.setItem(key,String(stage));sessionStorage.setItem(routeKey(profileId),route);}catch{}};
 const clearResume=()=>{try{sessionStorage.removeItem(key);sessionStorage.removeItem(routeKey(profileId));}catch{}};
 const stop=()=>{active=false;clearResume();back();};
 const bind=(id,fn)=>{const b=el.querySelector('#'+id);if(b)b.onclick=fn;};
 function shell(body){if(alive())el.innerHTML=`<section class="panel power-shell stat-shell">${body}<p id="stat-status" class="error power-status" role="alert"></p></section>`;}
 function error(msg){const n=el.querySelector('#stat-status');if(n)n.textContent=msg;}
 function lock(on){el.querySelectorAll('button,input,select').forEach(b=>{if(on){b.dataset.wasDisabled=String(b.disabled);b.disabled=true;}else if(b.dataset.wasDisabled!==undefined){b.disabled=b.dataset.wasDisabled==='true';delete b.dataset.wasDisabled;}});}
 async function request(action,answer=null){
  if(busy||!alive())return;busy=true;lock(true);
  try{
   const r=await call(rpc,{...(!isStat?{p_route:route}:{}),p_action:action,p_stage:action==='status'?null:stage,p_step:action==='status'?null:step,p_attempt:state?.id??null,p_question:state?.question?.id??null,p_answer:answer});
   if(!alive())return;progress={stage:Number(r.stage),step:Number(r.step)};
   if(action==='status'){if(resume&&resume<=Math.min(progress.stage,8)){stage=resume;resume=null;drawRank();}else drawMap();return;}
   state=r;
   if(action==='answer'&&r.receipt){drawFeedback();soundAnswer(r.receipt.correct);if(r.finished&&r.passed)refreshHouse().catch(()=>{});try{petReact(r.receipt.correct?'right':'wrong');}catch{}}
   else if(r.finished)drawResult();else drawQuestion();
  }catch(e){if(alive())error(e.message||'Не удалось связаться с сервером.');}finally{busy=false;if(alive())lock(false);}
 }
 function drawMap(){
  view='map';state=null;clearResume();const completed=Math.min(8,progress.stage-1);
  shell(`<div class="row spread"><button class="secondary" id="stat-back">← Приключения</button><span class="muted">Алгебра · ${isStat?'II':(route===fsuRoute||worlds[route])?'III':'I'} четверть</span></div><h2 class="route-title">${content.title}</h2><div class="route-summary"><strong>${completed===8?'Приключение пройдено!':`Пройдено ${completed} из 8`}</strong><div class="route-progress"><i style="width:${completed/8*100}%"></i></div><span class="muted">Три учебные ступени и итоговое испытание в каждой лиге</span></div><div class="journey-map"><svg class="journey-trail" viewBox="0 0 1000 1000" preserveAspectRatio="none" aria-hidden="true"><path d="${pathD(points)}" class="trail-shadow"/><path d="${pathD(points)}" class="trail-main"/>${completed>0?`<path d="${pathD(points.slice(0,Math.min(8,completed+1)))}" class="trail-done"/>`:''}</svg>${points.map(([x,y],i)=>{const s=i+1,kind=s<progress.stage?'done':s===progress.stage?'current':'locked';return `<button class="map-node ${kind}" style="--x:${x}%;--y:${y}%" data-stage="${s}" ${kind==='locked'?'disabled':''} ${kind==='current'?'aria-current="step"':''} aria-label="${stages[i][0]} ${content.ranks[i][0]}"><span class="node-emblem">${emblem(i)}<span class="node-mark">${kind==='done'?'✓':kind==='current'?'▶':'🔒'}</span></span><span class="node-name">${stages[i][0]}</span>${kind==='current'?'<span class="node-cta">Начать</span>':''}</button>`;}).join('')}</div>`);
  bind('stat-back',stop);el.querySelectorAll('[data-stage]:not(:disabled)').forEach(b=>b.onclick=()=>{stage=Number(b.dataset.stage);drawRank();});
 }
 function drawRank(){
  view='rank';state=null;setResume();const review=stage<progress.stage,stepNow=review?5:progress.step;
  shell(`<button class="secondary" id="stat-map">← К карте</button><div class="level-intro stat-rank">${emblem(stage-1)}<h2>${stages[stage-1][0]}</h2><p>${content.ranks[stage-1][0]}</p><p class="muted">${review?'Лига пройдена. Повторение не отменяет достижение.':'Сначала освоим навыки, затем пройдём итоговое испытание.'}</p><div class="stat-steps">${[1,2,3,4].map(s=>`<button class="stat-step ${s===stepNow?'current':s<stepNow?'done':''}" data-step="${s}" ${s>stepNow?'disabled':''}><span class="stat-step-mark">${s<stepNow?'✓':s===stepNow?'▶':'🔒'}</span><span><strong>${s===4?'Итоговое испытание':content.ranks[stage-1][s]}</strong><small>${s===4?needFor(stage,s)+' из 10 самостоятельно':'3 из 4 самостоятельно'}${s<stepNow?' · повторить':''}</small></span></button>`).join('')}</div></div>`);
  bind('stat-map',drawMap);el.querySelectorAll('[data-step]:not(:disabled)').forEach(b=>b.onclick=()=>{step=Number(b.dataset.step);drawIntro();});
 }
 function drawIntro(){
  view='intro';state=null;const total=step===4?10:4,need=needFor(stage,step);
  shell(`<button class="secondary" id="stat-rank">← К лиге</button><div class="level-intro"><p class="eyebrow">${stages[stage-1][0]} · ${step===4?'Итоговое испытание':'Ступень '+step+' из 3'}</p><h2>${step===4?'Проверим знания':content.ranks[stage-1][step]}</h2><div class="intro-goal"><span>Самостоятельных решений для прохождения</span><strong>${need} <small>из ${total}</small></strong></div>${step<4?`<div class="stat-lesson"><h3>Вспомним правило</h3><p>${esc(content.lessons[stage-1][step-1])}</p>${isStat&&stage===3&&step===1?renderFormula(String.raw`w=\frac{n}{N},\quad \frac{3}{12}=\frac{1}{4}=0{,}25`):''}${isStat&&stage===3&&step===3?percentComic():''}${!isStat&&content.examples?.[stage-1]?.[step-1]?renderFormula(content.examples[stage-1][step-1]):''}</div>`:''}<p>Время не ограничено. Подсказки помогают учиться, но ответ с подсказкой не считается самостоятельным.</p><button class="wide" id="stat-start">Начать / продолжить →</button></div>`);
  bind('stat-rank',drawRank);bind('stat-start',()=>request('start'));
 }
 function dots(){return `<div class="answer-track stat-track" style="--stat-total:${state.total}">${Array.from({length:state.total},(_,i)=>{const m=state.marks[i];return `<span class="${m==='ok'?'good':m==='hint'?'hint':m==='error'?'error':''}" title="${m==='ok'?'Самостоятельно верно':m==='hint'?'Верно с подсказкой':m==='error'?'Ошибка':'Нет ответа'}">${m==='ok'?'✓':m==='hint'?'':m==='error'?'×':'·'}</span>`;}).join('')}</div>`;}
 function top(){return `<div class="row spread"><button class="secondary" id="stat-rank">← К лиге</button><span class="level-chip">${emblem(stage-1)} ${stages[stage-1][0]}</span></div><div class="question-progress"><strong>${state.marks.filter(m=>m==='ok').length} / ${needFor(stage,step)} самостоятельно</strong><span class="muted">${state.marks.length} из ${state.total}</span></div>${dots()}`;}
 function drawQuestion(){
  view='question';const q=state.question;if(!q){drawRank();return;}if(draft?.id!==q.id)draft={id:q.id,value:null,picks:[]};
  const data=Array.isArray(q.stimulus?.data)?q.stimulus.data:null;const tapSequence=q.format==='sequence'&&!!data;
  const field=q.format==='choice'?optionsMarkup(q):q.format==='plot'?plotMarkup(q):tapSequence?`<label>Твой ответ</label><div class="stat-selected" role="group" aria-label="Порядок выбранных чисел"></div><div class="row stat-tools"><button type="button" class="secondary" id="stat-undo">↶ Отменить</button><button type="button" class="secondary" id="stat-reset">Очистить</button><span class="muted" id="stat-selected-count"></span></div>`:`<label for="stat-input">Твой ответ</label><input id="stat-input" required maxlength="100" autocomplete="off" inputmode="${!isStat||q.format==='sequence'||q.answer_unit==='ratio'?'text':'decimal'}" placeholder="${q.format==='sequence'?'Например: 1 2 2 3':q.answer_unit==='ratio'?'Дробь (через / или десятичная)':q.answer_unit==='percent'?'Число в процентах':'Введи число'}">`;
  shell(`${top()}<div class="question-area stat-question-area"><p class="eyebrow">${step===4?'Итоговое испытание':content.ranks[stage-1][step]}</p><h2 class="power-question">${esc(q.question)}</h2>${data?`<p class="muted stat-tap-help">${tapSequence?'Нажимай числа в нужном порядке. Нажми выбранное число ещё раз, чтобы вернуть его.':'Отмечай использованные числа нажатием. Повторное нажатие отменяет отметку.'}</p>`:''}${q.formula?renderFormula(q.formula):''}${renderStimulus(q,true)}${data&&!tapSequence?'<button type="button" class="secondary stat-clear-marks" id="stat-clear-marks">Снять отметки</button>':''}<form id="stat-answer">${field}<button type="submit" class="wide">Проверить</button></form><button type="button" class="secondary wide" id="stat-hint" ${state.hint_step>=2?'disabled':''}>${state.hint_step===1?'Показать похожий пример':'Нужна подсказка?'}</button>${state.hint?`<div class="notice"><strong>Подсказка</strong><p>${esc(state.hint)}</p>${/относительн/i.test(q.question)&&/%/.test(q.question)&&/абсолютн/i.test(q.question)?'<p>Если так проще, поменяй процент и число местами: 18% от 50 = 50% от 18 = 9.</p>':''}${state.example?`<strong>Похожий пример</strong>${worlds[route]?renderFormula(state.example):'<p>'+esc(state.example)+'</p>'}`:''}<small>Ответ не будет считаться самостоятельным.</small></div>`:''}</div>`);
  bind('stat-rank',drawRank);bind('stat-hint',()=>request('hint'));
  const form=el.querySelector('#stat-answer'),input=el.querySelector('#stat-input');
  function paintTokens(){
   if(!data)return;
   el.querySelectorAll('[data-data-index]').forEach(b=>{const marked=draft.picks.includes(Number(b.dataset.dataIndex));b.setAttribute('aria-pressed',String(marked));b.classList.toggle('marked',marked);});
   if(tapSequence){const box=form.querySelector('.stat-selected');box.innerHTML=draft.picks.length?draft.picks.map((i)=>`<button type="button" class="stat-picked" data-picked="${i}" aria-label="Вернуть число ${esc(data[i])}">${esc(data[i])}</button>`).join(''):'<span class="muted">Выбери числа по порядку</span>';box.querySelectorAll('[data-picked]').forEach(b=>b.onclick=()=>{draft.picks=toggleIndex(draft.picks,Number(b.dataset.picked),data.length);paintTokens();});form.querySelector('#stat-selected-count').textContent=draft.picks.length+' / '+data.length;form.querySelector('button[type=submit]').disabled=draft.picks.length!==data.length;form.querySelector('#stat-undo').disabled=!draft.picks.length;form.querySelector('#stat-reset').disabled=!draft.picks.length;}
  }
  if(data){el.querySelectorAll('[data-data-index]').forEach(b=>b.onclick=()=>{draft.picks=toggleIndex(draft.picks,Number(b.dataset.dataIndex),data.length);paintTokens();});bind('stat-undo',()=>{draft.picks=draft.picks.slice(0,-1);paintTokens();});bind('stat-reset',()=>{draft.picks=[];paintTokens();});bind('stat-clear-marks',()=>{draft.picks=[];paintTokens();});paintTokens();}
  if(draft.value!==null&&!tapSequence){if(q.format==='plot'){[...form.querySelectorAll('select')].forEach((sel,i)=>sel.value=draft.value[i]??'');updatePlot(form,q);}else if(q.format==='choice'){[...form.querySelectorAll('input')].forEach(b=>b.checked=b.value===draft.value);}else input.value=draft.value;}
  form.oninput=()=>{draft.value=q.format==='plot'?[...form.querySelectorAll('select')].map(s=>s.value):q.format==='choice'?form.querySelector('input:checked')?.value??null:input?.value??null;if(q.format==='plot')updatePlot(form,q);};
  if(q.format==='plot')form.onchange=()=>{draft.value=[...form.querySelectorAll('select')].map(s=>s.value);updatePlot(form,q);};
  const readAnswer=()=>q.format==='choice'?form.querySelector('input:checked')?.value:q.format==='plot'?[...form.querySelectorAll('select')].map(s=>s.value).join(' '):tapSequence?selectedValues(data,draft.picks):input.value.trim();
  form.onsubmit=e=>{e.preventDefault();if(busy)return;let answer=readAnswer();if(!answer||!form.checkValidity()||(tapSequence&&draft.picks.length!==data.length))return;answer=answer.replace(/−/g,'-');if(q.format==='number'&&!validNumericAnswer(answer,q.answer_unit)){error(q.answer_unit==='ratio'?'Введи десятичную или обыкновенную дробь с ненулевым знаменателем.':q.answer_unit==='percent'?'Введи число в процентах.':'Введи целое число или десятичную дробь.');return;}if(q.format==='sequence'&&!/^\d+(?:[\s,;]+\d+)*$/.test(answer)){error('Запиши числа через пробел.');return;}request('answer',answer);};
  if(input&&matchMedia('(pointer:fine)').matches)input.focus({preventScroll:true});
 }
 function drawFeedback(){
  view='feedback';const r=state.receipt;
  shell(`${top()}<div class="question-area feedback-area"><div class="feedback-symbol ${r.correct?'positive':'neutral'}">${r.correct?'✓':'↻'}</div><h2>${r.correct?'Правильно!':'Разберёмся вместе'}</h2>${r.correct?`<p>${r.independent?'Самостоятельное решение засчитано.':'Верно, с подсказкой.'}</p>`:`<p>Правильный ответ:</p>${correctMarkup(r)}`}<p class="notice">${esc(r.explanation)}</p>${worlds[route]&&r.correct?correctMarkup(r):''}<button class="wide" id="stat-next">${state.finished?'Посмотреть результат':'Следующее задание →'}</button></div>`);
  bind('stat-rank',drawRank);bind('stat-next',()=>{if(state.finished)drawResult();else drawQuestion();});el.querySelector('#stat-next').focus({preventScroll:true});
 }
 function drawResult(){
  view='result';const passed=state.passed,total=state.total,count=state.marks.filter(m=>m==='ok').length,final=step===4;
  shell(`<button class="secondary" id="stat-rank">← К лиге</button><div class="level-intro result-view">${final?emblem(stage-1):''}<h2>${passed?(final?'Лига пройдена!':'Ступень освоена!'):'Попытка завершена'}</h2>${dots()}<div class="intro-goal"><span>Самостоятельных решений</span><strong>${count} <small>из ${total}</small></strong></div><p>${passed?'Твой прогресс сохранён.':`До прохождения не хватает ${Math.max(0,needFor(stage,step)-count)} самостоятельных решений. Попробуй снова.`}</p></div>${final?'<div id="stat-rest"></div>':''}<div class="stat-result-actions"><button class="wide" id="stat-continue">${passed?(final?'К карте приключения':'К следующей ступени'):'Попробовать снова'}</button>${passed?'<button class="secondary wide" id="stat-repeat">Повторить</button>':''}<button class="secondary wide" id="stat-map">К карте приключения</button></div>`);
  if(final)mountReflection(el.querySelector('#stat-rest'),route,stage);
  bind('stat-rank',drawRank);bind('stat-map',drawMap);bind('stat-repeat',()=>request('restart'));bind('stat-continue',()=>passed?(final?drawMap():drawRank()):request('restart'));
 }
 shell('<button class="secondary" id="stat-back">← Приключения</button><p>Загрузка карты…</p><button class="secondary" id="stat-retry">Повторить загрузку</button>');bind('stat-back',stop);bind('stat-retry',()=>request('status'));await request('status');
}
