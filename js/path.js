// Coordinates are fixed per catalogue entry, never re-rolled on refresh.
// Order is always bottom to top; the shape changes, not the learning order.
export const templates = Object.freeze([
  [[23,91],[71,80],[28,68],[74,56],[27,44],[72,32],[30,20],[72,8]],
  [[19,91],[42,80],[70,69],[78,57],[61,44],[35,32],[22,20],[55,8]],
  [[75,91],[51,80],[23,69],[45,57],[76,45],[57,32],[23,20],[48,8]],
  [[22,91],[34,79],[65,68],[78,56],[59,44],[74,32],[48,20],[24,8]]
]);
export function templateIndex(id,orderedIds){const i=orderedIds.indexOf(id);if(i<0)throw new Error('Unknown adventure');return i%templates.length;}
export function pathD(points){const p=points.map(([x,y])=>[x*10,y*10]);return p.slice(1).reduce((d,[x,y],i)=>{const [px,py]=p[i];const mid=(py+y)/2;return `${d} C ${px} ${mid}, ${x} ${mid}, ${x} ${y}`;},`M ${p[0][0]} ${p[0][1]}`);}
export const labels=['Понятие степени','Вычисление степеней','Умножение и деление','Степень степени','Степень произведения и частного','Нулевой и отрицательный показатель','Преобразования','Комбинированные задания'];
export const medals=['wood','stone','iron','bronze','silver','gold','crystal','legend'];
const art=[
 '<path d="M22 39c-2-13 7-23 20-24-1 15-8 25-20 24Z" fill="#e5f3bc"/><path d="m18 46 17-23" stroke="#fff" stroke-width="3" stroke-linecap="round"/>',
 '<path d="m14 39 7-18 18-6 12 14-6 17-22 3Z" fill="#e8ecf0"/><path d="m21 21 12 11 18-3M33 32l-10 17" fill="none" stroke="#a2afba" stroke-width="2"/>',
 '<path d="M32 13 48 20v13c0 9-7 16-16 21-9-5-16-12-16-21V20Z" fill="#e5eaf1"/><path d="M32 21v24m-9-14h18" stroke="#73889a" stroke-width="3"/>',
 '<path d="m22 12 10 14 10-14 8 7-10 16H24L14 19Z" fill="#f7d7b7"/><circle cx="32" cy="40" r="13" fill="#fce6ce"/><path d="m32 32 2 5 6 1-4 4 1 6-5-3-5 3 1-6-4-4 6-1Z" fill="#9e552c"/>',
 '<path d="m32 12 6 13 15 2-11 10 3 15-13-7-13 7 3-15-11-10 15-2Z" fill="#f2f5fa"/>',
 '<path d="M21 16h22v13c0 8-5 13-11 13s-11-5-11-13Zm0 4H12v6c0 7 5 10 10 10m21-16h9v6c0 7-5 10-10 10M32 42v9m-11 0h22" fill="#fff1b0" stroke="#fff1b0" stroke-width="3" stroke-linejoin="round"/>',
 '<path d="m18 17 28 0 10 13-24 25L8 30Z" fill="#d8fbff"/><path d="m18 17 14 38 14-38M8 30h48" fill="none" stroke="#4b96b0" stroke-width="2"/>',
 '<path d="m11 19 12 10 9-17 9 17 12-10-6 27H17Z" fill="#ffec9e"/><path d="M18 51h28" stroke="#ffec9e" stroke-width="4" stroke-linecap="round"/><circle cx="32" cy="37" r="4" fill="#a571be"/>'
];
export function emblem(i){return `<svg class="medal medal-${medals[i]}" viewBox="0 0 64 64" aria-hidden="true"><circle class="medal-bg" cx="32" cy="32" r="30"/><circle cx="32" cy="32" r="26" fill="none" stroke="#fff" stroke-opacity=".4" stroke-width="1.5"/>${art[i]}</svg>`;}
export function mathText(value){ // Escape arbitrary server text first, then format known exponent syntax.
 return String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c])).replace(/\^\((-?\d+)\)|\^(-?\d+|\?)/g,(_,a,b)=>`<sup>${a??b}</sup>`).replace(/-(?=\d)/g,'−');
}
