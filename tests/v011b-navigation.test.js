import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,existsSync} from 'node:fs';
// A lightweight DOM test double, not a real browser. Simulates the exact navigation
// callbacks and RPC replies without touching production or any real student's data.
const voidTags=new Set(['img','input','br','hr','link','meta']);
class Element{
 constructor(tag='div',attrs={},parent=null){this.tag=tag;this.attrs=attrs;this.parentElement=parent;this.children=[];this.dataset={};this.style={};this.disabled='disabled' in attrs;this.hidden='hidden' in attrs;this.textContent='';this.id=attrs.id??'';this.src=attrs.src??'';this.classes=new Set((attrs.class??'').split(/\s+/).filter(Boolean));for(const [k,v] of Object.entries(attrs))if(k.startsWith('data-'))this.dataset[k.slice(5)]=v;this.classList={add:(x)=>this.classes.add(x),remove:(x)=>this.classes.delete(x),toggle:(x,v)=>{if(v??!this.classes.has(x))this.classes.add(x);else this.classes.delete(x);},contains:x=>this.classes.has(x)};}
 get isConnected(){return this.parentElement?this.parentElement.children.includes(this)&&this.parentElement.isConnected:this===document.body;}
 set innerHTML(html){this.html=html;this.children=[];const stack=[this];for(const m of html.matchAll(/<(\/?)([\w-]+)([^>]*?)>/g)){const [,end,tag,raw]=m;if(end){if(stack.length>1)stack.pop();continue;}const attrs={};for(const a of raw.matchAll(/([\w:-]+)(?:="([^"]*)")?/g))attrs[a[1]]=a[2]??'';const node=new Element(tag,attrs,stack.at(-1));stack.at(-1).children.push(node);if(!voidTags.has(tag))stack.push(node);}}
 get innerHTML(){return this.html??'';}
 querySelectorAll(selector){const ps=selector.trim().split(/\s+/);let nodes=[this];for(const sel of ps){const out=[];const matches=n=>sel.startsWith('#')?n.id===sel.slice(1):sel.startsWith('.')?n.classes.has(sel.slice(1)):sel.startsWith('[')?Object.hasOwn(n.attrs,sel.slice(1,-1)):n.tag===sel;const visit=n=>{for(const child of n.children){if(matches(child))out.push(child);visit(child);}};nodes.forEach(visit);nodes=out;}return nodes;}
 querySelector(s){return this.querySelectorAll(s)[0]??null;}
 getAttribute(k){return k==='src'?this.src:this.attrs[k];}
 setAttribute(k,v){this.attrs[k]=v;}
 addEventListener(){}
 blur(){}
 prepend(el){el.parentElement=this;this.children.unshift(el);}
 remove(){if(this.parentElement)this.parentElement.children=this.parentElement.children.filter(x=>x!==this);}
 getContext(){return new Proxy({}, {get:(target,p)=>target[p]??(()=>{})});}
}
const pause=()=>new Promise(resolve=>setImmediate(resolve));
async function waitFor(selector){for(let i=0;i<30;i++){let el=document.querySelector(selector);if(el)return el;await pause();}throw Error('Missing '+selector);}
test('startup uses unique, present module and stylesheet paths',()=>{
 const html=readFileSync(new URL('../index.html',import.meta.url),'utf8');
 assert.match(html,/main-011b\.js/);assert.match(html,/main-011b\.css/);assert.match(html,/Не удалось загрузить Mathoria/);
 for(const name of ['main','home','arcade','pet-room','break','powers','daily','statistics']){
  const file=new URL('../js/'+name+'-011b.js',import.meta.url);assert.ok(existsSync(file));
  for(const m of readFileSync(file,'utf8').matchAll(/from ['"](\.\/[^'"]+)['"]/g))assert.ok(existsSync(new URL(m[1].split('?')[0],file)),m[1]);
 }
});
test('fresh student startup, arcade routes, pet interactions and game result',async()=>{
 const body=new Element('body');globalThis.document={body,compatMode:'CSS1Compat',hidden:false,querySelector:s=>body.querySelector(s),createElement:t=>new Element(t),addEventListener(){}};
 body.innerHTML='<main id="app"></main><aside id="pet-dock"></aside>';
 globalThis.window=globalThis;globalThis.matchMedia=()=>({matches:true});globalThis.Image=class{};
 const storage=new Map([['mathoria.session.v1','fictional-token']]);globalThis.localStorage={getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)};globalThis.sessionStorage=globalThis.localStorage;
 const calls=[];globalThis.fetch=async(url,opts)=>{const name=url.split('/').at(-1);const arg=JSON.parse(opts.body);calls.push([name,arg.p_action]);let r;
 if(name==='mathoria_profile')r={role:'student',id:'test-only',login:'test-student',class_name:'7Т'};
 else if(name==='mathoria_home')r={route:'algebra-2-4',stage:2,daily:{state:'not_started',streak:{current:0,best:0}},pet:{adopted:true}};
 else if(name==='mathoria_pet')r={adopted:true,age_days:0,food:1,bonus_today:false};
 else if(name==='mathoria_arcade'&&arg.p_action==='status')r={best:0,reward_today:false};
 else if(name==='mathoria_arcade'&&arg.p_action==='start')r={id:'mock-run',questions:Array.from({length:60},()=>({lines:[[10,30,100,30],[20,90,150,90]]}))};
 else if(name==='mathoria_arcade'&&arg.p_action==='finish')r={score:15,best:15,max_streak:5,earned:false,reward_today:false};
 else if(name==='mathoria_logout')r={ok:true};
 else throw Error('Unexpected mock RPC '+name+' '+arg.p_action);
 return {ok:true,json:async()=>r};};
 // Reuse the real entry module, not a reimplemented controller.
 await import('../js/main-011b.js');
 try{
  let arcade=await waitFor('#arcade');assert.equal(typeof arcade.onclick,'function');await pause();document.querySelector('#arcade').onclick();await waitFor('#arcade-start');await pause();
  document.querySelector('#arcade-start').onclick();await waitFor('#arcade-choice-1');
  for(let i=0;i<5;i++)document.querySelector('#arcade-choice-1').onclick();
  assert.equal(document.querySelector('#arcade-score').textContent,15);document.querySelector('#arcade-back').onclick();await waitFor('#arcade-leave');
  document.querySelector('#arcade-leave').onclick();await waitFor('#pet-room');await pause();document.querySelector('#pet-room').onclick();await waitFor('#room-fox');
  const holder=document.querySelector('.room-fox-holder'),fox=document.querySelector('#room-fox'),tail=document.querySelector('.room-tail-layer');
  assert.equal(holder.dataset.tail,'left');const idle=fox.src;
  document.querySelector('#touch-tail').onclick();assert.equal(holder.dataset.tail,'right');assert.equal(fox.src,idle);
  document.querySelector('#touch-tail').onclick();assert.equal(holder.dataset.tail,'left');assert.equal(fox.src,idle);
  document.querySelector('#touch-tail').onclick();document.querySelector('#touch-head').onclick();assert.match(fox.src,/happy\.webp$/);assert.equal(fox.src,tail.src);assert.equal(holder.dataset.tail,'right');
  document.querySelector('#play-pet').onclick();await waitFor('#arcade-start');await pause();document.querySelector('#arcade-back').onclick();await waitFor('#room-fox');
  assert.ok(calls.some(([n,a])=>n==='mathoria_arcade'&&a==='finish'));
 }finally{document.querySelector('#room-back')?.onclick?.();await document.querySelector('#exit')?.onclick?.();}
});
