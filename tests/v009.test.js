import test from 'node:test';
import assert from 'node:assert/strict';
import {toggleIndex,selectedValues,renderStimulus} from '../js/statistics.js';
import {validChoice} from '../js/daily.js';
import {accumulate,BREAK_AFTER} from '../js/break.js';
test('duplicates are distinct tiles; selection preserves tap order',()=>{
 const values=[2,3,2,5];let selected=[];
 for(const i of [2,0,1,3])selected=toggleIndex(selected,i,values.length);
 assert.equal(selectedValues(values,selected),'2 2 3 5');
 selected=toggleIndex(selected,0,values.length);assert.deepEqual(selected,[2,1,3]);
 assert.equal(selectedValues(values,selected),'2 3 5');
 assert.deepEqual(toggleIndex(selected,-1,4),selected);
});
test('interactive samples use indexed buttons; static reviews do not',()=>{
 const q={stimulus:{data:[2,2,3]}};
 assert.match(renderStimulus(q,true),/data-data-index="0"/);
 assert.match(renderStimulus(q,true),/data-data-index="1"/);
 assert.doesNotMatch(renderStimulus(q),/<button/);
});
test('daily choice validation',()=>{
 const q={options:[1,2,3,4]};assert.equal(validChoice(4,q),true);assert.equal(validChoice(0,q),false);assert.equal(validChoice(5,q),false);assert.equal(validChoice(1.5,q),false);
});
test('break accumulates foreground study only and caps background jumps',()=>{
 assert.equal(BREAK_AFTER,1200000);assert.equal(accumulate(100,1000,false),100);assert.equal(accumulate(100,1000,true),1100);assert.equal(accumulate(100,300000,true),5100);assert.equal(accumulate(100,-100,true),100);
});
