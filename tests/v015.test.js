import test from 'node:test';
import assert from 'node:assert/strict';
import {mailTime,mailStage,mailLessons,lastDigit,recipeValue,recipeTex,cardTex} from '../js/power-arcades-015.js';
import {renderFormula} from '../js/math-view.js';
import {orderedAchievements,categories} from '../js/achievements-015.js';
import {readFileSync} from 'node:fs';
test('mail speed anchors, bounded timer and modular powers',()=>{
 for(const [i,t] of [[1,15],[10,11],[20,9],[35,6],[36,11],[50,8],[51,14],[70,10],[71,12],[90,8],[120,6],[1000,6]])assert.equal(mailTime(i),t);
 for(let i=1;i<130;i++){assert.ok(mailTime(i)>=6);if(mailStage(i)===mailStage(i+1))assert.ok(mailTime(i)>=mailTime(i+1));}
 for(const [round,stage] of [[10,1],[11,2],[21,3],[36,4],[51,5],[71,6]])assert.equal(mailStage(round),stage);
 for(const lesson of Object.values(mailLessons))assert.doesNotMatch(renderFormula(lesson[2].replaceAll('→',String.raw`\to`).replaceAll(';',String.raw`\qquad`)),/Не удалось отобразить/);
 for(let b=2;b<100;b++)for(let e=1;e<81;e++)assert.equal(lastDigit(b,e),Number(BigInt(b)**BigInt(e)%10n));
});
test('laboratory recipes are order-sensitive and accept more than one valid recipe',()=>{
 const q={base:2,start:2,target:6,limit:2,cards:[{id:1,op:'mul',e:1},{id:2,op:'pow',e:2},{id:3,op:'mul',e:4},{id:4,op:'div',e:1}]};
 assert.equal(recipeValue(q,[1,2]),6);assert.equal(recipeValue(q,[3]),6);assert.equal(recipeValue(q,[2,1]),5);
 assert.throws(()=>recipeValue(q,[1,1]));assert.throws(()=>recipeValue(q,[7]));assert.throws(()=>recipeValue(q,[1,2,3]));
 for(const card of q.cards)assert.doesNotMatch(renderFormula(cardTex(q,card)),/Не удалось отобразить/);
 for(const moves of [[1,2],[2,1],[4,2],[3,4]])assert.doesNotMatch(renderFormula(recipeTex(q,moves)),/Не удалось отобразить/);
});
test('achievement categories and progress group by section, locked first, nearest first',()=>{
 assert.deepEqual(categories.map(c=>c[0]),['journey','arcade','daily','pet','special']);
 const a=[{id:'a',category:'arcade',section:'Почта',earned:true,progress:20,target:20},{id:'b',category:'arcade',section:'Почта',earned:false,progress:30,target:50},{id:'c',category:'arcade',section:'Почта',earned:false,progress:1,target:20},{id:'d',category:'daily',section:'День'}];
 assert.deepEqual(orderedAchievements(a,'arcade').map(x=>x.id),['b','c','a']);
});
test('migration has new SQL API, persistent progress, protected keys and combined rollback-only smoke',()=>{
 const s=readFileSync(new URL('../supabase/migrations/015_arcades_achievements.sql',import.meta.url),'utf8');
 for(const pattern of [/alter table mathoria.cafe_best add column if not exists best_shifts/,/game15_runs enable row level security/,/game15_best enable row level security/,/achievement15_progress enable row level security/,/r.question-'answer'-'solution'/,/p_round<=r.rounds/,/if not v_finish and v_shift=jsonb_array_length/,/rollback to savepoint arcade15_smoke;\s*release savepoint arcade15_smoke;\s*commit;/])assert.match(s,pattern);
 assert.doesNotMatch(s,/format\('\(%s\)x/);
});

test('laboratory formula styles target only card labels, not KaTeX internals',()=>{
 const css=readFileSync(new URL('../css/main-015.css',import.meta.url),'utf8');
 assert.doesNotMatch(css,/\.lab-potions\s+span\s*\{/);
 assert.match(css,/\.lab-potions>div>span\{/);
 assert.match(css,/\.lab-potions \.formula-scroll\{font-size:clamp\(1.7rem,5.5vw,2.4rem\)/);
});
test('mail balance migration has staged ranges and atomic smoke without overwriting existing run',()=>{
 const sql=readFileSync(new URL('../supabase/migrations/015a_mail_balance.sql',import.meta.url),'utf8');
 for(const n of [10,20,35,50,70])assert.match(sql,new RegExp('p_round<='+n));
 assert.match(sql,/b:=10\+floor\(random\(\)\*40\)/);
 assert.match(sql,/Mathoria v0.15a mail balance and smoke OK/);
 assert.doesNotMatch(sql,/update mathoria\.game15_runs/i);
});
