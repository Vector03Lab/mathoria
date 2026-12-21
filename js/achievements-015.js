import {call} from './api.js?v=004b';
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export const categories=[['journey','Приключения'],['arcade','Аркады'],['daily','Задачи дня'],['pet','Питомец'],['special','Особые']];
export function orderedAchievements(items,category){return items.filter(a=>a.category===category).sort((a,b)=>String(a.section).localeCompare(b.section,'ru')||Number(a.earned)-Number(b.earned)||(b.progress/b.target-a.progress/a.target)||String(a.title).localeCompare(b.title,'ru'));}
export function openAchievements(el,back,initial=null){
 let active=true,items=initial,category='arcade',error=false;
 const alive=()=>active&&el.isConnected;
 const bind=(id,fn)=>{const b=el.querySelector('#'+id);if(b)b.onclick=fn;};
 function draw(){
  if(!alive())return;
  let section='';
  const rows=items?orderedAchievements(items,category).map(a=>{
   const title=section!==a.section?'<h3>'+esc(a.section)+'</h3>':'';section=a.section;
   const progress=Math.min(Number(a.target),Math.max(0,Number(a.progress))),target=Number(a.target);
   return title+'<article class="achievement-entry '+(a.earned?'earned':'locked')+'"><span class="achievement-icon" aria-hidden="true">'+esc(a.icon)+'</span><div><strong>'+esc(a.title)+'</strong><p>'+esc(a.description)+'</p>'+(a.earned?'<span class="achievement-complete">✓ Получено</span>':'<div class="achievement-progress" role="progressbar" aria-label="'+esc(a.title)+'" aria-valuemin="0" aria-valuemax="'+target+'" aria-valuenow="'+progress+'"><i style="width:'+Math.min(100,100*progress/target)+'%"></i></div><span class="muted">'+progress+' / '+target+'</span>')+'</div></article>';
  }).join(''):'';
  el.innerHTML='<section class="panel achievement-cabinet"><div class="row spread"><button class="secondary" id="awards-back">← В комнату</button><span class="muted">🏆 '+(items?items.filter(a=>a.earned).length+' / '+items.length:'')+'</span></div><h2>Шкаф достижений</h2><div class="achievement-tabs">'+categories.map(([id,name])=>'<button class="'+(category===id?'':'secondary')+'" data-category="'+id+'" aria-pressed="'+(category===id)+'">'+name+'</button>').join('')+'</div><div class="achievement-scroll">'+(error?'<p>Не удалось загрузить достижения.</p><button id="awards-retry">Повторить</button>':items?rows||'<p class="muted">В этом разделе пока нет достижений.</p>':'<p>Загружаем достижения…</p>')+'</div></section>';
  bind('awards-back',()=>{active=false;back();});bind('awards-retry',load);
  el.querySelectorAll('[data-category]').forEach(b=>b.onclick=()=>{category=b.dataset.category;draw();});
 }
 async function load(){error=false;draw();try{const r=await call('mathoria_achievements15');if(!Array.isArray(r))throw Error('Нет списка');items=r;}catch{error=true;}draw();}
 draw();if(!items)load();
}
