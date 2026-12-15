import katex from '../vendor/katex.js';
const escape = s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
// Only adapt the existing generated TeX grammar (ordinary paired parentheses).
// Already sized delimiters are preserved. No evaluation or trusted HTML.
export function sizedParentheses(tex){
 return tex.replace(/\\(?:left|right|bigl|bigr|Bigl|Bigr|biggl|biggr|Biggl|Biggr)\s*[()]|[()]/g, token=>token==='('?String.raw`\left(`:token===')'?String.raw`\right)`:token);
}
export function renderFormula(value){
 if(!value)return '';
 const tex=String(value);
 // Domain conditions occupy a separate line rather than squeezing the equation.
 const parts=tex.split(/,\s*\\quad\s*/);
 const render=(s,displayMode)=>katex.renderToString(sizedParentheses(s),{displayMode,output:'htmlAndMathml',throwOnError:true,trust:false});
 try{
  const equation=render(parts[0],true);
  const condition=parts.length>1?`<div class="formula-condition">${render(parts.slice(1).join(String.raw`,\quad `),false)}</div>`:'';
  return `<div class="formula-block"><div class="formula-scroll" tabindex="0" aria-label="Математическое выражение">${equation}</div>${condition}</div>`;
 }catch(e){return `<div class="formula-block"><p class="error">Не удалось отобразить формулу.</p><code>${escape(tex)}</code></div>`;}
}
