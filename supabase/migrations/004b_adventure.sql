begin;
create or replace function mathoria.power_question_v4(s int, v int) returns jsonb language plpgsql set search_path=pg_catalog,mathoria as $factory$
declare a int:=2+floor(random()*7)::int; n int:=2+floor(random()*8)::int; m int:=2+floor(random()*4)::int; q text; f text; ans text; h text;
begin
case s
when 1 then
 h:='Основание — число под степенью, показатель записан сверху справа.';
 case v
when 0 then q:='Назови показатель степени'; f:=format('%s^{%s}',a,n); ans:=(n)::numeric::bigint::text;
when 1 then q:='Назови основание степени'; f:=format('%s^{%s}',a,n); ans:=(a)::numeric::bigint::text;
when 2 then q:='Сколько одинаковых множителей в произведении?'; f:=format('%s^{%s}',a,n); ans:=(n)::numeric::bigint::text;
when 3 then q:='Найди показатель'; f:=format('%s^{?} = %s^{%s}',a,a,n); ans:=(n)::numeric::bigint::text;
when 4 then q:='Назови основание степени'; f:=format('(-%s)^{%s}',a,n); ans:=(-a)::numeric::bigint::text;
when 5 then q:='Назови показатель степени'; f:=format('(-%s)^{%s}',a,m); ans:=(m)::numeric::bigint::text;
when 6 then q:='Сколько множителей в степени?'; f:=format('%s^{%s}',a,m); ans:=(m)::numeric::bigint::text;
when 7 then q:='Назови основание степени'; f:=format('%s^{%s}',m,n); ans:=(m)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 2 then
 h:='Вычисли степень как произведение одинаковых множителей; учитывай знак и скобки.';
 case v
when 0 then q:='Вычисли'; f:=format('%s^{%s}',a,m); ans:=(power((a)::numeric,m))::numeric::bigint::text;
when 1 then q:='Вычисли'; f:=format('(-%s)^{%s}',a,m); ans:=(power((-a)::numeric,m))::numeric::bigint::text;
when 2 then q:='Вычисли'; f:=format('-%s^{%s}',a,m); ans:=(-power((a)::numeric,m))::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('%s^{2}',a); ans:=(a*a)::numeric::bigint::text;
when 4 then q:='Вычисли'; f:=format('%s^{3}',a); ans:=(a*a*a)::numeric::bigint::text;
when 5 then q:='Вычисли'; f:=format('(-%s)^{2}',a); ans:=(a*a)::numeric::bigint::text;
when 6 then q:='Вычисли'; f:=format('(-%s)^{3}',a); ans:=(-a*a*a)::numeric::bigint::text;
when 7 then q:='Вычисли'; f:=format('-%s^{2}',a); ans:=(-a*a)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 3 then
 h:='При умножении степени складываются показатели, при делении — вычитаются.';
 case v
when 0 then q:='Найди показатель'; f:=format('x^{%s} \cdot  x^{%s} = x^{?},\quad x\ne0',n,m); ans:=(n+m)::numeric::bigint::text;
when 1 then q:='Найди показатель'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n+m,m); ans:=(n)::numeric::bigint::text;
when 2 then q:='Найди показатель'; f:=format('x^{?} \cdot  x^{%s} = x^{%s},\quad x\ne0',m,n+m); ans:=(n)::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('2^{%s} \cdot  2^{%s}',n,m); ans:=(power((2)::numeric,n+m))::numeric::bigint::text;
when 4 then q:='Найди показатель'; f:=format('x^{%s} \cdot  x^{?} = x^{%s},\quad x\ne0',n,n+m); ans:=(m)::numeric::bigint::text;
when 5 then q:='Найди показатель'; f:=format('\frac{x^{%s}}{x^{?}} = x^{%s},\quad x\ne0',n+m,n); ans:=(m)::numeric::bigint::text;
when 6 then q:='Найди показатель'; f:=format('\frac{x^{?}}{x^{%s}} = x^{%s},\quad x\ne0',m,n); ans:=(n+m)::numeric::bigint::text;
when 7 then q:='Найди показатель'; f:=format('x^{%s} \cdot  x^{%s} \cdot  x^{2} = x^{?},\quad x\ne0',n,m); ans:=(n+m+2)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 4 then
 h:='При возведении степени в степень показатели перемножаются.';
 case v
when 0 then q:='Найди показатель'; f:=format('(x^{%s})^{%s} = x^{?},\quad x\ne0',n,m); ans:=(n*m)::numeric::bigint::text;
when 1 then q:='Найди показатель'; f:=format('(x^{%s})^{%s} = x^{?},\quad x\ne0',m,n); ans:=(n*m)::numeric::bigint::text;
when 2 then q:='Найди показатель'; f:=format('(x^{%s})^{?} = x^{%s},\quad x\ne0',n,n*m); ans:=(m)::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('(2^{%s})^{2}',m); ans:=(power((2)::numeric,m*2))::numeric::bigint::text;
when 4 then q:='Найди показатель'; f:=format('(x^{?})^{%s} = x^{%s},\quad x\ne0',m,n*m); ans:=(n)::numeric::bigint::text;
when 5 then q:='Найди показатель'; f:=format('((x^{%s})^{2})^{%s} = x^{?},\quad x\ne0',n,m); ans:=(n*2*m)::numeric::bigint::text;
when 6 then q:='Найди показатель'; f:=format('(x^{%s})^{3} = x^{?},\quad x\ne0',n); ans:=(n*3)::numeric::bigint::text;
when 7 then q:='Вычисли'; f:=format('(3^{2})^{%s}',m); ans:=(power((3)::numeric,2*m))::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 5 then
 h:='Возводи каждый множитель или числитель и знаменатель в степень.';
 case v
when 0 then q:='Найди показатель'; f:=format('(xy)^{%s} = x^{%s} y^{?},\quad x,y\ne0',n,n); ans:=(n)::numeric::bigint::text;
when 1 then q:='Найди показатель'; f:=format('(\frac{x}{y})^{%s} = \frac{x^{%s}}{y^{?}},\quad x,y\ne0',m,m); ans:=(m)::numeric::bigint::text;
when 2 then q:='Найди коэффициент'; f:=format('(%sx)^{2} = ?x^{2},\quad x\ne0',a); ans:=(a*a)::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('(\frac{%s}{2})^{2} \cdot  4',a*2); ans:=(a*a*4)::numeric::bigint::text;
when 4 then q:='Найди коэффициент'; f:=format('(%sx)^{3} = ?x^{3},\quad x\ne0',a); ans:=(a*a*a)::numeric::bigint::text;
when 5 then q:='Найди показатель'; f:=format('(xy)^{?} = x^{%s} y^{%s},\quad x,y\ne0',n,n); ans:=(n)::numeric::bigint::text;
when 6 then q:='Найди показатель'; f:=format('(\frac{x}{y})^{?} = \frac{x^{%s}}{y^{%s}},\quad x,y\ne0',m,m); ans:=(m)::numeric::bigint::text;
when 7 then q:='Найди коэффициент'; f:=format('(-%sx)^{2} = ?x^{2},\quad x\ne0',a); ans:=(a*a)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 6 then
 h:='Нулевая степень ненулевого числа равна единице; отрицательный показатель означает обратную степень.';
 case v
when 0 then q:='Вычисли'; f:=format('%s^{0}',a); ans:=(1)::numeric::bigint::text;
when 1 then q:='Найди знаменатель'; f:=format('%s^{%s} = \frac{1}{?}',a,-m); ans:=(power((a)::numeric,m))::numeric::bigint::text;
when 2 then q:='Найди показатель'; f:=format('x^{%s} \cdot  x^{%s} = x^{?},\quad x\ne0',-n,m); ans:=(m-n)::numeric::bigint::text;
when 3 then q:='Найди показатель'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',m,n); ans:=(m-n)::numeric::bigint::text;
when 4 then q:='Найди показатель'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',-n,-m); ans:=(m-n)::numeric::bigint::text;
when 5 then q:='Найди показатель'; f:=format('(x^{%s})^{%s} = x^{?},\quad x\ne0',-n,m); ans:=(-n*m)::numeric::bigint::text;
when 6 then q:='Найди показатель'; f:=format('x^{?} \cdot  x^{%s} = x^{%s},\quad x\ne0',-m,n); ans:=(n+m)::numeric::bigint::text;
when 7 then q:='Найди показатель'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,n); ans:=(0)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 7 then
 h:='Применяй свойства степеней последовательно, учитывая коэффициент.';
 case v
when 0 then q:='Найди показатель'; f:=format('(x^{%s} \cdot  x^{%s})^{2} = x^{?},\quad x\ne0',n,m); ans:=((n+m)*2)::numeric::bigint::text;
when 1 then q:='Найди коэффициент'; f:=format('(%sx^{%s})^{2} = ?x^{%s},\quad x\ne0',a,n,n*2); ans:=(a*a)::numeric::bigint::text;
when 2 then q:='Найди показатель'; f:=format('\frac{(x^{%s})^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,m,a); ans:=(n*m-a)::numeric::bigint::text;
when 3 then q:=format('Во сколько раз увеличится площадь квадрата, если сторону увеличить в %s раз?',a); f:=''; ans:=(a*a)::numeric::bigint::text;
when 4 then q:='Найди показатель'; f:=format('(\frac{x^{%s}}{x^{%s}})^{2} = x^{?},\quad x\ne0',n,m); ans:=((n-m)*2)::numeric::bigint::text;
when 5 then q:='Найди показатель'; f:=format('(x^{%s})^{%s} \cdot  x^{%s} = x^{?},\quad x\ne0',n,m,a); ans:=(n*m+a)::numeric::bigint::text;
when 6 then q:='Найди коэффициент'; f:=format('(%sx^{%s})^{3} = ?x^{%s},\quad x\ne0',a,m,m*3); ans:=(a*a*a)::numeric::bigint::text;
when 7 then q:='Найди показатель'; f:=format('\frac{x^{%s}}{(x^{%s})^{2}} = x^{?},\quad x\ne0',n*m,n); ans:=(n*m-n*2)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 8 then
 h:='Разбери выражение по действиям и примени свойства степеней.';
 case v
when 0 then q:='Найди показатель'; f:=format('(x^{%s} \cdot  x^{%s})^{%s} = x^{?},\quad x\ne0',-n,m,a); ans:=((m-n)*a)::numeric::bigint::text;
when 1 then q:='Найди показатель'; f:=format('\frac{(x^{%s})^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,m,n*m+a); ans:=(-a)::numeric::bigint::text;
when 2 then q:='Найди показатель'; f:=format('\frac{(x^{%s})^{%s}}{x^{%s}} = x^{?},\quad x\ne0',-n,m,-a); ans:=(-n*m+a)::numeric::bigint::text;
when 3 then q:=format('Во сколько раз увеличится объём куба, если ребро увеличить в %s раз?',a); f:=''; ans:=(a*a*a)::numeric::bigint::text;
when 4 then q:='Найди показатель'; f:=format('(\frac{x^{%s}}{x^{%s}})^{2} = x^{?},\quad x\ne0',-n,m); ans:=((-n-m)*2)::numeric::bigint::text;
when 5 then q:='Найди показатель'; f:=format('\frac{x^{%s} \cdot  x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,-m,a); ans:=(n-m-a)::numeric::bigint::text;
when 6 then q:='Найди показатель'; f:=format('(x^{?})^{%s} \cdot  x^{%s} = x^{%s},\quad x\ne0',m,a,n*m+a); ans:=(n)::numeric::bigint::text;
when 7 then q:='Найди коэффициент'; f:=format('(-%sx^{%s})^{3} = ?x^{%s},\quad x\ne0',a,n,n*3); ans:=(-a*a*a)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
else raise exception 'Invalid stage'; end case;
return jsonb_build_object('id',gen_random_uuid()::text,'question',q,'formula',f,'kind',v,'answer',ans,'hint',h,'example',case s when 1 then 'Например: основание 7, показатель 3 в степени 7³.' when 2 then 'Например: 3³ = 27.' when 3 then 'Например: при умножении степеней с показателями 2 и 3 получаем показатель 5.' when 4 then 'Например: при возведении квадрата в куб получаем шестую степень.' when 5 then 'Например: квадрат произведения равен произведению квадратов.' when 6 then 'Например: отрицательный показатель −2 означает обратное число к квадрату.' else 'Сначала выполни действия внутри скобок, затем внешние.' end,'explanation',h,'hint_step',0);
end;$factory$;
revoke all on function mathoria.power_question_v4(int,int) from public,anon,authenticated;
create or replace function mathoria.power_question_v4(s int) returns jsonb language sql set search_path=pg_catalog,mathoria as $$select mathoria.power_question_v4(s,floor(random()*8)::int)$$;
alter table mathoria.power_progress add column if not exists details jsonb not null default '[]';
update mathoria.power_progress set history='[]',details='[]',pending=null,assisted=false,last_feedback=null where jsonb_array_length(history)<>jsonb_array_length(details) or (pending is not null and not (pending ? 'formula'));
alter table mathoria.power_review add column if not exists details jsonb not null default '[]';
update mathoria.power_review set history='[]',details='[]',pending=null,assisted=false,last_feedback=null where jsonb_array_length(history)<>jsonb_array_length(details) or (pending is not null and not (pending ? 'formula'));
create or replace function public.mathoria_power_v4(p_token text,p_action text default 'status',p_stage int default null,p_answer text default null,p_question text default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as
$mathoria_adventure$
<<adventure_state>>
declare a mathoria.accounts; r mathoria.power_progress; rr mathoria.power_review; s int; is_review boolean;
 h jsonb; pending jsonb; assisted boolean; last_fb jsonb; feedback jsonb; threshold int; correct boolean; passed boolean:=false; step int; misses int; d jsonb; candidate jsonb; k int; tries int;
begin
 a:=mathoria.actor(p_token,'student');
 insert into mathoria.power_progress(account_id) values(a.id) on conflict do nothing;
 select * into r from mathoria.power_progress where account_id=a.id for update;
 if p_action='status' then return jsonb_build_object('stage',r.stage,'history',r.history,'has_pending',r.pending is not null);end if;
 s:=p_stage;
 if s is null or s<1 or s>8 or s>r.stage then raise exception 'Stage locked';end if;
 -- Return the same answer receipt if a network retry arrives after advancement.
 if p_action='answer' and p_question is not null and r.last_feedback->>'question_id'=p_question and (r.last_feedback->>'played_stage')::int=s then return r.last_feedback;end if;
 is_review:=s<r.stage;
 if is_review then
  insert into mathoria.power_review(account_id,stage) values(a.id,s) on conflict do nothing;
  select * into rr from mathoria.power_review where account_id=a.id and stage=s for update;
  d:=rr.details;h:=rr.history;pending:=rr.pending;assisted:=rr.assisted;last_fb:=rr.last_feedback;
 else d:=r.details;h:=r.history;pending:=r.pending;assisted:=r.assisted;last_fb:=r.last_feedback;end if;
 threshold:=(array[7,7,8,8,8,9,9,10])[s];
 if p_action='answer' and p_question is not null and last_fb->>'question_id'=p_question then return last_fb;end if;
 if p_action='next' then
  if jsonb_array_length(h)=10 then
   if p_question is distinct from last_fb->>'question_id' then return last_fb;end if;
   h:='[]';d:='[]';pending:=null;assisted:=false;
  end if;
  if pending is null then
   for tries in 1..300 loop
    k:=floor(random()*8)::int;
    if jsonb_array_length(d)<6 and exists(select 1 from jsonb_array_elements(d) z where (z->>'kind')::int=k) then continue;end if;
    if d->-1->>'kind'=k::text then continue;end if;
    candidate:=mathoria.power_question_v4(s,k);
    if d->-1->>'answer'=candidate->>'answer' or exists(select 1 from jsonb_array_elements(d) z where z->>'signature'=concat(candidate->>'question',candidate->>'formula')) then continue;end if;
    pending:=candidate;exit;
   end loop;
   if pending is null then raise exception 'Question generation retry';end if;
   assisted:=false;
  end if;
 elsif p_action in ('hint','answer') then
  if pending is null or p_question is distinct from pending->>'id' then raise exception 'Stale question';end if;
  if p_action='hint' then
   step:=least(2,coalesce((pending->>'hint_step')::int,0)+1);
   pending:=pending||jsonb_build_object('hint_step',step);assisted:=true;
  else
   correct:=false;
   if trim(coalesce(p_answer,'')) ~ '^[+-]?[0-9]{1,15}$' then correct:=trim(p_answer)::numeric=(pending->>'answer')::numeric;end if;
   h:=h||jsonb_build_array(correct and not assisted); d:=d||jsonb_build_array(jsonb_build_object('kind',pending->'kind','answer',pending->>'answer','signature',concat(pending->>'question',pending->>'formula'),'mark',case when not correct then 'error' when assisted then 'hint' else 'ok' end));
   passed:=jsonb_array_length(h)=10 and (select count(*) from jsonb_array_elements(h) x where x='true'::jsonb)>=threshold;
   feedback:=jsonb_build_object('correct',correct,'answer',pending->>'answer','explanation',coalesce(pending->>'explanation',pending->>'hint'),'independent',correct and not assisted,'advanced',passed and not is_review);
   pending:=null;assisted:=false;
  end if;
 else raise exception 'Invalid action';end if;
 if p_action='answer' then
  last_fb:=jsonb_build_object('stage',case when passed and not is_review then r.stage+1 else r.stage end,'played_stage',s,'review',is_review,'history',h,'marks',(select coalesce(jsonb_agg(z->'mark' order by ord),'[]') from jsonb_array_elements(d) with ordinality t(z,ord)),'finished',jsonb_array_length(h)=10,'question',null,'assisted',false,'feedback',feedback,'passed',passed,'question_id',p_question);
 end if;
 if is_review then update mathoria.power_review set history=h,details=d,pending=adventure_state.pending,assisted=adventure_state.assisted,last_feedback=last_fb where account_id=a.id and stage=s;
 else
  if passed then r.stage:=r.stage+1;end if;
  update mathoria.power_progress set stage=r.stage,history=case when passed then '[]'::jsonb else h end,details=case when passed then '[]'::jsonb else d end,pending=adventure_state.pending,assisted=adventure_state.assisted,last_feedback=last_fb where account_id=a.id;
 end if;
 if p_action='answer' then return last_fb;end if;
 select count(*) into misses from jsonb_array_elements(h) with ordinality as x(val,idx) where idx>jsonb_array_length(h)-2 and val='false'::jsonb;
 return jsonb_build_object('stage',r.stage,'played_stage',s,'review',is_review,'history',h,'marks',(select coalesce(jsonb_agg(z->'mark' order by ord),'[]') from jsonb_array_elements(d) with ordinality t(z,ord)),'finished',jsonb_array_length(h)=10,'question',pending-'answer'-'hint'-'example'-'explanation','assisted',assisted,'hint_step',coalesce((pending->>'hint_step')::int,0),'hint',case when assisted then pending->>'hint' end,'example',case when coalesce((pending->>'hint_step')::int,0)>=2 then coalesce(pending->>'example','Применяй правило из подсказки по шагам.') end,'suggest_hint',misses=2,'passed',false);
end;
$mathoria_adventure$;
revoke all on function public.mathoria_power_v4(text,text,int,text,text) from public,anon,authenticated;
grant execute on function public.mathoria_power_v4(text,text,int,text,text) to anon;
revoke execute on function public.mathoria_power((text)::numeric,text,text,text) from anon;
commit;
select 'Mathoria v0.04b migration OK' as result;
