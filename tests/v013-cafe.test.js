import test from 'node:test';
import assert from 'node:assert/strict';
import {cafeNeed,scoreShift,fraction} from '../js/cafe-013.js';
import {readFileSync} from 'node:fs';
test('café ticket frequencies stay keyed to dish ids when order differs',()=>{
 const q={mode:'tickets',total:8,kitchen:[3,1,2],orders:[1,3,2,1,1,3,2,3]};
 assert.deepEqual(cafeNeed(q),[3,2,3]);assert.deepEqual(scoreShift(q,[3,2,3]),{served:8,perfect:true,score:13});
 assert.deepEqual(scoreShift(q,[2,3,3]),{served:7,perfect:false,score:7});
});
test('percentage, fraction, missing frequency, polygon all reconstruct a unique integer stock',()=>{
 const q={total:50,kitchen:[4,1,3,2],entries:[{id:3,value:24},{id:1,value:18},{id:4,value:32},{id:2,value:26}]};
 assert.deepEqual(cafeNeed({...q,mode:'percent'}),[9,13,12,16]);
 assert.deepEqual(cafeNeed({...q,mode:'ratio'}),[9,13,12,16]);assert.deepEqual(fraction(18),[9,50]);assert.deepEqual(fraction(25),[1,4]);
 const entries=[{id:1,value:9},{id:2,value:13},{id:3,value:12},{id:4,value:16}];
 assert.deepEqual(cafeNeed({...q,mode:'polygon',entries}),[9,13,12,16]);
 assert.deepEqual(cafeNeed({...q,mode:'missing',entries:entries.map(e=>e.id===2?{...e,value:null}:e)}),[9,13,12,16]);
});
test('percent flip comic appears on the correct learning step and hint only after server hint',()=>{
 const s=readFileSync(new URL('../js/statistics-013.js',import.meta.url),'utf8');
 assert.match(s,/stage===3&&step===3\?percentComic\(\)/);
 assert.match(s,/18% от 50 = 50% от 18 = 9/);
 assert.match(s,/state\.hint\?\x60<div class="notice"/);
});
