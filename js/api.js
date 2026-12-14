import {config} from './config.js';
export const demo = !config.url || !config.key;
let token = null;
export async function rpc(name,args={}){
 if(demo) throw new Error('Сервер не подключён');
 const r=await fetch(`${config.url.replace(/\/$/,'')}/rest/v1/rpc/${name}`,{method:'POST',headers:{apikey:config.key,'Content-Type':'application/json'},body:JSON.stringify(args)});
 if(!r.ok) throw new Error('Операция не выполнена. Проверьте данные или права доступа.');
 return r.json();
}
export async function login(login,password){const result=await rpc('mathoria_login',{p_login:login,p_password:password}); if(!result?.token)throw new Error('Неверные данные или вход временно ограничен.');token=result.token;return result.profile;}
export async function call(name,args={}){return rpc(name,{p_token:token,...args});}
export async function logout(){try{if(token)await call('mathoria_logout');}finally{token=null;}}
