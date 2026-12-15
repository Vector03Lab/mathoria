"""Optional browser smoke test: python + Playwright + Chromium. No live Supabase calls."""
import json, threading
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
from functools import partial
from playwright.sync_api import sync_playwright

root=Path(__file__).resolve().parents[1]
server=ThreadingHTTPServer(('127.0.0.1',0),partial(SimpleHTTPRequestHandler,directory=str(root)))
threading.Thread(target=server.serve_forever,daemon=True).start()
url=f'http://127.0.0.1:{server.server_port}/'
profile={'id':'mock-student','role':'student','login':'m131a1234','class_name':'7Б'}
main={'stage':1,'history':[],'pending':None,'step':0}; reviews={}; serial=0

def rpc(route):
 global serial
 req=route.request
 headers={'access-control-allow-origin':'*','access-control-allow-headers':'apikey,content-type','access-control-allow-methods':'POST,OPTIONS'}
 if req.method=='OPTIONS': return route.fulfill(status=204,headers=headers)
 name=req.url.rsplit('/',1)[-1]; args=req.post_data_json
 if name=='mathoria_login': result={'token':'fake','profile':profile}
 elif name=='mathoria_profile': result=profile
 elif name=='mathoria_logout': result={}
 elif name=='mathoria_power_v4':
  action=args['p_action']; s=args.get('p_stage'); review=s is not None and s<main['stage']
  r=reviews.setdefault(s,{'history':[],'pending':None,'step':0}) if review else main
  if action=='status':result={'stage':main['stage'],'history':main['history'],'has_pending':bool(main['pending'])}
  else:
   assert s<=main['stage']
   feedback=None;passed=False
   if action=='next':
    if review and len(r['history'])==10 and sum(r['history'])>=[7,7,8,8,8,9,9,9][s-1]:r['history']=[]
    if not r['pending']:
     serial+=1;r['pending']={'id':str(serial),'question':'Назови показатель степени 3^4.'};r['step']=0
   elif action=='hint':
    assert args['p_question']==r['pending']['id'];r['step']=min(2,r['step']+1)
   elif action=='answer':
    assert args['p_question']==r['pending']['id'];correct=args['p_answer']=='4';independent=correct and r['step']==0
    r['history']=(r['history']+[independent])[-10:];r['pending']=None;r['step']=0
    passed=len(r['history'])==10 and sum(r['history'])>=[7,7,8,8,8,9,9,9][s-1]
    feedback={'correct':correct,'independent':independent,'answer':'4','explanation':'Показатель сверху.','advanced':passed and not review}
   result={'stage':main['stage']+(1 if passed and not review else 0),'played_stage':s,'review':review,'history':r['history'][:],'question':r['pending'],'feedback':feedback,'passed':passed,'assisted':r['step']>0,'hint_step':r['step'],'hint':'Посмотри сверху.' if r['step'] else None,'example':'2^3 — показатель 3.' if r['step']==2 else None}
   if passed and not review:main['stage']+=1;main['history']=[]
 else: raise AssertionError(name)
 route.fulfill(status=200,headers=headers,content_type='application/json',body=json.dumps(result))

with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
 page=browser.new_page(viewport={'width':390,'height':844},device_scale_factor=1,is_mobile=True,has_touch=True)
 errors=[];page.on('pageerror',lambda e:errors.append(str(e)));page.route('**/rest/v1/rpc/**',rpc)
 page.goto(url);page.locator('#user').fill(profile['login']);page.locator('#pass').fill('fake-password');page.get_by_role('button',name='Войти').click()
 page.locator('#training').click();page.locator('#powers').click();page.locator('.map-node.current').wait_for()
 assert page.locator('.map-node:disabled').count()==7 and page.locator('#answer').count()==0
 assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
 page.locator('.map-node.current').click();page.locator('.intro-goal').wait_for();assert '7' in page.locator('.intro-goal').inner_text()
 page.locator('#begin').click();page.locator('#answer-input').wait_for();assert page.locator('.power-question sup').inner_text()=='4'
 qid=main['pending']['id'];page.locator('#hint').click();page.get_by_text('Показать похожий пример').wait_for();page.locator('#hint').click();page.get_by_text('Похожий пример',exact=True).wait_for()
 page.reload();page.locator('#begin').click();page.locator('.hint-box').wait_for();assert main['pending']['id']==qid and 'Похожий пример' in page.locator('.hint-box').inner_text()
 for i in range(10):
  page.locator('#answer-input').fill('4');page.locator('#answer button').click()
  if i<9:page.locator('#next').click()
 page.locator('.result-view').wait_for();assert main['stage']==2;assert '9' in page.locator('.intro-goal').inner_text();page.locator('#return').click()
 assert page.locator('.map-node.done').count()==1;assert page.locator('.map-node.current').count()==1
 page.locator('.map-node.done').click();page.get_by_text('Повторение',exact=True).wait_for();page.locator('#begin').click();page.locator('#answer-input').wait_for();assert main['stage']==2
 page.locator('#pet-toggle').click();assert page.locator('#pet-dock').is_hidden();page.locator('#map-back').click();page.locator('#exit').click();page.locator('#user').wait_for()
 assert not errors,errors
 print('PASS: mobile login/map/intro/hints/reload/10 answers/advancement/review/pet toggle/logout; mocked RPC')
 browser.close()
server.shutdown()
