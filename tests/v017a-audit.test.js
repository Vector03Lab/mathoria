import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {renderFormula} from '../js/math-view.js';
import {mailStage,mailTime,mailNeededStage,mailPendingLesson,mailLessons} from '../js/mail-rules-017a.js';
import {mailStage as oldStage,mailTime as oldTime} from '../js/mail-rules-017.js';
import {fsuContent} from '../js/fsu-content-017a.js';
const load=p=>readFileSync(new URL('../'+p,import.meta.url),'utf8');
const sql=load('supabase/migrations/017a_fsu_audit.sql');
const old=JSON.parse(load('supabase/migrations/017_fsu_adventure_and_mail.sql').match(/\$fsu_bank\$([\s\S]*?)\$fsu_bank\$/)[1]);
const parse=tag=>JSON.parse(sql.match(new RegExp('\\$'+tag+'\\$([\\s\\S]*?)\\$'+tag+'\\$'))[1]);
const newRows=parse('fsu_repair_bank'),hints=parse('fsu_repair_hints');
const signature=r=>[r.stage,r.skill,r.question.question+'|'+r.question.formula+'|'].join(':');
test('repaired bank has 672 distinct prompts, 8 per pool, all KaTeX expressions render',()=>{
 assert.equal(newRows.length,96);assert.equal(hints.length,144);
 const rest=old.filter(r=>r.stage!==1),keys=new Set(rest.map(signature)),map=new Map(hints.map(r=>[[r.stage,r.skill,r.signature].join(':'),r]));
 assert.equal(map.size,144);for(const k of map.keys())assert.ok(keys.has(k),k);
 const all=[...rest,...newRows],pools=new Map();
 assert.equal(all.length,672);assert.equal(new Set(all.map(signature)).size,672);
 for(const r of all){
  const k=[r.stage,r.skill,r.variant].join(':');pools.set(k,(pools.get(k)||0)+1);
  const q=r.question;if(map.has(signature(r)))for(const k of ['hint','example','explanation'])assert.ok(map.get(signature(r))[k]);
  for(const f of [q.formula,...(q.options??[]).map(o=>o.formula)])assert.doesNotMatch(renderFormula(f),/Не удалось отобразить/,f);
 }
 assert.equal(pools.size,84);assert.ok([...pools.values()].every(n=>n===8));
 for(const r of newRows){
  const q=r.question;
  assert.equal(r.stage,1);assert.doesNotMatch(JSON.stringify(q),/\\frac/);
  if(r.skill===2&&r.variant===0)assert.match(q.formula,/^x\^2-[2-9]\^2$/);
  if(r.skill===1&&r.variant===0)assert.match(q.options[0].formula,/^x\^2-[2-9]\^2$/);
  if(r.skill===3&&r.variant%2===0){
   const [a,b]=q.formula.split(/\\cdot/).map(Number);const m=(a+b)/2;
   assert.equal(m%10,0);assert.ok(Math.abs(a-m)<=5);assert.equal(a*b,Number(q.answer));
  }else if(r.skill===3){
   const m=q.formula.match(/^(\d+)\^2-(\d+)\^2$/);
   const a=Number(m[1]),b=Number(m[2]);assert.equal((a+b)%10,0);assert.equal(a*a-b*b,Number(q.answer));
  }
 }
 assert.match(fsuContent.examples[0][1],/x\^2-7\^2/);
});
test('corrected mail rules: positive integer powers, zero separately, prerequisite before multi-digit',()=>{
 for(const [b,s,d] of [[2,5,6],[3,6,1],[7,7,1],[8,8,6]]){
  assert.match(mailLessons[s][1],/положительных целых/);assert.match(mailLessons[s][1],/показателе 0 результат равен 1/);
  assert.ok(mailLessons[s][2].includes(b+'^1'));assert.ok(mailLessons[s][2].includes(b+'^4\\to'+d));
  assert.equal(mailNeededStage({base:b,exponent:0}),2);
  assert.doesNotMatch(renderFormula(mailLessons[s][2]),/Не удалось отобразить/);
 }
 assert.equal(mailPendingLesson(80,{base:23,exponent:5},s=>s<6),6);
 assert.equal(mailPendingLesson(80,{base:23,exponent:5},s=>s<7),9);
 assert.equal(mailPendingLesson(80,{base:23,exponent:5},s=>s<7||s===9),null);
 assert.equal(mailPendingLesson(80,{base:40,exponent:5},()=>false),3);
 assert.equal(mailPendingLesson(80,{base:49,exponent:5},()=>false),4);
 for(let c=0;c<151;c++)for(let b=0;b<50;b++)for(const n of [0,1,2,4,6,10,17,24]){
  assert.equal(mailStage(c),oldStage(c));assert.equal(mailTime(c,{base:b,exponent:n}),oldTime(c,{base:b,exponent:n}));
 }
});
test('patch changes no account/progress/attempt/arcade rows and retains previous lab behavior',()=>{
 assert.match(sql,/begin;/);assert.match(sql,/commit;\s*select 'Mathoria v0.17a FSU audit and smoke OK'/);
 assert.match(sql,/delete from mathoria\.fsu17_templates where stage=1/);
 for(const m of sql.matchAll(/(?:update|delete from|insert into)\s+mathoria\.(\w+)/gi))assert.equal(m[1],'fsu17_templates');
 assert.doesNotMatch(sql,/create or replace function/i);
 const before=load('js/power-arcades-017.js'),after=load('js/power-arcades-017a.js');
 assert.equal(after,before.replace('mail-rules-017.js?v=017','mail-rules-017a.js?v=017a'));
 assert.equal(load('js/arcade-017a.js'),load('js/arcade-017.js').replace('power-arcades-017.js?v=017','power-arcades-017a.js?v=017a'));
});
