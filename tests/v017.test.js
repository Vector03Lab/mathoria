import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {fsuRoute,fsuContent} from '../js/fsu-content-017.js';
import {adventures} from '../js/adventures-017.js';
import {availableRoutes} from '../js/powers-017.js';
import {routeNames} from '../js/home-017.js';
import {renderFormula} from '../js/math-view.js';
const sql=readFileSync(new URL('../supabase/migrations/017_fsu_adventure_and_mail.sql',import.meta.url),'utf8');
const bank=JSON.parse(sql.match(/\$fsu_bank\$([\s\S]*?)\$fsu_bank\$/)[1]);
test('all FSU exercises have 8 unique templates per stage, skill, variant; every formula renders',()=>{
 assert.equal(bank.length,672);
 const pools=new Map(),sig=new Set();
 for(const t of bank){
  const k=[t.stage,t.skill,t.variant].join(':');
  pools.set(k,(pools.get(k)||0)+1);
  const q=t.question,s=[t.stage,t.skill,q.question,q.formula].join(':');
  assert.ok(!sig.has(s));sig.add(s);
  assert.ok(q.question&&q.hint&&q.example&&q.explanation);
  assert.doesNotMatch(renderFormula(q.formula),/Не удалось отобразить/,q.formula);
  if(q.format==='choice'){
   assert.equal(q.options.length,3);assert.equal(q.answer,'1');
   assert.equal(new Set(q.options.map(o=>o.formula)).size,3);
   for(const o of q.options)assert.doesNotMatch(renderFormula(o.formula),/Не удалось отобразить/,o.formula);
  } else {
   assert.equal(q.format,'number');assert.match(q.answer,/^-?\d{1,8}$/);
  }
 }
 assert.equal(pools.size,7*3*4);
 assert.ok([...pools.values()].every(n=>n===8));
});
test('eight leagues with three lessons, all displayed rules render; unified FSU route',()=>{
 assert.equal(fsuContent.ranks.length,8);
 assert.equal(fsuContent.lessons.length,8);
 for(let i=0;i<8;i++){
  assert.equal(fsuContent.ranks[i].length,4);assert.equal(fsuContent.lessons[i].length,3);
  for(const e of fsuContent.examples[i])assert.doesNotMatch(renderFormula(e),/Не удалось отобразить/,e);
 }
 assert.equal(routeNames[fsuRoute],fsuContent.title);
 assert.ok(availableRoutes.includes(fsuRoute));
 assert.deepEqual(adventures.algebra.filter(r=>r.quarter===3).map(r=>r.id),['algebra-3-1','algebra-3-6']);
 assert.match(fsuContent.lessons[3][0],/1–3–3–1/);
 assert.match(fsuContent.lessons[4][0],/противоположный/);
});
test('FSU SQL uses private bank, legacy state is never written from new route, smoke is atomic',()=>{
 assert.match(sql,/alter table mathoria.fsu17_templates enable row level security/);
 assert.match(sql,/revoke all on mathoria.fsu17_templates from public,anon,authenticated/);
 assert.match(sql,/if r.step=4 and p_route<>'algebra-3-1'/);
 assert.match(sql,/if p_route='algebra-3-1' then\s*insert into mathoria.algebra14_progress/);
 assert.match(sql,/row_number\(\) over\(order by random\(\)\)/);
 assert.match(sql,/rollback to savepoint fsu17_smoke;\s*release savepoint fsu17_smoke;\s*commit;/);
 assert.match(sql,/Mathoria v0.17 FSU and mail migration and smoke OK/);
});
