import {call} from './api.js?v=004b';
import {stages} from './rules.js?v=004b';
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const routeNames={'algebra-1-1':'Мир степеней','algebra-1-3':'Одночлены','algebra-2-4':'Статистика','algebra-3-1':'Мир формул · прежняя карта',"algebra-3-f1":"Разность квадратов","algebra-3-f2":"Квадрат суммы и разности","algebra-3-f3":"Куб суммы и разности","algebra-3-f4":"Сумма и разность кубов"};
const prompts=[
 ['Тебе было интересно решать задания?',['Совсем нет','Скорее нет','Средне','Скорее да','Очень интересно']],
 ['Насколько хорошо ты разобрался в теме?',['Не понял','Мало что','Частично','Почти всё','Всё понял']],
 ['Хочется ли тебе продолжить изучать математику в Mathoria?',['Нет','Скорее нет','Не знаю','Скорее да','Точно да']]
];
const icons=['😕','🙁','😐','🙂','😊'];
// Result screen embeds the rest stop, outside the level map. Optional, not tied to progression.
export async function mountReflection(host,route,stage){
 if(!host)return;
 host.innerHTML='<p class="muted">Привал · загрузка…</p>';
 const base={p_route:route,p_stage:stage};
 let pending=false;
 const renderError=msg=>{const target=host.querySelector('.rest-error');if(target)target.textContent=msg;};
 try{
  const r=await call('mathoria_reflect',{...base,p_action:'status'});
  if(!host.isConnected)return;if(!r?.eligible||r.done){host.innerHTML='';return;}
 }catch{
  if(host.isConnected)host.innerHTML='<p class="muted">Привал пока недоступен. <button class="secondary rest-retry">Попробовать ещё</button></p>';
  host.querySelector('.rest-retry')?.addEventListener('click',()=>{host.innerHTML='';mountReflection(host,route,stage);});
  return;
 }
 host.innerHTML=`<div class="rest-stop"><div class="rest-hero"><img src="assets/fox/idle.webp" width="100" height="100" alt="" draggable="false"><div><h3>Привал</h3><p>Давай немного отдохнём. Как тебе задания?</p></div></div><p class="muted rest-privacy">Расскажи, как было на самом деле. Учитель видит только общие результаты класса. Ответы не меняют оценку или награды.</p><form class="rest-form">${prompts.map(([q,labels],i)=>`<fieldset><legend>${esc(q)}</legend><div class="rest-options">${labels.map((label,j)=>`<label><input type="radio" name="rest-${i}" value="${j+1}" required><span><b aria-hidden="true">${icons[j]}</b><span>${esc(label)}</span></span></label>`).join('')}</div></fieldset>`).join('')}<p class="rest-error error" role="alert"></p><button type="submit" class="wide rest-submit" disabled>Поделиться впечатлениями</button><button type="button" class="secondary wide rest-skip">Пропустить</button></form></div>`;
 const form=host.querySelector('form'),submit=form.querySelector('.rest-submit');
 const values=()=>prompts.map((_,i)=>Number(form.querySelector('input[name="rest-'+i+'"]:checked')?.value||0));
 form.onchange=()=>{submit.disabled=!values().every(x=>x>=1&&x<=5);};
 async function send(action){
  if(pending||!host.isConnected)return;
  const selected=values();if(action==='save'&&!selected.every(x=>x>=1&&x<=5))return;
  pending=true;form.querySelectorAll('input,button').forEach(x=>{x.disabled=true;});renderError('');
  try{
   const r=await call('mathoria_reflect',{...base,p_action:action,p_values:action==='save'?selected:null});
   if(!r?.done)throw new Error('Не удалось сохранить ответ');
   if(host.isConnected)host.innerHTML=action==='skip'?'':'<div class="rest-thanks">🦊 Спасибо, что поделился впечатлениями!</div>';
  }catch{
   if(host.isConnected){renderError('Ответ не сохранён. Попробуй ещё раз или вернись к карте.');form.querySelectorAll('input,button').forEach(x=>{x.disabled=false;});submit.disabled=!values().every(x=>x>=1&&x<=5);}
  }finally{pending=false;}
 }
 form.onsubmit=e=>{e.preventDefault();send('save');};
 form.querySelector('.rest-skip').onclick=()=>send('skip');
}
export async function teacherReflection(el){
 if(!el)return;
 el.innerHTML='<div class="row spread"><h2>Рефлексия · Привал</h2><button id="rest-refresh" class="secondary">Обновить</button></div><p class="muted">Доля ответивших, выбравших 4 или 5 из 5. Понимание и мотивация — самооценка, а не отметка. Ответы отдельных учеников не показываются. Проценты доступны от пяти участников.</p><div class="row"><select id="rest-class" aria-label="Класс"><option value="">Все назначенные классы</option></select><select id="rest-route" aria-label="Раздел"><option value="">Все разделы</option></select></div><div id="rest-data"></div>';
 const by=id=>el.querySelector('#'+id);let data=[];
 for(const [id,name] of Object.entries(routeNames))by('rest-route').add(new Option(name,id));
 function render(){
  if(!el.isConnected)return;
  const rows=data.filter(r=>(!by('rest-class').value||r.class_name===by('rest-class').value)&&(!by('rest-route').value||r.route===by('rest-route').value));
  by('rest-data').innerHTML=rows.length?rows.map(r=>`<article class="rest-report"><div class="row spread"><strong>${esc(r.class_name)} · ${esc(routeNames[r.route])} · ${esc(stages[r.stage-1]?.[0])}</strong><span class="muted">Ответили: ${Number(r.respondents)} · пропустили: ${Number(r.skipped)}</span></div>${r.interest==null?'<p class="muted">Пока недостаточно ответов для отображения процентов.</p>':[['Интерес','interest'],['Понимание','understanding'],['Желание продолжить','motivation']].map(([title,key])=>`<div class="rest-metric"><div class="row spread"><span>${title}</span><strong>${Number(r[key])}%</strong></div><div class="rest-bar"><i style="width:${Math.min(100,Math.max(0,Number(r[key])))}%"></i></div></div>`).join('')}</article>`).join(''):'<p class="muted">Пока нет рефлексий.</p>';
 }
 async function load(){
  by('rest-data').textContent='Загрузка…';by('rest-refresh').disabled=true;
  try{data=await call('mathoria_teacher_reflections');if(!el.isConnected)return;const s=by('rest-class'),old=s.value;s.replaceChildren(new Option('Все назначенные классы',''));[...new Set(data.map(r=>r.class_name))].sort().forEach(c=>s.add(new Option(c,c)));if([...s.options].some(o=>o.value===old))s.value=old;render();}
  catch{if(el.isConnected)by('rest-data').textContent='Не удалось загрузить рефлексии.';}
  finally{if(el.isConnected)by('rest-refresh').disabled=false;}
 }
 by('rest-class').onchange=render;by('rest-route').onchange=render;by('rest-refresh').onclick=load;await load();
}
