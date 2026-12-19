-- Mathoria v0.10 — additive home and pet, concise question prompts.
begin;
set local standard_conforming_strings=on;

create or replace function mathoria.power_question_v4(s int, v int) returns jsonb language plpgsql set search_path=pg_catalog,mathoria as $factory$
declare a int:=2+floor(random()*7)::int; n int:=2+floor(random()*8)::int; m int:=2+floor(random()*4)::int; q text; f text; ans text; h text;
begin
-- Ограничиваем вычислительную нагрузку, не меняя типы задач и ранги.
if s=2 then
 if v in (3,5,7) then a:=2+floor(random()*14)::int;
 elsif v in (4,6) then a:=2+floor(random()*9)::int;
 else m:=2+floor(random()*4)::int;
 a:=2+floor(random()*(case m when 2 then 14 when 3 then 9 when 4 then 4 else 2 end))::int;end if;
elsif s=3 and v=3 then n:=2+floor(random()*4)::int;m:=2+floor(random()*(7-n))::int;
elsif s=4 and v=3 then m:=2+floor(random()*3)::int;
elsif s=4 and v=7 then m:=2+floor(random()*2)::int;
elsif s=6 and v=1 then a:=2+floor(random()*(case m when 2 then 14 when 3 then 9 when 4 then 4 else 2 end))::int;
end if;
case s
when 1 then
 h:='Основание — число под степенью, показатель записан сверху справа.';
 case v
when 0 then q:='Назови показатель степени'; f:=format('%s^{%s}',a,n); ans:=(n)::numeric::bigint::text;
when 1 then q:='Назови основание степени'; f:=format('%s^{%s}',a,n); ans:=(a)::numeric::bigint::text;
when 2 then q:='Сколько одинаковых множителей в разложении степени?'; f:=format('%s^{%s}',a,n); ans:=(n)::numeric::bigint::text;
when 3 then q:='Найди пропущенный показатель степени'; f:=format('%s^{?} = %s^{%s}',a,a,n); ans:=(n)::numeric::bigint::text;
when 4 then q:='Назови основание степени'; f:=format('(-%s)^{%s}',a,n); ans:=(-a)::numeric::bigint::text;
when 5 then q:='Назови показатель степени'; f:=format('(-%s)^{%s}',a,m); ans:=(m)::numeric::bigint::text;
when 6 then q:='Сколько одинаковых множителей в разложении степени?'; f:=format('%s^{%s}',a,m); ans:=(m)::numeric::bigint::text;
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
 h:='При умножении степеней с одинаковым основанием складываются показатели, при делении — вычитаются.';
 case v
when 0 then q:='Найди пропущенный показатель степени'; f:=format('x^{%s} \cdot  x^{%s} = x^{?},\quad x\ne0',n,m); ans:=(n+m)::numeric::bigint::text;
when 1 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n+m,m); ans:=(n)::numeric::bigint::text;
when 2 then q:='Найди пропущенный показатель степени'; f:=format('x^{?} \cdot  x^{%s} = x^{%s},\quad x\ne0',m,n+m); ans:=(n)::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('2^{%s} \cdot  2^{%s}',n,m); ans:=(power((2)::numeric,n+m))::numeric::bigint::text;
when 4 then q:='Найди пропущенный показатель степени'; f:=format('x^{%s} \cdot  x^{?} = x^{%s},\quad x\ne0',n,n+m); ans:=(m)::numeric::bigint::text;
when 5 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s}}{x^{?}} = x^{%s},\quad x\ne0',n+m,n); ans:=(m)::numeric::bigint::text;
when 6 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{?}}{x^{%s}} = x^{%s},\quad x\ne0',m,n); ans:=(n+m)::numeric::bigint::text;
when 7 then q:='Найди пропущенный показатель степени'; f:=format('x^{%s} \cdot  x^{%s} \cdot  x^{2} = x^{?},\quad x\ne0',n,m); ans:=(n+m+2)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 4 then
 h:='При возведении степени в степень показатели перемножаются.';
 case v
when 0 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s})^{%s} = x^{?},\quad x\ne0',n,m); ans:=(n*m)::numeric::bigint::text;
when 1 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s})^{%s} = x^{?},\quad x\ne0',m,n); ans:=(n*m)::numeric::bigint::text;
when 2 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s})^{?} = x^{%s},\quad x\ne0',n,n*m); ans:=(m)::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('(2^{%s})^{2}',m); ans:=(power((2)::numeric,m*2))::numeric::bigint::text;
when 4 then q:='Найди пропущенный показатель степени'; f:=format('(x^{?})^{%s} = x^{%s},\quad x\ne0',m,n*m); ans:=(n)::numeric::bigint::text;
when 5 then q:='Найди пропущенный показатель степени'; f:=format('((x^{%s})^{2})^{%s} = x^{?},\quad x\ne0',n,m); ans:=(n*2*m)::numeric::bigint::text;
when 6 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s})^{3} = x^{?},\quad x\ne0',n); ans:=(n*3)::numeric::bigint::text;
when 7 then q:='Вычисли'; f:=format('(3^{2})^{%s}',m); ans:=(power((3)::numeric,2*m))::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 5 then
 h:='Возводи каждый множитель или числитель и знаменатель в степень.';
 case v
when 0 then q:='Найди пропущенный показатель степени'; f:=format('(xy)^{%s} = x^{%s} y^{?},\quad x,y\ne0',n,n); ans:=(n)::numeric::bigint::text;
when 1 then q:='Найди пропущенный показатель степени'; f:=format('(\frac{x}{y})^{%s} = \frac{x^{%s}}{y^{?}},\quad x,y\ne0',m,m); ans:=(m)::numeric::bigint::text;
when 2 then q:='Найди пропущенный коэффициент'; f:=format('(%sx)^{2} = ?x^{2},\quad x\ne0',a); ans:=(a*a)::numeric::bigint::text;
when 3 then q:='Вычисли'; f:=format('(\frac{%s}{2})^{2} \cdot  4',a*2); ans:=(a*a*4)::numeric::bigint::text;
when 4 then q:='Найди пропущенный коэффициент'; f:=format('(%sx)^{3} = ?x^{3},\quad x\ne0',a); ans:=(a*a*a)::numeric::bigint::text;
when 5 then q:='Найди пропущенный показатель степени'; f:=format('(xy)^{?} = x^{%s} y^{%s},\quad x,y\ne0',n,n); ans:=(n)::numeric::bigint::text;
when 6 then q:='Найди пропущенный показатель степени'; f:=format('(\frac{x}{y})^{?} = \frac{x^{%s}}{y^{%s}},\quad x,y\ne0',m,m); ans:=(m)::numeric::bigint::text;
when 7 then q:='Найди пропущенный коэффициент'; f:=format('(-%sx)^{2} = ?x^{2},\quad x\ne0',a); ans:=(a*a)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 6 then
 h:='Нулевая степень ненулевого числа равна единице; отрицательный показатель означает обратную степень.';
 case v
when 0 then q:='Вычисли'; f:=format('%s^{0}',a); ans:=(1)::numeric::bigint::text;
when 1 then q:='Найди пропущенный знаменатель'; f:=format('%s^{%s} = \frac{1}{?}',a,-m); ans:=(power((a)::numeric,m))::numeric::bigint::text;
when 2 then q:='Найди пропущенный показатель степени'; f:=format('x^{%s} \cdot  x^{%s} = x^{?},\quad x\ne0',-n,m); ans:=(m-n)::numeric::bigint::text;
when 3 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',m,n); ans:=(m-n)::numeric::bigint::text;
when 4 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',-n,-m); ans:=(m-n)::numeric::bigint::text;
when 5 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s})^{%s} = x^{?},\quad x\ne0',-n,m); ans:=(-n*m)::numeric::bigint::text;
when 6 then q:='Найди пропущенный показатель степени'; f:=format('x^{?} \cdot  x^{%s} = x^{%s},\quad x\ne0',-m,n); ans:=(n+m)::numeric::bigint::text;
when 7 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,n); ans:=(0)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 7 then
 h:='Применяй свойства степеней последовательно, учитывая коэффициент.';
 case v
when 0 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s} \cdot  x^{%s})^{2} = x^{?},\quad x\ne0',n,m); ans:=((n+m)*2)::numeric::bigint::text;
when 1 then q:='Найди пропущенный коэффициент'; f:=format('(%sx^{%s})^{2} = ?x^{%s},\quad x\ne0',a,n,n*2); ans:=(a*a)::numeric::bigint::text;
when 2 then q:='Найди пропущенный показатель степени'; f:=format('\frac{(x^{%s})^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,m,a); ans:=(n*m-a)::numeric::bigint::text;
when 3 then q:=format('Во сколько раз увеличится площадь квадрата, если сторону увеличить в %s раз?',a); f:=''; ans:=(a*a)::numeric::bigint::text;
when 4 then q:='Найди пропущенный показатель степени'; f:=format('(\frac{x^{%s}}{x^{%s}})^{2} = x^{?},\quad x\ne0',n,m); ans:=((n-m)*2)::numeric::bigint::text;
when 5 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s})^{%s} \cdot  x^{%s} = x^{?},\quad x\ne0',n,m,a); ans:=(n*m+a)::numeric::bigint::text;
when 6 then q:='Найди пропущенный коэффициент'; f:=format('(%sx^{%s})^{3} = ?x^{%s},\quad x\ne0',a,m,m*3); ans:=(a*a*a)::numeric::bigint::text;
when 7 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s}}{(x^{%s})^{2}} = x^{?},\quad x\ne0',n*m,n); ans:=(n*m-n*2)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
when 8 then
 h:='Разбери выражение по действиям и примени свойства степеней.';
 case v
when 0 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s} \cdot  x^{%s})^{%s} = x^{?},\quad x\ne0',-n,m,a); ans:=((m-n)*a)::numeric::bigint::text;
when 1 then q:='Найди пропущенный показатель степени'; f:=format('\frac{(x^{%s})^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,m,n*m+a); ans:=(-a)::numeric::bigint::text;
when 2 then q:='Найди пропущенный показатель степени'; f:=format('\frac{(x^{%s})^{%s}}{x^{%s}} = x^{?},\quad x\ne0',-n,m,-a); ans:=(-n*m+a)::numeric::bigint::text;
when 3 then q:=format('Во сколько раз увеличится объём куба, если ребро увеличить в %s раз?',a); f:=''; ans:=(a*a*a)::numeric::bigint::text;
when 4 then q:='Найди пропущенный показатель степени'; f:=format('(\frac{x^{%s}}{x^{%s}})^{2} = x^{?},\quad x\ne0',-n,m); ans:=((-n-m)*2)::numeric::bigint::text;
when 5 then q:='Найди пропущенный показатель степени'; f:=format('\frac{x^{%s} \cdot  x^{%s}}{x^{%s}} = x^{?},\quad x\ne0',n,-m,a); ans:=(n-m-a)::numeric::bigint::text;
when 6 then q:='Найди пропущенный показатель степени'; f:=format('(x^{?})^{%s} \cdot  x^{%s} = x^{%s},\quad x\ne0',m,a,n*m+a); ans:=(n)::numeric::bigint::text;
when 7 then q:='Найди пропущенный коэффициент'; f:=format('(-%sx^{%s})^{3} = ?x^{%s},\quad x\ne0',a,n,n*3); ans:=(-a*a*a)::numeric::bigint::text;
else raise exception 'Invalid template'; end case;
else raise exception 'Invalid stage'; end case;
return jsonb_build_object('id',gen_random_uuid()::text,'question',q,'formula',f,'kind',v,'answer',ans,'hint',h,'example',case s when 1 then 'Например: основание 7, показатель 3 в степени 7³.' when 2 then 'Например: 3³ = 27.' when 3 then 'Например: при умножении степеней с показателями 2 и 3 получаем показатель 5.' when 4 then 'Например: при возведении квадрата в куб получаем шестую степень.' when 5 then 'Например: квадрат произведения равен произведению квадратов.' when 6 then 'Например: отрицательный показатель −2 означает обратное число к квадрату.' else 'Сначала выполни действия внутри скобок, затем внешние.' end,'explanation',h,'hint_step',0);
end;$factory$;

create or replace function mathoria.monomial_question_v4(s int,v int) returns jsonb language plpgsql set search_path=pg_catalog,mathoria as $monomial_factory$
declare a int:=2+floor(random()*4)::int; b int:=2+floor(random()*3)::int; n int:=2+floor(random()*5)::int; m int:=2+floor(random()*4)::int; p int:=2+floor(random()*2)::int; q text; f text; ans text; h text; ex text; good text; bad1 text; bad2 text; opts text[]; pos int;
begin
if s=8 then a:=2+floor(random()*3)::int; b:=2+floor(random()*2)::int; end if;
case s
when 1 then
 q:='Укажи номер одночлена'; h:='Одночлен — число, переменная или произведение чисел и переменных с целыми неотрицательными показателями. Сумма и переменная в знаменателе не подходят.'; ex:='Например, 3xy² — одночлен, а x + 3 — нет.';
 case v
 when 0 then good:=format('%sx^{%s}',a,n); bad1:=format('x+%s',b); bad2:=format('\frac{1}{x^{%s}}',m);
 when 1 then good:=format('-%sy^{%s}',a,n); bad1:=format('y-%s',b); bad2:=format('y^{-%s}',m);
 when 2 then good:=format('%sx^{%s}y^{%s}',a,n,m); bad1:='x+y'; bad2:=format('\frac{%s}{y}',b);
 when 3 then good:=format('\frac{%s}{%s}x^{%s}',a,b,n); bad1:=format('x^{%s}+y',m); bad2:=format('x^{-1}y^{%s}',n);
 when 4 then good:=format('%s',a); bad1:=format('\frac{%s}{x}',b); bad2:=format('x^{%s}-1',m);
 when 5 then good:=format('x^{%s}y',n); bad1:=format('x^{%s}+y',m); bad2:=format('\frac{x}{y^{%s}}',n);
 when 6 then good:=format('-%sx^{%s}y',a,m); bad1:=format('x-y^{%s}',n); bad2:=format('x^{-%s}',m);
 when 7 then good:=format('%sx\cdot y^{%s}',b,n); bad1:=format('x^{%s}+%s',m,a); bad2:='\frac{1}{y}';
 else raise exception 'Invalid template'; end case;
 pos:=1+floor(random()*3)::int;
 opts:=case pos when 1 then array[good,bad1,bad2] when 2 then array[bad1,good,bad2] else array[bad1,bad2,good] end;
 f:=format('\begin{gathered}1.\quad %s\\2.\quad %s\\3.\quad %s\end{gathered}',opts[1],opts[2],opts[3]); ans:=pos::text;
 -- Options are presented as numbered expressions; the frontend accepts their number.
when 2 then
 h:='Коэффициент — числовой множитель со знаком; степень одночлена — сумма показателей переменных.'; ex:='У −5x²y³ коэффициент −5, степень 5.';
 case v
 when 0 then q:='Укажи коэффициент одночлена'; f:=format('%sx^{%s}y',a,n); ans:=(a)::text;
 when 1 then q:='Укажи коэффициент одночлена'; f:=format('-%sx y^{%s}',a,m); ans:=(-a)::text;
 when 2 then q:='Найди степень одночлена'; f:=format('%sx^{%s}y^{%s}',a,n,m); ans:=(n+m)::text;
 when 3 then q:='Найди степень одночлена'; f:=format('-%sx^{%s}',a,n); ans:=(n)::text;
 when 4 then q:='Укажи коэффициент одночлена'; f:=format('-x^{%s}y^{%s}',n,m); ans:=(-1)::text;
 when 5 then q:='Найди степень одночлена'; f:=format('%sx^{%s}yz^{%s}',a,n,m); ans:=(n+m+1)::text;
 when 6 then q:='Укажи коэффициент одночлена'; f:=format('x^{%s}y^{%s}',n,m); ans:=(1)::text;
 when 7 then q:='Найди степень одночлена'; f:=format('%s',b); ans:=(0)::text;
 else raise exception 'Invalid template'; end case;
when 3 then
 h:='Для стандартного вида перемножь числа и сложи показатели одинаковых переменных.'; ex:='Например, 2x · 3x² = 6x³.';
 case v
 when 0 then q:='Приведи к стандартному виду и укажи коэффициент'; f:=format('%sx\cdot %sy = ?xy',a,b); ans:=(a*b)::text;
 when 1 then q:='Укажи коэффициент после упрощения'; f:=format('-%sx^{%s}\cdot %sy = ?x^{%s}y',a,n,b,n); ans:=(-a*b)::text;
 when 2 then q:='Найди пропущенный показатель степени'; f:=format('x^{%s}yx^{%s}=x^{?}y',n,m); ans:=(n+m)::text;
 when 3 then q:='Найди пропущенный показатель степени'; f:=format('y^{%s}xy^{%s}=xy^{?}',m,n); ans:=(m+n)::text;
 when 4 then q:='Укажи степень после упрощения'; f:=format('%sx^{%s}yx^{%s}y',a,n,m); ans:=(n+m+2)::text;
 when 5 then q:='Найди пропущенный коэффициент'; f:=format('(-%s)x\cdot(-%s)y=?xy',a,b); ans:=(a*b)::text;
 when 6 then q:='Найди пропущенный показатель степени'; f:=format('%sx^{%s}x\cdot y^{%s}=%sx^{?}y^{%s}',a,n,m,a,m); ans:=(n+1)::text;
 when 7 then q:='Укажи степень после упрощения'; f:=format('x^{%s}y^{%s}xy',n,m); ans:=(n+m+2)::text;
 else raise exception 'Invalid template'; end case;
when 4 then
 h:='Умножь коэффициенты, а показатели одинаковых букв сложи.'; ex:='Например, (−2x²)(3x³) = −6x⁵.';
 case v
 when 0 then q:='Найди коэффициент произведения'; f:=format('(%sx^{%s})(%sx^{%s})',a,n,b,m); ans:=(a*b)::text;
 when 1 then q:='Найди показатель x в произведении'; f:=format('(-%sx^{%s})(%sx^{%s}y)',a,n,b,m); ans:=(n+m)::text;
 when 2 then q:='Найди коэффициент произведения'; f:=format('(-%sxy)(-%sx^{%s})',a,b,n); ans:=(a*b)::text;
 when 3 then q:='Найди степень произведения'; f:=format('(%sx^{%s}y)(%sy^{%s})',a,n,b,m); ans:=(n+m+1)::text;
 when 4 then q:='Найди коэффициент произведения'; f:=format('(-%sx^{%s})(%sy^{%s})',a,n,b,m); ans:=(-a*b)::text;
 when 5 then q:='Найди показатель y в произведении'; f:=format('(xy^{%s})(x^{%s}y)',n,m); ans:=(n+1)::text;
 when 6 then q:='Найди коэффициент произведения'; f:=format('(-x)(%sy^{%s})(%sx)',a,n,b); ans:=(-a*b)::text;
 when 7 then q:='Найди степень произведения'; f:=format('(x^{%s}y)(xy^{%s})(xy)',n,m); ans:=(n+m+4)::text;
 else raise exception 'Invalid template'; end case;
when 5 then
 h:='Возведи коэффициент в степень, а показатели букв умножь на внешний показатель.'; ex:='Например, (−2x³)² = 4x⁶.';
 case v
 when 0 then q:='Найди пропущенный коэффициент'; f:=format('(%sx^{%s})^{2}=?x^{%s}',a,n,2*n); ans:=(a*a)::text;
 when 1 then q:='Упрости выражение и укажи показатель x'; f:=format('(%sx^{%s}y)^{%s}',b,n,p); ans:=(n*p)::text;
 when 2 then q:='Упрости выражение и укажи коэффициент'; f:=format('(-%sx^{%s}y)^{3}',b,n); ans:=(-b*b*b)::text;
 when 3 then q:='Упрости выражение и укажи степень одночлена'; f:=format('(x^{%s}y^{%s})^{2}',n,m); ans:=(2*(n+m))::text;
 when 4 then q:='Упрости выражение и укажи коэффициент'; f:=format('(-%sxy^{%s})^{2}',b,m); ans:=(b*b)::text;
 when 5 then q:='Упрости выражение и укажи показатель y'; f:=format('(%sxy^{%s})^{%s}',a,m,p); ans:=(m*p)::text;
 when 6 then q:='Упрости выражение и укажи степень одночлена'; f:=format('(-x^{%s}yz^{%s})^{%s}',n,m,p); ans:=((n+m+1)*p)::text;
 when 7 then q:='Упрости выражение и укажи коэффициент'; f:=format('(%sxy)^{3}',a); ans:=(a*a*a)::text;
 else raise exception 'Invalid template'; end case;
when 6 then
 h:='Применяй свойства одночленов в обратном порядке: коэффициенты дели, а неизвестные показатели находи из суммы или произведения.'; ex:='Например, (?x²)(3x) = 12x³, поэтому коэффициент равен 4.';
 case v
 when 0 then q:='Найди пропущенный коэффициент'; f:=format('(?x^{%s})(%sx)=%sx^{%s}',n,b,a*b,n+1); ans:=(a)::text;
 when 1 then q:='Найди пропущенный коэффициент'; f:=format('(?xy)(%sy^{%s})=-%sxy^{%s}',b,m,a*b,m+1); ans:=(-a)::text;
 when 2 then q:='Найди пропущенный показатель степени'; f:=format('(x^{?}y)(x^{%s})=x^{%s}y',m,n+m); ans:=(n)::text;
 when 3 then q:='Найди пропущенный показатель степени'; f:=format('(xy^{?})^{%s}=x^{%s}y^{%s}',p,p,m*p); ans:=(m)::text;
 when 4 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s}y)^{?}=x^{%s}y^{%s}',n,n*p,p); ans:=(p)::text;
 when 5 then q:='Найди пропущенный коэффициент'; f:=format('(-%sx^{%s})(?y)=%sx^{%s}y',a,n,a*b,n); ans:=(-b)::text;
 when 6 then q:='Найди пропущенный показатель степени'; f:=format('(x^{%s}y^{?})(xy^{%s})=x^{%s}y^{%s}',n,m,n+1,n+m); ans:=(n)::text;
 when 7 then q:='Найди пропущенный коэффициент'; f:=format('(?xy)(-%sx^{%s})=-%sx^{%s}y',b,m,a*b,m+1); ans:=(a)::text;
 else raise exception 'Invalid template'; end case;
when 7 then
 h:='Сначала преобразуй степени и произведения внутри скобок, затем собери коэффициент и показатели.'; ex:='Например, (2x²)² · 3x = 12x⁵.';
 case v
 when 0 then q:='Упрости выражение и укажи коэффициент'; f:=format('(%sx^{%s})^{2}\cdot(-%sy)',a,n,b); ans:=(-a*a*b)::text;
 when 1 then q:='Упрости выражение и укажи показатель x'; f:=format('(x^{%s}y)^{%s}\cdot x^{%s}',n,p,m); ans:=(n*p+m)::text;
 when 2 then q:='Упрости выражение и укажи степень одночлена'; f:=format('(x^{%s}y^{%s})^{2}\cdot xy',n,m); ans:=(2*(n+m)+2)::text;
 when 3 then q:='Упрости выражение и укажи коэффициент'; f:=format('(-%sx)^{3}\cdot(-%sy)',b,a); ans:=(b*b*b*a)::text;
 when 4 then q:='Упрости выражение и укажи показатель y'; f:=format('(xy^{%s}\cdot y^{%s})^{%s}',n,m,p); ans:=((n+m)*p)::text;
 when 5 then q:='Упрости выражение и укажи степень одночлена'; f:=format('(x^{%s}y\cdot xy^{%s})^{2}',n,m); ans:=(2*(n+m+2))::text;
 when 6 then q:='Упрости выражение и укажи коэффициент'; f:=format('(-%sx\cdot %sy)^{2}',a,b); ans:=(a*a*b*b)::text;
 when 7 then q:='Упрости выражение и укажи показатель x'; f:=format('(x^{%s})^{2}\cdot(x^{%s}y)^{%s}',n,m,p); ans:=(2*n+m*p)::text;
 else raise exception 'Invalid template'; end case;
when 8 then
 h:='Разбери выражение по действиям. Для степени перемножай показатели, для произведения складывай. Учитывай знак коэффициента.'; ex:='Например, (−2x²)² · (−3x) = −12x⁵.';
 case v
 when 0 then q:='Упрости выражение и укажи показатель x'; f:=format('(x^{%s}y)^{2}(x^{%s}y^{%s})^{%s}',n,m,n,p); ans:=(2*n+m*p)::text;
 when 1 then q:='Упрости выражение и укажи коэффициент'; f:=format('(-%sx)^{3}(%sy)^{2}',b,a); ans:=(-b*b*b*a*a)::text;
 when 2 then q:='Упрости выражение и укажи степень одночлена'; f:=format('(x^{%s}y^{%s})^{%s}(xy)^{2}',n,m,p); ans:=(p*(n+m)+4)::text;
 when 3 then q:='Найди пропущенный показатель степени'; f:=format('(x^{?}y)^{%s}x^{%s}=x^{%s}y^{%s}',p,m,n*p+m,p); ans:=(n)::text;
 when 4 then q:='Найди пропущенный коэффициент'; f:=format('(?xy)(-%sx^{%s})^{2}=-%sx^{%s}y',b,n,a*b*b,2*n+1); ans:=(-a)::text;
 when 5 then q:='Упрости выражение и укажи показатель y'; f:=format('((xy^{%s})^{2}y^{%s})^{%s}',n,m,p); ans:=((2*n+m)*p)::text;
 when 6 then q:='Упрости выражение и укажи степень одночлена'; f:=format('(x^{%s}y\cdot x y^{%s})^{%s}z^{2}',n,m,p); ans:=((n+m+2)*p+2)::text;
 when 7 then q:='Упрости выражение и укажи коэффициент'; f:=format('(-%sx^{%s})^{2}(-%sy)^{3}',a,n,b); ans:=(-a*a*b*b*b)::text;
 else raise exception 'Invalid template'; end case;
else raise exception 'Invalid stage'; end case;
return jsonb_build_object('id',gen_random_uuid()::text,'question',q,'formula',f,'kind',v,'answer',ans,'hint',h,'example',ex,'explanation',h,'hint_step',0);
end;$monomial_factory$;

create or replace function mathoria.study_question(t int, k int) returns jsonb language plpgsql set search_path=pg_catalog,mathoria as $question$
declare a int:=2+floor(random()*8)::int; b int:=2+floor(random()*6)::int; n int:=2+floor(random()*4)::int; q text; f text; h text; z int; item jsonb; d int;
begin
 if t=1 then
  -- Five strands used across a diagnostic or assessment, distinct variants.
  item:=mathoria.power_question_v4((array[2,3,4,5,6,7,8,1])[1+k%8],floor(random()*8)::int);
  return item||jsonb_build_object('topic',t);
 elsif t=2 then
  h:='Стандартный вид числа: коэффициент от 1 до 10 (не включая 10), умноженный на степень десяти.';
  case k%5
   when 0 then q:='Найди показатель в стандартном виде'; f:=format('%s=%s\cdot10^{?}',a*power(10::numeric,n)::int,a);z:=n;
   when 1 then q:='Найди пропущенный коэффициент';f:=format('%s=?\cdot10^{%s}',a*power(10::numeric,n)::int,n);z:=a;
   when 2 then q:='Найди пропущенный показатель степени'; f:=format('\frac{%s}{%s}=%s\cdot10^{?}',a,power(10::numeric,n)::int,a);z:=-n;
   when 3 then q:='Найди пропущенный коэффициент'; f:=format('%s\cdot10^{%s}=?\cdot10^{%s}',a*10,n,n+1);z:=a;
   when 4 then q:='Найди пропущенный показатель степени';f:=format('%s\cdot10^{%s}=%s\cdot10^{?}',a*10,n,a);z:=n+1;
  end case;
 elsif t=3 then
  h:='При умножении одночленов перемножают коэффициенты и складывают показатели одинаковых переменных.';
  case k%5
   when 0 then q:='Найди степень одночлена';f:=format('%sx^{%s}y^{%s}',a,n,b);z:=n+b;h:='Степень одночлена равна сумме показателей его переменных.';
   when 1 then q:='Найди коэффициент произведения';f:=format('%sx^{%s}\cdot %sx^{2}=?x^{%s}',a,n,b,n+2);z:=a*b;
   when 2 then q:='Найди пропущенный показатель степени';f:=format('%sx^{%s}\cdot %sx^{%s}=%sx^{?}',a,n,b,b,a*b);z:=n+b;
   when 3 then q:='Найди пропущенный коэффициент';f:=format('(-%sx^{%s})^{2}=?x^{%s}',a,n,2*n);z:=a*a;
   when 4 then q:=format('Найди значение одночлена при x = %s',b);f:=format('%sx^2',a);z:=a*b*b;h:='Подставь значение переменной и выполни действия по порядку.';
  end case;
 elsif t=4 then
  h:='Приведи подобные слагаемые: складывай или вычитай коэффициенты при одинаковой буквенной части.';
  case k%5
   when 0 then q:='Упрости выражение и укажи коэффициент при x';f:=format('%sx+%sx-%s=?x-%s',a,b,n,n);z:=a+b;
   when 1 then q:='Упрости выражение и укажи коэффициент при x²';f:=format('%sx^2+%sx-%sx^2=?x^2+%sx',a,b,n,b);z:=a-n;
   when 2 then q:='Упрости выражение и укажи свободный член';f:=format('(%sx+%s)-(%sx+%s)',a,n,b,a);z:=n-a;h:='Минус перед скобками меняет знаки всех слагаемых.';
   when 3 then q:='Упрости выражение и укажи коэффициент при x';f:=format('%s(x+%s)+%sx',a,n,b);z:=a+b;h:='Раскрой скобки, затем приведи подобные слагаемые.';
   when 4 then q:='Упрости выражение и укажи коэффициент при x';f:=format('(x+%s)(x+%s)',a,b);z:=a+b;h:='Умножь каждое слагаемое первой скобки на каждое слагаемое второй.';
  end case;
 elsif t=5 then
  h:='Вынеси общий множитель за скобки или раскрой скобки для проверки.';
  case k%5
   when 0 then q:='Найди пропущенный коэффициент';f:=format('%sx+%s=%s(?x+%s)',a*b,a*n,a,n);z:=b;
   when 1 then q:='Найди пропущенное число';f:=format('x^2+%sx=x(x+?)',a);z:=a;
   when 2 then q:='Найди пропущенный показатель';f:=format('%sx^{%s}+%sx^{%s}=%sx^{?}(x^{%s}+1)',a,n+2,a,n,a,2);z:=n;
   when 3 then q:='Найди общий числовой множитель';f:=format('%sx+%sy=?(%sx+%sy)',a*b,a*n,b,n);z:=a;
   when 4 then q:='Найди пропущенное число';f:=format('%sx+%sy+%s=%s(x+y+?)',a,a,a*b,a);z:=b;
  end case;
 else raise exception 'Unsupported topic';end if;
 return jsonb_build_object('id',gen_random_uuid(),'topic',t,'question',q,'formula',f,'answer',z::text,'explanation',h,'kind',k%5);
end;$question$;

create or replace function mathoria.walk_question(p_topic int,p_slot int) returns jsonb language plpgsql set search_path=pg_catalog,mathoria as $walkq$
declare a int:=2+floor(random()*6)::int; b int:=2+floor(random()*5)::int; n int:=2+floor(random()*4)::int; q text; f text; z int; h text;
begin
 if p_topic not between 1 and 5 or p_slot not between 0 and 4 then raise exception 'Invalid walk slot';end if;
 if p_topic=1 then
  return mathoria.power_question_v4((array[1,2,3,5,8])[p_slot+1],floor(random()*8)::int)||jsonb_build_object('topic',p_topic);
 end if;
 if p_slot<4 then
  -- Each topic uses four distinct basic/intermediate templates.
  return mathoria.study_question(p_topic,case when p_topic=5 then (array[0,1,2,4])[p_slot+1] else p_slot end);
 end if;
 case p_topic
  when 2 then q:='Найди показатель в стандартном виде';
   -- Use a product whose coefficient is exactly 12,14,16 or 18; then normalize.
   a:=6+floor(random()*4)::int;
   f:=format('(%s\cdot10^{%s})\cdot(2\cdot10^{%s})=%s\cdot10^{?}',a,n,b,replace((a*2/10.0)::numeric(3,1)::text,'.','{,}'));z:=n+b+1;h:='Перемножь коэффициенты, сложи показатели, затем приведи коэффициент к стандартному виду.';
  when 3 then q:='Найди коэффициент после упрощения';f:=format('(-%sx^{%s})^2\cdot %sx=?x^{%s}',a,n,b,2*n+1);z:=a*a*b;h:='Сначала возведи одночлен в квадрат, затем умножь одночлены.';
  when 4 then q:='Упрости выражение и укажи коэффициент при x';f:=format('(x+%s)(x-%s)+%sx',a,b,n);z:=a-b+n;h:='Раскрой скобки и приведи подобные слагаемые.';
  when 5 then q:='Найди пропущенный коэффициент';f:=format('%sx^{%s}-%sx^{%s}=%sx^{%s}(?x-%s)',a*b,n+1,a*b*n,n,a,n,b*n);z:=b;h:='Вынеси указанный общий множитель, разделив на него каждый член.';
 end case;
 return jsonb_build_object('id',gen_random_uuid(),'topic',p_topic,'question',q,'formula',f,'answer',z::text,'explanation',h,'kind',p_slot);
end;$walkq$;

create or replace function mathoria.stat_question(s int,k int,v int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $statq$
declare
 x int:=1+floor(random()*6)::int; a int; b int; c int; d int;
 xs int[]; fs int[]; data int[]; ordered int[]; n int; i int; j int; t int; m int; p int; extra int; delta int;
 context text; question text; hint text; example text; answer text; explanation text;
 fmt text:='number'; opts text[]; good text; shuffled text[]; choicejson jsonb;
 stimulus jsonb:='{}'; genre int:=floor(random()*6)::int; whole int; sample int;
 head text; alltext text; sampletext text; one text; bias text; neutral text;
 contexts text[]:=array['Книг за месяц','Решённых задач','Посещений библиотеки','Собранных моделей','Поездок за неделю','Голов за игру','Сделанных рисунков','Прочитанных глав'];
begin
 if s is null or s not between 1 and 7 or k is null or k not between 1 and 3 or v is null or v not between 0 and 5 then raise exception 'Invalid statistics template';end if;
 -- Four consecutive variants for tables and graphs. Denominators divide 100 exactly.
 n:=(array[10,20,25])[1+floor(random()*3)::int];
 a:=1+floor(random()*(n/3))::int;
 b:=1+floor(random()*((n-a)/2))::int;
 c:=1+floor(random()*(n-a-b-1))::int;
 d:=n-a-b-c;
 xs:=array[x,x+1,x+2,x+3];fs:=array[a,b,c,d];
 -- Raw samples: variable length and number of distinct values.
 if (s=1 and k in (2,3)) or (s=2 and k=1) or (s=4 and k=1) then
  m:=case when s=4 then 4 else 2+floor(random()*4)::int end;
  n:=m+3+floor(random()*6)::int;
  select array_agg(x+g order by g) into xs from generate_series(0,m-1) g;
  select array_agg(1 order by g) into fs from generate_series(1,m) g;
  for p in 1..(n-m) loop i:=1+floor(random()*m)::int;fs[i]:=fs[i]+1;end loop;
 end if;
 m:=cardinality(xs);i:=1+floor(random()*m)::int;j:=1+(i+floor(random()*(m-1))::int)%m;t:=fs[i];
 -- j differs from i. Both raw samples and table rows use exactly the same frequencies.
 select array_agg(xs[u] order by random()) into data from generate_series(1,m) u cross join lateral generate_series(1,fs[u]) rep;
 select array_agg(z order by z) into ordered from unnest(data) z;
 context:=contexts[1+floor(random()*cardinality(contexts))::int];extra:=1+floor(random()*4)::int;delta:=1+floor(random()*3)::int;
 case s
 when 1 then
  case k
  when 1 then
   whole:=60+10*floor(random()*25)::int;sample:=8+floor(random()*25)::int;
   case genre
   when 0 then head:=format('В школе %s учеников. Для опроса случайно выбрали %s.',whole,sample);alltext:=format('Все %s учеников школы',whole);sampletext:=format('%s выбранных учеников',sample);one:='Один ученик';bias:='Только отличники';neutral:='Случайно выбрать номера учеников из полного списка';
   when 1 then head:=format('На складе %s деталей. Для проверки случайно взяли %s.',whole,sample);alltext:=format('Все %s деталей склада',whole);sampletext:=format('%s проверяемых деталей',sample);one:='Одна деталь';bias:='Только детали с верхней полки';neutral:='Случайно выбрать номера деталей из полного списка';
   when 2 then head:=format('В библиотеке %s книг. Для исследования случайно выбрали %s.',whole,sample);alltext:=format('Все %s книг библиотеки',whole);sampletext:=format('%s выбранных книг',sample);one:='Одна книга';bias:='Только самые новые книги';neutral:='Случайно выбрать номера книг из каталога';
   when 3 then head:=format('В парке %s деревьев. Измерили высоту %s случайно выбранных деревьев.',whole,sample);alltext:=format('Все %s деревьев парка',whole);sampletext:=format('%s измеренных деревьев',sample);one:='Одно дерево';bias:='Только деревья у входа';neutral:='Случайно выбрать деревья из полного списка';
   when 4 then head:=format('В клубе %s участников. Случайно опросили %s из них.',whole,sample);alltext:=format('Все %s участников клуба',whole);sampletext:=format('%s опрошенных участников',sample);one:='Один участник';bias:='Только знакомые участники';neutral:='Случайно выбрать номера участников из полного списка';
   else head:=format('В партии %s яблок. Случайно выбрали %s для измерения массы.',whole,sample);alltext:=format('Все %s яблок партии',whole);sampletext:=format('%s выбранных яблок',sample);one:='Одно яблоко';bias:='Только самые крупные яблоки';neutral:='Случайно выбрать яблоки из всей партии';end case;
   case v
   when 0 then question:=head||' Что является генеральной совокупностью?';good:=alltext;opts:=array[good,sampletext,one,'Только результаты измерений или опроса'];hint:='Генеральная совокупность — все объекты исследования.';
   when 1 then question:=head||' Что является выборкой?';good:=sampletext;opts:=array[good,alltext,one,'Номер исследования'];hint:='Выборка — часть объектов генеральной совокупности.';
   when 2 then question:=head||' Каков объём выборки?';answer:=sample::text;hint:='Объём выборки — количество отобранных объектов.';
   when 3 then question:=head||' Какой способ отбора является случайным?';good:=neutral;opts:=array[good,bias,'Взять первый доступный объект','Выбирать только объекты с желаемым результатом'];hint:='При случайном отборе у всех объектов есть шанс попасть в выборку.';
   when 4 then question:=head||' Сколько объектов не попало в выборку?';answer:=(whole-sample)::text;hint:='Из общего количества объектов вычти объём выборки.';
   else question:=head||' Каков объём генеральной совокупности?';answer:=whole::text;hint:='Посчитай все объекты исследования, а не только выбранные.';end case;
  when 2 then stimulus:=jsonb_build_object('data',data);question:='Составь вариационный ряд по неубыванию, сохраняя повторения.';fmt:='sequence';answer:=array_to_string(ordered,' ');hint:='Расположи числа от меньшего к большему; повторения сохраняй.';
  when 3 then
   stimulus:=jsonb_build_object('data',data);
   case v
   when 0 then question:='Сколько наблюдений в выборке?';answer:=n::text;hint:='Посчитай все наблюдения, включая повторения.';
   when 1 then question:='Сколько различных вариант в выборке?';answer:=m::text;hint:='Считай каждое различное значение один раз.';
   when 2 then p:=2+floor(random()*(n-2))::int;question:=format('Какое число будет на %s-й позиции вариационного ряда?',p);answer:=ordered[p]::text;hint:='Упорядочь числа и найди указанную позицию.';
   when 3 then question:='Какое число будет первым в вариационном ряду?';answer:=ordered[1]::text;hint:='Первое число — наименьшее.';
   when 4 then question:='Какое число будет последним в вариационном ряду?';answer:=ordered[n]::text;hint:='Последнее число — наибольшее.';
   else question:='На сколько последнее число вариационного ряда больше первого?';answer:=(ordered[n]-ordered[1])::text;hint:='Вычти минимальное значение из максимального.';end case;
  end case;
 when 2 then
  case k
  when 1 then stimulus:=jsonb_build_object('data',data);
   case v%3 when 0 then question:=format('Найди абсолютную частоту варианты %s.',xs[i]);answer:=t::text;hint:='Посчитай повторения указанной варианты.';
   when 1 then question:=format('Сколько наблюдений не равны %s?',xs[i]);answer:=(n-t)::text;hint:='Посчитай все числа, отличные от указанного.';
   else question:=format('Сколько раз встречаются %s и %s вместе?',xs[i],xs[j]);answer:=(t+fs[j])::text;hint:='Сложи количества повторений двух указанных чисел.';end case;
  when 2 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
   case v%3 when 0 then question:='Найди объём выборки по таблице.';answer:=n::text;hint:='Сложи частоты всех вариант.';
   when 1 then question:=format('Сколько наблюдений соответствуют вариантам %s и %s вместе?',xs[i],xs[j]);answer:=(t+fs[j])::text;hint:='Сложи две указанные частоты.';
   else question:=format('Сколько наблюдений не равны %s?',xs[i]);answer:=(n-t)::text;hint:='Вычти частоту указанной варианты из общего объёма.';end case;
  when 3 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb)));question:=format('Всего %s наблюдений. Найди пропущенную частоту варианты %s.',n,xs[i]);answer:=t::text;hint:='Из объёма выборки вычти сумму известных частот.';
  end case;
 when 3 then
  stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
  if k=1 then
   p:=case when v%2=0 then t else t+fs[j] end;
   question:=case when v%2=0 then format('Выбери дробь, равную относительной частоте варианты %s.',xs[i]) else format('Выбери дробь для суммарной относительной частоты вариант %s и %s.',xs[i],xs[j]) end;
   good:=format('%s/%s',p,n);opts:=array[good,format('%s/%s',p+1,n),format('%s/%s',p-1,n),format('%s/%s',p,n+5)];
   hint:='Раздели нужную абсолютную частоту (или сумму частот) на объём выборки.';
  elsif k=2 then
   p:=case when v<3 then t else n-t end;
   question:=case when v%3=0 then format('Запиши долю наблюдений %s %s десятичной дробью.',case when v<3 then 'со значением' else 'не равных' end,xs[i]) else format('Сколько процентов наблюдений %s %s? Введи число без знака %%.',case when v<3 then 'со значением' else 'не равных' end,xs[i]) end;
   answer:=case when v%3=0 then trim_scale(p::numeric/n)::text else (p*100/n)::text end;hint:='Доля равна нужной частоте, делённой на объём; для процентов умножь её на 100.';
  else
   case v%3 when 0 then question:=format('Сколько процентов составляют варианты %s и %s вместе?',xs[i],xs[j]);answer:=((t+fs[j])*100/n)::text;hint:='Сложи частоты, раздели на объём, умножь на 100.';
   when 1 then stimulus:='{}';question:=format('Относительная частота равна %s%%, всего %s наблюдений. Найди абсолютную частоту.',t*100/n,n);answer:=t::text;hint:='Умножь объём на долю, записанную дробью.';
   else question:=format('Сколько процентов наблюдений не равны %s?',xs[i]);answer:=((n-t)*100/n)::text;hint:='Вычти процент указанной варианты из 100%.';end case;
  end if;
 when 4 then
  if k=1 then stimulus:=jsonb_build_object('data',data,'table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb)));question:=format('Заполни пропуск в таблице частот: %s.',context);answer:=t::text;hint:='Посчитай указанное значение в исходных данных.';
  elsif k=2 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));p:=2+floor(random()*2)::int;
   case v%3 when 0 then question:=format('По таблице «%s» найди число наблюдений не меньше %s.',context,xs[p]);select sum(fs[g]) into delta from generate_series(p,4) g;
   when 1 then question:=format('По таблице «%s» найди число наблюдений меньше %s.',context,xs[p]);select sum(fs[g]) into delta from generate_series(1,p-1) g;
   else question:=format('По таблице «%s» найди число наблюдений больше %s.',context,xs[p]);select sum(fs[g]) into delta from generate_series(p+1,4) g;end case;
   answer:=delta::text;hint:='Сложи частоты только тех вариант, которые подходят под условие.';
  else stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
   if v%2=0 then question:=format('Добавили %s наблюдений со значением %s. Какой станет его частота?',extra,xs[i]);answer:=(t+extra)::text;hint:='Прибавь число новых наблюдений к исходной частоте.';
   else extra:=1+floor(random()*t)::int;question:=format('Удалили %s наблюдений со значением %s. Какой станет его частота?',extra,xs[i]);answer:=(t-extra)::text;hint:='Вычти число удалённых наблюдений из исходной частоты.';end if;
  end if;
 when 5 then
  case k
  when 1 then
   delta:=case when v%2=0 then extra else -least(extra,t) end;
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],to_jsonb(t+delta))));
   question:=case when v%3=0 then format('Всего %s наблюдений. На сколько сумма частот отличается от этого числа?',n) when delta>0 then format('По условию %s наблюдений. На сколько сумма частот больше объёма?',n) else format('По условию %s наблюдений. На сколько сумма частот меньше объёма?',n) end;
   answer:=abs(delta)::text;hint:='Сложи частоты и сравни сумму с объёмом.';
  when 2 then
   if v%2=0 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb),'r',to_jsonb(array[a*100/n,b*100/n,c*100/n,d*100/n])));question:=format('Всего %s наблюдений. Заполни пропущенную абсолютную частоту.',n);answer:=t::text;hint:='Умножь объём на долю.';
   else stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs,'r',jsonb_set(to_jsonb(array[a*100/n,b*100/n,c*100/n,d*100/n]),array[(i-1)::text],'null'::jsonb)));question:='Заполни пропущенную относительную частоту в процентах.';answer:=(t*100/n)::text;hint:='Вычти сумму известных процентов из 100%.';end if;
  when 3 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs,'r',jsonb_set(to_jsonb(array[a*100/n,b*100/n,c*100/n,d*100/n]),array[(i-1)::text],to_jsonb(t*100/n+extra))));
   question:='Для какой варианты неверно указан процент?';answer:=xs[i]::text;hint:=format('Для каждой варианты проверь частоту, делённую на %s и умноженную на 100.',n);
  end case;
 when 6 then
  if k=1 then
   stimulus:=jsonb_build_object('graph',jsonb_build_object('x',xs,'f',fs));
   question:=format('По полигону частот найди абсолютную частоту варианты %s.',xs[i]);answer:=t::text;hint:='Прочитай высоту точки с указанной абсциссой.';
  elsif k=2 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs),'plot',jsonb_build_object('x',xs,'max',greatest(a,b,c,d)+2));question:='Построй полигон частот по таблице: установи высоты четырёх точек.';fmt:='plot';answer:=array_to_string(fs,' ');hint:='Высота каждой точки равна абсолютной частоте её варианты.';
  else stimulus:=jsonb_build_object('graph',jsonb_build_object('x',xs,'f',fs));
   case v%3 when 0 then question:='Найди объём выборки по полигону.';answer:=n::text;
   when 1 then question:=format('Найди суммарную частоту вариант %s и %s.',xs[i],xs[j]);answer:=(t+fs[j])::text;
   else question:='На сколько наибольшая частота превышает наименьшую?';answer:=(greatest(a,b,c,d)-least(a,b,c,d))::text;end case;hint:='Прочитай высоты нужных точек.';
  end if;
 when 7 then
  stimulus:=jsonb_build_object(case when v%2=1 then 'graph' else 'table' end,jsonb_build_object('x',xs,'f',fs));
  case k
  when 1 then p:=2+floor(random()*2)::int;
   if v<3 then question:=format('Какой процент наблюдений имеет результат не меньше %s?',xs[p]);select sum(fs[g]) into delta from generate_series(p,4) g;
   else question:=format('Какой процент наблюдений имеет результат меньше %s?',xs[p]);select sum(fs[g]) into delta from generate_series(1,p-1) g;end if;
   answer:=(delta*100/n)::text;hint:='Сложи подходящие частоты, раздели на объём и умножь на 100.';
  when 2 then question:=format('На сколько различаются частоты результатов %s и %s?',xs[i],xs[j]);answer:=abs(t-fs[j])::text;hint:='Вычти меньшую частоту из большей.';
  when 3 then question:='Какой вывод точно следует из данных?';
   if v%2=0 then good:=format('Всего наблюдений: %s.',n);opts:=array[good,format('Всего наблюдений: %s.',n+extra),'Все наблюдения имеют одинаковый результат.','В любой другой выборке частоты будут такими же.'];
   else good:=format('Значение %s встретилось %s раз.',xs[i],t);opts:=array[good,format('Значение %s встретилось %s раз.',xs[i],t+extra),'Все наблюдения имеют одинаковый результат.','Такая таблица описывает любую другую группу.'];end if;
   hint:='Вывод должен опираться на данные этой выборки, без необоснованных обобщений.';
  end case;
 end case;
 if opts is not null then
  fmt:='choice';
  select array_agg(o order by random()) into shuffled from (select distinct o from unnest(opts) as u(o)) u;
  answer:=array_position(shuffled,good)::text;
  select jsonb_agg(case when s=3 and k=1 then jsonb_build_object('formula',format('\frac{%s}{%s}',split_part(z,'/',1),split_part(z,'/',2))) else jsonb_build_object('text',z) end order by ord) into choicejson from unnest(shuffled) with ordinality as u(z,ord);
 end if;
 explanation:=hint;
 if fmt='plot' then explanation:=explanation||' Высоты слева направо: '||answer||'.';end if;
 example:=case s when 1 then 'Из ряда 3, 1, 3 получаем 1, 3, 3. Выборка — отобранные объекты.' when 2 then 'В ряду 2, 5, 2, 2 частота числа 2 равна 3.' when 3 then '3 наблюдения из 10 — это 0,3 или 30%.' when 4 then 'Если результат 2 встречался трижды, его абсолютная частота равна 3.' when 5 then 'Частоты 2, 4, 4 дают объём 10; проценты — 20, 40, 40.' when 6 then 'Частоте 3 для значения 2 соответствует точка (2; 3).' else 'Если из 20 наблюдений 5 подходят под условие, это 25%.' end;
 return jsonb_build_object('id',gen_random_uuid()::text,'topic',s,'skill',k,'variant',v,'question',question,'format',fmt,'stimulus',stimulus,'options',choicejson,'answer',answer,'hint',hint,'example',example,'explanation',explanation);
end;$statq$;

-- The student's last selected journey is independent of session resume.
create table if not exists mathoria.student_home (
 account_id uuid primary key references mathoria.accounts(id),
 last_route text not null check(last_route in ('algebra-1-1','algebra-1-3','algebra-2-4'))
);
alter table mathoria.student_home enable row level security;
revoke all on mathoria.student_home from public,anon,authenticated;

-- One companion per student. Growth uses server time, never engagement/grades.
-- No health punishment, no neglect notifications, no death.
create table if not exists mathoria.student_pet (
 account_id uuid primary key references mathoria.accounts(id),
 adopted_at timestamptz not null default clock_timestamp(),
 last_fed_day date,
 last_played_day date
);
alter table mathoria.student_pet enable row level security;
revoke all on mathoria.student_pet from public,anon,authenticated;

create or replace function mathoria.pet_view(r mathoria.student_pet,p_today date,p_now timestamptz)
returns jsonb language plpgsql stable set search_path=pg_catalog,mathoria as $petview$
declare age_days int; level int;
begin
 if r.account_id is null then return jsonb_build_object('adopted',false);end if;
 age_days:=greatest(0,floor(extract(epoch from (p_now-r.adopted_at))/86400)::int);
 level:=least(4,age_days/42);
 return jsonb_build_object('adopted',true,'age_days',age_days,'level',level,
 'next_days',case when level<4 then 42*(level+1)-age_days else null end,
 'food',case when r.last_fed_day=p_today then 0 else 1 end,
 'fed_today',coalesce(r.last_fed_day=p_today,false),'played_today',coalesce(r.last_played_day=p_today,false));
end;$petview$;

create or replace function public.mathoria_pet(p_token text,p_action text default 'status')
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $pet$
declare a mathoria.accounts;r mathoria.student_pet;tm timestamptz;today date;
begin
 if p_action is null or p_action not in ('status','adopt','feed','play') then raise exception 'Invalid pet action';end if;
 a:=mathoria.actor(p_token,'student');
 tm:=clock_timestamp();today:=(tm at time zone 'Asia/Almaty')::date;
 if p_action='status' then
  select * into r from mathoria.student_pet where account_id=a.id;
 else
  -- Serialize mutations (multiple devices, double tap, account archived while opening).
  select * into a from mathoria.accounts where id=a.id and not archived for update;
  if a.id is null or a.role<>'student' then raise exception 'Access denied';end if;
  if p_action='adopt' then insert into mathoria.student_pet(account_id) values(a.id) on conflict do nothing;end if;
  select * into r from mathoria.student_pet where account_id=a.id for update;
  if r.account_id is null then raise exception 'Pet not adopted';end if;
  if p_action='feed' and r.last_fed_day is distinct from today then
   update mathoria.student_pet set last_fed_day=today where account_id=a.id returning * into r;
  elsif p_action='play' and r.last_played_day is distinct from today then
   update mathoria.student_pet set last_played_day=today where account_id=a.id returning * into r;
  end if;
 end if;
 return mathoria.pet_view(r,today,tm);
end;$pet$;

create or replace function public.mathoria_home(p_token text,p_route text default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $home$
declare a mathoria.accounts; route text; stage int; today date; d mathoria.daily_attempts; r mathoria.student_pet; tm timestamptz;
begin
 a:=mathoria.actor(p_token,'student');
 if p_route is not null then
  if p_route not in ('algebra-1-1','algebra-1-3','algebra-2-4') then raise exception 'Unknown journey';end if;
  insert into mathoria.student_home(account_id,last_route) values(a.id,p_route)
   on conflict(account_id) do update set last_route=excluded.last_route;
 end if;
 select last_route into route from mathoria.student_home where account_id=a.id;
 -- Older accounts did not record the most recent route. Offer an existing route if there is progress.
 if route is null then
  if exists(select 1 from mathoria.statistics_attempts where account_id=a.id) then route:='algebra-2-4';
  elsif exists(select 1 from mathoria.monomial_progress where account_id=a.id and (stage>1 or pending is not null or jsonb_array_length(history)>0)) then route:='algebra-1-3';
  elsif exists(select 1 from mathoria.power_progress where account_id=a.id and (stage>1 or pending is not null or jsonb_array_length(history)>0)) then route:='algebra-1-1';end if;
 end if;
 case route
  when 'algebra-1-1' then select p.stage into stage from mathoria.power_progress p where p.account_id=a.id;
  when 'algebra-1-3' then select p.stage into stage from mathoria.monomial_progress p where p.account_id=a.id;
  when 'algebra-2-4' then select p.stage into stage from mathoria.statistics_progress p where p.account_id=a.id;
  else stage:=1;
 end case;
 tm:=clock_timestamp();today:=(tm at time zone 'Asia/Almaty')::date;
 select * into d from mathoria.daily_attempts where account_id=a.id and local_day=today;
 select * into r from mathoria.student_pet where account_id=a.id;
 return jsonb_build_object('route',route,'stage',coalesce(stage,1),
 'daily',jsonb_build_object('streak',mathoria.daily_streak(a.id,today),'state',case when d.id is null then 'not_started' when d.finished_at is null then 'in_progress' else 'finished' end,
 'count',coalesce(jsonb_array_length(d.answers),0),'score',case when d.finished_at is not null then (select count(*) from jsonb_array_elements(d.answers) z where z->>'correct'='true') end),
 'pet',mathoria.pet_view(r,today,tm));
end;$home$;
revoke all on function mathoria.pet_view(mathoria.student_pet,date,timestamptz),public.mathoria_home(text,text),public.mathoria_pet(text,text) from public,anon,authenticated;
grant execute on function public.mathoria_home(text,text),public.mathoria_pet(text,text) to anon;
commit;
select 'Mathoria v0.10 migration OK' as result;
