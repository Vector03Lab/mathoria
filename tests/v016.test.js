import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {mailTime,mailLessons,mailStage,lastDigit,recipeValue,recipeTex} from '../js/power-arcades-016.js';
import {renderFormula} from '../js/math-view.js';
const sql=readFileSync(new URL('../supabase/migrations/016_arcade_balance.sql',import.meta.url),'utf8');
const old=readFileSync(new URL('../supabase/migrations/015b_lab_catalog.sql',import.meta.url),'utf8');
const bank=JSON.parse(old.match(/\$bank\$([\s\S]*?)\$bank\$/)[1]),newBank=JSON.parse(sql.match(/\$widebank\$([\s\S]*?)\$widebank\$/)[1]);
const op=(v,c)=>c.op==='mul'?v+c.e:c.op==='div'?v-c.e:v*c.e;
function shortest(q){
 let paths=[{v:q.start,used:[]}];
 for(let i=0;i<=q.limit;i++){
  if(paths.some(x=>x.v===q.target))return i;
  paths=paths.flatMap(x=>q.cards.filter(c=>!x.used.includes(c.id)).map(c=>({v:op(x.v,c),used:[...x.used,c.id]})));
 }
 return Infinity;
}
test('140 wide laboratory puzzles: exactly two operations with no shortcuts',()=>{
 assert.equal(newBank.length,140);
 const pairs=new Map();
 for(const row of newBank){
  const q=row.question;
  assert.ok(Math.abs(row.delta)>=4&&Math.abs(row.delta)<=10);
  assert.equal(row.delta,q.target-q.start);
  assert.equal(shortest(q),2,row.signature);
  assert.equal(recipeValue(q,q.solution),q.target);
  assert.equal(new Set(q.solution.map(id=>q.cards.find(c=>c.id===id).op)).size,2);
  assert.doesNotMatch(renderFormula(recipeTex(q,q.solution)),/Не удалось отобразить/);
  pairs.set(row.delta,(pairs.get(row.delta)??0)+1);
 }
 assert.equal(pairs.size,14);
 for(const count of pairs.values())assert.equal(count,10);
});
test('all restricted laboratory pools have more than five unique pairs after excluding previous change',()=>{
 const full=[...bank,...newBank];
 for(const phase of ['balance2','mix2','mix3','mix4'])for(const broad of [false,true])for(const sign of phase==='balance2'?[-1,1]:[0]){
  const pool=full.filter(r=>r.phase===phase&&(!broad||Math.abs(r.delta)>=4)&&(!sign||sign*r.delta>0));
  for(const delta of new Set(pool.map(r=>r.delta)))assert.ok(new Set(pool.filter(r=>r.delta!==delta).map(r=>r.pair)).size>5);
 }
 assert.match(sql,/p_round=8 or abs\(x.delta\)>=4/);
 assert.match(sql,/p_round%4=0 or abs\(x.delta\)>=4/);
 assert.match(sql,/h->>'pair'=x.pair or h->>'signature'=x.signature/);
});
test('mail mixes categories; zero appears once per review band, cycle begins with 4–6',()=>{
 const bands=[...sql.matchAll(/array\[('(?:square|cube|zero|fixed|parity|cycle|multi)'(?:,'(?:square|cube|zero|fixed|parity|cycle|multi)')*)\]/g)].map(m=>m[1].replaceAll("'",'').split(','));
 assert.equal(bands.length,5);
 for(const band of bands){assert.equal(band.length,10);assert.ok(band.includes('zero'));assert.ok(new Set(band).size>=3);for(let i=0;i<10;i++)assert.notEqual(band[i],band[(i+1)%10]);}
 assert.equal(bands[0][0],'zero');
 assert.match(sql,/when p_round<=55 then 6 when p_round<=60 then 8/);
 assert.match(sql,/when 'zero' then b:=2\+floor\(random\(\)\*8\)::int;n:=0/);
 assert.equal(mailStage(11),2);
 assert.match(mailLessons[2][0],/Нулевая степень/);
 for(let b=1;b<=99;b++)assert.equal(lastDigit(b,0),1);
 for(const [i,t] of [[1,15],[10,11],[20,9],[35,6],[51,14],[70,10],[120,6]])assert.equal(mailTime(i),t);
 assert.equal(mailTime(51,{base:2,exponent:5}),16);
 assert.equal(mailTime(60,{base:3,exponent:8}),mailTime(60)+3);
 assert.equal(mailTime(110,{base:23,exponent:17}),mailTime(110)+4);
 for(const lesson of Object.values(mailLessons))assert.doesNotMatch(renderFormula(lesson[2].replaceAll('→',String.raw`\to`).replaceAll(';',String.raw`\qquad`)),/Не удалось отобразить/);
});
test('migration is additive; synthetic account smoke is rolled back before commit',()=>{
 assert.match(sql,/on conflict\(phase,signature\) do nothing/);
 assert.doesNotMatch(sql,/update mathoria\.game15_runs/i);
 assert.match(sql,/rollback to savepoint arcade16_smoke;\s*release savepoint arcade16_smoke;\s*commit;/);
 assert.match(sql,/Mathoria v0.16 arcade balance and smoke OK/);
});
test('lab action area is sticky and desktop controls move to side without reducing formula fonts',()=>{
 const css=readFileSync(new URL('../css/main-016.css',import.meta.url),'utf8');
 const previous=readFileSync(new URL('../css/main-015.css',import.meta.url),'utf8');
 assert.match(css,/\.lab-primary\{position:sticky;bottom:0/);
 assert.match(css,/\.lab-board \.lab-recipe\{display:grid;grid-template-columns:minmax\(0,1fr\) auto/);
 for(const prop of ['lab-potions','lab-recipe','lab-card']){
  const re=new RegExp('\\.'+prop+' \\.formula-scroll\\{font-size:([^;}]+)');
  if(previous.match(re))assert.equal(css.match(re)?.[1],previous.match(re)[1]);
 }
});
