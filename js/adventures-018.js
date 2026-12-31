import {adventures as original} from './adventures.js?v=004b';
export const adventures={...original,algebra:original.algebra.map(a=>a.quarter===3?{...a,id:a.id.replace('algebra-3-','algebra-3-f')}:a)};
