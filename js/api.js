import {config} from './config.js?v=004b';
export const demo = !config.url || !config.key;
const storageKey='mathoria.session.v1';
let token=null;
function save(value){token=value;try{if(value)localStorage.setItem(storageKey,value);else localStorage.removeItem(storageKey);}catch{}}
export async function restore(){if(demo)return null;try{token=localStorage.getItem(storageKey);}catch{}if(!token)return null;const profile=await call('mathoria_profile');if(!profile)save(null);return profile;}
export async function rpc(name,args={}){
 if(demo) throw new Error('Сервер не подключён');
 const r=await fetch(`${config.url.replace(/\/$/,'')}/rest/v1/rpc/${name}`,{method:'POST',headers:{apikey:config.key,'Content-Type':'application/json'},body:JSON.stringify(args)});
 if(!r.ok) throw new Error('Операция не выполнена. Проверьте данные или права доступа.');
 return r.json();
}
export async function login(login,password){const result=await rpc('mathoria_login',{p_login:login,p_password:password}); if(!result?.token)throw new Error('Неверные данные или вход временно ограничен.');save(result.token);return result.profile;}
export async function call(name,args={}){return rpc(name,{p_token:token,...args});}
export async function logout(){try{if(token)await call('mathoria_logout');}finally{save(null);}}
