import test from 'node:test';
import assert from 'node:assert/strict';
import {renderStimulus,correctMarkup,statRoute,statRanks} from '../js/statistics.js';
import {availableRoutes} from '../js/powers.js';
test('new route and 8 ranks with 3 preparation steps',()=>{
 assert.equal(statRoute,'algebra-2-4');
 assert.ok(availableRoutes.includes(statRoute));
 assert.equal(statRanks.length,8);
 assert.ok(statRanks.every(rank=>rank.length===4));
});
test('frequency table displays missing frequency and percent row',()=>{
 const html=renderStimulus({stimulus:{table:{x:[1,2,3,4],f:[2,null,7,5],r:[10,30,35,25]}}});
 assert.match(html,/Частота, %/);assert.match(html,/stat-missing/);assert.match(html,/>35</);
 assert.ok(!html.includes('null'));
});
test('sample does not deduplicate and escapes untrusted text',()=>{
 const html=renderStimulus({stimulus:{data:[1,1,2,'<script>']}});
 assert.equal((html.match(/>1<\/span>/g)||[]).length,2);
 assert.ok(html.includes('&lt;script&gt;'));
 assert.ok(!html.includes('<script>'));
});
test('polygon has four plotted data points and both axes',()=>{
 const html=renderStimulus({stimulus:{graph:{x:[1,2,3,4],f:[2,4,3,1]}}});
 assert.equal((html.match(/<circle /g)||[]).length,4);
 assert.match(html,/Варианта/);assert.match(html,/Частота/);assert.match(html,/<polyline/);
});
test('fraction answer renders actual math using KaTeX',()=>{
 const html=correctMarkup({answer:'2',question:{format:'choice',options:[{text:'other'},{formula:'\\frac{3}{5}'}]}});
 assert.match(html,/katex/);assert.match(html,/mfrac/);assert.ok(!html.includes('Не удалось'));
});
test('plot correct answer displays polygon; numeric answer uses Russian decimal separator',()=>{
 assert.match(correctMarkup({answer:'1 2 3 4',question:{format:'plot',stimulus:{plot:{x:[2,3,4,5]}}}}),/<polyline/);
 assert.match(correctMarkup({answer:'0.25',question:{format:'number'}}),/0,25/);
});
