import {adventures as original} from './adventures.js?v=004b';
import {fsuRoute} from './fsu-content-017.js?v=017';
// The five previously locked routes are one coherent eight-league adventure.
// IDs and titles of all other adventures stay unchanged.
const fsuIds=new Set(['algebra-3-1','algebra-3-2','algebra-3-3','algebra-3-4','algebra-3-5']);
export const adventures={...original,algebra:original.algebra.filter(a=>!fsuIds.has(a.id)||a.id===fsuRoute).map(a=>a.id===fsuRoute?{
 ...a,title:'Мир формул · Формулы сокращённого умножения',
 codes:[...new Set(original.algebra.filter(r=>fsuIds.has(r.id)).flatMap(r=>r.codes))]
}:a)};
