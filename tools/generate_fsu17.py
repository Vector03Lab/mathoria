"""Create original FSU exercises; independently verify identities and distractors with SymPy.
Python + SymPy required only to rebuild the bank, not to run Mathoria.
"""
import json, random, itertools
from pathlib import Path
import sympy as S
x,y=S.symbols('x y')
rng=random.Random(1705)
def L(z): return S.latex(z)
def br(z): return r'\left('+L(z)+r'\right)'
def poly(z): return L(S.expand(z))
def prod(*f): return ''.join(br(t) for t in f)
def same(a,b): return S.expand(a-b)==0
def P(a,n):return br(a)+f'^{{{n}}}'
def ch(question,formula,target,answers,hint,example):
    # Answers are (display, semantic expression); verify unique mathematical truth.
    assert len(answers)==3 and same(target,answers[0][1])
    assert all(not same(a[1],b[1]) for a,b in itertools.combinations(answers,2))
    assert len(set(a[0] for a in answers))==3
    return dict(question=question,formula=formula,format='choice',options=[{'formula':a[0]} for a in answers],answer='1',hint=hint,example=example,explanation='Верное преобразование: '+answers[0][0]+'.')
def ch_condition(question,formula,answers,rel,solution,hint,example):
    # Validate the three relations by their real solution sets.
    sets=[S.solve_univariate_inequality(z,x,relational=False) for _,z in answers]
    expected=S.solve_univariate_inequality(rel,x,relational=False)
    assert sets[0]==expected and sets[0]==solution and len(set(sets))==3
    return dict(question=question,formula=formula,format='choice',options=[{'formula':a[0]} for a in answers],answer='1',hint=hint,example=example,explanation=hint)
def num(question,formula,result,check,hint,example):
    assert S.sympify(result)==S.simplify(check) and S.sympify(result).is_Integer
    return dict(question=question,formula=formula,format='number',options=None,answer=str(result),hint=hint,example=example,explanation=hint)
D='У одинаковых двучленов с противоположными знаками произведения средних членов взаимно уничтожаются.'
Q='Квадрат первого, удвоенное произведение, квадрат второго. Знак среднего члена совпадает со знаком в скобках.'
C='Коэффициенты 1, 3, 3, 1; показатели первого выражения убывают 3, 2, 1, 0, второго — возрастают.'
K='В первом множителе знак исходной суммы или разности; в неполном квадрате средний знак противоположный, последний всегда плюс.'
def gen(stage,skill,v):
    a,b=rng.randint(2,8),rng.randint(2,9)
    # Variety within each variant: monomials, two variables, higher powers, rational coefficients.
    if v==0:A=x;B=S.Integer(b)
    elif v==1:A=a*x;B=S.Integer(b)
    elif v==2:A=a*x;B=b*y
    else:
        if stage==1:A=S.Rational(a,2)*x;B=S.Integer(b)
        elif stage in (2,3):A=S.Rational(a,2)*x;B=S.Rational(b,3)*y
        else:A=S.Rational(a,2)*x**2;B=S.Rational(b,3)*y
    n=rng.randint(12,39);d=rng.randint(2,9)
    exp='Представь выражение в виде многочлена.'
    fac='Разложи выражение на множители.'
    cnt='Найди пропущенный коэффициент.'
    if stage==1:
        if skill==1:
            target=A**2-B**2
            return ch(exp,prod(A+B,A-B),target,[(poly(target),target),(poly(A**2+B**2),A**2+B**2),(poly(A**2-2*A*B+B**2),(A-B)**2)],D,'(t+4)(t−4) = t²−16.')
        if skill==2:
            target=A**2-B**2
            return ch(fac,poly(target),target,[(prod(A-B,A+B),target),(P(A-B,2),(A-B)**2),(prod(A+B,A+B),(A+B)**2)],D,'u²−25 = (u−5)(u+5).')
        # Both directions: using center, or applying difference of squares to numeric squares.
        if v%2==0:
            return num('Вычисли рациональным способом.',f'{n+d}\\cdot {n-d}',n*n-d*d,(n+d)*(n-d),D,'Используй произведение (40+3)(40−3).')
        c=rng.randint(12,38);e=rng.randint(2,c-1)
        return num('Вычисли разность квадратов.',f'{c}^2-{e}^2', (c-e)*(c+e),c*c-e*e,D,'Для 27²−23² найди сумму и разность оснований.')
    if stage in (2,3):
        s=1 if stage==2 else -1
        T=(A+s*B)**2
        if skill==1:
            return ch(exp,P(A+s*B,2),T,[(poly(T),T),(poly(A**2+B**2),A**2+B**2),(poly((A-s*B)**2),(A-s*B)**2)],Q,'(t−6)² = t²−12t+36.' if s<0 else '(t+6)² = t²+12t+36.')
        if skill==2:
            # Numeric coefficient with integer terms only (never fraction input).
            AA=(1 if v==0 else a)*x; BB=b*(y if v>=2 else 1)
            coeff=int(S.expand(2*s*AA*BB).as_coeff_Mul()[0])
            monom=S.expand(AA*BB).as_coeff_Mul()[1]
            f=P(AA+s*BB,2)+'='+L(AA**2)+r'+\square '+L(monom)+'+'+L(BB**2)
            return num(cnt,f,coeff,S.expand((AA+s*BB)**2).coeff(x,1).coeff(y,1) if v>=2 else S.expand((AA+s*BB)**2).coeff(x,1),Q,'Средний член у (3t−2)² равен −12t.' if s<0 else 'Средний член у (3t+2)² равен 12t.')
        return ch('Представь трёхчлен в виде квадрата двучлена.',poly(T),T,[(P(A+s*B,2),T),(P(A-s*B,2),(A-s*B)**2),(P(A,2)+'+'+L(B**2),A**2+B**2)],Q,'Проверь оба крайних квадрата и удвоенное произведение.')
    if stage==4:
        s=1 if skill==1 else -1 if skill==2 else (1 if v%2==0 else -1)
        T=(A+s*B)**3
        if skill<=2 or v<=1:
            if skill==3:
                return ch('Представь многочлен в виде куба двучлена.',poly(T),T,[(P(A+s*B,3),T),(P(A-s*B,3),(A-s*B)**3),(poly(A**3+s*B**3),A**3+s*B**3)],C+' При минусе знаки чередуются: + − + −.','Сравни крайние кубы и два средних члена.')
            return ch(exp,P(A+s*B,3),T,[(poly(T),T),(poly(A**3+s*B**3),A**3+s*B**3),(poly((A-s*B)**3),(A-s*B)**3)],C+' При минусе знаки чередуются: + − + −.','У (t+2)³ средние члены 6t² и 12t.')
        # Missing coefficient in cube with two monomials.
        AA=a*x;BB=b*y
        if v==2:
            monom=x**2*y;coeff=3*a*a*b*s
        else:
            monom=x*y**2;coeff=3*a*b*b
        f=P(AA+s*BB,3)+r'\quad\text{коэффициент при }'+L(monom)
        return num('Найди коэффициент указанного одночлена.',f,coeff,S.Poly(S.expand((AA+s*BB)**3),x,y).coeff_monomial(monom),C,'При раскрытии куба первый средний член содержит квадрат первого выражения.')
    if stage==5:
        s=1 if skill==1 else -1 if skill==2 else (1 if v%2==0 else -1)
        T=A**3+s*B**3; Z=A**2-s*A*B+B**2;W=A**2+s*A*B+B**2
        if skill<3:
            return ch(fac,poly(T),T,[(prod(A+s*B,Z),T),(prod(A+s*B,W),(A+s*B)*W),(prod(A-s*B,Z),(A-s*B)*Z)],K,'Для суммы кубов используй знаки +, −, +; для разности −, +, +.')
        return ch(exp,prod(A+s*B,Z),T,[(poly(T),T),(poly(A**3-s*B**3),A**3-s*B**3),(poly((A+s*B)**3),(A+s*B)**3)],K,'(t−2)(t²+2t+4) = t³−8.')
    if stage==6:
        if skill==1:
            c=rng.choice([20,30,50,100]);dd=rng.randint(2,9);m=c+(dd if v%2==0 else -dd)
            if v==3:
                m=rng.randint(11,19);return num('Вычисли куб, представив основание суммой.',f'{m}^3',m**3,(10+(m-10))**3,C,'Представь 13 как 10+3.')
            return num('Вычисли квадрат рациональным способом.',f'{m}^2',m*m,c*c+2*c*(m-c)+(m-c)**2,Q,'Удобно представить число как 50 плюс или минус небольшое число.')
        if skill==2:
            k=rng.randint(2,5)*x
            s=1 if v%2==0 else -1
            if v<2:
                T=k*(A**2-B**2)
                return ch(fac,poly(T),T,[(L(k)+prod(A-B,A+B),T),(L(k)+P(A-B,2),k*(A-B)**2),(L(k)+prod(A+B,A+B),k*(A+B)**2)],'Сначала вынеси общий множитель, затем используй разность квадратов.','3t³−48t = 3t(t−4)(t+4).')
            T=k*(A**3+s*B**3);Z=A**2-s*A*B+B**2;W=A**2+s*A*B+B**2
            return ch(fac,poly(T),T,[(L(k)+prod(A+s*B,Z),T),(L(k)+prod(A+s*B,W),k*(A+s*B)*W),(L(k)+prod(A-s*B,Z),k*(A-s*B)*Z)],'Вынеси общий множитель и примени формулу кубов. '+K,'Учитывай знак в обоих множителях.')
        T=(A+B)**2-(A-B)**2
        return ch('Упрости выражение.',P(A+B,2)+'-'+P(A-B,2),T,[(poly(T),T),(poly(2*A*B),2*A*B),('0',S.Integer(0))],Q+' Раскрой обе скобки и приведи подобные слагаемые.','При вычитании второго трёхчлена меняются знаки всех его членов.')
    if stage==7:
        A=a*x;B=S.Integer(b);root=rng.randint(-8,8)
        if skill==1:
            if v%2==0:
                T=(A+B)**2+(A-B)**2-2*A**2
                return num('Выражение не зависит от переменной. Найди его значение.',P(A+B,2)+'+'+P(A-B,2)+'-'+L(2*A**2),2*b*b,S.expand(T),Q+' Приведи подобные; члены с переменной сократятся.','Сложи квадраты двучленов с противоположными знаками.')
            T=(A+B)*(A-B)-A**2
            return num('Упрости выражение и найди его значение.',prod(A+B,A-B)+'-'+L(A**2),-b*b,S.expand(T),D,'После раскрытия произведения квадраты переменной уничтожаются.')
        if skill==2:
            if v==3:
                c=rng.randint(2,16); f=f'x^2-{c*c}=0'
                ans=[(fr'x=\pm {c}',S.FiniteSet(-c,c)),(f'x={c}',S.FiniteSet(c)),(fr'x=\pm {c*c}',S.FiniteSet(-c*c,c*c))]
                assert ans[0][1]==S.solveset(x*x-c*c,x,domain=S.S.Reals) and len(set(z for _,z in ans))==3
                return dict(question='Реши уравнение. Укажи все корни.',formula=f,format='choice',options=[{'formula':z} for z,_ in ans],answer='1',hint=D+' Произведение равно нулю, если хотя бы один множитель равен нулю.',example='У t²−49=0 два корня: 7 и −7.',explanation='Разложи на множители и приравняй каждый к нулю.')
            s=1 if v%2==0 else -1
            T=(A+s*B)**2-A**2;C0=int(T.subs(x,root))
            sol=S.solve(T-C0,x);assert sol==[root]
            return num('Реши уравнение.',P(A+s*B,2)+'-'+L(A**2)+'='+str(C0),root,sol[0],Q+' После сокращения квадратов получим линейное уравнение.','Раскрой квадрат и перенеси постоянное слагаемое вправо.')
        s=1 if v%2==0 else -1
        T=(A+s*B)**2-A**2;C0=int(T.subs(x,root));ge=v<2; rel=S.Ge(T,C0) if ge else S.Lt(T,C0)
        if (ge and s>0):right=S.Ge(x,root); wrong=[S.Le(x,root),S.Gt(x,root)]
        elif (ge and s<0):right=S.Le(x,root);wrong=[S.Ge(x,root),S.Lt(x,root)]
        elif s>0:right=S.Lt(x,root);wrong=[S.Gt(x,root),S.Le(x,root)]
        else:right=S.Gt(x,root);wrong=[S.Lt(x,root),S.Ge(x,root)]
        answers=[(L(z),z) for z in [right,*wrong]]
        return ch_condition('Реши неравенство.',P(A+s*B,2)+'-'+L(A**2)+(r'\ge ' if ge else '<')+str(C0),answers,rel,S.solve_univariate_inequality(right,x,relational=False),'Раскрой квадрат. При делении на отрицательный коэффициент знак неравенства меняется.','Сначала приведи подобные, затем реши линейное неравенство.')
    raise ValueError(stage,skill,v)

def bank():
    rows=[];seen=set()
    for stage,skill,v in itertools.product(range(1,8),range(1,4),range(4)):
        count=0
        for attempt in range(3000):
            q=gen(stage,skill,v)
            key=(stage,skill,q['question'],q['formula'])
            if key in seen:continue
            seen.add(key)
            # Explanations use textual mnemonic, not raw TeX (actual correct formula is rendered separately).
            if q['format']=='choice' and q['explanation'].startswith('Верное преобразование: '):q['explanation']=q['hint']
            rows.append(dict(stage=stage,skill=skill,variant=v,question=q));count+=1
            if count==8:break
        assert count==8,(stage,skill,v,count)
    return rows
if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output',nargs='?',default='fsu17-bank.json')
    args=parser.parse_args()
    rows=bank()
    Path(args.output).write_text(json.dumps(rows,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    print('Verified',len(rows),'original templates')
