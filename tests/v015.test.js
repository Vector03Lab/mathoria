import test from 'node:test';
import assert from 'node:assert/strict';
import {mailTime,lastDigit,recipeValue,recipeTex,cardTex} from '../js/power-arcades-015.js';
import {renderFormula} from '../js/math-view.js';
import {orderedAchievements,categories} from '../js/achievements-015.js';
import {readFileSync} from 'node:fs';
test('mail speed anchors, bounded timer and modular powers',()=>{
 for(const [i,t] of [[1,15],[10,12],[20,9],[30,7],[50,5],[70,3],[100,2],[1000,2]])assert.equal(mailTime(i),t);
 for(let i=1;i<130;i++)assert.ok(mailTime(i)>=mailTime(i+1));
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
