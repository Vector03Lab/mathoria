"""Optional local browser smoke: actual Chromium, mocked RPC only."""
import json, threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from functools import partial
from playwright.sync_api import sync_playwright
root=Path(__file__).resolve().parents[1]
class Handler(SimpleHTTPRequestHandler):
 def log_message(self,*args):pass
 def do_GET(self):
  if self.path=='/mail-smoke.html':
   page=b"""<!DOCTYPE html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><link rel="stylesheet" href="vendor/katex.css"><link rel="stylesheet" href="css/main-016.css"><main id="app"></main><script type="module">import {openPowerArcade} from './js/power-arcades-017.js';openPowerArcade(document.querySelector('#app'),()=>{},'mail');</script></html>"""
   self.send_response(200);self.send_header('Content-Type','text/html');self.end_headers();self.wfile.write(page)
  else:super().do_GET()
server=ThreadingHTTPServer(('127.0.0.1',0),partial(Handler,directory=str(root)))
threading.Thread(target=server.serve_forever,daemon=True).start()
url=f'http://127.0.0.1:{server.server_port}/mail-smoke.html'
state={}
def rpc(route):
 req=route.request
 headers={'access-control-allow-origin':'*','access-control-allow-headers':'apikey,content-type','access-control-allow-methods':'POST,OPTIONS'}
 if req.method=='OPTIONS':return route.fulfill(status=204,headers=headers)
 assert req.url.endswith('/mathoria_game15'),req.url
 args=req.post_data_json
 if args['p_action']=='answer':
  assert args['p_round']==state['rounds']+1
  q=state['question'];answer=pow(q['base'],q['exponent'],10)
  correct=args['p_move']==answer
  state['rounds']+=1;state['correct']+=int(correct);state['score']+=int(correct)
  state['receipt']={'round':state['rounds'],'actual':args['p_move'],'expected':answer,'correct':correct}
  state['question']['exponent']=6
 route.fulfill(status=200,headers=headers,content_type='application/json',body=json.dumps(state))
try:
 with sync_playwright() as pw:
  browser=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
  for w,h in [(360,780),(390,844),(1920,1080)]:
   for base,c in [(2,40),(3,50),(7,60),(8,70)]:
    state.update(id=f'mail-{base}',rounds=c,correct=c,score=c,streak=c,max_streak=c,best=c,best_streak=c,lives=3,active=True,question={'base':base,'exponent':5},result=None,receipt=None)
    page=browser.new_page(viewport={'width':w,'height':h})
    errors=[];page.on('pageerror',lambda e:errors.append(str(e)));page.route('**/rest/v1/rpc/**',rpc)
    page.goto(url);page.locator('#pa-start').click()
    page.locator('#mail-lesson-next').wait_for()
    assert page.locator('#mail-lesson h3').inner_text()==f'Цикл числа {base}'
    assert page.locator('#mail-clock').inner_text()=='Пауза'
    assert page.locator('#mail-lesson .katex').count()==2
    assert page.evaluate('document.documentElement.scrollWidth <= innerWidth'),(w,base,'page overflow')
    assert page.locator('#mail-lesson .formula-scroll').evaluate_all('(els)=>els.every(x=>x.scrollWidth <= x.clientWidth+1)'),(w,base,'formula overflow')
    page.locator('[data-bin="0"]').evaluate('el=>el.click()');assert state['correct']==c
    page.locator('#mail-lesson-next').click()
    assert page.locator('#mail-lesson').is_hidden()
    page.locator('#mail-lesson-next').count()
    assert page.locator('#mail-clock').inner_text()!='Пауза'
    page.locator(f'[data-bin="{pow(base,5,10)}"]').click()
    page.wait_for_function(f'document.querySelector("#pa-round").textContent==="{c+2}"')
    assert state['correct']==c+1
    page.reload();page.locator('#pa-start').click();page.locator('#mail-formula').wait_for()
    assert page.locator('#mail-lesson').is_hidden()
    assert not errors,errors
    page.close()
  browser.close()
 print('PASS: 12 Chromium scenarios, four cycles at 360, 390, 1920 px; paused lessons, responsive math, answer, reload.')
finally:server.shutdown()
