import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {recipeValue,recipeTex} from '../js/power-arcades-015.js';
import {renderFormula} from '../js/math-view.js';

const sql=readFileSync(new URL('../supabase/migrations/015b_lab_catalog.sql',import.meta.url),'utf8');
const bank=JSON.parse(sql.match(/\$bank\$([\s\S]*?)\$bank\$/)[1]);
const op=(n,c)=>c.op==='mul'?n+c.e:c.op==='div'?n-c.e:n*c.e;
// Independent breadth-first enumeration of every physical-card permutation.
function shortest(q){
 let paths=[{n:q.start,used:[]}];
 for(let depth=0;depth<=q.limit;depth++){
  const wins=paths.filter(x=>x.n===q.target);
  if(wins.length)return {depth,wins};
  paths=paths.flatMap(x=>q.cards.filter(c=>!x.used.includes(c.id)).map(c=>({n:op(x.n,c),used:[...x.used,c.id]})));
 }
 return {depth:Infinity,wins:[]};
}
test('all 537 laboratory templates are solvable at precisely the intended shortest depth',()=>{
 assert.equal(bank.length,537);
 const stages=new Map();
 for(const {phase,pair,delta,signature,question:q} of bank){
  assert.equal(pair,q.start+':'+q.target);assert.equal(delta,q.target-q.start);
  assert.equal(signature,pair+'|'+q.cards.map(c=>c.op+':'+c.e).join(','));
  assert.equal(new Set(q.cards.map(c=>c.id)).size,q.cards.length);
  assert.ok(q.cards.length<=7);assert.ok(q.limit<=4);
  const {depth,wins}=shortest(q);
  assert.equal(depth,q.limit,signature);
  assert.equal(recipeValue(q,q.solution),q.target,signature);
  assert.equal(q.solution.length,q.limit);
  for(const win of wins)assert.equal(recipeValue(q,win.used),q.target);
  const combos=new Set(wins.map(w=>w.used.map(id=>q.cards.find(c=>c.id===id)).map(c=>c.op+':'+c.e).sort().join(',')));
  if(phase==='puzzle2')assert.ok(combos.size>=2,signature);
  if(phase==='intro2')assert.equal(combos.size,1);
  if(phase==='balance2')assert.ok(wins.some(w=>new Set(w.used.map(id=>q.cards.find(c=>c.id===id).op)).size===2));
  if(phase.startsWith('mix'))for(const w of wins){
   const types=new Set(w.used.map(id=>q.cards.find(c=>c.id===id).op));assert.ok(types.size>=2&&types.has('pow'),signature);
  }
  let n=q.start;for(const id of q.solution){n=op(n,q.cards.find(c=>c.id===id));assert.ok(Math.abs(n)<=36);}
  stages.set(phase,(stages.get(phase)||0)+1);
 }
 assert.equal(stages.get('mix4'),90);
 const example=bank.find(r=>r.signature==='5:9|mul:1,mul:2,mul:2,mul:3,mul:3').question;
 assert.equal(recipeValue(example,[1,4]),9);assert.equal(recipeValue(example,[2,3]),9);assert.throws(()=>recipeValue(example,[2,2]));
});
test('every difficulty pool can exclude five recent exponent pairs and the previous delta',()=>{
 for(const phase of new Set(bank.map(r=>r.phase))){
  const pool=bank.filter(r=>r.phase===phase);
  for(const oldDelta of new Set(pool.map(r=>r.delta))){
   const allowed=pool.filter(r=>r.delta!==oldDelta);
   for(const sign of phase==='balance2'?[-1,1]:[0]){
    assert.ok(new Set(allowed.filter(r=>!sign||r.delta*sign>0).map(r=>r.pair)).size>5,phase+' '+oldDelta);
   }
  }
 }
 assert.match(sql,/h->>'pair'=x.pair or h->>'signature'=x.signature/);
 assert.match(sql,/x.delta<>v_last_delta/);
 assert.match(sql,/jsonb_array_length\(h.items\)-5/);
});
test('advanced workload mixes two, three and four steps; formulas render at all levels',()=>{
 const cycle=JSON.parse(sql.match(/else 'mix'\|\|\(\(array(\[[\d,]+\])\)/)[1]);
 assert.deepEqual([2,3,4].map(d=>cycle.filter(i=>i===d).length),[3,4,3]);
 for(let i=0;i<cycle.length;i++)assert.notEqual(cycle[i],cycle[(i+1)%cycle.length]);
 for(const {question:q} of bank){
  assert.doesNotMatch(renderFormula(recipeTex({...q,base:2},q.solution)),/Не удалось отобразить/);
 }
 const q=bank.find(r=>r.phase==='mix4').question;
 assert.equal(recipeValue(q,q.solution),q.target);assert.throws(()=>recipeValue(q,[...q.solution,q.solution[0]]));
 assert.match(sql,/r.lab_recent:=mathoria.lab15b_remember/);
 assert.match(sql,/rollback to savepoint lab15b_smoke;\s*release savepoint lab15b_smoke;\s*commit;/);
 assert.match(sql,/'lines100','arcade','Лисьи маршруты'/);
});
