// Local student-only reminder; no server calls, no background time, no exam interruption.
export const BREAK_AFTER=20*60*1000;
export const accumulate=(elapsed,delta,active)=>active?elapsed+Math.max(0,Math.min(5000,delta)):elapsed;
const steps=[
 ['Дай глазам отдохнуть','Отведи взгляд от экрана и спокойно посмотри вдаль. Несколько раз мягко моргни.',25],
 ['Расслабь плечи','Сядь или встань удобно. Медленно подними и опусти плечи несколько раз.',20],
 ['Немного движения','Мягко потянись руками вверх, если тебе удобно. Расслабь руки и спокойно подыши.',20]
];
let timer=null,mode='idle',key='',elapsed=0,last=0,launch=null,dialog=null,exerciseTimer=null,voice=false,step=0,left=0,exerciseLast=0,pending=false;
function persist(){try{sessionStorage.setItem(key,String(elapsed));}catch{}}
function cancelVoice(){try{window.speechSynthesis?.cancel();}catch{}}
function speak(s){if(!voice)return;try{cancelVoice();const u=new SpeechSynthesisUtterance(s);u.lang='ru-RU';u.rate=.9;window.speechSynthesis.speak(u);}catch{}}
function examRunning(){return mode==='exam'&&!!document.querySelector('#content #study-clock');}
function sync(){if(launch){launch.hidden=examRunning()||elapsed<BREAK_AFTER||!!dialog;if(!launch.hidden&&!document.hidden)openBreak();}}
function dismiss(completed=false){if(exerciseTimer!==null)clearInterval(exerciseTimer);exerciseTimer=null;cancelVoice();if(dialog){const d=dialog;dialog=null;try{d.close();}catch{}d.remove();}if(completed)elapsed=0;else if(elapsed>=BREAK_AFTER)elapsed=BREAK_AFTER-5*60*1000;pending=false;last=performance.now();persist();sync();}
function drawStep(){
 if(!dialog)return;
 if(step>=steps.length){dialog.querySelector('.break-step').innerHTML='<h3>Отлично!</h3><p>Можешь продолжить учиться или отдохнуть подольше.</p>';dialog.querySelector('.break-clock').textContent='✓';dialog.querySelector('#break-next').textContent='Вернуться';dialog.querySelector('#break-next').onclick=()=>dismiss(true);speak('Отлично! Можешь продолжить учиться или отдохнуть подольше.');return;}
 const [title,desc,seconds]=steps[step];left=seconds;exerciseLast=performance.now();dialog.querySelector('.break-step').innerHTML=`<h3>${step+1} из ${steps.length} · ${title}</h3><p>${desc}</p>`;dialog.querySelector('.break-clock').textContent=seconds+' с';dialog.querySelector('#break-next').textContent='Следующее упражнение';dialog.querySelector('#break-next').onclick=()=>{step++;drawStep();};speak(title+'. '+desc);
}
export function openBreak(){
 if(!key||examRunning()||dialog||typeof HTMLDialogElement==='undefined'||typeof HTMLDialogElement.prototype.showModal!=='function')return;pending=true;dialog=document.createElement('dialog');dialog.className='break-dialog';dialog.setAttribute('aria-label','Физминутка');
 dialog.innerHTML=`<img class="break-fox" src="assets/fox/idle.webp" alt="Лисёнок"><h2>Физминутка</h2><p>Давай ненадолго отдохнём! Делай упражнения в удобном темпе; если некомфортно, пропусти.</p><label class="break-voice"><input id="break-voice" type="checkbox" ${voice?'checked':''}> Озвучивать инструкции</label><div class="break-clock">1 мин</div><div class="break-step"><p>Твой текущий ответ и прогресс останутся на месте.</p></div><button class="wide" id="break-next">Начать</button><button class="secondary wide" id="break-close">Позже / закрыть</button>`;
 document.body.append(dialog);
 const checkbox=dialog.querySelector('#break-voice');checkbox.disabled=!('speechSynthesis' in window&&'SpeechSynthesisUtterance' in window);checkbox.onchange=()=>{voice=checkbox.checked;if(!voice)cancelVoice();};
 dialog.querySelector('#break-close').onclick=()=>dismiss(false);dialog.addEventListener('cancel',e=>{e.preventDefault();dismiss(false);});
 dialog.querySelector('#break-next').onclick=()=>{step=0;drawStep();exerciseTimer=setInterval(()=>{if(!dialog||step>=steps.length)return;const now=performance.now();if(!document.hidden)left-=Math.min(1,(now-exerciseLast)/1000);exerciseLast=now;dialog.querySelector('.break-clock').textContent=Math.max(0,Math.ceil(left))+' с';if(left<=0){step++;drawStep();}},250);};
 dialog.showModal();sync();
}
export function breakStop(){if(timer!==null)clearInterval(timer);timer=null;if(dialog)dismiss(false);if(key)persist();launch?.remove();launch=null;key='';mode='idle';elapsed=0;}
export function breakStart(id){breakStop();key='mathoria.break.'+id;try{elapsed=Math.max(0,Number(sessionStorage.getItem(key))||0);}catch{}last=performance.now();
 launch=document.createElement('button');launch.className='break-launch';launch.textContent='🦊 Пора отдохнуть';launch.hidden=true;launch.onclick=openBreak;document.querySelector('#app').prepend(launch);
 timer=setInterval(()=>{const now=performance.now();const active=!!key&&!document.hidden&&!dialog;elapsed=accumulate(elapsed,now-last,active);last=now;persist();sync();},1000);
}
export function breakMode(next){mode=next;if(next==='exam'&&dialog)dismiss(false);last=performance.now();sync();}

if(typeof document!=='undefined')document.addEventListener('visibilitychange',()=>{last=performance.now();if(!document.hidden&&key)sync();});
