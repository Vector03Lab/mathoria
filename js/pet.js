// v0.07: local, event-driven fox, with no server calls and no persistent animation loop.
const poses=['idle','blink','left','right','jump','sleep','wave','happy'];
const src=Object.fromEntries(poses.map(p=>[p,new URL(`../assets/fox/${p}.webp`,import.meta.url).href]));
let profileId=null,hidden=false,quiet=false,restTimer=0,blinkTimer=0,idleTimer=0,returnTimer=0,pose='idle',loaded=false,preloaded=[];
const dock=()=>document.querySelector('#pet-dock');
const reduced=()=>typeof matchMedia!=='undefined'&&matchMedia('(prefers-reduced-motion: reduce)').matches;
const messages={hello:['Привет! Рад тебя видеть!','С возвращением!'],right:['Отлично!','Так держать!','Хорошая работа!'],wrong:['Бывает. Попробуем ещё!','Ошибки помогают учиться.','У тебя получится.'],pass:['Уровень пройден! Ура!','Мы справились!'],hint:['Вспомни правило. У тебя получится!','Разберёмся вместе.'],touch:['Привет! Я рядом.','Рад тебя видеть!']};
const states={hello:'wave',right:'happy',wrong:'left',pass:'jump',hint:'right',touch:'wave'};
function ready(){return !!profileId&&!hidden&&!document.hidden&&!!dock()&&!quiet;}
function clear(){for(const t of [restTimer,blinkTimer,idleTimer,returnTimer])clearTimeout(t);restTimer=blinkTimer=idleTimer=returnTimer=0;}
function change(p,message=''){const el=dock();if(!el||el.hidden)return;const img=el.querySelector('.fox');const bubble=el.querySelector('#fox-message');if(!img||!bubble)return;if(p!==pose||!img.getAttribute('src')){pose=p;img.src=src[p]||src.idle;}bubble.textContent=message;}
function animate(kind){const el=dock();if(!el)return;el.dataset.reaction='';if(reduced()||quiet)return; // restart only on a discrete event
 void el.offsetWidth;el.dataset.reaction=kind;}
function scheduleBlink(){if(!ready()||reduced())return;blinkTimer=setTimeout(()=>{if(!ready()||pose!=='idle')return;change('blink');blinkTimer=setTimeout(()=>{if(ready()){change('idle');scheduleBlink();}},170);},4500+Math.random()*3500);}
function idle(){clear();if(!profileId||hidden||document.hidden)return;change('idle');animate('');if(quiet||reduced())return;scheduleBlink();restTimer=setTimeout(()=>{if(!ready())return;clear();change('sleep');idleTimer=setTimeout(idle,10000);},35000+Math.random()*20000);}
function warm(){if(loaded)return;loaded=true;preloaded=Object.values(src).map(url=>{const i=new Image();i.src=url;return i;});}
function paint(){const el=dock();if(!el)return;clear();el.hidden=!profileId||hidden;el.innerHTML=el.hidden?'':`<div class="fox-bubble" id="fox-message" role="status"></div><button type="button" class="fox-touch" aria-label="Поздороваться с лисёнком"><img class="fox" width="240" height="240" alt="Лисёнок Mathoria" draggable="false"></button>`;document.body.classList.toggle('pet-visible',!el.hidden);if(!el.hidden){warm();el.querySelector('.fox-touch').onclick=()=>petReact('touch');el.querySelector('.fox-touch').disabled=quiet;pose='';change('idle');}}
export function petShow(id){if(profileId===id)return;profileId=id;hidden=false;quiet=false;try{hidden=localStorage.getItem('mathoria.pet.hidden.'+id)==='1';}catch{}paint();petReact('hello');}
export function petHide(){clear();profileId=null;quiet=false;paint();}
export function petToggle(){if(!profileId)return false;hidden=!hidden;try{localStorage.setItem('mathoria.pet.hidden.'+profileId,hidden?'1':'0');}catch{}paint();if(!hidden){if(quiet)idle();else petReact('hello');}return !hidden;}
export function petEnabled(){return !!profileId&&!hidden;}
export function petQuiet(on){if(quiet===Boolean(on))return;quiet=Boolean(on);clear();const el=dock();const b=el?.querySelector('.fox-touch');if(b)b.disabled=quiet;idle();}
export function petReact(kind){if(!ready()||!messages[kind])return;clear();const pool=messages[kind];change(states[kind],pool[Math.floor(Math.random()*pool.length)]);animate(kind);returnTimer=setTimeout(idle,kind==='hello'?3800:2800);}
if(typeof document!=='undefined')document.addEventListener('visibilitychange',()=>{document.body.classList.toggle('page-hidden',document.hidden);if(document.hidden){clear();const el=dock();if(el)el.dataset.reaction='';}else idle();});
