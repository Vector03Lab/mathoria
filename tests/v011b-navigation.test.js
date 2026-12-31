import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,existsSync} from 'node:fs';
// A lightweight DOM test double, not a real browser. Simulates the exact navigation
// callbacks and RPC replies without touching production or any real student's data.
const voidTags=new Set(['img','input','br','hr','link','meta']);
class Element{
 constructor(tag='div',attrs={},parent=null){this.tag=tag;this.attrs=attrs;this.parentElement=parent;this.children=[];this.dataset={};this.style={};this.disabled='disabled' in attrs;this.hidden='hidden' in attrs;this.value=attrs.value??'';this.width=Number(attrs.width)||640;this.height=Number(attrs.height)||400;this.textContent='';this.id=attrs.id??'';this.src=attrs.src??'';this.classes=new Set((attrs.class??'').split(/\s+/).filter(Boolean));for(const [k,v] of Object.entries(attrs))if(k.startsWith('data-'))this.dataset[k.slice(5)]=v;this.classList={add:(x)=>this.classes.add(x),remove:(x)=>this.classes.delete(x),toggle:(x,v)=>{if(v??!this.classes.has(x))this.classes.add(x);else this.classes.delete(x);},contains:x=>this.classes.has(x)};}
 get isConnected(){return this.parentElement?this.parentElement.children.includes(this)&&this.parentElement.isConnected:this===document.body;}
 set innerHTML(html){this.html=html;this.children=[];const stack=[this];for(const m of html.matchAll(/<(\/?)([\w-]+)([^>]*?)>/g)){const [,end,tag,raw]=m;if(end){if(stack.length>1)stack.pop();continue;}const attrs={};for(const a of raw.matchAll(/([\w:-]+)(?:="([^"]*)")?/g))attrs[a[1]]=a[2]??'';const node=new Element(tag,attrs,stack.at(-1));stack.at(-1).children.push(node);if(!voidTags.has(tag))stack.push(node);}}
 get innerHTML(){return this.html??'';}
 querySelectorAll(selector){if(selector.includes(','))return [...new Set(selector.split(',').flatMap(s=>this.querySelectorAll(s)))];const ps=selector.trim().split(/\s+/);let nodes=[this];for(const sel of ps){const out=[];const matches=n=>{if(sel.endsWith(':not(:disabled)'))return !n.disabled&&n.attrs[sel.match(/^\[([^\]]+)\]/)[1]]!==undefined;if(sel==='input:checked')return n.tag==='input'&&n.checked;if(sel==='button[type=submit]')return n.tag==='button'&&n.attrs.type==='submit';return sel.startsWith('#')?n.id===sel.slice(1):sel.startsWith('.')?n.classes.has(sel.slice(1)):sel.startsWith('[')?((m)=>m[2]===undefined?Object.hasOwn(n.attrs,m[1]):n.attrs[m[1]]===m[2])(sel.match(/^\[([^=\]]+)(?:="([^"]*)")?\]$/)):n.tag===sel;};const visit=n=>{for(const child of n.children){if(matches(child))out.push(child);visit(child);}};nodes.forEach(visit);nodes=out;}return nodes;}
 querySelector(s){return this.querySelectorAll(s)[0]??null;}
 getAttribute(k){return k==='src'?this.src:this.attrs[k];}
 setAttribute(k,v){this.attrs[k]=v;}
 addEventListener(){}
 blur(){}
 focus(){}
 checkValidity(){return true;}
 prepend(el){el.parentElement=this;this.children.unshift(el);}
 remove(){if(this.parentElement)this.parentElement.children=this.parentElement.children.filter(x=>x!==this);}
 getContext(){return new Proxy({}, {get:(target,p)=>target[p]??(()=>{})});}
}
const pause=()=>new Promise(resolve=>setImmediate(resolve));
async function waitFor(selector){for(let i=0;i<30;i++){let el=document.querySelector(selector);if(el&&!el.hidden)return el;await pause();}throw Error('Missing '+selector);}
test('startup uses unique, present module and stylesheet paths',()=>{
 const html=readFileSync(new URL('../index.html',import.meta.url),'utf8');
 assert.match(html,/main-017a\.js/);assert.match(html,/main-016\.css/);assert.match(html,/Не удалось загрузить Mathoria/);
 for(const name of ['main','home','arcade','pet-room','break','powers','daily','statistics','cafe','algebra-content']){
  const file=new URL('../js/'+name+(['main','powers','statistics','arcade'].includes(name)?'-017a.js':name==='home'?'-017.js':['cafe','pet-room'].includes(name)?'-015.js':name==='algebra-content'?'-014.js':'-011b.js'),import.meta.url);assert.ok(existsSync(file));
  for(const m of readFileSync(file,'utf8').matchAll(/from ['"](\.\/[^'"]+)['"]/g))assert.ok(existsSync(new URL(m[1].split('?')[0],file)),m[1]);
 }
});
test('fresh student startup, catalog from both entry points, 100-question run, timeouts, records and room',async()=>{
 const body=new Element('body'),events=new Map();
 globalThis.document={body,compatMode:'CSS1Compat',hidden:false,querySelector:s=>body.querySelector(s),createElement:t=>new Element(t),addEventListener(s,f){if(!events.has(s))events.set(s,new Set());events.get(s).add(f);},removeEventListener(s,f){events.get(s)?.delete(f);}};
 const visibility=hidden=>{document.hidden=hidden;for(const f of events.get('visibilitychange')??[])f();};
 let now=1000;Object.defineProperty(globalThis,'performance',{value:{now:()=>now},configurable:true});
 const realSetInterval=globalThis.setInterval,realClearInterval=globalThis.clearInterval;
 const ticks=new Map();
 globalThis.setInterval=(fn,ms,...args)=>{if(![50,100,180].includes(ms))return realSetInterval(fn,ms,...args);const token={};ticks.set(token,fn);return token;};
 globalThis.clearInterval=token=>{if(ticks.has(token))ticks.delete(token);else realClearInterval(token);};
 const timerTick=()=>{for(const fn of [...ticks.values()])fn();};
 body.innerHTML='<main id="app"></main><aside id="pet-dock"></aside>';
 globalThis.window=globalThis;globalThis.matchMedia=()=>({matches:true});globalThis.Image=class{};
 const storage=new Map([['mathoria.session.v1','fictional-token']]);globalThis.localStorage={getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)};globalThis.sessionStorage=globalThis.localStorage;
 const games=new Map();const calls=[];let best=0,runCount=0,submissions=[],cafeBest=0,cafePerfect=false,cafeSubmissions=[],cafeStartCount=0,cafeRun=null,cafeFailBefore=false,cafeFailAfter=false,cafeFinishCount=0,mailFail=false,labFail=false;
 const {cafeNeed,scoreShift}=await import('../js/cafe-015.js');
 const cafeQuestions=()=>Array.from({length:30},(_,i)=>{
  const mode=i<3?'tickets':i<6?'absolute':i<9?'percent':i<12?'ratio':i<15?'missing':i<18?'polygon':'percent';
  const freq=i<3?[2,3,3]:mode==='percent'||mode==='ratio'?[9,12,13,16]:[2,3,5,6];
  const total=freq.reduce((a,b)=>a+b,0);
  const ids=Array.from({length:freq.length},(_,j)=>j+1),kitchen=[...ids].reverse(),order=mode==='polygon'?ids:[...ids.slice(1),ids[0]];
  return {mode,total,kitchen,time:30,entries:mode==='tickets'?[]:order.map(id=>({id,value:mode==='missing'&&id===2?null:['percent','ratio'].includes(mode)?freq[id-1]*100/total:freq[id-1]})),orders:mode==='tickets'?ids.flatMap(id=>Array(freq[id-1]).fill(id)):[]};
 });
 const cq=cafeQuestions();
 const routes={'algebra-1-1':{stage:3,step:1},'algebra-1-3':{stage:2,step:1},'algebra-2-4':{stage:2,step:1},'algebra-3-1':{stage:1,step:1}};
 const oldFsuBank=JSON.parse(readFileSync(new URL('../supabase/migrations/017_fsu_adventure_and_mail.sql',import.meta.url),'utf8').match(/\$fsu_bank\$([\s\S]*?)\$fsu_bank\$/)[1]);
 const repairSQL=readFileSync(new URL('../supabase/migrations/017a_fsu_audit.sql',import.meta.url),'utf8');
 const fsuBank=[...oldFsuBank.filter(t=>t.stage!==1),...JSON.parse(repairSQL.match(/\$fsu_repair_bank\$([\s\S]*?)\$fsu_repair_bank\$/)[1])];
 const fsuQ=(stage,step,i)=>fsuBank.filter(t=>t.stage===stage&&t.skill===(step===4?1+i%3:step))[i].question;
 let currentRoute='algebra-2-4';
 const attempts=new Map();
 function mockAdventure(name,arg){
  const route=name==='mathoria_statistics'?'algebra-2-4':arg.p_route,p=routes[route],key=route+':'+arg.p_stage+':'+arg.p_step;
  if(arg.p_action==='status')return {...p};
  let a=attempts.get(key);
  const total=arg.p_step===4?10:4;
  if(!a||arg.p_action==='restart') {a={id:key+'-'+(a?1:0),marks:[],hint_step:0,total};attempts.set(key,a);}
  const question=i=>{if(route==='algebra-3-1'){const {answer,hint,example,explanation,...q}=fsuQ(arg.p_stage,arg.p_step,i);return {...q,id:key+':'+i,stimulus:{}};}return {id:key+':'+i,question:'Найди показатель',formula:'x^{2}x^{3}=x^{?}',format:route==='algebra-1-3'?'choice':'number',options:route==='algebra-1-3'?[{formula:'x^{5}'},{formula:'x^{6}'},{formula:'x^{7}'}]:null,stimulus:{}};};
  const expected=i=>route==='algebra-3-1'?fsuQ(arg.p_stage,arg.p_step,i).answer:route==='algebra-1-3'?'1':'5';
  let receipt;
  if(arg.p_action==='hint')a.hint_step++;
  if(arg.p_action==='answer'){
   const q=question(a.marks.length);assert.equal(arg.p_question,q.id);
   const answer=expected(a.marks.length),correct=arg.p_answer===answer;
   const mark=!correct?'error':a.hint_step?'hint':'ok';a.marks.push(mark);
   receipt={id:q.id,question:q,correct,independent:mark==='ok',mark,answer,explanation:'Применим правило.'};a.hint_step=0;
   if(a.marks.length===total){a.finished=true;a.passed=a.marks.filter(x=>x==='ok').length>=(arg.p_step===4?8:3);if(a.passed&&p.stage===arg.p_stage&&p.step===arg.p_step){if(p.step===4){p.stage++;p.step=1;}else p.step++;}}
  }
  return {...p,...a,marks:[...a.marks],question:a.finished?null:question(a.marks.length),receipt,hint:a.hint_step?'Сложи показатели.':null};
 }
 const questions=()=>Array.from({length:60},()=>({lines:[[10,30,100,30],[20,90,150,90]]}));globalThis.fetch=async(url,opts)=>{const name=url.split('/').at(-1);const arg=JSON.parse(opts.body);calls.push([name,arg.p_action]);let r;
 if(name==='mathoria_profile')r={role:'student',id:'test-only',login:'test-student',class_name:'7Т'};
 else if(name==='mathoria_home'){if(arg.p_route)currentRoute=arg.p_route;r={route:currentRoute,stage:routes[currentRoute].stage,daily:{state:'not_started',streak:{current:0,best:0}},pet:{adopted:true}};}
 else if(name==='mathoria_pet')r={adopted:true,age_days:0,food:1,bonus_today:false};
 else if(name==='mathoria_achievements15')r=[{id:'lab20',category:'arcade',section:'Лисья лаборатория',title:'Юный алхимик',description:'Заверши 20 экспериментов.',icon:'🧪',target:20,progress:Math.min(20,games.get('lab')?.rounds??0),earned:(games.get('lab')?.rounds??0)>=20},{id:'daily10',category:'daily',section:'Задачи дня',title:'Постоянство',description:'10 дней.',icon:'🔥',target:10,progress:2,earned:false}];
 else if(name==='mathoria_game15'){
  const game=arg.p_game,lab=game==='lab',q=lab?{base:2,start:2,target:6,limit:2,cards:[{id:1,op:'mul',e:1},{id:2,op:'pow',e:2},{id:3,op:'div',e:1}]}:{base:2,exponent:3};
  const make=()=>({id:game+'-test',rounds:0,score:0,lives:3,correct:0,streak:0,max_streak:0,best:0,best_streak:0,best_rounds:0,best_correct:0,active:true,question:q,receipt:null,result:null});
  let g=games.get(game);
  if(arg.p_action==='status')r=g??{active:false,best:0,best_streak:0};
  else if(arg.p_action==='start'){if(!g||g.result){g=make();games.set(game,g);}r=g;}
  else if(arg.p_action==='answer'){
   assert.equal(arg.p_run,g.id);if(lab&&labFail){labFail=false;return {ok:false};}if(!lab&&mailFail){mailFail=false;return {ok:false};}
   if(arg.p_round>g.rounds){assert.equal(arg.p_round,g.rounds+1);const actual=lab?(arg.p_move.join(',')==='1,2'?6:5):arg.p_move,expected=lab?6:8,correct=actual===expected;
    g.rounds++;g.receipt={round:g.rounds,actual,expected,correct,base:2,question:q,solution:lab?[1,2]:null,badges:lab&&g.rounds===20?['Юный алхимик']:[]};
    if(correct){g.correct++;g.streak++;g.score+=lab?5:1;g.max_streak=Math.max(g.max_streak,g.streak);}else{g.lives--;g.streak=0;}
    g.best=g.score;g.best_streak=g.max_streak;g.best_rounds=g.rounds;g.best_correct=g.correct;
    if(g.lives===0){g.active=false;g.result={rounds:g.rounds,correct:g.correct,score:g.score,max_streak:g.max_streak,best:g.best,lives:g.lives,earned:false};}
   }r=g;
  }else if(arg.p_action==='finish'){g.active=false;g.result={rounds:g.rounds,correct:g.correct,score:g.score,max_streak:g.max_streak,best:g.best,lives:g.lives,earned:false};r=g;}
  r=structuredClone(r);
 }
 else if(name==='mathoria_arcade'&&arg.p_action==='status')r={best,reward_today:best>=30};
 else if(name==='mathoria_arcade'&&arg.p_action==='start')r={id:'mock-run-'+(++runCount),questions:questions()};
 else if(name==='mathoria_arcade'&&arg.p_action==='more'){assert.equal(arg.p_offset,60);r={questions:questions()};}
 else if(name==='mathoria_arcade'&&arg.p_action==='finish'){
  submissions.push(arg.p_answers);
  let score=0,streak=0,max_streak=0;for(const choice of arg.p_answers){if(choice!==1){streak=0;continue;}streak++;max_streak=Math.max(max_streak,streak);score+=1+(streak%10===0?20:streak%5===0?10:0);}
  best=Math.max(best,score);r={score,best,max_streak,earned:score>=30,reward_today:best>=30};
 }
 else if(name==='mathoria_cafe'){
  const meta=()=>({best:cafeBest,perfect_done:cafePerfect,twenty_done:cafePerfect,reward_today:best>=30||cafeBest>=30});
  const tally=()=>{let score=0,guests=0,perfect=0,lives=3;
   cafeRun.answers.forEach((s,i)=>{const v=scoreShift(cq[i],s);score+=v.score;guests+=v.served;if(v.perfect)perfect++;else lives--;});
   return {score,guests,perfect,lives,shifts:cafeRun.answers.length};
  };
  const pack=(withQuestions=false)=>({...tally(),...meta(),id:cafeRun.id,answers:structuredClone(cafeRun.answers),result:cafeRun.result,...(withQuestions?{questions:cq.slice(0,cafeRun.answers.length>=20?30:20)}:{})});
  const finishCafe=()=>{if(cafeRun.result)return cafeRun.result;const t=tally();cafeBest=Math.max(cafeBest,t.score);cafePerfect=cafePerfect||t.perfect>=20;cafeSubmissions.push(structuredClone(cafeRun.answers));cafeFinishCount++;cafeRun.result={...t,...meta(),earned:false};return cafeRun.result;};
  if(arg.p_action==='status')r=cafeRun&&!cafeRun.result?{...tally(),...meta(),active:true,id:cafeRun.id}:{...meta(),active:false,last_result:cafeRun?.result??null};
  else if(arg.p_action==='start'){if(!cafeRun||cafeRun.result){cafeStartCount++;cafeRun={id:'cafe-'+cafeStartCount,answers:[],result:null};}r=pack(true);}
  else if(arg.p_action==='resume'){assert.equal(arg.p_run,cafeRun.id);r=pack(true);}
  else if(arg.p_action==='checkpoint'){
   assert.equal(arg.p_run,cafeRun.id);
   if(cafeFailBefore){cafeFailBefore=false;return {ok:false};}
   const {shift,stock}=arg.p_answers, duplicate=shift<=cafeRun.answers.length;
   if(shift>cafeRun.answers.length){assert.equal(shift,cafeRun.answers.length+1);assert.equal(cafeRun.result,null);cafeRun.answers.push([...stock]);const t=tally();if(t.shifts>=20&&t.perfect>=20)cafePerfect=true;if(t.lives===0)finishCafe();}
   if(cafeFailAfter){cafeFailAfter=false;return {ok:false};}
   r=pack(duplicate);if(shift===20&&!duplicate)r.more_questions=cq.slice(20);
  }else if(arg.p_action==='finish'){assert.equal(arg.p_run,cafeRun.id);r=finishCafe();}
  else throw Error('Unexpected cafe action '+arg.p_action);
 }
 else if(name==='mathoria_algebra14'||name==='mathoria_statistics')r=mockAdventure(name,arg);
 else if(name==='mathoria_reflect')r={eligible:true,done:true};
 else if(name==='mathoria_logout')r={ok:true};
 else throw Error('Unexpected mock RPC '+name+' '+arg.p_action);
 return {ok:true,json:async()=>r};};
 // Reuse the real entry module, not a reimplemented controller.
 await import('../js/main-017a.js');
 try{
  let arcade=await waitFor('#arcade');assert.equal(typeof arcade.onclick,'function');await pause();document.querySelector('#arcade').onclick();await waitFor('#arcade-lines');await pause();
  assert.equal(document.querySelector('#arcade-start'),null);assert.equal(document.querySelector('#arcade-best').textContent,'Личный рекорд: 0');
  assert.equal(document.querySelector('#arcade-mail-best').textContent,'Личный рекорд: 0');
  assert.equal(document.querySelector('#arcade-lab-best').textContent,'Личный рекорд: 0');
  assert.match(document.querySelector('#content').innerHTML,/Лисьи маршруты/);
  assert.doesNotMatch(document.querySelector('#content').innerHTML,/Последняя цифра степени|Свойства степеней/);
  document.querySelector('#arcade-lines').onclick();await waitFor('#arcade-start');
  document.querySelector('#arcade-back').onclick();await waitFor('#arcade-lines');
  document.querySelector('#arcade-lines').onclick();document.querySelector('#arcade-start').onclick();await waitFor('#arcade-choice-1');
  assert.equal(document.querySelector('#arcade-seconds').textContent,'10,0 с');
  const answer=async(choice=1)=>{document.querySelector('#arcade-choice-'+choice).onclick();await pause();};
  // First wrong answer still advances the speed curve and removes one life.
  await answer(2);assert.equal(document.querySelector('#arcade-question-number').textContent,'Вопрос 2');
  assert.equal(document.querySelector('#arcade-seconds').textContent,'9,7 с');
  assert.equal(document.querySelector('#arcade-lives').textContent,'❤️❤️♡');
  for(let i=1;i<69;i++)await answer();
  assert.equal(document.querySelector('#arcade-question-number').textContent,'Вопрос 70');
  assert.equal(document.querySelector('#arcade-seconds').textContent,'1,5 с');
  for(let i=69;i<99;i++)await answer();
  assert.equal(document.querySelector('#arcade-question-number').textContent,'Вопрос 100');
  assert.equal(document.querySelector('#arcade-seconds').textContent,'1,0 с');
  // Inactive tab time must not be charged against the next 1s question.
  visibility(true);now+=5000;visibility(false);
  now+=700;await answer();assert.equal(document.querySelector('#arcade-lives').textContent,'❤️❤️♡');
  assert.equal(document.querySelector('#arcade-question-number').textContent,'Вопрос 101');
  // A click after expiry is a timeout, not a correct answer.
  now+=1001;await answer();assert.equal(document.querySelector('#arcade-lives').textContent,'❤️♡♡');
  assert.equal(document.querySelector('#arcade-feedback').textContent,'Время вышло · −1 жизнь');
  now+=1001;timerTick();await waitFor('#arcade-leave');assert.equal(ticks.size,0);
  assert.equal(submissions[0].length,102);assert.deepEqual(submissions[0].slice(-2),[0,0]);assert.equal(submissions[0][0],2);
  assert.ok(best>=30);assert.equal(runCount,1);
  document.querySelector('#arcade-leave').onclick();await waitFor('#arcade-lines');
  assert.match(document.querySelector('#content').innerHTML,new RegExp('Личный рекорд: '+best));
  document.querySelector('#arcade-back').onclick();await waitFor('#pet-room');await pause();document.querySelector('#pet-room').onclick();await waitFor('#room-fox');
  const holder=document.querySelector('.room-fox-holder'),fox=document.querySelector('#room-fox'),tail=document.querySelector('.room-tail-layer');
  assert.equal(holder.dataset.tail,'left');const idle=fox.src;
  document.querySelector('#touch-tail').onclick();assert.equal(holder.dataset.tail,'right');assert.equal(fox.src,idle);
  document.querySelector('#touch-tail').onclick();assert.equal(holder.dataset.tail,'left');assert.equal(fox.src,idle);
  document.querySelector('#touch-tail').onclick();document.querySelector('#touch-head').onclick();assert.match(fox.src,/happy\.webp$/);assert.equal(fox.src,tail.src);assert.equal(holder.dataset.tail,'right');
  document.querySelector('#play-pet').onclick();await waitFor('#arcade-lines');await pause();
  assert.equal(document.querySelector('#arcade-start'),null);
  assert.equal(document.querySelector('#arcade-best').textContent,'Личный рекорд: '+best);
  document.querySelector('#arcade-lines').onclick();await waitFor('#arcade-start');document.querySelector('#arcade-back').onclick();await waitFor('#arcade-lines');
  // New laboratory: continue beyond twenty, retain unsubmitted ingredients on re-entry.
  document.querySelector('#arcade-lab').onclick();await waitFor('#pa-start');await pause();document.querySelector('#pa-start').onclick();await waitFor('#lab-brew');
  for(let i=1;i<=21;i++){
   const ingredient=document.querySelector('[data-card="1"]');ingredient.onclick();assert.equal(document.querySelector('[data-card="1"]'),ingredient);
   if(i===15){document.querySelector('#pa-back').onclick();await waitFor('#arcade-lab');await pause();assert.equal(document.querySelector('#arcade-lab-best').textContent,'Личный рекорд: 70 · Продолжить: эксперимент 15');document.querySelector('#arcade-lab').onclick();await waitFor('#pa-start');await pause();document.querySelector('#pa-start').onclick();await waitFor('#lab-brew');assert.equal(document.querySelector('[data-card="1"]').disabled,true);assert.equal(games.get('lab').rounds,14);}
   const labBoard=document.querySelector('#lab-board'),primary=document.querySelector('.lab-primary');
   document.querySelector('[data-card="2"]').onclick();
   if(i===7){labFail=true;document.querySelector('#lab-brew').onclick();await waitFor('#lab-retry');assert.equal(document.querySelector('#lab-board'),labBoard);assert.equal(games.get('lab').rounds,6);document.querySelector('#lab-retry').onclick();}
   else document.querySelector('#lab-brew').onclick();
   assert.equal(document.querySelector('#lab-board'),labBoard);
   await waitFor('#pa-next');assert.equal(document.querySelector('#lab-board'),labBoard);assert.equal(document.querySelector('.lab-primary'),primary);
   if(i===20)assert.match(document.querySelector('#lab-badges').innerHTML,/Юный алхимик/);
   document.querySelector('#pa-next').onclick();await waitFor('#lab-brew');assert.equal(document.querySelector('#lab-board'),labBoard);
  }
  assert.equal(games.get('lab').rounds,21);assert.equal(games.get('lab').result,null);
  document.querySelector('#pa-finish').onclick();await waitFor('#pa-leave');document.querySelector('#pa-leave').onclick();await waitFor('#arcade-mail');await pause();assert.equal(document.querySelector('#arcade-lab-best').textContent,'Личный рекорд: 105');
  // Mail: resumed on same round, three wrong answers close the game, no orphan timer.
  document.querySelector('#arcade-mail').onclick();await waitFor('#pa-start');await pause();document.querySelector('#pa-start').onclick();await waitFor('[data-bin="8"]');
  let mailButton=document.querySelector('[data-bin="8"]'),mailBoard=document.querySelector('.power-arcade15');
  mailButton.onclick();mailButton.onclick();await pause();assert.equal(games.get('mail').rounds,1);
  assert.equal(document.querySelector('[data-bin="8"]'),mailButton);assert.equal(document.querySelector('.power-arcade15'),mailBoard);
  document.querySelector('#pa-back').onclick();await waitFor('#arcade-mail');await pause();assert.equal(document.querySelector('#arcade-mail-best').textContent,'Личный рекорд: 1 · Продолжить: посылка 2');document.querySelector('#arcade-mail').onclick();await waitFor('#pa-start');await pause();document.querySelector('#pa-start').onclick();await waitFor('[data-bin="8"]');
  assert.equal(games.get('mail').rounds,1);
  mailButton=document.querySelector('[data-bin="8"]');mailBoard=document.querySelector('.power-arcade15');
  mailFail=true;mailButton.onclick();await pause();assert.equal(games.get('mail').rounds,1);assert.equal(document.querySelector('#mail-retry').hidden,false);assert.equal(document.querySelector('.power-arcade15'),mailBoard);
  document.querySelector('#mail-retry').onclick();await pause();assert.equal(games.get('mail').rounds,2);assert.equal(document.querySelector('[data-bin="8"]'),mailButton);
  let mailMisses=0;
  for(let i=3;i<=95;i++){
   if(i===40){
    document.querySelector('[data-bin="0"]').onclick();await pause();mailMisses++;
    assert.equal(games.get('mail').correct,39);assert.equal(games.get('mail').rounds,40);
    assert.equal(document.querySelector('#mail-lesson').hidden,true);assert.equal(games.get('mail').lives,2);
   }
   if([11,21,31,41,51,61,71,81].includes(i)){
    assert.equal(document.querySelector('#mail-lesson').hidden,false);assert.equal(ticks.size,0);
    mailButton.onclick();await pause();assert.equal(games.get('mail').rounds,i-1+mailMisses);
    document.querySelector('#mail-lesson-next').onclick();assert.equal(document.querySelector('#mail-lesson').hidden,true);
   }
   mailButton.onclick();await pause();assert.equal(games.get('mail').rounds,i+mailMisses);assert.equal(games.get('mail').correct,i);assert.equal(document.querySelector('.power-arcade15'),mailBoard);assert.equal(document.querySelector('[data-bin="8"]'),mailButton);
  }
  for(let i=0;i<3-mailMisses;i++){document.querySelector('[data-bin="0"]').onclick();await pause();}
  await waitFor('#pa-leave');assert.equal(games.get('mail').lives,0);assert.equal(ticks.size,0);document.querySelector('#pa-leave').onclick();await waitFor('#arcade-back');await pause();assert.equal(document.querySelector('#arcade-mail-best').textContent,'Личный рекорд: 95');
  document.querySelector('#arcade-back').onclick();await waitFor('#room-achievements');await pause();document.querySelector('#room-achievements').onclick();await waitFor('#awards-back');assert.match(document.querySelector('#content').innerHTML,/Юный алхимик/);assert.match(document.querySelector('#content').innerHTML,/Получено/);
  document.querySelector('[data-category="daily"]').onclick();assert.match(document.querySelector('#content').innerHTML,/2 \/ 10/);assert.match(document.querySelector('#content').innerHTML,/aria-valuenow="2"/);
  document.querySelector('#awards-back').onclick();await waitFor('#play-pet');document.querySelector('#play-pet').onclick();await waitFor('#arcade-cafe');await pause();
  // From the pet room, open café, play every type through 20 perfect shifts.
  assert.equal(document.querySelector('#arcade-cafe-best').textContent,'Личный рекорд: 0');
  document.querySelector('#arcade-cafe').onclick();await waitFor('#cafe-start');document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
  for(let i=0;i<22;i++){
   if(i===6){await waitFor('#cafe-lesson-next');assert.match(document.querySelector('#content').innerHTML,/18% от 50/);document.querySelector('#cafe-lesson-next').onclick();}
   await waitFor('#cafe-open');
   if(i===14){
    // Simulate the phone at shift 15: some stock entered, then the tab is
    // discarded. Persisted draft and server run survive a fresh controller.
    assert.equal(cafeRun.answers.length,14);const prior=structuredClone(cafeRun.answers),id=cafeRun.id;
    document.querySelector('[data-plus="1"]').onclick();now+=5000;timerTick();
    const time=document.querySelector('#cafe-seconds').textContent;assert.equal(time,'25 с');
    const draft=JSON.parse(storage.get('mathoria.cafe.draft.v14a.'+id));assert.equal(draft.shift,15);assert.equal(draft.stock[0],1);
    // First verify the normal save-and-exit path (no finish call).
    document.querySelector('#cafe-back').onclick();await waitFor('#arcade-cafe');await pause();
    assert.equal(cafeRun.result,null);assert.deepEqual(cafeRun.answers,prior);
    assert.match(document.querySelector('#arcade-cafe-best').textContent,/15\/20/);
    document.querySelector('#arcade-cafe').onclick();await waitFor('#cafe-start');await pause();
    assert.match(document.querySelector('#cafe-start').textContent,/Продолжить · смена 15/);
    document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
    assert.equal(cafeRun.id,id);assert.equal(document.querySelector('#cafe-portion-1').value,1);
    assert.equal(document.querySelector('#cafe-seconds').textContent,time);
    assert.deepEqual(cafeRun.answers,prior);
    // Now simulate storage-free device switch: only the current draft is lost.
    document.querySelector('#cafe-back').onclick();await waitFor('#arcade-cafe');
    storage.delete('mathoria.cafe.draft.v14a.'+id);
    document.querySelector('#arcade-cafe').onclick();await waitFor('#cafe-start');await pause();
    document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
    assert.equal(cafeRun.id,id);assert.equal(cafeRun.answers.length,14);assert.equal(document.querySelector('#cafe-portion-1').value,0);
   }
   const expected=cafeNeed(cq[i]);
   if(i===0){
    // Button-based preparation uses dish ids, not position.
    for(let j=0;j<expected.length;j++)for(let n=0;n<expected[j];n++)document.querySelector('[data-plus="'+(j+1)+'"]').onclick();
   }else{
    // Direct entry handles larger orders without excessive tapping.
    for(const id of cq[i].kitchen){const field=document.querySelector('#cafe-portion-'+id);field.value=String(expected[id-1]);field.oninput();}
   }
   assert.equal(document.querySelector('#cafe-open').disabled,false);
   if(i===14)cafeFailBefore=true;
   if(i===15)cafeFailAfter=true;
   document.querySelector('#cafe-open').onclick();
   if(i===14||i===15){
    await waitFor('#cafe-retry-shift');
    assert.equal(cafeRun.answers.length,i===14?14:16);
    const id=cafeRun.id;
    assert.equal(JSON.parse(storage.get('mathoria.cafe.draft.v14a.'+id)).pending,true);
    document.querySelector('#cafe-back').onclick();await waitFor('#arcade-cafe');
    document.querySelector('#arcade-cafe').onclick();await waitFor('#cafe-start');await pause();
    document.querySelector('#cafe-start').onclick();
    if(i===15){await waitFor('#cafe-open');assert.equal(cafeRun.answers.length,16);continue;}
   }
   await waitFor('#cafe-skip');document.querySelector('#cafe-skip').onclick();await waitFor('#cafe-next');
   if(i===19){assert.match(document.querySelector('#content').innerHTML,/Двадцать смен завершены/);assert.equal(cafeRun.result,null);}
   document.querySelector('#cafe-next').onclick();
  }
  await waitFor('#cafe-finish');document.querySelector('#cafe-finish').onclick();await waitFor('#cafe-leave');assert.equal(cafeSubmissions[0].length,22);assert.ok(cafePerfect);assert.equal(cafeStartCount,1);assert.equal(cafeFinishCount,1);
  assert.ok(cafeBest>100);assert.match(document.querySelector('#content').innerHTML,/Мастер кафе/);
  document.querySelector('#cafe-leave').onclick();await waitFor('#arcade-cafe');await pause();
  assert.equal(document.querySelector('#arcade-cafe-best').textContent,'Личный рекорд: '+cafeBest);
  assert.equal(document.querySelector('#arcade-best').textContent,'Личный рекорд: '+best);
  // Replay: timeouts remove exactly three stars; no answer or score is retained from the old run.
  document.querySelector('#arcade-cafe').onclick();await waitFor('#cafe-start');document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
  for(let i=0;i<3;i++){
   if(i===0){visibility(true);now+=50000;visibility(false);timerTick();assert.ok(document.querySelector('#cafe-open'));}
   now+=31000;timerTick();await waitFor('#cafe-skip');document.querySelector('#cafe-skip').onclick();await waitFor('#cafe-next');document.querySelector('#cafe-next').onclick();
   if(i===0){assert.match(document.querySelector('#content').innerHTML,/⭐⭐☆/);
    document.querySelector('#cafe-back').onclick();await waitFor('#arcade-cafe');document.querySelector('#arcade-cafe').onclick();await waitFor('#cafe-start');await pause();document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
    assert.match(document.querySelector('#content').innerHTML,/⭐⭐☆/);assert.equal(cafeRun.answers.length,1);}

  }
  await waitFor('#cafe-leave');assert.equal(cafeSubmissions[1].length,3);assert.ok(cafeSubmissions[1].flat().every(x=>x===0));assert.equal(ticks.size,0);
  document.querySelector('#cafe-leave').onclick();await waitFor('#arcade-cafe');document.querySelector('#arcade-back').onclick();await waitFor('#room-fox');
  // The same staged renderer is exercised from the actual new entry module.
  document.querySelector('#room-back').onclick();await waitFor('#training');document.querySelector('#training').onclick();
  document.querySelector('[data-adventure="algebra-1-1"]').onclick();await waitFor('[data-stage="3"]');
  assert.ok(document.querySelector('[data-stage="4"]').disabled);assert.ok(!document.querySelector('[data-stage="2"]').disabled);
  document.querySelector('[data-stage="3"]').onclick();await waitFor('[data-step="1"]');
  assert.ok(document.querySelector('[data-step="4"]').disabled);
  for(let step=1;step<=4;step++){
   document.querySelector('[data-step="'+step+'"]').onclick();await waitFor('#stat-start');
   assert.match(document.querySelector('#content').innerHTML,step===4?/Итоговое испытание/:/Вспомним правило/);
   document.querySelector('#stat-start').onclick();await waitFor('#stat-input');
   if(step===1){document.querySelector('#stat-hint').onclick();await pause();assert.match(document.querySelector('#content').innerHTML,/Сложи показатели/);}
   for(let i=0;i<(step===4?10:4);i++){
    document.querySelector('#stat-input').value='5';document.querySelector('#stat-answer').onsubmit({preventDefault(){}});await waitFor('#stat-next');
    document.querySelector('#stat-next').onclick();
   }
   await waitFor('#stat-continue');assert.match(document.querySelector('#content').innerHTML,step===4?/Лига пройдена/:/Ступень освоена/);
   assert.equal(!!document.querySelector('#stat-rest'),step===4);
   document.querySelector('#stat-continue').onclick();
  }
  assert.ok(!document.querySelector('[data-stage="4"]').disabled);
  document.querySelector('#stat-back').onclick();await waitFor('[data-adventure="algebra-1-3"]');
  document.querySelector('[data-adventure="algebra-1-3"]').onclick();await waitFor('[data-stage="2"]');
  document.querySelector('[data-stage="2"]').onclick();document.querySelector('[data-step="1"]').onclick();document.querySelector('#stat-start').onclick();await waitFor('#stat-answer');
  let radio=document.querySelector('#stat-answer').querySelectorAll('input')[0];radio.checked=true;
  assert.ok(!document.querySelector('#stat-input'));assert.match(document.querySelector('#content').innerHTML,/katex/);
  document.querySelector('#stat-answer').onsubmit({preventDefault(){}});await waitFor('#stat-next');
  assert.match(document.querySelector('#content').innerHTML,/Правильно!/);
  document.querySelector('#stat-rank').onclick();document.querySelector('#stat-map').onclick();document.querySelector('#stat-back').onclick();
  document.querySelector('[data-q="2"]').onclick();document.querySelector('[data-adventure="algebra-2-4"]').onclick();await waitFor('[data-stage="2"]');
  document.querySelector('[data-stage="2"]').onclick();document.querySelector('[data-step="1"]').onclick();document.querySelector('#stat-start').onclick();await waitFor('#stat-input');
  assert.ok(calls.some(([n,a])=>n==='mathoria_statistics'&&a==='start'));
  // One complete FSU league, with real generated choice and numeric questions.
  document.querySelector('#stat-rank').onclick();document.querySelector('#stat-map').onclick();document.querySelector('#stat-back').onclick();
  document.querySelector('[data-q="3"]').onclick();
  assert.match(document.querySelector('#content').innerHTML,/Мир формул/);
  assert.equal(document.querySelector('[data-adventure="algebra-3-2"]'),null);
  document.querySelector('[data-adventure="algebra-3-1"]').onclick();await waitFor('[data-stage="1"]');
  assert.match(document.querySelector('#content').innerHTML,/III четверть/);
  assert.equal(document.querySelector('[data-stage="2"]').disabled,true);
  document.querySelector('[data-stage="1"]').onclick();
  for(let step=1;step<=4;step++){
   document.querySelector('[data-step="'+step+'"]').onclick();await waitFor('#stat-start');
   assert.match(document.querySelector('#content').innerHTML,step===4?/Итоговое испытание/:/katex/);
   document.querySelector('#stat-start').onclick();await waitFor('#stat-answer');
   for(let i=0;i<(step===4?10:4);i++){
    if(step===1&&i===2){
     document.querySelector('#stat-rank').onclick();document.querySelector('[data-step="1"]').onclick();document.querySelector('#stat-start').onclick();await waitFor('#stat-answer');
     assert.equal(attempts.get('algebra-3-1:1:1').marks.length,2);
    }
    const answer=fsuQ(1,step,i).answer,field=document.querySelector('#stat-input');
    if(field)field.value=answer;else document.querySelector('#stat-answer').querySelectorAll('input')[Number(answer)-1].checked=true;
    document.querySelector('#stat-answer').onsubmit({preventDefault(){}});await waitFor('#stat-next');
    document.querySelector('#stat-next').onclick();
   }
   await waitFor('#stat-continue');
   assert.match(document.querySelector('#content').innerHTML,step===4?/Лига пройдена/:/Ступень освоена/);
   document.querySelector('#stat-continue').onclick();
  }
  assert.equal(routes['algebra-3-1'].stage,2);
  assert.equal(document.querySelector('[data-stage="2"]').disabled,false);
  document.querySelector('#stat-back').onclick();await waitFor('#back');document.querySelector('#back').onclick();await waitFor('#continue-adventure');await pause();
  assert.match(document.querySelector('#student-home').innerHTML,/Мир формул/);
  document.querySelector('#continue-adventure').onclick();await waitFor('[data-step="1"]');
  assert.match(document.querySelector('#content').innerHTML,/Квадрат суммы/);
  assert.ok(calls.some(([n,a])=>n==='mathoria_cafe'&&a==='checkpoint'));assert.ok(calls.some(([n,a])=>n==='mathoria_cafe'&&a==='resume'));
  assert.ok(calls.some(([n,a])=>n==='mathoria_arcade'&&a==='finish'));
 }finally{document.querySelector('#room-back')?.onclick?.();await document.querySelector('#exit')?.onclick?.();globalThis.setInterval=realSetInterval;globalThis.clearInterval=realClearInterval;}
});

test('phone page discarded at shift 15: fresh controller restores confirmed game and same-device kitchen without charging rest time',async()=>{
 const body=new Element('body'),events=new Map(),windowEvents=new Map(),storage=new Map([['mathoria.session.v1','reload-test-token']]);
 const listen=(m,name,fn)=>{if(!m.has(name))m.set(name,new Set());m.get(name).add(fn);};
 const emit=(m,name)=>{for(const fn of m.get(name)??[])fn();};
 globalThis.document={body,hidden:false,querySelector:s=>body.querySelector(s),createElement:t=>new Element(t),addEventListener:(n,f)=>listen(events,n,f),removeEventListener:(n,f)=>events.get(n)?.delete(f)};
 globalThis.window=globalThis;globalThis.addEventListener=(n,f)=>listen(windowEvents,n,f);globalThis.removeEventListener=(n,f)=>windowEvents.get(n)?.delete(f);
 globalThis.localStorage={getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)};
 let now=1000;Object.defineProperty(globalThis,'performance',{value:{now:()=>now},configurable:true});
 const realSetInterval=globalThis.setInterval,realClearInterval=globalThis.clearInterval,timers=new Map();
 globalThis.setInterval=(fn,ms)=>{const id={};timers.set(id,fn);return id;};globalThis.clearInterval=id=>timers.delete(id);
 const q={mode:'tickets',total:8,kitchen:[3,1,2],orders:[1,3,2,1,1,3,2,3],entries:[],time:30};
 const qs=Array.from({length:20},()=>structuredClone(q)),answers=Array.from({length:14},(_,i)=>i===3?[0,0,0]:[3,2,3]);
 const saved={id:'phone-run',active:true,shifts:14,lives:2,score:169,guests:104,perfect:13,best:0,perfect_done:false,reward_today:false};
 globalThis.fetch=async(url,opts)=>{
  const rpc=url.split('/').at(-1),arg=JSON.parse(opts.body);
  assert.equal(arg.p_token,'reload-test-token');
  if(rpc==='mathoria_profile')return {ok:true,json:async()=>({id:'reload-test',role:'student'})};
  assert.equal(rpc,'mathoria_cafe');
  if(arg.p_action==='status')return {ok:true,json:async()=>saved};
  assert.equal(arg.p_action,'resume');assert.equal(arg.p_run,saved.id);
  return {ok:true,json:async()=>({...saved,questions:qs,answers:structuredClone(answers),result:null})};
 };
 const {restore}=await import('../js/api.js?v=004b');await restore();const {openCafe}=await import('../js/cafe-015.js');
 try{
  body.innerHTML='<main id="reload-host"></main>';
  openCafe(document.querySelector('#reload-host'),()=>{});await waitFor('#cafe-start');await pause();
  document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
  document.querySelector('[data-plus="1"]').onclick();document.querySelector('[data-plus="3"]').onclick();
  now+=6500;for(const tick of timers.values())tick();
  assert.equal(document.querySelector('#cafe-seconds').textContent,'24 с');
  // Phone backgrounds the page; OS destroys it. No in-game back/finish click.
  document.hidden=true;emit(events,'visibilitychange');emit(windowEvents,'pagehide');
  const draft=JSON.parse(storage.get('mathoria.cafe.draft.v14a.phone-run'));assert.equal(draft.remaining,23.5);
  timers.clear();events.clear();windowEvents.clear();body.innerHTML='<main id="reload-host"></main>';
  now+=300000;document.hidden=false;
  openCafe(document.querySelector('#reload-host'),()=>{});await waitFor('#cafe-start');await pause();
  assert.match(document.querySelector('#cafe-start').textContent,/15\/20/);
  document.querySelector('#cafe-start').onclick();await waitFor('#cafe-open');
  assert.match(document.querySelector('#reload-host').innerHTML,/⭐⭐☆/);
  assert.match(document.querySelector('#reload-host').innerHTML,/>169</);
  assert.equal(document.querySelector('#cafe-seconds').textContent,'24 с');
  assert.equal(document.querySelector('#cafe-portion-1').value,1);
  assert.equal(document.querySelector('#cafe-portion-3').value,1);
 }finally{
  timers.clear();globalThis.setInterval=realSetInterval;globalThis.clearInterval=realClearInterval;
  delete globalThis.addEventListener;delete globalThis.removeEventListener;
 }
});
