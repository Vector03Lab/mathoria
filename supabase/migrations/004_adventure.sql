-- Mathoria v0.04: additive migration, preserves v0.03 accounts and progress.
begin;
alter table mathoria.power_progress add column if not exists last_feedback jsonb;
create table if not exists mathoria.power_review (
 account_id uuid not null references mathoria.accounts(id),
 stage int not null check(stage between 1 and 8),
 history jsonb not null default '[]', pending jsonb, assisted boolean not null default false,
 last_feedback jsonb, primary key(account_id,stage)
);
alter table mathoria.power_review enable row level security;
alter table mathoria.power_progress enable row level security;
revoke all on mathoria.power_review from public,anon,authenticated;
-- Internal question factory. Numeric answers only; all parameters bounded.
create or replace function mathoria.power_question_v4(s int) returns jsonb
language plpgsql set search_path=pg_catalog,mathoria as $$
declare a int:=2+floor(random()*5)::int; n int:=2+floor(random()*4)::int; m int:=2+floor(random()*3)::int;
 v int:=floor(random()*4)::int; q text; ans text; h text; ex text; why text;
begin
 case s
 when 1 then
  if v=0 then q:=format('Назови показатель степени %s^%s.',a,n);ans:=n::text;h:='Показатель записан сверху справа.';ex:='В 7^3 показатель равен 3.';
  elsif v=1 then q:=format('Назови основание степени %s^%s.',a,n);ans:=a::text;h:='Основание — число, которое возводят в степень.';ex:='В 8^2 основание равно 8.';
  elsif v=2 then q:=format('Сколько множителей в произведении, равном %s^%s?',a,n);ans:=n::text;h:='Показатель сообщает, сколько одинаковых множителей берём.';ex:='2^3 = 2 · 2 · 2 — три множителя.';
  else q:=format('Какой показатель нужно поставить в степени с основанием %s, если это число умножают само на себя как %s одинаковых множителей?',a,n);ans:=n::text;h:='Посчитай количество множителей.';ex:='5 · 5 · 5 · 5 = 5^4.';end if;
 when 2 then
  n:=2+floor(random()*3)::int;
  if v=0 then q:=format('Вычисли %s^%s.',a,n);ans:=power(a::numeric,n)::int::text;h:='Не умножай основание на показатель. Запиши произведение.';ex:='3^3 = 3 · 3 · 3 = 27.';
  elsif v=1 then q:=format('Вычисли (-%s)^%s.',a,n);ans:=power((-a)::numeric,n)::int::text;h:='Отрицательное основание в скобках: при чётном показателе знак плюс, при нечётном — минус.';ex:='(-2)^3 = -8, (-2)^4 = 16.';
  elsif v=2 then q:=format('Вычисли -%s^%s (минус вне степени).',a,n);ans:=(-power(a::numeric,n))::int::text;h:='Сначала вычисли степень положительного числа, затем поставь минус.';ex:='-3^2 = -(3 · 3) = -9.';
  else q:=format('Какой цифрой оканчивается %s^%s?',a,n+4);ans:=mod(power(a::numeric,n+4),10)::int::text;h:='Последняя цифра произведения зависит только от последних цифр множителей.';ex:='3^2 оканчивается на 9, 3^3 — на 7, 3^4 — на 1.';end if;
 when 3 then
  if v=0 then q:=format('a^%s · a^%s = a^? (введи показатель).',n,m);ans:=(n+m)::text;h:='При одинаковых основаниях показатели складываются.';ex:='a^2 · a^4 = a^6.';
  elsif v=1 then q:=format('a^%s / a^%s = a^? (a ≠ 0). Введи показатель.',n+m,m);ans:=n::text;h:='При делении вычитай показатель знаменателя.';ex:='a^7 / a^2 = a^5.';
  elsif v=2 then q:=format('a^? · a^%s = a^%s. Найди недостающий показатель.',m,n+m);ans:=n::text;h:='Какое число нужно прибавить к известному показателю?';ex:='a^? · a^3 = a^8, значит ? = 5.';
  else q:=format('Вычисли 2^%s · 2^%s.',n,m);ans:=power(2::numeric,n+m)::int::text;h:='Сначала сложи показатели, затем вычисли степень двойки.';ex:='2^2 · 2^3 = 2^5 = 32.';end if;
 when 4 then
  if v<2 then q:=format('(a^%s)^%s = a^? (введи показатель).',n,m);ans:=(n*m)::text;h:='При возведении степени в степень показатели перемножаются.';ex:='(a^3)^4 = a^12.';
  elsif v=2 then q:=format('(a^%s)^? = a^%s. Найди показатель.',n,n*m);ans:=m::text;h:='Неизвестный показатель — частное итогового и внутреннего.';ex:='(a^2)^? = a^10, значит ? = 5.';
  else q:=format('Вычисли (2^%s)^2.',n);ans:=power(2::numeric,n*2)::int::text;h:='Перемножь показатели, затем вычисли степень.';ex:='(2^2)^2 = 2^4 = 16.';end if;
 when 5 then
  if v=0 then q:=format('(a · b)^%s = a^%s · b^? (введи показатель).',n,n);ans:=n::text;h:='Степень применяется к каждому множителю.';ex:='(x · y)^3 = x^3 · y^3.';
  elsif v=1 then q:=format('(a / b)^%s = a^%s / b^? (b ≠ 0). Введи показатель.',n,n);ans:=n::text;h:='Возведи и числитель, и знаменатель в ту же степень.';ex:='(x / y)^2 = x^2 / y^2, y ≠ 0.';
  elsif v=2 then q:=format('Вычисли коэффициент в ( %s · x )^2 = ? · x^2.',a);ans:=(a*a)::text;h:='Коэффициент тоже возводится в квадрат.';ex:='(3 · x)^2 = 9 · x^2.';
  else q:=format('Вычисли (%s / 2)^2 · 4.',a*2);ans:=(a*a*4)::text;h:='Сначала возведи частное в квадрат, затем умножь на 4.';ex:='(6 / 2)^2 · 4 = 3^2 · 4 = 36.';end if;
 when 6 then
  if v=0 then q:=format('Вычисли %s^0.',a);ans:='1';h:='Ненулевое основание в нулевой степени даёт единицу.';ex:='9^0 = 1.';
  elsif v=1 then q:=format('%s^(-%s) = 1 / ?. Введи знаменатель.',a,m);ans:=power(a::numeric,m)::int::text;h:='Отрицательный показатель означает обратное число.';ex:='3^(-2) = 1 / 9.';
  elsif v=2 then q:=format('a^(-%s) · a^%s = a^? (a ≠ 0). Введи показатель.',n,m);ans:=(m-n)::text;h:='Сложи показатели с учётом знаков.';ex:='a^(-5) · a^2 = a^(-3).';
  else q:=format('a^%s / a^%s = a^? (a ≠ 0). Введи показатель.',m,m+n);ans:=(-n)::text;h:='Вычти больший показатель из меньшего.';ex:='a^2 / a^5 = a^(-3).';end if;
 when 7 then
  if v=0 then q:=format('(a^%s · a^%s)^2 = a^? (введи показатель).',n,m);ans:=((n+m)*2)::text;h:='Сначала сложи показатели в скобках, потом умножь на 2.';ex:='(a^2 · a^3)^2 = a^10.';
  elsif v=1 then q:=format('(%s · x^%s)^2 = ? · x^%s. Введи коэффициент.',a,n,n*2);ans:=(a*a)::text;h:='Числовой множитель тоже возводится в квадрат.';ex:='(4 · x^3)^2 = 16 · x^6.';
  elsif v=2 then q:=format('(a^%s)^%s / a^%s = a^? (a ≠ 0). Введи показатель.',n,m,a);ans:=(n*m-a)::text;h:='Перемножь показатели числителя и вычти показатель знаменателя.';ex:='(a^3)^2 / a^4 = a^2.';
  else q:=format('Сторону квадрата увеличили в %s раз. Во сколько раз увеличилась площадь?',a);ans:=(a*a)::text;h:='Площадь квадрата пропорциональна квадрату стороны.';ex:='При увеличении стороны в 3 раза площадь увеличивается в 9 раз.';end if;
 when 8 then
  if v=0 then q:=format('(a^(-%s) · a^%s)^%s = a^? (a ≠ 0). Введи показатель.',n,m,a);ans:=((m-n)*a)::text;h:='Сложи показатели с их знаками, затем умножь на внешний.';ex:='(a^(-4) · a^2)^3 = a^(-6).';
  elsif v=1 then q:=format('(a^%s)^%s / a^%s = a^? (a ≠ 0). Введи показатель.',n,m,n*m+a);ans:=(-a)::text;h:='Сначала найди показатель числителя, затем вычти показатель знаменателя.';ex:='(a^3)^2 / a^8 = a^(-2).';
  elsif v=2 then q:=format('Продолжи последовательность: %s, %s, %s, ?. Каждый член — очередная степень одного числа.',a,power(a::numeric,2)::int,power(a::numeric,3)::int);ans:=power(a::numeric,4)::int::text;h:='Каждый следующий член умножается на одно и то же основание.';ex:='2, 4, 8, 16 — последовательные степени двойки.';
  else q:=format('Ребро куба увеличили в %s раз. Во сколько раз увеличился объём?',a);ans:=(a*a*a)::text;h:='Объём куба пропорционален кубу ребра.';ex:='При увеличении ребра в 2 раза объём увеличивается в 8 раз.';end if;
 else raise exception 'Invalid stage';end case;
 why:=h||' Ответ: '||ans||'.';
 return jsonb_build_object('id',gen_random_uuid()::text,'question',q,'answer',ans,'hint',h,'example',ex,'explanation',why,'hint_step',0);
end;$$;
revoke all on function mathoria.power_question_v4(int) from public,anon,authenticated;

create or replace function public.mathoria_power_v4(p_token text,p_action text default 'status',p_stage int default null,p_answer text default null,p_question text default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$
declare a mathoria.accounts; r mathoria.power_progress; rr mathoria.power_review; s int; is_review boolean;
 h jsonb; pending jsonb; assisted boolean; last_fb jsonb; feedback jsonb; threshold int; correct boolean; passed boolean:=false; step int; misses int;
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
  h:=rr.history;pending:=rr.pending;assisted:=rr.assisted;last_fb:=rr.last_feedback;
 else h:=r.history;pending:=r.pending;assisted:=r.assisted;last_fb:=r.last_feedback;end if;
 threshold:=(array[7,7,8,8,8,9,9,9])[s];
 if p_action='answer' and p_question is not null and last_fb->>'question_id'=p_question then return last_fb;end if;
 if p_action='next' then
  if is_review and jsonb_array_length(h)=10 and (select count(*) from jsonb_array_elements(h) x where x='true'::jsonb)>=threshold then h:='[]';pending:=null;assisted:=false;end if;
  if pending is null then pending:=mathoria.power_question_v4(s);assisted:=false;end if;
 elsif p_action in ('hint','answer') then
  if pending is null or p_question is distinct from pending->>'id' then raise exception 'Stale question';end if;
  if p_action='hint' then
   step:=least(2,coalesce((pending->>'hint_step')::int,0)+1);
   pending:=pending||jsonb_build_object('hint_step',step);assisted:=true;
  else
   correct:=false;
   if trim(coalesce(p_answer,'')) ~ '^[+-]?[0-9]{1,15}$' then correct:=trim(p_answer)::numeric=(pending->>'answer')::numeric;end if;
   h:=h||jsonb_build_array(correct and not assisted);if jsonb_array_length(h)>10 then h:=h-0;end if;
   passed:=jsonb_array_length(h)=10 and (select count(*) from jsonb_array_elements(h) x where x='true'::jsonb)>=threshold;
   feedback:=jsonb_build_object('correct',correct,'answer',pending->>'answer','explanation',coalesce(pending->>'explanation',pending->>'hint'),'independent',correct and not assisted,'advanced',passed and not is_review);
   pending:=null;assisted:=false;
  end if;
 else raise exception 'Invalid action';end if;
 if p_action='answer' then
  last_fb:=jsonb_build_object('stage',case when passed and not is_review then r.stage+1 else r.stage end,'played_stage',s,'review',is_review,'history',h,'question',null,'assisted',false,'feedback',feedback,'passed',passed,'question_id',p_question);
 end if;
 if is_review then update mathoria.power_review set history=h,pending=mathoria_power_v4.pending,assisted=mathoria_power_v4.assisted,last_feedback=last_fb where account_id=a.id and stage=s;
 else
  if passed then r.stage:=r.stage+1;end if;
  update mathoria.power_progress set stage=r.stage,history=case when passed then '[]'::jsonb else h end,pending=mathoria_power_v4.pending,assisted=mathoria_power_v4.assisted,last_feedback=last_fb where account_id=a.id;
 end if;
 if p_action='answer' then return last_fb;end if;
 select count(*) into misses from jsonb_array_elements(h) with ordinality as x(val,idx) where idx>jsonb_array_length(h)-2 and val='false'::jsonb;
 return jsonb_build_object('stage',r.stage,'played_stage',s,'review',is_review,'history',h,'question',pending-'answer'-'hint'-'example'-'explanation','assisted',assisted,'hint_step',coalesce((pending->>'hint_step')::int,0),'hint',case when assisted then pending->>'hint' end,'example',case when coalesce((pending->>'hint_step')::int,0)>=2 then coalesce(pending->>'example','Применяй правило из подсказки по шагам.') end,'suggest_hint',misses=2,'passed',false);
end;$$;
revoke all on function public.mathoria_power_v4(text,text,int,text,text) from public,anon,authenticated;
grant execute on function public.mathoria_power_v4(text,text,int,text,text) to anon;
-- Retire the original generator: otherwise v0.03 can expose newly added explanation fields.
-- A small compatibility wrapper preserves the old UI during deployment and rollback.
create or replace function public.mathoria_power(p_token text,p_action text default 'next',p_answer text default null,p_question text default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$
declare st jsonb; result jsonb; receipt jsonb; current_stage int;
begin
 st:=public.mathoria_power_v4(p_token,'status',null,null,null);
 current_stage:=(st->>'stage')::int;
 if current_stage=9 then return st||jsonb_build_object('question',null,'feedback',null,'assisted',false);end if;
 if p_action='next' then
  return public.mathoria_power_v4(p_token,'next',current_stage,null,null);
 elsif p_action='hint' then
  result:=public.mathoria_power_v4(p_token,'hint',current_stage,null,p_question);
  return result||jsonb_build_object('feedback',jsonb_build_object('hint',result->>'hint'));
 elsif p_action='answer' then
  receipt:=public.mathoria_power_v4(p_token,'answer',current_stage,p_answer,p_question);
  current_stage:=(receipt->>'stage')::int;
  if current_stage=9 then return jsonb_build_object('stage',9,'history','[]'::jsonb,'question',null,'feedback',receipt->'feedback','assisted',false);end if;
  result:=public.mathoria_power_v4(p_token,'next',current_stage,null,null);
  return result||jsonb_build_object('feedback',receipt->'feedback');
 else raise exception 'Invalid action';end if;
end;$$;
revoke all on function public.mathoria_power(text,text,text,text) from public,anon,authenticated;
grant execute on function public.mathoria_power(text,text,text,text) to anon;
commit;
