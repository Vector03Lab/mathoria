import {adventure,statRoute} from './statistics-018.js?v=018';
import {fsuRoute} from './fsu-content-017a.js?v=017a';
import {worlds} from './worlds-018.js?v=018';
const defaultRoute='algebra-1-1';
export const availableRoutes=Object.freeze([defaultRoute,'algebra-1-3',statRoute,fsuRoute,...Object.keys(worlds)]);
const resumeKey=(id,route=defaultRoute)=>'mathoria.power.resume.'+id+(route===defaultRoute?'':'.'+route);
export function resumeRoute(id){try{const route=sessionStorage.getItem('mathoria.route.'+id);return availableRoutes.includes(route)?route:defaultRoute;}catch{return defaultRoute;}}
export function resumeStage(id,route=resumeRoute(id)){try{const n=Number(sessionStorage.getItem(resumeKey(id,route)));return n>=1&&n<=8?n:null;}catch{return null;}}
export function clearResume(id,route=resumeRoute(id)){try{sessionStorage.removeItem(resumeKey(id,route));sessionStorage.removeItem('mathoria.route.'+id);}catch{}}
export function powers(el,back,profileId,resume=null,routeId=defaultRoute){return adventure(el,back,profileId,resume,availableRoutes.includes(routeId)?routeId:defaultRoute);}
