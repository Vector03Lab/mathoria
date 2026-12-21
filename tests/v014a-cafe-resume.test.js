import test from 'node:test';
import assert from 'node:assert/strict';
import {validDraft,cafeNeed,scoreShift} from '../js/cafe-014a.js';
import {readFileSync} from 'node:fs';
const q={kitchen:[3,1,2],total:8,time:30,mode:'tickets',orders:[1,3,2,1,1,3,2,3]};
test('resume validates shift identity, stock and finite remaining time',()=>{
 const d={shift:15,stock:[1,0,2],remaining:17.5,pending:false};
 assert.deepEqual(validDraft(d,15,q),d);
 assert.deepEqual(validDraft({...d,pending:true},15,q),{...d,pending:true});
 assert.equal(validDraft(d,16,q),null);
 for(const v of [{...d,remaining:31},{...d,remaining:NaN},{...d,remaining:-1},{...d,stock:[9,0,0]},{...d,stock:[1,2]},{...d,stock:[.5,0,0]},{...d,stock:[3,3,3]}])assert.equal(validDraft(v,15,q),null);
 const r=validDraft(d,15,q);r.stock[0]=0;assert.equal(d.stock[0],1);
});
test('remaining-time draft never changes cafe scoring',()=>{
 assert.deepEqual(cafeNeed(q),[3,2,3]);
 assert.deepEqual(scoreShift(q,[3,2,3]),{served:8,perfect:true,score:13});
 assert.deepEqual(scoreShift(q,[1,0,2]),{served:3,perfect:false,score:3});
});
test('migration is additive, checks first answer, and includes rollback-only smoke',()=>{
 const sql=readFileSync(new URL('../supabase/migrations/014a_cafe_resume.sql',import.meta.url),'utf8');
 assert.match(sql,/alter table mathoria\.cafe_runs add column if not exists answers/);
 assert.match(sql,/if v_shift<=v_size then/);
 assert.match(sql,/where c\.account_id=a\.id and c\.id=p_run for update/);
 assert.match(sql,/rollback to savepoint cafe_resume_smoke;\s*release savepoint cafe_resume_smoke;\s*commit;/);
 const client=readFileSync(new URL('../js/cafe-014a.js',import.meta.url),'utf8');
 assert.match(client,/window\.addEventListener\?\.\('pagehide',pageHide\)/);
 assert.match(client,/p_action:'checkpoint'/);
});
