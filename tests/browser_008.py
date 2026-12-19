"""Browser test against intercepted RPC responses only, never live Supabase."""
import json, threading, os
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
from functools import partial
from playwright.sync_api import sync_playwright
root=Path(__file__).resolve().parents[1]
class Handler(SimpleHTTPRequestHandler):
 def log_message(self,*args): pass
server=ThreadingHTTPServer(('127.0.0.1',0),partial(Handler,directory=str(root)))
threading.Thread(target=server.serve_forever,daemon=True).start()
url=f'http://127.0.0.1:{server.server_port}/'
student={'id':'mock-student','role':'student','login':'m131a1234','class_name':'7Б'}
teacher={'id':'mock-teacher','role':'teacher','login':'m131a123'}
profile=student
progress={'stage':1,'step':1}; attempts={};reflections={};counter=0;mode='normal'; power={'stage':1,'history':[]}
def question(i,att):
 if i%4==0:return {'id':f'{att}-{i}','question':'Сколько наблюдений в выборке?','format':'number','stimulus':{'data':[1,2,1,3]},'answer':'4'}
 if i%4==1:return {'id':f'{att}-{i}','question':'Выбери относительную частоту.','format':'choice','options':[{'formula':r'\frac{1}{4}'},{'formula':r'\frac{3}{5}'},{'formula':r'\frac{2}{7}'}],'stimulus':{'table':{'x':[1,2,3,4],'f':[1,1,1,1]}},'answer':'1'}
 if i%4==2:return {'id':f'{att}-{i}','question':'Расположи числа по неубыванию.','format':'sequence','stimulus':{'data':[3,1,2,1]},'answer':'1 1 2 3'}
 return {'id':f'{att}-{i}','question':'Построй полигон частот по таблице.','format':'plot','stimulus':{'table':{'x':[1,2,3,4],'f':[2,4,3,1]},'plot':{'x':[1,2,3,4],'max':6}},'answer':'2 4 3 1'}
def visible(q):return {k:v for k,v in q.items() if k!='answer'}
def rpc(route):
 global counter,profile
 req=route.request; headers={'access-control-allow-origin':'*','access-control-allow-headers':'apikey,content-type','access-control-allow-methods':'POST,OPTIONS'}
 if req.method=='OPTIONS':return route.fulfill(status=204,headers=headers)
 name=req.url.rsplit('/',1)[-1];a=req.post_data_json
 if name=='mathoria_login':
  profile=teacher if a['p_login']==teacher['login'] else student;result={'token':'fake','profile':profile}
 elif name=='mathoria_profile': result=profile
 elif name=='mathoria_logout':result={}
 elif name=='mathoria_statistics':
  action=a['p_action'];s=a.get('p_stage');k=a.get('p_step')
  if action=='status':result=progress.copy()
  else:
   bound=(s,k);r=attempts.get(bound)
   if action=='restart' or not r:
    counter+=1;r={'id':f'mock-{counter}','marks':[],'hint_step':0,'finished':False,'passed':False,'total':10 if k==4 else 4,'review':s<progress['stage'] or s==progress['stage'] and k<progress['step']};attempts[bound]=r
   q=question(len(r['marks']),r['id']);receipt=None
   if action=='hint':r['hint_step']=min(2,r['hint_step']+1)
   if action=='answer':
    assert a['p_question']==q['id'],a
    correct=a['p_answer']==q['answer'];mark='hint' if correct and r['hint_step'] else 'ok' if correct else 'error'
    receipt={'id':q['id'],'correct':correct,'independent':mark=='ok','mark':mark,'answer':q['answer'],'question':visible(q),'explanation':'Используй правило.'}
    r['marks'].append(mark);r['hint_step']=0
    if len(r['marks'])==r['total']:
     r['finished']=True;r['passed']=r['marks'].count('ok')>=(3 if k<4 else [7,7,8,8,8,9,9,10][s-1])
     if r['passed'] and not r['review']:
      if k<4:progress['step']+=1
      else:progress.update(stage=s+1,step=1)
   result={**progress,**r,'played_stage':s,'played_step':k}
   if not r['finished']:result['question']=visible(question(len(r['marks']),r['id']))
   if receipt:result['receipt']=receipt
   if r['hint_step']:result['hint']='Подсказка для проверки.'
   if r['hint_step']>1:result['example']='Пример.'
 elif name=='mathoria_reflect':
  key=(a['p_route'],a['p_stage'])
  if a['p_action']!='status':
   assert key not in reflections;reflections[key]=a['p_values'] if a['p_action']=='save' else None
  result={'eligible':True,'done':key in reflections,'skipped':key in reflections and reflections[key] is None}
 elif name=='mathoria_teacher_reflections':
  result=[{'class_name':'7Б','route':'algebra-2-4','stage':1,'respondents':6,'skipped':1,'interest':83,'understanding':67,'motivation':100}]
 elif name=='mathoria_teacher_statistics':result=[{'login':student['login'],'class_name':'7Б','stage':2,'step':1}]
 elif name=='mathoria_teacher_classes':result=[{'name':'7Б','subject':'algebra'}]
 elif name in ('mathoria_teacher_study','mathoria_teacher_powers','mathoria_teacher_monomials'):result=[]
 elif name=='mathoria_power_v4':
  action=a['p_action'];s=a.get('p_stage')
  if action=='status':result=power.copy()
  elif action=='next':result={**power,'question':{'id':str(len(power['history'])),'question':'Назови показатель степени','formula':'2^3'},'hint_step':0,'review':False,'finished':False}
  else:
   power['history'].append(a['p_answer']=='3');done=len(power['history'])==10
   if done: power['stage']=2
   result={**power,'review':False,'feedback':{'correct':True,'independent':True,'answer':'3','explanation':'Показатель степени.'},'finished':done,'passed':done,'question_id':a['p_question']}
 else:raise AssertionError(name)
 route.fulfill(status=200,headers=headers,content_type='application/json',body=json.dumps(result))
def login_page(page,who):
 page.goto(url);page.locator('#user').fill(who['login']);page.locator('#pass').fill('fake-password');page.get_by_role('button',name='Войти').click()
def fits(page):assert page.evaluate('document.documentElement.scrollWidth <= innerWidth'),page.evaluate('[document.documentElement.scrollWidth,innerWidth]')
def answer_all(page,n,wrong=False):
 for i in range(n):
  page.locator('#stat-answer').wait_for()
  if i%4==0:page.locator('#stat-input').fill('0' if wrong else '4')
  elif i%4==1:page.locator('input[name=stat-choice]').nth(0).check()
  elif i%4==2:page.locator('#stat-input').fill('1 1 2 3')
  else:
   for j,v in enumerate(['2','4','3','1']):page.locator('[data-point]').nth(j).select_option(v)
   assert page.locator('.stat-polyline circle').count()==4
  page.locator('#stat-answer button').click();page.locator('#stat-next').click()
with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH') or None,args=['--no-sandbox'])
 page=browser.new_page(viewport={'width':390,'height':844},device_scale_factor=1,is_mobile=True,has_touch=True)
 errors=[];page.on('pageerror',lambda e:errors.append(str(e)));page.route('**/rest/v1/rpc/**',rpc)
 login_page(page,student);page.locator('#training').click();page.locator('[data-q="2"]').click();page.locator('[data-adventure="algebra-2-4"]').click()
 page.locator('.map-node.current').click();assert page.locator('.stat-step:disabled').count()==3
 page.locator('[data-step="1"]').click();assert page.locator('.stat-lesson').count()==1;page.locator('#stat-start').click()
 page.locator('#stat-hint').click();page.get_by_text('Подсказка для проверки.').wait_for()
 page.reload();page.locator('[data-step="1"]').click();page.locator('#stat-start').click();page.get_by_text('Подсказка для проверки.').wait_for()
 answer_all(page,4);assert progress['step']==2;assert page.locator('#stat-rest').count()==0
 page.locator('#stat-continue').click();page.locator('[data-step="2"]').click();page.locator('#stat-start').click();answer_all(page,4)
 page.locator('#stat-continue').click();page.locator('[data-step="3"]').click();page.locator('#stat-start').click();answer_all(page,4)
 page.locator('#stat-continue').click();page.locator('[data-step="4"]').click();page.locator('#stat-start').click();answer_all(page,10)
 page.locator('.rest-stop').wait_for();assert progress['stage']==2;assert page.locator('.rest-submit').is_disabled();fits(page)
 # Exercise layout at multiple viewport widths.
 for w in [320,390,1440]:
  page.set_viewport_size({'width':w,'height':900});fits(page)
  assert page.locator('.rest-options').first.locator('label').count()==5
 page.set_viewport_size({'width':390,'height':844})
 page.screenshot(path='/tmp/mathoria-rest-mobile.png',full_page=True)
 for i,v in enumerate([4,3,5]):page.locator(f'.rest-options label:has(input[name="rest-{i}"][value="{v}"])').click()
 page.locator('.rest-submit').click();page.locator('.rest-thanks').wait_for();assert reflections[('algebra-2-4',1)]==[4,3,5]
 page.locator('#stat-map').click();assert page.locator('.map-node.done').count()==1
 page.locator('#stat-back').click();page.locator('[data-q="1"]').click();page.locator('#powers').click();page.locator('.map-node.current').click();page.locator('#begin').click()
 for i in range(10):
  page.locator('#answer-input').fill('3');page.locator('#answer button').click();page.locator('#next').click()
 page.locator('.rest-stop').wait_for();page.locator('.rest-skip').click();page.locator('.rest-stop').wait_for(state='detached');assert ('algebra-1-1',1) in reflections
 page.locator('#exit').click();page.locator('#user').wait_for();login_page(page,teacher)
 page.get_by_text('Желание продолжить',exact=True).wait_for();assert '100%' in page.locator('#rest-data').inner_text();fits(page)
 assert not errors,errors
 print('PASS: statistics mini lessons, hints, reload, all four input types, final, optional reflection, legacy powers reflection, teacher aggregate, 320/390/1440 px')
 browser.close()
server.shutdown()
