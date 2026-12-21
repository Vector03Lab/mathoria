-- Mathoria 0.14. Additive staged adventures for powers and monomials.
-- Execute the entire file, including the transactional smoke test, in Supabase.
begin;
set local standard_conforming_strings=on;
create table if not exists mathoria.algebra14_progress(
 account_id uuid not null references mathoria.accounts(id),
 route text not null check(route in ('algebra-1-1','algebra-1-3')),
 stage int not null check(stage between 1 and 9),
 step int not null default 1 check(step between 1 and 4),
 primary key(account_id,route)
);
create table if not exists mathoria.algebra14_attempts(
 id uuid primary key default gen_random_uuid(),
 account_id uuid not null references mathoria.accounts(id),
 route text not null check(route in ('algebra-1-1','algebra-1-3')),
 stage int not null check(stage between 1 and 8),
 step int not null check(step between 1 and 4),
 review boolean not null,
 questions jsonb not null,
 answers jsonb not null default '[]',
 hint_step int not null default 0 check(hint_step between 0 and 2),
 started_at timestamptz not null default clock_timestamp(),
 finished_at timestamptz,
 passed boolean,
 check(jsonb_array_length(questions)=case when step=4 then 10 else 4 end),
 check(jsonb_array_length(answers)<=jsonb_array_length(questions))
);
create unique index if not exists algebra14_active_once on mathoria.algebra14_attempts(account_id,route,stage,step) where finished_at is null;
create index if not exists algebra14_lookup on mathoria.algebra14_attempts(account_id,route,stage,step,started_at desc);
-- Snapshot the old row before it is first touched by the new engine. Old review rows remain untouched.
create table if not exists mathoria.algebra14_legacy(
 account_id uuid not null references mathoria.accounts(id),
 route text not null check(route in ('algebra-1-1','algebra-1-3')),
 stage int not null check(stage between 1 and 9),
 snapshot jsonb not null,
 saved_at timestamptz not null default clock_timestamp(),
 primary key(account_id,route,stage)
);
alter table mathoria.algebra14_progress enable row level security;
alter table mathoria.algebra14_attempts enable row level security;
alter table mathoria.algebra14_legacy enable row level security;
revoke all on mathoria.algebra14_progress,mathoria.algebra14_attempts,mathoria.algebra14_legacy from public,anon,authenticated;

-- All formulas are generated privately. Numeric evaluation is deliberately bounded.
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
  when 1 then q:='Найди коэффициент стандартного вида.';f:=format('(%s)x^{%s}\cdot %sy',sgn*a,n,b);ans:=(sgn*a*b)::text;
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

create or replace function mathoria.algebra14_signature(q jsonb) returns text
language sql immutable set search_path=pg_catalog,mathoria as $sig$
 select concat(q->>'question','|',q->>'formula','|',case when coalesce(q->>'formula','')='' and jsonb_typeof(q->'options')='array'
  then (select string_agg(o->>'formula','|' order by o->>'formula') from jsonb_array_elements(q->'options') as t(o)) else '' end)
$sig$;

-- A short step practices its own skill. The final distributes 10 tasks over all 3 skills.
create or replace function mathoria.algebra14_batch(p_route text,p_stage int,p_step int,p_previous jsonb default '[]')
returns jsonb language plpgsql volatile set search_path=pg_catalog,mathoria as $batch$
declare outj jsonb:='[]';total int;j int;k int;v int;tries int;candidate jsonb;sig text;used text[]:='{}';prior text[];variants int[];phase int;
begin
 total:=case when p_step=4 then 10 else 4 end;
 phase:=floor(random()*3)::int;
 select array_agg(vv order by random()) into variants from generate_series(0,3) as v(vv);
 select coalesce(array_agg(mathoria.algebra14_signature(x)),array[]::text[]) into prior from jsonb_array_elements(coalesce(p_previous,'[]'::jsonb)) as t(x);
 for j in 1..total loop
  k:=case when p_step=4 then 1+((j-1+phase)%3) else p_step end;
  for tries in 1..150 loop
   v:=case when tries<=30 then variants[1+((j-1)%4)] else floor(random()*4)::int end;
   candidate:=mathoria.algebra14_question(p_route,p_stage,k,v);sig:=mathoria.algebra14_signature(candidate);
   if sig=any(used) then continue;end if;
   if tries<=30 and sig=any(prior) then continue;end if;
   if tries<=30 and candidate->>'format'='number' and outj->-1->>'format'='number' and candidate->>'answer'=outj->-1->>'answer' then continue;end if;
   exit;
  end loop;
  if sig=any(used) then raise exception 'Could not generate unique algebra batch';end if;
  used:=array_append(used,sig);outj:=outj||jsonb_build_array(candidate);
 end loop;
 return outj;
end;$batch$;

create or replace function mathoria.algebra14_view(p mathoria.algebra14_progress,r mathoria.algebra14_attempts,p_receipt jsonb default null) returns jsonb
language plpgsql stable set search_path=pg_catalog,mathoria as $view$
declare idx int:=jsonb_array_length(r.answers); q jsonb:=r.questions->idx; outj jsonb;
begin
 outj:=jsonb_build_object('stage',p.stage,'step',p.step,'played_stage',r.stage,'played_step',r.step,'id',r.id,'review',r.review,'total',jsonb_array_length(r.questions),
 'marks',(select coalesce(jsonb_agg(z->'mark' order by ord),'[]'::jsonb) from jsonb_array_elements(r.answers) with ordinality u(z,ord)),
 'finished',r.finished_at is not null,'passed',coalesce(r.passed,false),'hint_step',r.hint_step);
 if r.finished_at is null then outj:=outj||jsonb_build_object('question',q-'answer'-'hint'-'example'-'explanation','hint',case when r.hint_step>0 then q->>'hint' end,'example',case when r.hint_step>1 then q->>'example' end);end if;
 if p_receipt is not null then outj:=outj||jsonb_build_object('receipt',p_receipt);end if;
 return outj;
end;$view$;

create or replace function public.mathoria_algebra14(p_token text,p_route text,p_action text default 'status',p_stage int default null,p_step int default null,p_attempt uuid default null,p_question text default null,p_answer text default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $state$
declare a mathoria.accounts; p mathoria.algebra14_progress; r mathoria.algebra14_attempts; q jsonb; receipt jsonb; idx int; good boolean; is_review boolean; need int; done boolean; pass boolean;legacy_stage int;legacy jsonb;
begin
 a:=mathoria.actor(p_token,'student');
 if p_route is null or p_route not in ('algebra-1-1','algebra-1-3') then raise exception 'Unknown adventure';end if;
 -- All requests on the same student are serialized, including simultaneous devices.
 perform 1 from mathoria.accounts x where x.id=a.id and not x.archived for update;
 if not found then raise exception 'Account unavailable';end if;
 if p_route='algebra-1-1' then
  insert into mathoria.power_progress(account_id) values(a.id) on conflict do nothing;
  select x.stage,to_jsonb(x) into legacy_stage,legacy from mathoria.power_progress x where x.account_id=a.id for update;
 else
  insert into mathoria.monomial_progress(account_id) values(a.id) on conflict do nothing;
  select x.stage,to_jsonb(x) into legacy_stage,legacy from mathoria.monomial_progress x where x.account_id=a.id for update;
 end if;
 insert into mathoria.algebra14_legacy(account_id,route,stage,snapshot) values(a.id,p_route,legacy_stage,legacy) on conflict do nothing;
 insert into mathoria.algebra14_progress(account_id,route,stage) values(a.id,p_route,legacy_stage) on conflict do nothing;
 select * into p from mathoria.algebra14_progress x where x.account_id=a.id and x.route=p_route for update;
 if legacy_stage>p.stage then
  update mathoria.algebra14_progress x set stage=legacy_stage,step=1 where x.account_id=a.id and x.route=p_route returning * into p;
 end if;
 if p_action='status' then return jsonb_build_object('stage',p.stage,'step',p.step);end if;
 if p_action is null or p_action not in ('start','restart','hint','answer') or p_stage is null or p_stage not between 1 and 8 or p_step is null or p_step not between 1 and 4 then raise exception 'Invalid action';end if;
 if p_action in ('hint','answer','restart') then
  select * into r from mathoria.algebra14_attempts where id=p_attempt and account_id=a.id and route=p_route and stage=p_stage and step=p_step for update;
  if r.id is null then raise exception 'Attempt not found';end if;
  if p_action='answer' then
   select z into receipt from jsonb_array_elements(r.answers) z where z->>'id'=p_question;
   if receipt is not null then return mathoria.algebra14_view(p,r,receipt);end if;
  end if;
  if p_action<>'restart' then
   if r.finished_at is not null then return mathoria.algebra14_view(p,r);end if;
   idx:=jsonb_array_length(r.answers);q:=r.questions->idx;
   if q->>'id' is distinct from p_question then return mathoria.algebra14_view(p,r);end if;
   if p_action='hint' then
    update mathoria.algebra14_attempts set hint_step=least(hint_step+1,2) where id=r.id returning * into r;
    return mathoria.algebra14_view(p,r);
   end if;
   good:=mathoria.stat_correct(q,p_answer);
   receipt:=jsonb_build_object('id',q->>'id','correct',good,'independent',good and r.hint_step=0,'mark',case when not good then 'error' when r.hint_step>0 then 'hint' else 'ok' end,'answer',q->>'answer','explanation',q->>'explanation','question',q-'answer'-'hint'-'example'-'explanation');
   r.answers:=r.answers||jsonb_build_array(receipt);
   done:=jsonb_array_length(r.answers)=jsonb_array_length(r.questions);
   need:=case when r.step<4 then 3 else (array[7,7,8,8,8,9,9,10])[r.stage] end;
   pass:=done and (select count(*) from jsonb_array_elements(r.answers) z where z->>'mark'='ok')>=need;
   update mathoria.algebra14_attempts set answers=r.answers,hint_step=0,finished_at=case when done then clock_timestamp() end,passed=case when done then pass end where id=r.id returning * into r;
   if pass and not r.review and p.stage=r.stage and p.step=r.step then
    if p.step=4 then p.stage:=p.stage+1;p.step:=1;else p.step:=p.step+1;end if;
    update mathoria.algebra14_progress x set stage=p.stage,step=p.step where x.account_id=a.id and x.route=p_route;
    if r.step=4 then
     -- Preserve the full old record; maintain compatibility with main menu and earlier reports.
     update mathoria.algebra14_legacy x set snapshot=legacy where x.account_id=a.id and x.route=p_route and x.stage=legacy_stage;
     if p_route='algebra-1-1' then
      update mathoria.power_progress x set stage=p.stage,history='[]',details='[]',pending=null,assisted=false,last_feedback=null where x.account_id=a.id;
     else
      update mathoria.monomial_progress x set stage=p.stage,history='[]',details='[]',pending=null,assisted=false,last_feedback=null where x.account_id=a.id;
     end if;
    end if;
   end if;
   return mathoria.algebra14_view(p,r,receipt);
  end if;
  if r.finished_at is null then return mathoria.algebra14_view(p,r);end if;
 end if;
 -- No task or final can be started ahead of the current server-verified milestone.
 if p_stage>p.stage or (p_stage=p.stage and p_step>p.step) then raise exception 'Stage locked';end if;
 is_review:=p_stage<p.stage or (p_stage=p.stage and p_step<p.step);
 select * into r from mathoria.algebra14_attempts where account_id=a.id and route=p_route and stage=p_stage and step=p_step order by (finished_at is null) desc,started_at desc,id desc limit 1 for update;
 if r.id is not null and (r.finished_at is null or p_action='start' or r.id is distinct from p_attempt) then return mathoria.algebra14_view(p,r);end if;
 insert into mathoria.algebra14_attempts(account_id,route,stage,step,review,questions) values(a.id,p_route,p_stage,p_step,is_review,mathoria.algebra14_batch(p_route,p_stage,p_step,coalesce((select jsonb_agg(z.item) from (select questions from mathoria.algebra14_attempts where account_id=a.id and route=p_route and stage=p_stage order by started_at desc limit 6) prev cross join lateral jsonb_array_elements(prev.questions) z(item)),'[]'::jsonb))) returning * into r;
 return mathoria.algebra14_view(p,r);
end;$state$;


create or replace function public.mathoria_reflect(p_token text,p_route text,p_stage int,p_action text default 'status',p_values jsonb default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $reflect$
declare a mathoria.accounts; z mathoria.reflections; eligible boolean:=false; vals int[];
begin
 a:=mathoria.actor(p_token,'student');
 if p_route is null or p_route not in ('algebra-1-1','algebra-1-3','algebra-2-4') or p_stage is null or p_stage not between 1 and 8 or p_action is null or p_action not in ('status','save','skip') then raise exception 'Invalid reflection';end if;
 select * into z from mathoria.reflections where account_id=a.id and route=p_route and stage=p_stage;
 if found then return jsonb_build_object('eligible',true,'done',true,'skipped',z.skipped);end if;
 if p_route='algebra-2-4' then
  eligible:=exists(select 1 from mathoria.statistics_attempts r where r.account_id=a.id and r.stage=p_stage and r.step=4 and r.finished_at is not null);
 elsif p_route='algebra-1-1' then
  eligible:=exists(select 1 from mathoria.power_progress r where r.account_id=a.id and (r.stage>p_stage or ((r.last_feedback->>'played_stage')::int=p_stage and r.last_feedback->>'finished'='true')));
 else
  eligible:=exists(select 1 from mathoria.monomial_progress r where r.account_id=a.id and (r.stage>p_stage or ((r.last_feedback->>'played_stage')::int=p_stage and r.last_feedback->>'finished'='true')));
 end if;
 if p_route<>'algebra-2-4' then
  eligible:=eligible or exists(select 1 from mathoria.algebra14_attempts t where t.account_id=a.id and t.route=p_route and t.stage=p_stage and t.step=4 and t.finished_at is not null);
 end if;
 if not eligible or p_action='status' then return jsonb_build_object('eligible',eligible,'done',false);end if;
 if p_action='save' then
  if p_values is null or jsonb_typeof(p_values)<>'array' then raise exception 'Invalid answers';end if;
  if jsonb_array_length(p_values)<>3 or exists(select 1 from jsonb_array_elements(p_values) x where jsonb_typeof(x)<>'number' or x::text !~ '^[1-5]$') then raise exception 'Invalid answers';end if;
  vals:=array[(p_values->>0)::int,(p_values->>1)::int,(p_values->>2)::int];
 end if;
 insert into mathoria.reflections(account_id,school_id,class_id,route,stage,interest,understanding,motivation,skipped)
 values(a.id,a.school_id,a.class_id,p_route,p_stage,vals[1],vals[2],vals[3],p_action='skip') on conflict do nothing;
 select * into z from mathoria.reflections where account_id=a.id and route=p_route and stage=p_stage;
 return jsonb_build_object('eligible',true,'done',true,'skipped',z.skipped);
end;$reflect$;

-- The original teacher API names stay compatible; calculate stage/step from current progress.
create or replace function mathoria.algebra14_teacher(p_token text,p_route text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,mathoria as $teacher$
declare a mathoria.accounts;
begin
 a:=mathoria.actor(p_token,'teacher');
 return coalesce((select jsonb_agg(jsonb_build_object(
  'login',x.login,'class_name',c.name,'stage',old.stage,'step',coalesce(p.step,1),
  'attempts',coalesce(jsonb_array_length(latest.answers),jsonb_array_length(old.history),0),
  'independent',case when latest.answers is not null then (select count(*) from jsonb_array_elements(latest.answers) z where z->>'mark'='ok') else (select count(*) from jsonb_array_elements(old.history) z where z='true'::jsonb) end)
  order by c.name,x.login)
 from mathoria.accounts x
 join mathoria.classes c on c.id=x.class_id and c.school_id=x.school_id
 join mathoria.teacher_classes t on t.class_id=c.id and t.teacher_id=a.id and t.subject='algebra' and t.school_id=a.school_id
 left join mathoria.power_progress pw on pw.account_id=x.id and p_route='algebra-1-1'
 left join mathoria.monomial_progress mo on mo.account_id=x.id and p_route='algebra-1-3'
 cross join lateral (select coalesce(pw.stage,mo.stage,1) stage,coalesce(pw.history,mo.history,'[]'::jsonb) history) old
 left join mathoria.algebra14_progress p on p.account_id=x.id and p.route=p_route and p.stage=old.stage
 left join lateral (select r.answers from mathoria.algebra14_attempts r where r.account_id=x.id and r.route=p_route and r.stage=old.stage and not r.review order by r.started_at desc,r.id desc limit 1) latest on true
 where x.school_id=a.school_id and x.role='student' and not x.archived),'[]'::jsonb);
end;$teacher$;
create or replace function public.mathoria_teacher_powers(p_token text) returns jsonb
language sql security definer set search_path=pg_catalog,mathoria as $wrap$ select mathoria.algebra14_teacher(p_token,'algebra-1-1') $wrap$;
create or replace function public.mathoria_teacher_monomials(p_token text) returns jsonb
language sql security definer set search_path=pg_catalog,mathoria as $wrap$ select mathoria.algebra14_teacher(p_token,'algebra-1-3') $wrap$;

revoke all on function mathoria.algebra14_question(text,int,int,int),mathoria.algebra14_signature(jsonb),mathoria.algebra14_batch(text,int,int,jsonb),mathoria.algebra14_view(mathoria.algebra14_progress,mathoria.algebra14_attempts,jsonb),mathoria.algebra14_teacher(text,text) from public,anon,authenticated;
revoke all on function public.mathoria_algebra14(text,text,text,int,int,uuid,text,text),public.mathoria_teacher_powers(text),public.mathoria_teacher_monomials(text),public.mathoria_reflect(text,text,int,text,jsonb) from public,anon,authenticated;
grant execute on function public.mathoria_algebra14(text,text,text,int,int,uuid,text,text),public.mathoria_teacher_powers(text),public.mathoria_teacher_monomials(text),public.mathoria_reflect(text,text,int,text,jsonb) to anon;

-- The old public adventure RPCs would bypass the new step prerequisites.
-- Keep their definitions, rows and private question generators; revoke only student execution.
revoke all on function public.mathoria_power(text,text,text,text),public.mathoria_power_v4(text,text,int,text,text),public.mathoria_monomial_v4(text,text,int,text,text) from public,anon,authenticated;

-- Everything above and this smoke test belong to one transaction.
savepoint algebra14_smoke;
do $smoke$
declare sc text;sid uuid;cid uuid;aid uuid;bid uuid;tid uuid;tok text;btok text;ttok text;
 route_id text;v_stage int;v_step int;v_skill int;v_variant int;i int;j int;need int;attempt_id uuid;
 r jsonb;q jsonb;qs jsonb;last_q jsonb;receipt jsonb;teacher_rows jsonb;failed boolean;
begin
 -- Generate and validate all template variants and repeated complete batches.
 foreach route_id in array array['algebra-1-1','algebra-1-3'] loop
  for v_stage in 1..8 loop
   for v_skill in 1..3 loop
    for v_variant in 0..3 loop
     for j in 1..3 loop
      q:=mathoria.algebra14_question(route_id,v_stage,v_skill,v_variant);
      if not coalesce(mathoria.stat_correct(q,q->>'answer'),false) or mathoria.stat_correct(q,'n/a') then raise exception 'Invalid generated answer';end if;
      if q->>'format'='choice' and (jsonb_array_length(q->'options')<>3 or (select count(distinct o->>'formula') from jsonb_array_elements(q->'options') t(o))<>3) then raise exception 'Invalid choices';end if;
      if q->>'format'='number' and abs((q->>'answer')::int)>500 then raise exception 'Excessive computation';end if;
     end loop;
    end loop;
   end loop;
   for v_step in 1..4 loop
    for j in 1..2 loop
     qs:=mathoria.algebra14_batch(route_id,v_stage,v_step,coalesce(qs,'[]'));
     need:=case when v_step=4 then 10 else 4 end;
     if jsonb_array_length(qs)<>need or (select count(distinct mathoria.algebra14_signature(z)) from jsonb_array_elements(qs) t(z))<>need then raise exception 'Invalid batch';end if;
     if v_step=4 and (select count(distinct z->>'skill') from jsonb_array_elements(qs) t(z))<>3 then raise exception 'Unbalanced final';end if;
    end loop;
   end loop;
  end loop;
 end loop;

 select lpad(g::text,3,'0') into sc from generate_series(0,999) g where not exists(select 1 from mathoria.schools h where h.code=lpad(g::text,3,'0')) limit 1;
 insert into mathoria.schools(code,name) values(sc,'TEMP 014') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0001','synthetic') returning id into bid;
 insert into mathoria.accounts(school_id,role,login,password_hash) values(sid,'teacher','m'||sc||'z001','synthetic') returning id into tid;
 insert into mathoria.teacher_classes(teacher_id,school_id,class_id,subject) values(tid,sid,cid,'algebra');
 tok:=encode(extensions.gen_random_bytes(32),'hex');btok:=encode(extensions.gen_random_bytes(32),'hex');ttok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(btok,'sha256'),'hex'),bid,now()+interval '1 hour'),
 (encode(extensions.digest(ttok,'sha256'),'hex'),tid,now()+interval '1 hour');
 insert into mathoria.power_progress(account_id,stage,history,pending) values(aid,3,'[true,false]','{"id":"legacy"}');
 insert into mathoria.monomial_progress(account_id,stage) values(aid,8);
 foreach route_id in array array['algebra-1-1','algebra-1-3'] loop
  v_stage:=case when route_id='algebra-1-1' then 3 else 8 end;
  r:=public.mathoria_algebra14(tok,route_id,'status');
  if (r->>'stage')::int<>v_stage or r->>'step'<>'1' then raise exception 'Legacy rank was lost';end if;
  if not exists(select 1 from mathoria.algebra14_legacy l where l.account_id=aid and l.route=route_id and l.stage=v_stage) then raise exception 'Legacy snapshot missing';end if;
  if (public.mathoria_algebra14(btok,route_id,'status')->>'stage')<>'1' then raise exception 'Foreign rank changed';end if;
  failed:=false;begin perform public.mathoria_algebra14(tok,route_id,'start',v_stage,4);exception when raise_exception then failed:=true;end;
  if not failed then raise exception 'Final unlocked early';end if;
  for v_step in 1..4 loop
   r:=public.mathoria_algebra14(tok,route_id,'start',v_stage,v_step);
   attempt_id:=(r->>'id')::uuid;
   if (r->'question')?'answer' or (r->'question')?'hint' then raise exception 'Secret answer leaked';end if;
   if (public.mathoria_algebra14(tok,route_id,'start',v_stage,v_step)->>'id')::uuid<>attempt_id then raise exception 'Session resumed incorrectly';end if;
   failed:=false;begin perform public.mathoria_algebra14(btok,route_id,'answer',v_stage,v_step,attempt_id,r->'question'->>'id','1');exception when raise_exception then failed:=true;end;
   if not failed then raise exception 'Foreign answer accepted';end if;
   select x.questions into qs from mathoria.algebra14_attempts x where x.id=attempt_id;
   for i in 0..jsonb_array_length(qs)-1 loop
    q:=qs->i;
    if v_step=1 and i=0 then r:=public.mathoria_algebra14(tok,route_id,'hint',v_stage,v_step,attempt_id,q->>'id');end if;
    r:=public.mathoria_algebra14(tok,route_id,'answer',v_stage,v_step,attempt_id,q->>'id',case when v_step=4 and v_stage=8 and i=0 then 'n/a' else q->>'answer' end);
    if i=0 then
     receipt:=r->'receipt';
     r:=public.mathoria_algebra14(tok,route_id,'answer',v_stage,v_step,attempt_id,q->>'id','different');
     if r->'receipt'<>receipt or jsonb_array_length(r->'marks')<>1 then raise exception 'Duplicate answer changed score';end if;
     if v_step=1 and (receipt->>'mark')<>'hint' then raise exception 'Hint counted as independent';end if;
    end if;
   end loop;
   if v_step<4 then
    if r->>'passed'<>'true' or (r->>'step')::int<>v_step+1 or (r->>'stage')::int<>v_stage then raise exception 'Step not unlocked';end if;
    if (public.mathoria_reflect(tok,route_id,v_stage,'status')->>'eligible')<>'false' then raise exception 'Reflection before final';end if;
   elsif v_stage=8 then
    if r->>'passed'<>'false' or (r->>'stage')::int<>8 or (r->>'step')::int<>4 then raise exception 'Legend passed with 9/10';end if;
    if public.mathoria_reflect(tok,route_id,v_stage,'status')->>'eligible'<>'true' then raise exception 'Failed final reflection missing';end if;
    r:=public.mathoria_algebra14(tok,route_id,'restart',v_stage,v_step,attempt_id);
    attempt_id:=(r->>'id')::uuid;
    select x.questions into qs from mathoria.algebra14_attempts x where x.id=attempt_id;
    for i in 0..9 loop q:=qs->i;r:=public.mathoria_algebra14(tok,route_id,'answer',v_stage,4,attempt_id,q->>'id',q->>'answer');end loop;
   end if;
  end loop;
  if r->>'passed'<>'true' or (r->>'stage')::int<>v_stage+1 or r->>'step'<>'1' then raise exception 'League not unlocked';end if;
  if (public.mathoria_home(tok,route_id)->>'stage')::int<>v_stage+1 then raise exception 'Home rank out of sync';end if;
  r:=public.mathoria_reflect(tok,route_id,v_stage,'save','[5,4,5]');
  if r->>'done'<>'true' then raise exception 'Reflection not saved';end if;
  -- Replay a cleared league with mistakes: cannot revoke the achievement.
  r:=public.mathoria_algebra14(tok,route_id,'start',v_stage,4);
  r:=public.mathoria_algebra14(tok,route_id,'restart',v_stage,4,(r->>'id')::uuid);
  attempt_id:=(r->>'id')::uuid;
  select x.questions into qs from mathoria.algebra14_attempts x where x.id=attempt_id;
  for i in 0..9 loop q:=qs->i;r:=public.mathoria_algebra14(tok,route_id,'answer',v_stage,4,attempt_id,q->>'id','n/a');end loop;
  if r->>'passed'<>'false' or (r->>'stage')::int<>v_stage+1 then raise exception 'Review revoked rank';end if;
  teacher_rows:=mathoria.algebra14_teacher(ttok,route_id);
  if not exists(select 1 from jsonb_array_elements(teacher_rows) t(z) where z->>'login'='m'||sc||'z0000' and (z->>'stage')::int=v_stage+1) then raise exception 'Teacher progress missing';end if;
 end loop;
 if (select snapshot->'pending'->>'id' from mathoria.algebra14_legacy where account_id=aid and route='algebra-1-1' and stage=3) is distinct from 'legacy' then raise exception 'Old pending lost';end if;
end;$smoke$;
rollback to savepoint algebra14_smoke;
release savepoint algebra14_smoke;
commit;
select 'Mathoria v0.14 algebra adventures migration and smoke OK' as result;
