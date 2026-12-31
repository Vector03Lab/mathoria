"""Audit the actual displayed TeX, independently of the generator.
Requires SymPy. No TeX evaluation or remote database access.
Run: python tools/audit_fsu17.py [migration-file]
"""
import json, re, sys
from pathlib import Path
import sympy as S
from sympy.parsing.sympy_parser import parse_expr, standard_transformations, implicit_multiplication_application, convert_xor
X,Y,Z=S.symbols('x y z',real=True)
transforms=standard_transformations+(implicit_multiplication_application,convert_xor)

def group(tex,i):
    assert tex[i]=='{',(tex,i)
    depth=1
    for j in range(i+1,len(tex)):
        if tex[j]=='{':depth+=1
        elif tex[j]=='}':depth-=1
        if depth==0:return tex[i+1:j],j+1
    raise ValueError('unclosed group')

def expression(tex):
    # Whitelist the complete grammar of this bank before parsing.
    tex=tex.replace(r'\left','').replace(r'\right','').replace(r'\cdot','*').replace(r'\square','z')
    while r'\frac' in tex:
        i=tex.rindex(r'\frac')
        a,j=group(tex,i+5);b,k=group(tex,j)
        tex=tex[:i]+'(('+a+')/('+b+'))'+tex[k:]
    tex=tex.replace('{','(').replace('}',')')
    assert re.fullmatch(r'[0-9xyz\s()+*/^.-]+',tex),repr(tex)
    return parse_expr(tex,local_dict={'x':X,'y':Y,'z':Z},transformations=transforms)

def relation(tex):
    tex=re.sub(r'\\geq?(?![a-zA-Z])','>=',tex);tex=re.sub(r'\\leq?(?![a-zA-Z])','<=',tex)
    parts=re.split(r'(>=|<=|=|<|>)',tex)
    assert len(parts)==3,tex
    a,operator,b=parts
    return (operator,expression(a),expression(b))

def solution(tex):
    if r'\pm' in tex:
        a,b=tex.split(r'\pm')
        assert a.strip()=='x='
        v=expression(b)
        return S.FiniteSet(-v,v)
    operator,a,b=relation(tex)
    if operator=='=':return S.solveset(a-b,X,domain=S.S.Reals)
    rel={'<':S.Lt,'>':S.Gt,'<=':S.Le,'>=':S.Ge}[operator](a,b)
    return S.solve_univariate_inequality(rel,X,relational=False)

def validate(row):
    q=row['question']; f=q['formula']; question=q['question']; answer=q['answer']
    if q['format']=='choice':
        options=[o['formula'] for o in q['options']]
        assert len(options)==3 and len(set(options))==3
        if question.startswith('Реши '):
            target=solution(f); vals=[solution(o) for o in options]
            matches=[v==target for v in vals]
            assert len(set(vals))==3,vals
        else:
            target=expression(f); vals=[S.expand(expression(o)) for o in options]
            matches=[S.expand(v-target)==0 for v in vals]
            assert len(set(vals))==3,vals
        assert matches.count(True)==1 and matches[int(answer)-1],(target,vals,answer)
    else:
        assert re.fullmatch(r'-?\d+',answer),answer
        value=S.Integer(answer)
        if r'\square' in f:
            op,a,b=relation(f)
            assert op=='=' and S.expand((a-b).subs(Z,value))==0
            assert S.expand(a-b).coeff(Z)!=0
        elif r'\text{коэффициент при }' in f:
            a,b=f.split(r'\quad\text{коэффициент при }')
            mono=expression(b)
            assert S.Poly(expression(a),X,Y).coeff_monomial(mono)==value
        elif question.startswith('Реши уравнение'):
            assert solution(f)==S.FiniteSet(value)
        else:
            assert S.simplify(expression(f))==value,(f,value)
    return True

def read_bank(path,tag='fsu_bank'):
    sql=Path(path).read_text()
    return json.loads(re.search(r'\$'+tag+r'\$([\s\S]*?)\$'+tag+r'\$',sql)[1])

if __name__=='__main__':
    path=sys.argv[1] if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'supabase/migrations/017_fsu_adventure_and_mail.sql'
    rows=read_bank(path,sys.argv[2] if len(sys.argv)>2 else 'fsu_bank')
    errors=[]
    for r in rows:
        try:validate(r)
        except Exception as ex:errors.append((r['stage'],r['skill'],r['variant'],r['question']['formula'],repr(ex)))
    print(f'{len(rows)-len(errors)}/{len(rows)} displayed exercises passed independent mathematical audit')
    for e in errors[:30]:print(e)
    if errors:raise SystemExit(1)
