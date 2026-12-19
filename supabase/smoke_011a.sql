-- Run after migration 011a. No account or progress records are written.
begin;
do $smoke$
declare
 q jsonb; batch jsonb; tab jsonb; s int; k int; v int; trial int;
 idx int; n_total numeric; expected numeric; missing_idx int; num numeric;
 x1 int; x2 int; f1 numeric; f2 numeric;
begin
 -- Verify all 126 templates with fresh random numbers, plus both accepted representations.
 for s in 1..7 loop for k in 1..3 loop for v in 0..5 loop for trial in 1..10 loop
  q:=mathoria.stat_question(s,k,v);
  if not coalesce(mathoria.stat_correct(q,q->>'answer'),false) then raise exception 'Factory answer: %',q;end if;
  if concat(q->>'question',q->>'hint',q->>'example',q->>'explanation',q->'options') ~* 'наблюдени' then raise exception 'Old terminology: %',q;end if;
  if q->>'answer_unit'='ratio' then
   num:=(q->>'answer')::numeric;
   if num not between 0 and 1 then raise exception 'Ratio out of range: %',q;end if;
   if not mathoria.stat_correct(q,replace(num::text,'.',',')) or not mathoria.stat_correct(q,trim_scale(num*100)::text||'/100') or mathoria.stat_correct(q,'1/0') or mathoria.stat_correct(q,(num*100)::text||'%') then raise exception 'Ratio format: %',q;end if;
  elsif q->>'answer_unit'='percent' then
   num:=(q->>'answer')::numeric;
   if num not between 0 and 100 or not mathoria.stat_correct(q,num::text||'%') or not mathoria.stat_correct(q,num::text||' %') then raise exception 'Percent format: %',q;end if;
  end if;
  tab:=q->'stimulus'->'table';
  if s=2 and k=2 and v%3=1 then
   if q->>'question' not like 'Найди суммарную абсолютную частоту вариант %' then raise exception 'Wrong combined frequency wording: %',q;end if;
   x1:=substring(q->>'question' from 'вариант ([0-9]+)')::int;
   x2:=substring(q->>'question' from ' и ([0-9]+)')::int;
   if x1=x2 then raise exception 'Repeated variants';end if;
   select (tab->'f'->>(u.ord::int-1))::numeric into f1 from jsonb_array_elements_text(tab->'x') with ordinality as u(val,ord) where u.val::int=x1;
   select (tab->'f'->>(u.ord::int-1))::numeric into f2 from jsonb_array_elements_text(tab->'x') with ordinality as u(val,ord) where u.val::int=x2;
   if f1 is null or f2 is null or (q->>'answer')::numeric<>f1+f2 then raise exception 'Combined frequency answer wrong: %',q;end if;
  end if;
  if s=3 and k=2 then
   select sum(val::numeric) into n_total from jsonb_array_elements_text(tab->'f') as u(val);
   x1:=substring(q->>'question' from '([0-9]+)')::int;
   select (tab->'f'->>(u.ord::int-1))::numeric into f1 from jsonb_array_elements_text(tab->'x') with ordinality as u(val,ord) where u.val::int=x1;
   if f1 is null then raise exception 'Missing variant: %',q;end if;
   expected:=(case when v<3 then f1 else n_total-f1 end)/n_total;
   if v%2=1 then expected:=expected*100;end if;
   if (q->>'answer')::numeric<>expected then raise exception 'Relative frequency calculation wrong: %',q;end if;
  end if;
  if s=5 and k=2 then
   expected:=case when v<3 then 1 else 100 end;
   if tab->>'r_unit'<>(case when v<3 then 'ratio' else 'percent' end) then raise exception 'Table units mismatch: %',q;end if;
   if v%2=1 then
    select sum(coalesce(val::numeric,(q->>'answer')::numeric)) into num from jsonb_array_elements_text(tab->'r') as u(val);
    if num<>expected then raise exception 'Relative frequencies do not sum: %',q;end if;
    select (u.ord::int-1) into missing_idx from jsonb_array_elements(tab->'r') with ordinality as u(val,ord) where u.val='null'::jsonb;
    select sum(val::numeric) into n_total from jsonb_array_elements_text(tab->'f') as u(val);
    if (q->>'answer')::numeric<>(tab->'f'->>missing_idx)::numeric/n_total*expected then raise exception 'Missing w incorrect: %',q;end if;
   else
    select sum(coalesce(val::numeric,(q->>'answer')::numeric)) into n_total from jsonb_array_elements_text(tab->'f') as u(val);
    select (u.ord::int-1) into missing_idx from jsonb_array_elements(tab->'f') with ordinality as u(val,ord) where u.val='null'::jsonb;
    if (q->>'answer')::numeric<>(tab->'r'->>missing_idx)::numeric/expected*n_total then raise exception 'Missing n incorrect: %',q;end if;
   end if;
  end if;
 end loop;end loop;end loop;end loop;
 -- Exact fractions; distinguish 25% from a fraction of 0.25 and preserve legacy answer forms.
 q:='{"format":"number","answer":"0.25","answer_unit":"ratio"}';
 if not mathoria.stat_correct(q,'1/4') or not mathoria.stat_correct(q,'2 / 8') or not mathoria.stat_correct(q,'0,25') or mathoria.stat_correct(q,'1/3') or mathoria.stat_correct(q,'1/0') or mathoria.stat_correct(q,'25%') then raise exception 'Equivalent fractions';end if;
 q:='{"format":"number","answer":"25","answer_unit":"percent"}';
 if not mathoria.stat_correct(q,'25%') or not mathoria.stat_correct(q,'25') or mathoria.stat_correct(q,'0.25') or mathoria.stat_correct(q,'1/4') then raise exception 'Percent distinction';end if;
 q:='{"format":"number","answer":"0.25"}';
 if not mathoria.stat_correct(q,'0,25') or mathoria.stat_correct(q,'1/4') then raise exception 'Legacy compatibility';end if;
 for s in 1..8 loop for k in 1..4 loop
  batch:=mathoria.stat_batch(s,k);
  if jsonb_array_length(batch)<>(case when k=4 then 10 else 4 end) then raise exception 'Batch size';end if;
 end loop;end loop;
 for trial in 1..100 loop
  q:=mathoria.daily_question(6);
  if q->>'format'<>'choice' or jsonb_array_length(q->'options')<>4 or (q->>'answer')::int not between 1 and 4 then raise exception 'Daily compatibility %',q;end if;
  if q->>'answer_unit'='ratio' and exists(select 1 from jsonb_array_elements(q->'options') o where replace(o->>'text',',','.')::numeric not between 0 and 1) then raise exception 'Daily ratio options %',q;end if;
  if q->>'answer_unit'='percent' and exists(select 1 from jsonb_array_elements(q->'options') o where right(o->>'text',1)<>'%' or replace(rtrim(o->>'text','%'),',','.')::numeric not between 0 and 100) then raise exception 'Daily percent options %',q;end if;
 end loop;
end;$smoke$;
rollback;
select 'Mathoria v0.11a smoke OK' as result;
