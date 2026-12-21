import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {algebraContent} from '../js/algebra-content-014.js';
import {renderFormula} from '../js/math-view.js?v=004c';
import {validNumericAnswer,correctMarkup} from '../js/statistics-014.js';
test('each algebra journey has eight leagues, three distinct skills and a rule for each',()=>{
 for(const c of Object.values(algebraContent)){
  assert.equal(c.ranks.length,8);assert.equal(c.lessons.length,8);
  c.ranks.forEach((r,i)=>{assert.equal(r.length,4);assert.equal(new Set(r.slice(1)).size,3);assert.equal(c.lessons[i].length,3);assert.ok(c.lessons[i].every(x=>x.length>25));});
 }
 assert.ok(validNumericAnswer('-5'));assert.ok(!validNumericAnswer('x^3'));
});
test('generated algebra TeX templates and lesson examples render without fallback',()=>{
 const sql=readFileSync(new URL('../supabase/migrations/014_algebra_adventures.sql',import.meta.url),'utf8');
 const templates=[...sql.matchAll(/format\('([^']+)'/g)].map(m=>m[1]).filter(s=>!/[А-Яа-я]/.test(s)&&/[xy^\\?]/.test(s));
 assert.ok(templates.length>70);
 for(const tpl of templates){const tex=tpl.replaceAll('%s','2');const html=renderFormula(tex);assert.ok(!html.includes('Не удалось отобразить формулу.'),tex);}
 for(const c of Object.values(algebraContent))for(const row of c.examples??[])for(const ex of row??[])if(ex)assert.ok(!renderFormula(ex).includes('Не удалось отобразить формулу.'),ex);
 assert.match(correctMarkup({question:{format:'choice',options:[{formula:String.raw`\frac{x^2}{y^2}`}]},answer:'1'}),/katex/);
});
