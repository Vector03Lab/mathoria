"""Build the targeted v0.17a repair from the exact v0.17 bank.
Keeps all later mathematical expressions and answers; replaces wooden-league
templates and improves misleading teaching hints. Validates actual displayed TeX.
"""
import json, re, collections
from pathlib import Path
from audit_fsu17 import read_bank,validate
import sympy as S
from generate_fsu17 import L,P,prod,poly,ch,num
x,y=S.symbols('x y')
root=Path(__file__).resolve().parents[1]
old=read_bank(root/'supabase/migrations/017_fsu_adventure_and_mail.sql')
new=[]
def row(skill,v,q):
    r=dict(stage=1,skill=skill,variant=v,question=q)
    validate(r);new.append(r)
def choice(question,formula,A,B,target,correct,hint,example,reverse=False):
    if reverse:
        opts=[(correct,target),(P(A-B,2),(A-B)**2),(P(A+B,2),(A+B)**2)]
    else:
        opts=[(correct,target),(L(A**2+B**2),A**2+B**2),(poly((A-B)**2),(A-B)**2)]
    q=ch(question,formula,target,opts,hint,example)
    q['explanation']=hint
    return q
def explicit(A,B):return P(A,2)+'-'+P(B,2) if not (A==x and B.is_Integer) else fr'x^2-{B}^2'
for v in range(4):
    if v==0:direct=[(x,S.Integer(b)) for b in range(2,10)]
    elif v==1:direct=[(a*x,S.Integer(b)) for a in (2,3) for b in range(2,6)]
    elif v==2:direct=[(x,b*y) for b in range(2,10)]
    else:direct=[(a*x,b*y) for a in (2,3) for b in range(2,6)]
    for A,B in direct:
        target=A**2-B**2
        f=prod(A+B,A-B)
        prompt='Примени формулу разности квадратов. Квадраты можно не вычислять.' if v==0 else 'Представь выражение в виде многочлена.'
        ans=explicit(A,B) if v==0 else poly(target)
        row(1,v,choice(prompt,f,A,B,target,ans,'В первой скобке сумма, во второй — разность тех же выражений. Оставь квадрат первого минус квадрат второго.','(t+5)(t−5) = t²−5².'))
    if v<2:reverse=[(x,S.Integer(b)) for b in range(2,10)]
    elif v==2:reverse=[(a*x,S.Integer(b)) for a in (2,3) for b in range(2,6)]
    else:reverse=[(a*x,b*y) for a in (2,3) for b in range(2,6)]
    for A,B in reverse:
        target=A**2-B**2
        f=explicit(A,B) if v==0 else poly(target)
        hint='Оба квадрата уже записаны. Возьми их основания: первая скобка — разность, вторая — сумма.' if v==0 else 'Сначала найди основания обоих квадратов. Затем составь две скобки с одинаковыми выражениями и противоположными знаками.'
        row(2,v,choice('Разложи выражение на множители.',f,A,B,target,prod(A-B,A+B),hint,'t²−4² = (t−4)(t+4).' if v==0 else 't²−16 = (t−4)(t+4).',True))
    pairs=[(m,d) for m in ([10,20,30,40] if v<2 else [50,100]) for d in ([1,2] if v<2 else range(2,6))]
    for m,d in pairs:
        a,b=m+d,m-d
        if v%2==0:
            prompt='Вычисли рациональным способом.'
            # Go from a product to difference of squares, with a genuinely easy central square.
            f=fr'{b}\cdot {a}'
            hint=f'Множители равноудалены от {m} на {d}. Представь их как ({m}−{d}) и ({m}+{d}). Примени разность квадратов.'
            ex='9·11 = (10−1)(10+1) = 100−1 = 99.' if (m,d)!=(10,1) else '19·21 = (20−1)(20+1) = 400−1 = 399.'
            result=m*m-d*d
            q=num(prompt,f,result,a*b,hint,ex)
            q['explanation']=f'({m}−{d})({m}+{d}) = {m}²−{d}² = {m*m}−{d*d} = {result}.'
        else:
            f=fr'{a}^2-{b}^2';result=(a-b)*(a+b)
            hint=f'Вместо вычисления двух квадратов найди разность и сумму оснований: ({a}−{b})·({a}+{b}).'
            ex='13²−7² = (13−7)(13+7) = 6·20 = 120.'
            q=num('Вычисли разность квадратов.',f,result,a*a-b*b,hint,ex)
            q['explanation']=f'({a}−{b})·({a}+{b}) = {a-b}·{a+b} = {result}.'
        row(3,v,q)

def sig(r):return(r['stage'],r['skill'],r['question']['question'],r['question']['formula'])
def textfix(r,hint=None,example=None,explanation=None):
    q=r['question']
    return dict(stage=r['stage'],skill=r['skill'],signature=q['question']+'|'+q['formula']+'|',
        hint=hint or q['hint'],example=example or q['example'],explanation=explanation or hint or q['explanation'])
fix=[]
for r in old:
    q=r['question'];stage,skill,v=r['stage'],r['skill'],r['variant']
    if stage==6 and skill==1 and q['question']=='Вычисли квадрат рациональным способом.':
        m=int(re.match(r'(\d+)\^2$',q['formula'])[1]);c=min([10,20,30,40,50,60,90,100,110],key=lambda k:abs(k-m));d=m-c
        sign='+' if d>=0 else '−';offset=abs(d)
        hint=f'Представь {m} как {c}{sign}{offset}. Примени квадрат двучлена: квадрат круглого числа, удвоенное произведение со знаком, квадрат малого числа.'
        example='19² = (20−1)² = 400−40+1 = 361.' if m!=19 else '21² = (20+1)² = 400+40+1 = 441.'
        fix.append(textfix(r,hint,example,f'{m}² = {c*c} {sign} {2*c*offset} + {offset*offset} = {m*m}.'))
    elif stage==6 and skill==1 and q['question']=='Вычисли куб, представив основание суммой.':
        m=int(re.match(r'(\d+)\^3$',q['formula'])[1]);d=m-10
        hint=f'Представь {m} как 10+{d}. В кубе суммы четыре слагаемых, коэффициенты 1–3–3–1.'
        fix.append(textfix(r,hint,'12³ = 1000+600+120+8 = 1728.' if m!=12 else '11³ = 1000+300+30+1 = 1331.',f'{m}³ = 1000 + {300*d} + {30*d*d} + {d**3} = {m**3}.'))
    elif stage==4 and skill==3 and q['question']=='Найди коэффициент указанного одночлена.':
        if v==2:
            hint='Найди первый средний член: 3 · (первое выражение)² · (второе выражение со своим знаком). Оставь только числовой коэффициент.'
            example='В (2t−3u)³ коэффициент при t²u равен −36.'
        else:
            hint='Найди второй средний член: 3 · (первое выражение) · (второе выражение)². Квадрат второго выражения не меняет знак.'
            example='В (2t−3u)³ коэффициент при tu² равен 54.'
        fix.append(textfix(r,hint,example))
    elif stage==3 and skill==2:
        hint='Средний член квадрата разности равен минус удвоенному произведению. Введи числовой коэффициент вместе со знаком минус.'
        fix.append(textfix(r,hint,'В (3t−2)² = 9t²−12t+4 коэффициент при t равен −12.'))
    elif stage==5 and skill in (1,2):
        hint='В двучлене знак исходной суммы или разности. В трёхчлене первый и последний квадраты со знаком плюс, средний член — с противоположным знаком.'
        ex='t³+8 = (t+2)(t²−2t+4).' if skill==1 else 't³−8 = (t−2)(t²+2t+4).'
        fix.append(textfix(r,hint,ex))
# Preserve every old stage/skill/variant cardinality, confirm display semantics on all repaired rows.
assert len(new)==96 and len({sig(r) for r in new})==96
merged=[r for r in old if r['stage']!=1]+new
updates={(z['stage'],z['skill'],z['signature']):z for z in fix}
assert len(updates)==len(fix)
for r in merged:
    q=r['question']; hit=updates.get((r['stage'],r['skill'],q['question']+'|'+q['formula']+'|'))
    if hit:q.update({k:hit[k] for k in ('hint','example','explanation')})
    validate(r)
assert len(merged)==672 and set(collections.Counter((r['stage'],r['skill'],r['variant']) for r in merged).values())=={8}
print(f'{len(merged)} independent mathematical checks passed; {len(new)} wooden templates replaced, {len(fix)} hints updated')
# Write a compact atomic migration; no attempts or account rows are written.
def block(rows,tag):return '$'+tag+'$\n[\n'+',\n'.join(json.dumps(r,ensure_ascii=False,separators=(',',':')) for r in rows)+'\n]\n$'+tag+'$'
sql="""-- Mathoria v0.17a: targeted repair after v0.17.
-- No changes to saved attempts, leagues, scores or arcade state.
begin;
set local standard_conforming_strings=on;
-- Refuse to modify an unexpected/custom bank or a deployment without v0.17.
do $preflight$
begin
 if to_regclass('mathoria.fsu17_templates') is null then raise exception 'Install v0.17 first';end if;
 if (select count(*) from mathoria.fsu17_templates)<>672 or (select count(*) from mathoria.fsu17_templates where stage=1)<>96 then
  raise exception 'FSU audit: unexpected v0.17 template pool; migration stopped';
 end if;
end;$preflight$;
-- Replace only the original wooden-league template pool.
delete from mathoria.fsu17_templates where stage=1;
insert into mathoria.fsu17_templates(stage,skill,variant,question,signature)
select x.stage,x.skill,x.variant,x.question,mathoria.algebra14_signature(x.question)
from jsonb_to_recordset("""+block(new,'fsu_repair_bank')+"""::jsonb) as x(stage int,skill int,variant int,question jsonb);
-- Existing later questions keep the same formulas and correct answers.
create temporary table mathoria_fsu17a_hints on commit drop as
select * from jsonb_to_recordset("""+block(fix,'fsu_repair_hints')+"""::jsonb) as x(stage int,skill int,signature text,hint text,example text,explanation text);
do $hintcheck$
begin
 if (select count(*) from mathoria_fsu17a_hints x join mathoria.fsu17_templates t on t.stage=x.stage and t.skill=x.skill and t.signature=x.signature)<>144 then
  raise exception 'FSU audit: unexpected hint bank; migration stopped';
 end if;
end;$hintcheck$;
update mathoria.fsu17_templates t set question=t.question||jsonb_build_object('hint',x.hint,'example',x.example,'explanation',x.explanation)
from mathoria_fsu17a_hints x where t.stage=x.stage and t.skill=x.skill and t.signature=x.signature;
-- A failed condition aborts the entire migration. No synthetic user records needed.
do $audit$
declare r record;q jsonb;qs jsonb;v_good text;i int;j int;k int;
begin
 if (select count(*) from mathoria.fsu17_templates)<>672 then raise exception 'FSU audit: incomplete bank';end if;
 if (select count(*) from (select stage,skill,variant from mathoria.fsu17_templates group by stage,skill,variant having count(*)=8) t)<>84 then raise exception 'FSU audit: variant pool mismatch';end if;
 for r in select * from mathoria.fsu17_templates loop
  if not coalesce(mathoria.stat_correct(r.question,r.question->>'answer'),false) or mathoria.stat_correct(r.question,'n/a') then raise exception 'FSU audit: invalid answer';end if;
  if r.question->>'format'='choice' and (jsonb_array_length(r.question->'options')<>3 or (select count(distinct o->>'formula') from jsonb_array_elements(r.question->'options') t(o))<>3) then raise exception 'FSU audit: duplicate option';end if;
  if r.stage=1 and strpos(r.question::text,chr(92)||'frac')>0 then raise exception 'FSU audit: fractions in wooden league';end if;
 end loop;
 for i in 1..8 loop
  for j in 1..4 loop
   qs:=mathoria.algebra14_batch('algebra-3-1',i,j);
   if jsonb_array_length(qs)<>(case when j=4 then 10 else 4 end) or (select count(distinct mathoria.algebra14_signature(z)) from jsonb_array_elements(qs) t(z))<>jsonb_array_length(qs) then raise exception 'FSU audit: batch error';end if;
   for q in select z from jsonb_array_elements(qs) t(z) loop
    if q->>'format'='choice' then
     select t.question->'options'->0->>'formula' into v_good from mathoria.fsu17_templates t
     where t.stage=(q->>'source_topic')::int and t.skill=(q->>'source_skill')::int and t.signature=mathoria.algebra14_signature(q);
     if v_good is distinct from q->'options'->((q->>'answer')::int-1)->>'formula' then raise exception 'FSU audit: shuffled answer mismatch';end if;
    end if;
   end loop;
  end loop;
 end loop;
end;$audit$;
commit;
select 'Mathoria v0.17a FSU audit and smoke OK' as result;
"""
(root/'supabase/migrations/017a_fsu_audit.sql').write_text(sql)
