-- Mathoria 0.15. Infinite cafe, new arcades and collection of achievements.
-- Run the whole migration, including the rollback-only smoke scenario.
begin;
alter table mathoria.cafe_runs add column if not exists answers jsonb not null default '[]'::jsonb;
alter table mathoria.cafe_best add column if not exists best_shifts int not null default 0 check(best_shifts>=0);
-- Recover the old perfect achievement and still available last/current runs.
update mathoria.cafe_best set best_shifts=greatest(best_shifts,20) where perfect_done;
insert into mathoria.cafe_best as b(account_id,best_shifts)
 select account_id,greatest(jsonb_array_length(answers),coalesce((result->>'shifts')::int,0)) from mathoria.cafe_runs
 on conflict(account_id) do update set best_shifts=greatest(b.best_shifts,excluded.best_shifts);

-- Keep the original formula bank; remove the unnecessary standalone coefficient parentheses.


-- Use the same validation and scoring as v0.13, from the committed answer list.
create or replace function mathoria.cafe_tally_v14a(p_questions jsonb,p_answers jsonb)
returns jsonb language plpgsql immutable set search_path=pg_catalog,mathoria as $tally$
declare
 v_question jsonb;v_stock jsonb;v_size int;v_i int;v_j int;v_kind int;
 v_portion int;v_total int;v_need int;v_sum int;v_served int;v_lives int:=3;
 v_score int:=0;v_guests int:=0;v_perfect int:=0;
begin
 if p_answers is null or jsonb_typeof(p_answers)<>'array' then raise exception 'Invalid cafe answers';end if;
 v_size:=jsonb_array_length(p_answers);
 if v_size>jsonb_array_length(p_questions) then raise exception 'Too many shifts';end if;
 for v_i in 0..v_size-1 loop
  if v_lives=0 then raise exception 'Answers after cafe closed';end if;
  v_question:=p_questions->v_i;v_stock:=p_answers->v_i;
  v_kind:=jsonb_array_length(v_question->'need');v_total:=(v_question->>'total')::int;
  if jsonb_typeof(v_stock)<>'array' then raise exception 'Invalid stock';end if;
  if jsonb_array_length(v_stock)<>v_kind then raise exception 'Invalid stock size';end if;
  v_sum:=0;v_served:=0;
  for v_j in 0..v_kind-1 loop
   if jsonb_typeof(v_stock->v_j)<>'number' or (v_stock->>v_j)!~'^[0-9]{1,9}$' then raise exception 'Invalid portion';end if;
   v_portion:=(v_stock->>v_j)::int;v_need:=(v_question->'need'->>v_j)::int;
   v_sum:=v_sum+v_portion;v_served:=v_served+least(v_portion,v_need);
  end loop;
  if v_sum>v_total then raise exception 'Too many portions';end if;
  v_guests:=v_guests+v_served;v_score:=v_score+v_served;
  if v_served=v_total then v_perfect:=v_perfect+1;v_score:=v_score+5;
  else v_lives:=v_lives-1;end if;
 end loop;
 return jsonb_build_object('score',v_score,'guests',v_guests,'perfect',v_perfect,'shifts',v_size,'lives',v_lives);
end;$tally$;

-- Public response shape remains compatible with the old status/finish calls.
-- No new attempt is created until the existing one is finished explicitly or naturally.
create or replace function public.mathoria_cafe(p_token text,p_action text default 'status',p_run uuid default null,p_answers jsonb default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $cafe$
declare
 a mathoria.accounts;r mathoria.cafe_runs;
 v_today date;v_best int;v_achievement boolean;v_reward boolean;v_earned boolean:=false;
 v_questions jsonb;v_progress jsonb;v_meta jsonb;v_size int;v_shift int;v_i int;
 v_finish boolean:=false;v_done boolean;v_score int;v_best_shifts int;v_add jsonb;v_public jsonb;
begin
 if p_action is null or p_action not in ('status','start','checkpoint','finish','resume') then raise exception 'Invalid cafe action';end if;
 a:=mathoria.actor(p_token,'student');
 v_today:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
 -- All writes, including food shared with the lines arcade, use the account lock.
 if p_action<>'status' then
  select * into a from mathoria.accounts x where x.id=a.id and not x.archived for update;
  if a.id is null or a.role<>'student' then raise exception 'Access denied';end if;
 end if;
 select coalesce((select b.best from mathoria.cafe_best b where b.account_id=a.id),0),
        coalesce((select b.perfect_done from mathoria.cafe_best b where b.account_id=a.id),false)
 ,coalesce((select b.best_shifts from mathoria.cafe_best b where b.account_id=a.id),0)
 into v_best,v_achievement,v_best_shifts;
 v_reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=v_today);
 v_meta:=jsonb_build_object('best',v_best,'perfect_done',v_achievement,'reward_today',v_reward,'best_shifts',v_best_shifts,'twenty_done',v_best_shifts>=20);
 if p_action='status' then
  select * into r from mathoria.cafe_runs c where c.account_id=a.id;
  if r.id is not null and r.result is null then
   return v_meta||mathoria.cafe_tally_v14a(r.questions,r.answers)||jsonb_build_object('active',true,'id',r.id);
  end if;
  return v_meta||jsonb_build_object('active',false,'last_result',r.result);
 end if;
 if p_action='start' then
  select * into r from mathoria.cafe_runs c where c.account_id=a.id for update;
  if r.id is null or r.result is not null then
   select jsonb_agg(mathoria.cafe_question(i) order by i) into v_questions from generate_series(1,20) as g(i);
   insert into mathoria.cafe_runs(account_id,id,questions,answers) values(a.id,gen_random_uuid(),v_questions,'[]'::jsonb)
    on conflict(account_id) do update set id=excluded.id,questions=excluded.questions,answers='[]',result=null,started_at=clock_timestamp()
    returning * into r;
  end if;
  select jsonb_agg(q-'need' order by i) into v_questions from jsonb_array_elements(r.questions) with ordinality as j(q,i);
  return v_meta||mathoria.cafe_tally_v14a(r.questions,r.answers)||jsonb_build_object('id',r.id,'questions',v_questions,'answers',r.answers,'result',null);
 end if;
 -- All requests with run id are account-scoped. A stale page cannot write a new run.
 select * into r from mathoria.cafe_runs c where c.account_id=a.id and c.id=p_run for update;
 if r.id is null then raise exception 'Cafe attempt not found';end if;
 if p_action='resume' then
  select jsonb_agg(q-'need' order by i) into v_questions from jsonb_array_elements(r.questions) with ordinality as j(q,i);
  v_progress:=coalesce(r.result,mathoria.cafe_tally_v14a(r.questions,r.answers));
  return v_progress||v_meta||jsonb_build_object('id',r.id,'questions',v_questions,'answers',r.answers,'result',r.result);
 end if;
 if p_action='finish' and r.result is not null then return r.result;end if;
 v_size:=jsonb_array_length(r.answers);
 if p_action='checkpoint' then
  if p_answers is null or jsonb_typeof(p_answers)<>'object' or jsonb_typeof(p_answers->'shift') is distinct from 'number'
   or coalesce(p_answers->>'shift','')!~'^[0-9]{1,9}$' then raise exception 'Invalid cafe checkpoint';end if;
  v_shift:=(p_answers->>'shift')::int;
  if v_shift<1 then raise exception 'Invalid cafe shift';end if;
  if v_shift<=v_size then
   -- First submission wins, even if another device repeats it with different stock.
   v_progress:=coalesce(r.result,mathoria.cafe_tally_v14a(r.questions,r.answers));
   select jsonb_agg(q-'need' order by i) into v_public from jsonb_array_elements(r.questions) with ordinality as j(q,i);
   return v_progress||v_meta||jsonb_build_object('id',r.id,'answers',r.answers,'questions',v_public,'result',r.result);
  end if;
  if v_shift<>v_size+1 or r.result is not null then raise exception 'Cafe shift out of sequence';end if;
  if jsonb_typeof(p_answers->'stock') is distinct from 'array' then raise exception 'Invalid stock';end if;
  r.answers:=r.answers||jsonb_build_array(p_answers->'stock');
  v_progress:=mathoria.cafe_tally_v14a(r.questions,r.answers);
  v_finish:=(v_progress->>'lives')::int=0;
  -- Prepare another small batch only when the pupil reaches its edge.
  if not v_finish and v_shift=jsonb_array_length(r.questions) then
   select jsonb_agg(mathoria.cafe_question(19+floor(random()*2)::int) order by i) into v_add from generate_series(1,10) as g(i);
   r.questions:=r.questions||v_add;
   select jsonb_agg(q-'need' order by i) into v_public from jsonb_array_elements(r.questions) with ordinality j(q,i) where i>v_shift;
  end if;
 elsif p_action='finish' then
  -- Legacy 0.13/0.14 clients may still finish an in-memory batch. Never let them
  -- replace or drop a shift already committed by the new client.
  if p_answers is not null then
   if jsonb_typeof(p_answers)<>'array' then raise exception 'Invalid cafe answers';end if;
   if jsonb_array_length(p_answers)<v_size then raise exception 'Cafe checkpoint has advanced';end if;
   for v_i in 0..v_size-1 loop
    if p_answers->v_i is distinct from r.answers->v_i then raise exception 'Cafe checkpoint differs';end if;
   end loop;
   r.answers:=p_answers;
  end if;
  v_progress:=mathoria.cafe_tally_v14a(r.questions,r.answers);
  v_finish:=true;
 end if;
 -- A milestone is saved immediately, not only when the infinite run ends.
 v_score:=(v_progress->>'score')::int;
 v_done:=coalesce((select count(*)=20 and bool_and(x.stock=(q.item->'need')) from jsonb_array_elements(r.answers) with ordinality x(stock,i)
   join jsonb_array_elements(r.questions) with ordinality q(item,i) on q.i=x.i where x.i<=20),false);
 insert into mathoria.cafe_best as b(account_id,best,perfect_done,best_shifts)
 values(a.id,v_score,v_done,(v_progress->>'shifts')::int)
 on conflict(account_id) do update set best=greatest(b.best,excluded.best),perfect_done=b.perfect_done or excluded.perfect_done,best_shifts=greatest(b.best_shifts,excluded.best_shifts)
 returning best,perfect_done,best_shifts into v_best,v_achievement,v_best_shifts;
 v_meta:=jsonb_build_object('best',v_best,'perfect_done',v_achievement,'reward_today',v_reward,'best_shifts',v_best_shifts,'twenty_done',v_best_shifts>=20);
 if v_finish then
  if v_score>=30 then
   insert into mathoria.arcade_food(account_id,local_day) values(a.id,v_today) on conflict do nothing;
   v_earned:=found;
  end if;
  v_reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=v_today);
  v_meta:=jsonb_build_object('best',v_best,'perfect_done',v_achievement,'reward_today',v_reward,'best_shifts',v_best_shifts,'twenty_done',v_best_shifts>=20);
  r.result:=v_progress||v_meta||jsonb_build_object('earned',v_earned);
 end if;
 update mathoria.cafe_runs c set answers=r.answers,questions=r.questions,result=r.result where c.account_id=a.id and c.id=r.id;
 if p_action='finish' then return r.result;end if;
 return v_progress||v_meta||jsonb_build_object('id',r.id,'answers',r.answers,'more_questions',v_public,'result',r.result);
end;$cafe$;
revoke all on function mathoria.cafe_tally_v14a(jsonb,jsonb),public.mathoria_cafe(text,text,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.mathoria_cafe(text,text,uuid,jsonb) to anon;


create or replace function mathoria.algebra14_question(p_route text,p_stage int,p_skill int,p_variant int)
returns jsonb language plpgsql volatile set search_path=pg_catalog,mathoria as $q$
declare
 a int:=2+floor(random()*4)::int;b int:=2+floor(random()*3)::int;
 n int:=2+floor(random()*6)::int;m int:=2+floor(random()*3)::int;
 p int:=2+floor(random()*2)::int;u int;z int;i int;sgn int;
 q text;f text:='';ans text;h text;ex text;good text;opts text[];shuffled text[];opt_json jsonb;kind text:='number';sub_stage int;sub_skill int;
begin
 if p_route is null or p_route not in ('algebra-1-1','algebra-1-3') or p_stage is null or p_stage not between 1 and 8 or p_skill is null or p_skill not between 1 and 3 or p_variant is null or p_variant not between 0 and 3 then raise exception 'Invalid algebra template';end if;
 -- Legend reviews all earlier skills, not just a harder numerical variant.
 if p_stage=8 then
  if p_skill=1 then sub_stage:=(array[1,2,3,2])[p_variant+1];
  elsif p_skill=2 then sub_stage:=(array[4,5,6,6])[p_variant+1];
  else sub_stage:=7;end if;
  sub_skill:=1+floor(random()*3)::int;
  return mathoria.algebra14_question(p_route,sub_stage,sub_skill,p_variant)||jsonb_build_object('topic',8,'skill',p_skill,'source_topic',sub_stage,'source_skill',sub_skill);
 end if;
 sgn:=case when p_variant%2=0 then 1 else -1 end;
 if p_route='algebra-1-1' then
 case p_stage
 when 1 then
  case p_skill
  when 1 then
   q:='Назови основание степени.';f:=case when sgn=1 then format('%s^{%s}',a,n) else format('(-%s)^{%s}',a,n) end;ans:=(sgn*a)::text;
   h:='Основание — то, что возводится в степень. Скобки включают знак минус в основание.';ex:='У (−4)³ основание −4.';
  when 2 then
   q:=case when p_variant<2 then 'Назови показатель степени.' else 'Сколько одинаковых множителей записано этой степенью?' end;
   f:=case when sgn=1 then format('%s^{%s}',b,n) else format('(-%s)^{%s}',b,n) end;ans:=n::text;
   h:='Показатель записан сверху справа и показывает количество одинаковых множителей.';ex:='У 7³ показатель 3.';
  else
   q:='Выбери запись произведения в виде степени.';
   f:=array_to_string(array_fill(case when sgn=1 then a::text else format('(-%s)',a) end,array[m]),' \cdot ');
   good:=case when sgn=1 then format('%s^{%s}',a,m) else format('(-%s)^{%s}',a,m) end;
   opts:=array[good,case when sgn=1 then format('%s^{%s}',a,m+1) else format('(-%s)^{%s}',a,m+1) end,case when sgn=1 then format('%s^{%s}',a+1,m) else format('(-%s)^{%s}',a+1,m) end];
   h:='Основание — повторяющийся множитель, показатель — сколько раз он записан.';ex:='3·3·3 = 3³.';
  end case;
 when 2 then
  case p_skill
  when 1 then
   u:=case when p_variant%2=0 then 2 else 3 end;z:=case when u=2 then 2+floor(random()*8)::int else a end;
   q:='Вычисли степень.';f:=format('%s^{%s}',z,u);ans:=power(z::numeric,u)::int::text;
   h:='Запиши основание множителем нужное число раз.';ex:='4² = 4·4 = 16, 3³ = 3·3·3 = 27.';
  when 2 then
   u:=2+(p_variant%2);q:='Вычисли, учитывая знак и скобки.';
   if p_variant<2 then f:=format('(-%s)^{%s}',a,u);ans:=power((-a)::numeric,u)::int::text;
   else f:=format('-%s^{%s}',a,u);ans:=(-power(a::numeric,u))::int::text;end if;
   h:='В скобках минус относится к основанию. Без скобок степень вычисляется до внешнего минуса.';ex:='(−3)² = 9, но −3² = −9.';
  else
   z:=case when p_variant%2=0 then (array[2,3,4,7,8,9])[1+floor(random()*6)::int] else 10*b+(array[2,3,4,7,8,9])[1+floor(random()*6)::int] end;
   u:=6+floor(random()*19)::int;i:=1;
   for m in 1..u loop i:=(i*(z%10))%10;end loop;
   q:='Какой цифрой оканчивается значение степени?';f:=format('%s^{%s}',z,u);ans:=i::text;
   h:='Смотри только на последнюю цифру основания. Найди цикл последних цифр и остаток от деления показателя на длину цикла.';ex:='Для 2 цикл: 2, 4, 8, 6. У 2⁷ последняя цифра 8.';
  end case;
 when 3 then
  case p_skill
  when 1 then
   q:='Найди показатель степени после упрощения.';
   if p_variant<2 then f:=format('x^{%s}\cdot x^{%s}=x^{?}',n,m);ans:=(n+m)::text;
   else f:=format('x^{%s}\cdot x^{%s}\cdot x=x^{?}',n,m);ans:=(n+m+1)::text;end if;
   h:='При умножении степеней с одинаковыми основаниями показатели складывают.';ex:='x²·x³ = x⁵.';
  when 2 then
   q:='Найди показатель степени после упрощения.';
   if p_variant<2 then f:=format('\frac{x^{%s}}{x^{%s}}=x^{?},\quad x\ne0',n+m,m);ans:=n::text;
   else f:=format('\frac{x^{%s}}{x^{%s}\cdot x}=x^{?},\quad x\ne0',n+m+1,m);ans:=n::text;end if;
   h:='Из показателя числителя вычти показатель знаменателя.';ex:='x⁷/x³ = x⁴ при x ≠ 0.';
  else
   q:='Найди неизвестный показатель.';
   case p_variant
   when 0 then f:=format('x^{?}\cdot x^{%s}=x^{%s},\quad x\ne0',m,n+m);ans:=n::text;
   when 1 then f:=format('x^{%s}\cdot x^{?}=x^{%s},\quad x\ne0',n,n+m);ans:=m::text;
   when 2 then f:=format('\frac{x^{%s}}{x^{?}}=x^{%s},\quad x\ne0',n+m,n);ans:=m::text;
   else f:=format('\frac{x^{?}}{x^{%s}}=x^{%s},\quad x\ne0',m,n);ans:=(n+m)::text;end case;
   h:='Запиши правило для показателей и выполни обратное действие.';ex:='x^?·x² = x⁵: ? = 5 − 2 = 3.';
  end case;
 when 4 then
  case p_skill
  when 1 then q:='Найди показатель.';f:=format('(x^{%s})^{%s}=x^{?}',case when sgn=1 then n else m end,case when sgn=1 then m else n end);ans:=(n*m)::text;
   h:='При возведении степени в степень показатели перемножают.';ex:='(x²)³ = x⁶.';
  when 2 then q:='Найди неизвестный показатель.';
   if p_variant<2 then f:=format('(x^{%s})^{?}=x^{%s},\quad x\ne0',n,n*m);ans:=m::text;
   else f:=format('(x^{?})^{%s}=x^{%s},\quad x\ne0',m,n*m);ans:=n::text;end if;
   h:='Раздели итоговый показатель на известный множитель.';ex:='(x²)^? = x⁸: ? = 8:2 = 4.';
  else q:='Найди показатель после упрощения.';
   if p_variant<2 then f:=format('((x^{%s})^{%s})^{2}=x^{?}',n,m);else f:=format('((x^{%s})^{2})^{%s}=x^{?}',m,n);end if;ans:=(2*n*m)::text;
   h:='Перемножь все три показателя.';ex:='((x²)³)² = x¹².';
  end case;
 when 5 then
  case p_skill
  when 1 then q:='Выбери равное выражение.';f:=format('(xy)^{%s}',n);good:=format('x^{%s}y^{%s}',n,n);
   opts:=array[good,format('x^{%s}y',n),format('xy^{%s}',n)];h:='Возведи каждый множитель в степень.';ex:='(ab)² = a²b².';
  when 2 then q:='Выбери равное выражение.';f:=format('\left(\frac{x}{y}\right)^{%s},\quad y\ne0',n);good:=format('\frac{x^{%s}}{y^{%s}}',n,n);
   opts:=array[good,format('\frac{x^{%s}}{y}',n),format('\frac{x}{y^{%s}}',n)];h:='Возведи в степень и числитель, и знаменатель.';ex:='(a/b)³ = a³/b³.';
  else
   u:=2+p_variant%2;q:='Найди коэффициент после упрощения.';
   f:=case when p_variant<2 then format('(%sx)^{%s}=?x^{%s}',a,u,u) else format('(-%sx)^{%s}=?x^{%s}',a,u,u) end;ans:=power((case when p_variant<2 then a else -a end)::numeric,u)::int::text;
   h:='Числовой множитель тоже нужно возвести в степень.';ex:='(−2x)² = 4x².';
  end case;
 when 6 then
  case p_skill
  when 1 then
   if p_variant<2 then q:='Вычисли.';f:=case when sgn=1 then format('%s^{0}',a) else format('(-%s)^{0}',a) end;ans:='1';
   else q:='При каком значении x выражение НЕ определено?';f:=format('(x-%s)^{0}',a);ans:=a::text;end if;
   h:='Ненулевое число в нулевой степени равно 1. Основание не должно равняться нулю.';ex:='(x−2)⁰ не определено при x=2.';
  when 2 then
   z:=case when p_variant<2 then a else b end;u:=2+p_variant%2;q:='Найди знаменатель дроби.';f:=format('%s^{-%s}=\frac{1}{?}',z,u);ans:=power(z::numeric,u)::int::text;
   h:='Отрицательный показатель означает обратное число к положительной степени.';ex:='2⁻³ = 1/8.';
  else
   q:='Найди показатель степени.';
   case p_variant
   when 0 then f:=format('x^{-%s}\cdot x^{%s}=x^{?},\quad x\ne0',n,m);ans:=(m-n)::text;
   when 1 then f:=format('\frac{x^{%s}}{x^{%s}}=x^{?},\quad x\ne0',m,n);ans:=(m-n)::text;
   when 2 then f:=format('(x^{-%s})^{%s}=x^{?},\quad x\ne0',n,m);ans:=(-n*m)::text;
   else f:=format('\frac{x^{-%s}}{x^{-%s}}=x^{?},\quad x\ne0',m,n);ans:=(n-m)::text;end case;
   h:='Используй обычные правила показателей с учётом отрицательных чисел.';ex:='x⁻²·x⁵ = x³ при x ≠ 0.';
  end case;
 when 7 then
  case p_skill
  when 1 then
   q:='Найди показатель после упрощения.';
   case p_variant
   when 0 then f:=format('(x^{%s}\cdot x^{%s})^{2}=x^{?}',n,m);ans:=(2*(n+m))::text;
   when 1 then f:=format('\frac{(x^{%s})^{%s}}{x^{%s}}=x^{?},\quad x\ne0',n,m,a);ans:=(n*m-a)::text;
   when 2 then f:=format('(x^{-%s}\cdot x^{%s})^{2}=x^{?},\quad x\ne0',n,m);ans:=(2*(m-n))::text;
   else f:=format('\frac{x^{%s}\cdot x^{-%s}}{x^{%s}}=x^{?},\quad x\ne0',n,m,a);ans:=(n-m-a)::text;end case;
   h:='Сначала выполни действия внутри скобок, затем примени внешнюю степень или деление.';ex:='(x²x³)² = x¹⁰.';
  when 2 then
   if p_variant%2=0 then q:=format('Во сколько раз увеличится площадь квадрата, если сторону увеличить в %s %s?',a,case when a=5 then 'раз' else 'раза' end);ans:=(a*a)::text;
   else q:=format('Во сколько раз увеличится объём куба, если ребро увеличить в %s %s?',a,case when a=5 then 'раз' else 'раза' end);ans:=(a*a*a)::text;end if;
   h:='Площадь квадрата пропорциональна квадрату стороны, объём куба — кубу ребра.';ex:='При удвоении стороны площадь становится в 4 раза больше, объём — в 8.';
  else
   z:=case when p_variant<2 then 2+a%3 else b end;u:=case when p_variant%2=0 then 1 else 0 end;
   q:='Найди следующий член последовательности, если каждый член умножают на одно и то же число.';
   f:=format('%s,\quad %s,\quad %s,\quad ?',power(z::numeric,u)::int,power(z::numeric,u+1)::int,power(z::numeric,u+2)::int);ans:=power(z::numeric,u+3)::int::text;
   h:='Найди, во сколько раз каждый член больше предыдущего, и умножь последнее число на этот множитель.';ex:='2, 4, 8, 16, 32: каждый раз умножаем на 2.';
  end case;
 end case;
 else
 case p_stage
 when 1 then
  case p_skill
  when 1 then q:='Выбери одночлен.';good:=format('%sx^{%s}y',sgn*a,n);opts:=array[good,format('x^{%s}+%s',n,b),format('\frac{%s}{x}',a)];
   h:='Одночлен — число или произведение чисел и букв с целыми неотрицательными показателями.';ex:='3x²y — одночлен, x+3 — нет.';
  when 2 then q:='Выбери одночлен.';
   case p_variant when 0 then good:=a::text;when 1 then good:=format('-%s',a);when 2 then good:=format('\frac{1}{%s}x^{%s}',b,n);else good:=format('\frac{-%s}{%s}y^{%s}',a,b,n);end case;
   opts:=array[good,format('x+%s',b),format('\frac{%s}{y^{%s}}',a,m)];
   h:='Числовые множители могут быть целыми или дробными; ненулевые константы тоже одночлены.';ex:='−5 и (1/2)x² — одночлены.';
  else q:='Какое выражение не является одночленом?';good:=case when p_variant<2 then format('x^{-%s}',n) else format('x^{%s}+y',n) end;
   opts:=array[good,format('%sx^{%s}',sgn*a,n),format('x^{%s}y^{%s}',n,m)];
   h:='У одночлена показатели переменных не могут быть отрицательными; сумма буквенных слагаемых тоже не одночлен.';ex:='x⁻² не одночлен, x²y — одночлен.';
  end case;
 when 2 then
  case p_skill
  when 1 then q:='Назови коэффициент.';f:=format('%sx^{%s}y^{%s}',sgn*a,n,m);ans:=(sgn*a)::text;h:='Числовой множитель бери вместе со знаком.';ex:='У −5x²y коэффициент −5.';
  when 2 then q:='Найди степень одночлена.';
   if p_variant<2 then f:=format('%sx^{%s}y^{%s}',sgn*a,n,m);ans:=(n+m)::text;
   else f:=format('%sx^{%s}yz^{%s}',sgn*b,n,m);ans:=(n+m+1)::text;end if;
   h:='Сложи показатели всех переменных, в том числе неявную единицу у букв без показателя.';ex:='У 4x²y³ степень 5.';
  else
   if p_variant<2 then q:='Назови коэффициент.';f:=format('%sx^{%s}y',case when sgn=1 then '' else '-' end,n);ans:=sgn::text;
   else q:='Найди степень ненулевого одночлена.';f:=(sgn*a*n)::text;ans:='0';end if;
   h:='Если коэффициент не записан, он равен 1 или −1. У ненулевой константы степень 0.';ex:='У −x³ коэффициент −1; степень числа 7 равна 0.';
  end case;
 when 3 then
  case p_skill
  when 1 then q:='Найди коэффициент стандартного вида.';f:=format('%sx^{%s}\cdot %sy',sgn*a,n,b);ans:=(sgn*a*b)::text;
   h:='Перемножь числовые множители и учти знак.';ex:='2x·(−3)y = −6xy.';
  when 2 then q:=case when p_variant<2 then 'Найди показатель x в стандартном виде.' else 'Найди показатель y в стандартном виде.' end;
   if p_variant<2 then f:=format('%sx^{%s}yx^{%s}',sgn*a,n,m);else f:=format('%sy^{%s}xy^{%s}',sgn*a,n,m);end if;ans:=(n+m)::text;
   h:='При умножении одинаковых букв складывай их показатели.';ex:='x²yx³ = x⁵y.';
  else q:='Выбери стандартный вид одночлена.';f:=format('%sx^{%s}\cdot %sx^{%s}y',sgn*a,n,b,m);good:=format('%sx^{%s}y',sgn*a*b,n+m);
   opts:=array[good,format('%sx^{%s}y',sgn*a*b+1,n+m),format('%sx^{%s}y',sgn*a*b,n+m+1)];
   h:='Перемножь числа и объедини степени одинаковых букв.';ex:='2x·3x²y = 6x³y.';
  end case;
 when 4 then
  case p_skill
  when 1 then q:='Найди коэффициент произведения.';f:=format('(%sx^{%s})(%sy^{%s})',sgn*a,n,case when p_variant<2 then b else -b end,m);ans:=(sgn*a*(case when p_variant<2 then b else -b end))::text;
   h:='Умножь числовые коэффициенты вместе со знаками.';ex:='(−2x)(3y) = −6xy.';
  when 2 then q:=case when p_variant<2 then 'Найди показатель x в произведении.' else 'Найди показатель y в произведении.' end;
   if p_variant<2 then f:=format('(x^{%s}y)(x^{%s}y^{%s})',n,m,p);else f:=format('(xy^{%s})(x^{%s}y^{%s})',n,p,m);end if;ans:=(n+m)::text;
   h:='Сложи показатели именно той буквы, о которой спрашивают.';ex:='(x²y)(xy³) = x³y⁴.';
  else q:='Выбери произведение в стандартном виде.';f:=format('(%sx^{%s}y)(%sxy^{%s})',sgn*a,n,b,m);good:=format('%sx^{%s}y^{%s}',sgn*a*b,n+1,m+1);
   opts:=array[good,format('%sx^{%s}y^{%s}',sgn*a*b+1,n+1,m+1),format('%sx^{%s}y^{%s}',sgn*a*b,n,m+1)];
   h:='Перемножь коэффициенты и сложи показатели каждой одинаковой буквы.';ex:='(−2x²)(3xy) = −6x³y.';
  end case;
 when 5 then
  case p_skill
  when 1 then q:='Найди коэффициент одночлена после возведения в степень.';u:=2+p_variant%2;f:=format('(%sx^{%s}y)^{%s}',case when p_variant<2 then a else -a end,n,u);ans:=power((case when p_variant<2 then a else -a end)::numeric,u)::int::text;
   h:='Возведи числовой множитель вместе со знаком в заданную степень.';ex:='(−2x)² = 4x².';
  when 2 then q:=case when p_variant<2 then 'Найди показатель x.' else 'Найди показатель y.' end;
   if p_variant<2 then f:=format('(x^{%s}y^{%s})^{%s}',n,m,p);else f:=format('(x^{%s}y^{%s})^{%s}',m,n,p);end if;ans:=(n*p)::text;
   h:='Умножь показатель нужной буквы на внешний показатель.';ex:='(x²y³)² = x⁴y⁶.';
  else q:='Выбери стандартный вид степени.';f:=format('(%sx^{%s}y)^{%s}',sgn*b,n,p);z:=power((sgn*b)::numeric,p)::int;good:=format('%sx^{%s}y^{%s}',z,n*p,p);
   opts:=array[good,format('%sx^{%s}y^{%s}',z+1,n*p,p),format('%sx^{%s}y^{%s}',z,n*p+1,p)];
   h:='Возведи коэффициент в степень и перемножь каждый внутренний показатель с внешним.';ex:='(−2xy²)³ = −8x³y⁶.';
  end case;
 when 6 then
  case p_skill
  when 1 then q:='Найди неизвестный коэффициент.';f:=format('(?x^{%s})(%sy)=%sx^{%s}y',n,b,sgn*a*b,n);ans:=(sgn*a)::text;
   h:='Раздели коэффициент произведения на известный коэффициент.';ex:='(?x)(3y) = 12xy: ? = 4.';
  when 2 then q:='Найди неизвестный показатель.';
   if p_variant<2 then f:=format('(x^{?}y)(x^{%s})=x^{%s}y',m,n+m);else f:=format('(x^{?}y)^{%s}=x^{%s}y^{%s}',p,n*p,p);end if;ans:=n::text;
   h:='Для произведения вычти известный показатель, для степени раздели показатель результата на внешний.';ex:='x^?·x³ = x⁷: ? = 4.';
  else q:='Выбери равное произведение.';f:=format('%sx^{%s}y',sgn*a*b,n+m);good:=format('(%sx^{%s})(%sx^{%s}y)',sgn*a,n,b,m);
   opts:=array[good,format('(%sx^{%s})(%sx^{%s}y)',sgn*a,n+1,b,m),format('(%sx^{%s})(%sx^{%s}y)',sgn*(a+1),n,b,m)];
   h:='Проверь отдельно произведение коэффициентов и сумму показателей.';ex:='6x³y = (2x²)(3xy).';
  end case;
 when 7 then
  case p_skill
  when 1 then
   if p_variant<2 then q:='Найди коэффициент после упрощения.';f:=format('(%sx^{%s})^{2}\cdot(%sy)',a,n,sgn*b);ans:=(a*a*sgn*b)::text;
   else q:='Найди показатель x после упрощения.';f:=format('(x^{%s}y)^{%s}\cdot x^{%s}',n,p,m);ans:=(n*p+m)::text;end if;
   h:='Сначала выполни возведение в степень, затем умножение.';ex:='(2x²)²·3x = 12x⁵.';
  when 2 then q:='Найди степень одночлена после упрощения.';
   if p_variant<2 then f:=format('(x^{%s}y^{%s})^{2}\cdot xy',n,m);ans:=(2*(n+m)+2)::text;
   else f:=format('(x^{%s}y\cdot xy^{%s})^{2}z',n,m);ans:=(2*(n+m+2)+1)::text;end if;
   h:='Определи показатели всех букв после упрощения и сложи их.';ex:='(xy²)²·x³ = x⁵y⁴, степень 9.';
  else q:=format('Найди значение одночлена при x = %s.',sgn*b);u:=2+p_variant%2;f:=format('%sx^{%s}',a,u);ans:=(a*power((sgn*b)::numeric,u))::int::text;
   h:='Подставь число вместо переменной, вычисли степень, затем умножь на коэффициент.';ex:='При x=−2 значение 3x² равно 12.';
  end case;
 end case;
 end if;
 if opts is not null then
  kind:='choice';
  select array_agg(o order by random()) into shuffled from (select distinct v.o from unnest(opts) as v(o)) t;
  if cardinality(shuffled)<>3 then raise exception 'Duplicate algebra option';end if;
  ans:=array_position(shuffled,good)::text;
  select jsonb_agg(jsonb_build_object('formula',o) order by ord) into opt_json from unnest(shuffled) with ordinality as t(o,ord);
 end if;
 if q is null or ans is null or h is null or ex is null then raise exception 'Incomplete algebra question';end if;
 return jsonb_build_object('id',gen_random_uuid()::text,'topic',p_stage,'skill',p_skill,'variant',p_variant,'question',q,'formula',f,'format',kind,'options',opt_json,'stimulus','{}'::jsonb,'answer',ans,'hint',h,'example',ex,'explanation',h);
end;$q$;



-- The two new games store a single current question and immutable last receipt.
-- No fixed round limit; the next question is generated inside the answer transaction.
create table if not exists mathoria.game15_runs(
 account_id uuid not null references mathoria.accounts(id),
 game text not null check(game in ('mail','lab')),
 id uuid not null unique default gen_random_uuid(),
 question jsonb not null,
 rounds int not null default 0 check(rounds>=0),
 score int not null default 0 check(score>=0),
 lives int not null default 3 check(lives between 0 and 3),
 correct int not null default 0 check(correct>=0),
 streak int not null default 0 check(streak>=0),
 max_streak int not null default 0 check(max_streak>=0),
 receipt jsonb,result jsonb,
 primary key(account_id,game)
);
create table if not exists mathoria.game15_best(
 account_id uuid not null references mathoria.accounts(id),
 game text not null check(game in ('mail','lab')),
 best int not null default 0,best_correct int not null default 0,best_streak int not null default 0,best_rounds int not null default 0,
 primary key(account_id,game)
);
alter table mathoria.game15_runs enable row level security;
alter table mathoria.game15_best enable row level security;
revoke all on mathoria.game15_runs,mathoria.game15_best from public,anon,authenticated;

create or replace function mathoria.mail15_digit(b int,n int) returns int
language plpgsql immutable set search_path=pg_catalog,mathoria as $digit$
declare v int:=1;i int;
begin
 if n<0 or n>120 then raise exception 'Invalid exponent';end if;
 for i in 1..n loop v:=(v*(b%10))%10;end loop;
 return v;
end;$digit$;

create or replace function mathoria.game15_question(p_game text,p_round int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $q$
declare
 b int;n int;t int;k int;d int;u int;kind int; lim int;
 cards jsonb;solution jsonb;
begin
 if p_round<1 then raise exception 'Invalid round';end if;
 if p_game='mail' then
  -- Small exponents at first; later cycles of last digits, not huge calculations.
  if p_round<=5 then b:=2+floor(random()*8)::int;n:=2+floor(random()*2)::int;
  elsif p_round<=15 then b:=2+floor(random()*8)::int;n:=3+floor(random()*8)::int;
  elsif p_round<=30 then b:=2+floor(random()*18)::int;n:=5+floor(random()*20)::int;
  else b:=2+floor(random()*97)::int;n:=8+floor(random()*73)::int;end if;
  return jsonb_build_object('base',b,'exponent',n,'answer',mathoria.mail15_digit(b,n));
 elsif p_game<>'lab' then raise exception 'Unknown game';end if;
 b:=(array[2,3,5])[1+floor(random()*3)::int];
 n:=2+floor(random()*4)::int;
 k:=2+floor(random()*3)::int;
 d:=1+floor(random()*3)::int;
 u:=1+floor(random()*3)::int;
 kind:=case when p_round<=20 then (p_round-1)/4+1 else 1+floor(random()*5)::int end;
 if kind=1 then
  lim:=2;t:=n+k+d;solution:='[1,2]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','mul','e',k),jsonb_build_object('id',2,'op','mul','e',d),jsonb_build_object('id',3,'op','mul','e',k+1),jsonb_build_object('id',4,'op','mul','e',d+2),jsonb_build_object('id',5,'op','mul','e',k+d));
 elsif kind=2 then
  lim:=2;if k=d then k:=k+1;end if;n:=n+2;t:=n+k-d;solution:='[1,2]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','mul','e',k),jsonb_build_object('id',2,'op','div','e',d),jsonb_build_object('id',3,'op','mul','e',k+1),jsonb_build_object('id',4,'op','div','e',d+1),jsonb_build_object('id',5,'op','div','e',d+2));
 elsif kind=3 then
  lim:=2;t:=(n+k)*2;solution:='[1,2]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','mul','e',k),jsonb_build_object('id',2,'op','pow','e',2),jsonb_build_object('id',3,'op','mul','e',k+1),jsonb_build_object('id',4,'op','pow','e',3),jsonb_build_object('id',5,'op','div','e',d));
 else
  lim:=3;
  if kind=4 then n:=n+3;else n:=-d;end if;
  t:=(n-k)*2+u;if t=n then u:=u+1;t:=(n-k)*2+u;end if;
  solution:='[1,2,3]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','div','e',k),jsonb_build_object('id',2,'op','pow','e',2),jsonb_build_object('id',3,'op','mul','e',u),jsonb_build_object('id',4,'op','div','e',k+1),jsonb_build_object('id',5,'op','pow','e',3),jsonb_build_object('id',6,'op','mul','e',u+2));
 end if;
 -- Randomized card order. Multiple valid sequences are intentionally accepted.
 select jsonb_agg(z order by random()) into cards from jsonb_array_elements(cards) t0(z);
 return jsonb_build_object('base',b,'start',n,'target',t,'limit',lim,'kind',kind,'cards',cards,'solution',solution);
end;$q$;

create or replace function mathoria.lab15_evaluate(q jsonb,moves jsonb) returns int
language plpgsql immutable set search_path=pg_catalog,mathoria as $eval$
declare v int:=(q->>'start')::int; z jsonb; c jsonb; card_id int;used int[]:='{}'; v_e int;
begin
 if moves is null or jsonb_typeof(moves)<>'array' then raise exception 'Invalid recipe';end if;
 if jsonb_array_length(moves)<1 or jsonb_array_length(moves)>(q->>'limit')::int then raise exception 'Invalid recipe length';end if;
 for z in select x from jsonb_array_elements(moves) t(x) loop
  if jsonb_typeof(z)<>'number' or z::text!~'^[1-6]$' then raise exception 'Invalid ingredient';end if;
  card_id:=z::int;
  if card_id=any(used) then raise exception 'Ingredient used twice';end if;
  select x into c from jsonb_array_elements(q->'cards') t(x) where (x->>'id')::int=card_id;
  if c is null then raise exception 'Unknown ingredient';end if;
  v_e:=(c->>'e')::int;
  case c->>'op' when 'mul' then v:=v+v_e;when 'div' then v:=v-v_e;when 'pow' then v:=v*v_e;else raise exception 'Unknown operation';end case;
  used:=array_append(used,card_id);
 end loop;
 return v;
end;$eval$;

create or replace function mathoria.game15_view(r mathoria.game15_runs,b mathoria.game15_best,p_reward boolean) returns jsonb
language sql stable set search_path=pg_catalog,mathoria as $view$
 select jsonb_build_object('id',r.id,'rounds',coalesce(r.rounds,0),'score',coalesce(r.score,0),'lives',coalesce(r.lives,3),
 'correct',coalesce(r.correct,0),'streak',coalesce(r.streak,0),'max_streak',coalesce(r.max_streak,0),'active',r.id is not null and r.result is null,
 'question',case when r.result is null then r.question-'answer'-'solution' end,'receipt',r.receipt,'result',r.result,
 'best',coalesce(b.best,0),'best_correct',coalesce(b.best_correct,0),'best_streak',coalesce(b.best_streak,0),'best_rounds',coalesce(b.best_rounds,0),'reward_today',p_reward)
$view$;

create or replace function public.mathoria_game15(p_token text,p_game text,p_action text default 'status',p_run uuid default null,p_round int default null,p_move jsonb default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $g$
declare a mathoria.accounts;r mathoria.game15_runs;b mathoria.game15_best;today date;
 reward boolean;earned boolean:=false;good boolean;actual int;expected int;old_rounds int;old_correct int;old_streak int;new_badges text[]:='{}';
begin
 if p_game is null or p_game not in ('lab','mail') or p_action is null or p_action not in ('status','start','answer','finish') then raise exception 'Invalid game';end if;
 a:=mathoria.actor(p_token,'student');
 today:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
 if p_action<>'status' then
  select * into a from mathoria.accounts x where x.id=a.id and not x.archived for update;
  if a.id is null or a.role<>'student' then raise exception 'Access denied';end if;
 end if;
 select * into b from mathoria.game15_best x where x.account_id=a.id and x.game=p_game;
 reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=today);
 select * into r from mathoria.game15_runs x where x.account_id=a.id and x.game=p_game;
 if p_action='status' then return mathoria.game15_view(r,b,reward);end if;
 if p_action='start' then
  if r.id is null or r.result is not null then
   insert into mathoria.game15_runs(account_id,game,question) values(a.id,p_game,mathoria.game15_question(p_game,1))
    on conflict(account_id,game) do update set id=gen_random_uuid(),question=excluded.question,rounds=0,score=0,lives=3,correct=0,streak=0,max_streak=0,receipt=null,result=null
    returning * into r;
  end if;
  return mathoria.game15_view(r,b,reward);
 end if;
 if r.id is null or p_run is distinct from r.id then raise exception 'Game attempt not found';end if;
 if r.result is not null then return mathoria.game15_view(r,b,reward);end if;
 if p_action='answer' then
  if p_round is null or p_round<1 then raise exception 'Invalid round';end if;
  if p_round<=r.rounds then return mathoria.game15_view(r,b,reward);end if;
  if p_round<>r.rounds+1 then raise exception 'Round locked';end if;
  if p_game='mail' then
   if p_move is null or jsonb_typeof(p_move)<>'number' or p_move::text!~'^(-1|[0-9])$' then raise exception 'Invalid delivery';end if;
   actual:=p_move::int;expected:=(r.question->>'answer')::int;
  else
   actual:=mathoria.lab15_evaluate(r.question,p_move);expected:=(r.question->>'target')::int;
  end if;
  good:=actual=expected;
  r.rounds:=r.rounds+1;
  if good then r.correct:=r.correct+1;r.streak:=r.streak+1;r.max_streak:=greatest(r.streak,r.max_streak);
   r.score:=r.score+case when p_game='lab' then 5 else 1+case when r.streak%10=0 then 20 when r.streak%5=0 then 10 else 0 end end;
  else r.lives:=r.lives-1;r.streak:=0;end if;
  old_rounds:=coalesce(b.best_rounds,0);old_correct:=coalesce(b.best_correct,0);old_streak:=coalesce(b.best_streak,0);
  insert into mathoria.game15_best as bb(account_id,game,best,best_correct,best_streak,best_rounds)
   values(a.id,p_game,r.score,r.correct,r.max_streak,r.rounds)
   on conflict(account_id,game) do update set best=greatest(bb.best,excluded.best),best_correct=greatest(bb.best_correct,excluded.best_correct),
    best_streak=greatest(bb.best_streak,excluded.best_streak),best_rounds=greatest(bb.best_rounds,excluded.best_rounds) returning * into b;
  if p_game='lab' and old_rounds<20 and b.best_rounds>=20 then new_badges:=array_append(new_badges,'Юный алхимик');end if;
  if p_game='mail' then
   if old_correct<20 and b.best_correct>=20 then new_badges:=array_append(new_badges,'Почтальон');end if;
   if old_streak<20 and b.best_streak>=20 then new_badges:=array_append(new_badges,'Экспресс-доставка');end if;
   if old_correct<50 and b.best_correct>=50 then new_badges:=array_append(new_badges,'Мастер логистики');end if;
  end if;
  r.receipt:=jsonb_build_object('round',r.rounds,'correct',good,'actual',actual,'expected',expected,'base',r.question->'base','question',r.question-'answer'-'solution','badges',new_badges,'solution',case when p_game='lab' then r.question->'solution' end);
  if r.lives>0 then r.question:=mathoria.game15_question(p_game,r.rounds+1);end if;
 end if;
 if p_action='finish' or r.lives=0 then
  if r.score>=30 then insert into mathoria.arcade_food(account_id,local_day) values(a.id,today) on conflict do nothing;earned:=found;end if;
  reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=today);
  r.result:=jsonb_build_object('rounds',r.rounds,'score',r.score,'correct',r.correct,'max_streak',r.max_streak,'lives',r.lives,'best',coalesce(b.best,0),'earned',earned,'reward_today',reward);
 end if;
 update mathoria.game15_runs x set question=r.question,rounds=r.rounds,score=r.score,lives=r.lives,correct=r.correct,streak=r.streak,max_streak=r.max_streak,receipt=r.receipt,result=r.result
 where x.account_id=a.id and x.game=p_game and x.id=r.id;
 return mathoria.game15_view(r,b,reward);
end;$g$;

-- Catalog definitions live in one place; future categories/awards use the same UI.
create table if not exists mathoria.achievement15_progress(
 account_id uuid not null references mathoria.accounts(id),achievement text not null,
 progress int not null default 0,earned_at timestamptz,primary key(account_id,achievement)
);
alter table mathoria.achievement15_progress enable row level security;
revoke all on mathoria.achievement15_progress from public,anon,authenticated;
create or replace function public.mathoria_achievements15(p_token text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,mathoria as $awards$
declare a mathoria.accounts;v jsonb;d jsonb;catalog jsonb;today date:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
begin
 a:=mathoria.actor(p_token,'student');
 d:=mathoria.daily_streak(a.id,today);
 select jsonb_agg(to_jsonb(x)) into catalog from (values
 ('powers','journey','Мир степеней','Повелитель степеней','Пройди все восемь лиг.','👑',8,coalesce((select stage-1 from mathoria.power_progress where account_id=a.id),0)),
 ('mono','journey','Одночлены','Мастер одночленов','Пройди все восемь лиг.','🏅',8,coalesce((select stage-1 from mathoria.monomial_progress where account_id=a.id),0)),
 ('statistics','journey','Статистика','Знаток статистики','Пройди все восемь лиг.','📊',8,coalesce((select stage-1 from mathoria.statistics_progress where account_id=a.id),0)),
 ('lines100','arcade','Прямые','Точный глаз','Набери 100 очков за одну игру.','📐',100,coalesce((select best from mathoria.arcade_best where account_id=a.id),0)),
 ('cafe20','arcade','Лисье кафе','Мастер кафе','Заверши 20 смен за одну игру.','☕',20,coalesce((select best_shifts from mathoria.cafe_best where account_id=a.id),0)),
 ('lab20','arcade','Лисья лаборатория','Юный алхимик','Заверши 20 экспериментов за одну игру.','🧪',20,coalesce((select best_rounds from mathoria.game15_best where account_id=a.id and game='lab'),0)),
 ('mail20','arcade','Лисья почта','Почтальон','Правильно отправь 20 посылок за одну игру.','📬',20,coalesce((select best_correct from mathoria.game15_best where account_id=a.id and game='mail'),0)),
 ('mailstreak20','arcade','Лисья почта','Экспресс-доставка','Правильно отправь 20 посылок подряд.','⚡',20,coalesce((select best_streak from mathoria.game15_best where account_id=a.id and game='mail'),0)),
 ('mail50','arcade','Лисья почта','Мастер логистики','Правильно отправь 50 посылок за одну игру.','🏆',50,coalesce((select best_correct from mathoria.game15_best where account_id=a.id and game='mail'),0)),
 ('daily10','daily','Задачи дня','Постоянство','Получи лучшую серию из 10 идеальных дней.','🔥',10,coalesce((d->>'best')::int,0)),
 ('pet42','pet','Взросление','Растём вместе','Проведи с лисёнком 42 дня.','🐾',42,coalesce((select greatest(0,floor(extract(epoch from (clock_timestamp()-adopted_at))/86400)::int) from mathoria.student_pet where account_id=a.id),0)),
 ('pet168','pet','Взросление','Большой друг','Лисёнок вырос — 168 дней вместе.','🦊',168,coalesce((select greatest(0,floor(extract(epoch from (clock_timestamp()-adopted_at))/86400)::int) from mathoria.student_pet where account_id=a.id),0))
 ) as x(id,category,section,title,description,icon,target,progress);
 -- Monotonic records: archive/failed reviews never revoke a trophy.
 insert into mathoria.achievement15_progress as p(account_id,achievement,progress,earned_at)
 select a.id,x->>'id',least((x->>'target')::int,greatest(0,(x->>'progress')::int)),case when (x->>'progress')::int>=(x->>'target')::int then clock_timestamp() end
 from jsonb_array_elements(catalog) t(x)
 on conflict(account_id,achievement) do update set progress=greatest(p.progress,excluded.progress),earned_at=coalesce(p.earned_at,excluded.earned_at);
 select jsonb_agg(x||jsonb_build_object('progress',p.progress,'earned',p.earned_at is not null) order by x->>'category',x->>'section',x->>'id') into v
 from jsonb_array_elements(catalog) t(x) join mathoria.achievement15_progress p on p.account_id=a.id and p.achievement=x->>'id';
 return coalesce(v,'[]');
end;$awards$;
revoke all on function mathoria.mail15_digit(int,int),mathoria.game15_question(text,int),mathoria.lab15_evaluate(jsonb,jsonb),mathoria.game15_view(mathoria.game15_runs,mathoria.game15_best,boolean) from public,anon,authenticated;
revoke all on function public.mathoria_game15(text,text,text,uuid,int,jsonb),public.mathoria_achievements15(text) from public,anon,authenticated;
grant execute on function public.mathoria_game15(text,text,text,uuid,int,jsonb),public.mathoria_achievements15(text) to anon;

-- Atomic smoke scenario: synthetic pupils, no production data modified by the tests.
savepoint arcade15_smoke;
do $smoke$
declare sc text;sid uuid;cid uuid;aid uuid;bid uuid;tok text;tok2 text;btok text;
 r jsonb;s jsonb;q jsonb;qs jsonb;stock jsonb;runid uuid;i int;fail boolean;aw jsonb;
begin
 select lpad(g::text,3,'0') into sc from generate_series(0,999) g where not exists(select 1 from mathoria.schools h where h.code=lpad(g::text,3,'0')) limit 1;
 insert into mathoria.schools(code,name) values(sc,'TEMP 015') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0001','synthetic') returning id into bid;
 tok:=encode(extensions.gen_random_bytes(32),'hex');tok2:=encode(extensions.gen_random_bytes(32),'hex');btok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(tok2,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(btok,'sha256'),'hex'),bid,now()+interval '1 hour');

 r:=public.mathoria_cafe(tok,'start');runid:=(r->>'id')::uuid;
 if jsonb_array_length(r->'questions')<>20 or (r->'questions'->0)?'need' then raise exception 'Cafe initial data invalid';end if;
 for i in 1..25 loop
  select questions into qs from mathoria.cafe_runs where id=runid;
  stock:=case when i=4 then to_jsonb(array_fill(0,array[jsonb_array_length(qs->(i-1)->'need')])) else qs->(i-1)->'need' end;
  r:=public.mathoria_cafe(tok,'checkpoint',runid,jsonb_build_object('shift',i,'stock',stock));
  if (r->>'shifts')::int<>i or r->'result'<>'null'::jsonb then raise exception 'Cafe continuation invalid at %',i;end if;
  if i=20 and (r->>'twenty_done'<>'true' or jsonb_array_length(r->'more_questions')<>10) then raise exception 'Cafe milestone missing';end if;
  if i in (14,20) then
   s:=public.mathoria_cafe(tok2,'start');
   if s->>'id'<>runid::text or s->>'shifts'<>i::text or s->>'lives'<>'2' then raise exception 'Cafe cross-device restore failed';end if;
  end if;
 end loop;
 s:=public.mathoria_cafe(tok2,'checkpoint',runid,jsonb_build_object('shift',4,'stock',qs->3->'need'));
 if s->'answers'<>r->'answers' or s->>'lives'<>'2' or jsonb_array_length(s->'questions')<>30 then raise exception 'Cafe replay changed record';end if;
 s:=public.mathoria_cafe(tok,'finish',runid);
 if s->>'shifts'<>'25' or s->>'earned'<>'true' or s->>'best_shifts'<>'25' then raise exception 'Cafe result or reward missing';end if;
 if public.mathoria_cafe(tok,'finish',runid)<>s then raise exception 'Cafe finish not idempotent';end if;
 for i in 0..3 loop
  q:=mathoria.algebra14_question('algebra-1-3',3,1,i);
  if (q->>'formula') like '(%' or coalesce(q->>'formula','')='' then raise exception 'Unexpected coefficient notation';end if;
 end loop;
 if mathoria.mail15_digit(2,7)<>8 or mathoria.mail15_digit(7,12)<>1 then raise exception 'Wrong last digit';end if;
 for i in 1..65 loop
  q:=mathoria.game15_question('lab',i);
  if mathoria.lab15_evaluate(q,q->'solution')<>(q->>'target')::int then raise exception 'Unsolvable lab';end if;
  q:=mathoria.game15_question('mail',i);
  if (q->>'answer')::int<>mathoria.mail15_digit((q->>'base')::int,(q->>'exponent')::int) then raise exception 'Wrong mail answer';end if;
 end loop;
 r:=public.mathoria_game15(tok,'lab','start');runid:=(r->>'id')::uuid;
 if (r->'question')?'solution' then raise exception 'Solution leakage';end if;
 fail:=false;begin perform public.mathoria_game15(tok,'lab','answer',runid,1,'[1,1]');exception when raise_exception then fail:=true;end;if not fail then raise exception 'Duplicate ingredient accepted';end if;
 fail:=false;begin perform public.mathoria_game15(btok,'lab','answer',runid,1,'[1]');exception when raise_exception then fail:=true;end;if not fail then raise exception 'Foreign run accessible';end if;
 fail:=false;begin perform public.mathoria_game15(tok,'lab','answer',runid,2,'[1]');exception when raise_exception then fail:=true;end;if not fail then raise exception 'Skipped experiment accepted';end if;
 for i in 1..21 loop
  select question into q from mathoria.game15_runs where id=runid;
  r:=public.mathoria_game15(tok,'lab','answer',runid,i,q->'solution');
  if r->>'rounds'<>i::text or r->>'lives'<>'3' or r->'result'<>'null'::jsonb then raise exception 'Lab continuation invalid at %',i;end if;
  if i=20 and not ((r->'receipt'->'badges')?'Юный алхимик') then raise exception 'Lab award missing';end if;
  if i=14 then s:=public.mathoria_game15(tok2,'lab','start');if s<>r then raise exception 'Lab restore failed';end if;end if;
 end loop;
 s:=public.mathoria_game15(tok2,'lab','answer',runid,21,'[1]');
 if s<>r then raise exception 'Duplicate recipe changed result';end if;
 s:=public.mathoria_game15(tok,'lab','finish',runid);
 if s->'result'->>'rounds'<>'21' or s->'result'->>'earned'<>'false' then raise exception 'Lab finish or duplicate food invalid';end if;
 r:=public.mathoria_game15(tok,'mail','start');runid:=(r->>'id')::uuid;
 if (r->'question')?'answer' then raise exception 'Mail key leakage';end if;
 for i in 1..51 loop
  select question into q from mathoria.game15_runs where id=runid;
  r:=public.mathoria_game15(tok,'mail','answer',runid,i,q->'answer');
  if r->>'correct'<>i::text or r->>'streak'<>i::text then raise exception 'Mail score mismatch';end if;
 end loop;
 for i in 52..54 loop r:=public.mathoria_game15(tok,'mail','answer',runid,i,'-1');end loop;
 if r->'result'->>'lives'<>'0' or r->>'best_correct'<>'51' or r->>'best_streak'<>'51' then raise exception 'Mail loss or records missing';end if;
 aw:=public.mathoria_achievements15(tok);
 if (select count(*) from jsonb_array_elements(aw) t(x) where x->>'id' in ('cafe20','lab20','mail20','mail50','mailstreak20') and x->>'earned'='true')<>5 then raise exception 'Missing earned cabinet awards';end if;
 if exists(select 1 from jsonb_array_elements(public.mathoria_achievements15(btok)) t(x) where x->>'earned'='true') then raise exception 'Foreign awards changed';end if;
 if (select count(*) from mathoria.arcade_food where account_id=aid)<>1 then raise exception 'Food reward duplicated';end if;
end;$smoke$;
rollback to savepoint arcade15_smoke;
release savepoint arcade15_smoke;
commit;
select 'Mathoria v0.15 arcade and achievements migration and smoke OK' as result;
