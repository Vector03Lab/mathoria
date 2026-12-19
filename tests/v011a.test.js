import test from 'node:test';
import assert from 'node:assert/strict';
import {renderStimulus,correctMarkup,validNumericAnswer} from '../js/statistics.js';
test('textbook labels; ratio values are decimal commas, legacy percentages stay percentages',()=>{
 const q={stimulus:{table:{x:[1,2,3,4],f:[1,2,3,4],r:[0.1,0.2,null,0.4],r_unit:'ratio'}}};
 const ratio=renderStimulus(q);
 assert.match(ratio,/>x<\/th>/);assert.match(ratio,/>n<\/th>/);assert.match(ratio,/>w<\/th>/);
 assert.match(ratio,/>0,1<\/td>/);assert.match(ratio,/stat-missing/);assert.doesNotMatch(ratio,/>w, %<\/th>/);
 delete q.stimulus.table.r_unit;q.stimulus.table.r=[10,20,30,40];
 assert.match(renderStimulus(q),/>w, %<\/th>/);
});
test('polygon axes x and n with descriptive labels',()=>{
 const graph=renderStimulus({stimulus:{graph:{x:[1,2,3,4],f:[3,2,1,4]}}});
 assert.match(graph,/>n<\/text>/);assert.match(graph,/>x<\/text>/);assert.match(graph,/x — варианта, n — абсолютная частота/);
});
test('accepted answer formats are specific to relative frequency units',()=>{
 for(const value of ['0,25','0.25','1/4','2 / 8'])assert.equal(validNumericAnswer(value,'ratio'),true);
 for(const value of ['1/0','25%','1/4/2','1/','/2','1e-2','1/00000000'])assert.equal(validNumericAnswer(value,'ratio'),false);
 for(const value of ['25','25%','25 %','25,0'])assert.equal(validNumericAnswer(value,'percent'),true);
 assert.equal(validNumericAnswer('1/4','percent'),false);
 assert.equal(validNumericAnswer('1/4',undefined),false);
 assert.equal(validNumericAnswer('0,25',undefined),true);
});
test('feedback appends percent only where appropriate',()=>{
 assert.equal(correctMarkup({answer:'25',question:{format:'number',answer_unit:'percent'}}),'<strong>25%</strong>');
 assert.equal(correctMarkup({answer:'0.25',question:{format:'number',answer_unit:'ratio'}}),'<strong>0,25</strong>');
});
