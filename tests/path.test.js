import test from 'node:test';import assert from 'node:assert/strict';
import {templates,templateIndex,pathD,mathText,emblem} from '../js/path.js';import {adventures} from '../js/adventures.js';
const ids=Object.values(adventures).flat().map(x=>x.id);
test('four distinct upward layouts, eight positions each',()=>{assert.equal(templates.length,4);assert.equal(new Set(templates.map(JSON.stringify)).size,4);for(const t of templates){assert.equal(t.length,8);for(let i=0;i<t.length;i++){assert(t[i][0]>=18&&t[i][0]<=82);assert(t[i][1]>=8&&t[i][1]<=92);if(i)assert(t[i][1]<t[i-1][1]);}assert.equal((pathD(t).match(/ C /g)||[]).length,7);}});
test('stable non-repeating layout for adjacent catalogue adventures',()=>{assert.equal(ids.length,37);for(let i=0;i<ids.length;i++){assert.equal(templateIndex(ids[i],ids),i%4);if(i)assert.notEqual(templateIndex(ids[i],ids),templateIndex(ids[i-1],ids));}});
test('math typography escapes untrusted text and handles negatives',()=>{assert.equal(mathText('<x> a^(-3) b^?'), '&lt;x&gt; a<sup>−3</sup> b<sup>?</sup>');assert(!mathText('<img src=x onerror=alert(1)>').includes('<img'));assert.equal(emblem(0).includes('<svg'),true);});
