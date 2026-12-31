import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {mailStage,mailNeededStage,mailPendingLesson,mailTime,mailLessons} from '../js/mail-rules-017.js';
import {renderFormula} from '../js/math-view.js';
const sql=readFileSync(new URL('../supabase/migrations/017_fsu_adventure_and_mail.sql',import.meta.url),'utf8');
test('mail unlocks exactly one technique every ten correct deliveries, not rounds or streak',()=>{
 for(let i=0;i<150;i++)assert.equal(mailStage(i),Math.min(9,1+Math.floor(i/10)));
 for(const [base,stage] of [[2,5],[3,6],[7,7],[8,8]]){
  assert.equal(mailNeededStage({base,exponent:5}),stage);
  assert.equal(mailPendingLesson((stage-1)*10,{base,exponent:5},s=>s<stage),stage);
  assert.equal(mailPendingLesson((stage-1)*10,{base,exponent:5},s=>s<=stage),null);
  assert.equal(mailLessons[stage][0],'Цикл числа '+base);
 }
 assert.equal(mailNeededStage({base:5,exponent:0}),2);
 assert.equal(mailNeededStage({base:23,exponent:5}),9);
 assert.equal(mailPendingLesson(41,{base:8,exponent:7},s=>s<=5),8); // legacy pending question preserved
 assert.equal(mailPendingLesson(85,{base:48,exponent:6},s=>s===9),8); // switching device
 assert.equal(mailPendingLesson(85,{base:40,exponent:6},s=>s===9),3);
 for(const [title,body,example,cycle] of Object.values(mailLessons)){
  assert.ok(title&&body&&example);
  for(const formula of [example,cycle].filter(Boolean))assert.doesNotMatch(renderFormula(formula),/Не удалось отобразить/);
 }
});
test('new cycles receive generous time; review is not slowed and large powers gain extra seconds',()=>{
 for(const [base,start] of [[2,40],[3,50],[7,60],[8,70]]){
  assert.equal(mailTime(start,{base,exponent:5}),18);
  assert.equal(mailTime(start+9,{base,exponent:8}),13);
  assert.ok(mailTime(start,{base:5,exponent:0})<mailTime(start,{base,exponent:5}));
 }
 assert.ok(mailTime(110,{base:23,exponent:17})>mailTime(110,{base:23,exponent:9}));
 for(let c=0;c<250;c++)for(let b=0;b<50;b++)for(const n of [0,2,4,8,17,24]){
  const t=mailTime(c,{base:b,exponent:n});assert.ok(Number.isFinite(t)&&t>=6&&t<=22);
 }
});
test('combined migration only changes mail calls in RPC; preserves lab and existing progression',()=>{
 const prior=readFileSync(new URL('../supabase/migrations/015b_lab_catalog.sql',import.meta.url),'utf8');
 const extract=s=>s.match(/create or replace function public\.mathoria_game15\([\s\S]+?end;\$g\$;/)[0];
 const expected=extract(prior).replace("mathoria.game15_question('mail',1)","mathoria.mail17_question(0)").replace("mathoria.game15_question('mail',r.rounds+1)","mathoria.mail17_question(r.correct)");
 assert.equal(extract(sql),expected);
 assert.match(sql,/v_slot in \(0,1,3,5,7,9\)/);
 assert.match(sql,/v_slot=6 and v_stage>=3 then return 'zero'/);
 assert.match(sql,/when 'cycle2' then b:=2;v_intro:=40/);
 assert.match(sql,/when 'cycle3' then b:=3;v_intro:=50/);
 assert.match(sql,/when 'cycle7' then b:=7;v_intro:=60/);
 assert.match(sql,/when 'cycle8' then b:=8;v_intro:=70/);
 assert.match(sql,/when p_correct<100 then 10/);
 assert.match(sql,/rollback to savepoint fsu17_smoke;\s*release savepoint fsu17_smoke;\s*commit;/);
 // No edits to the laboratory implementation/markup in the client.
 const get=s=>s.slice(s.indexOf(' function lockLab('),s.indexOf(' function lockMail('));
 const oldJS=readFileSync(new URL('../js/power-arcades-016.js',import.meta.url),'utf8');
 const newJS=readFileSync(new URL('../js/power-arcades-017.js',import.meta.url),'utf8');
 assert.equal(get(oldJS),get(newJS));
});
