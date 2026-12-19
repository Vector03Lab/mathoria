-- Mathoria v0.11a: additive statistics terminology and answer units.
begin;
set local standard_conforming_strings=on;

create or replace function mathoria.stat_question(s int,k int,v int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $statq$
declare
 x int:=1+floor(random()*6)::int; a int; b int; c int; d int;
 xs int[]; fs int[]; data int[]; ordered int[]; n int; i int; j int; t int; m int; p int; extra int; delta int;
 context text; question text; hint text; example text; answer text; explanation text;
 fmt text:='number'; answer_unit text; relative_values numeric[]; relative_unit text; opts text[]; good text; shuffled text[]; choicejson jsonb;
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
   when 1 then question:=head||' Что является случайной выборкой?';good:=sampletext;opts:=array[good,alltext,one,'Номер исследования'];hint:='Случайная выборка — часть объектов генеральной совокупности, отобранная случайным образом.';
   when 2 then question:=head||' Каков объём выборки?';answer:=sample::text;hint:='Объём выборки — количество отобранных объектов.';
   when 3 then question:=head||' Какой способ отбора является случайным?';good:=neutral;opts:=array[good,bias,'Взять первый доступный объект','Выбирать только объекты с желаемым результатом'];hint:='При случайном отборе у всех объектов есть шанс попасть в выборку.';
   when 4 then question:=head||' Сколько объектов не попало в выборку?';answer:=(whole-sample)::text;hint:='Из общего количества объектов вычти объём выборки.';
   else question:=head||' Каков объём генеральной совокупности?';answer:=whole::text;hint:='Посчитай все объекты исследования, а не только выбранные.';end case;
  when 2 then stimulus:=jsonb_build_object('data',data);question:='Составь вариационный ряд по неубыванию, сохраняя повторения.';fmt:='sequence';answer:=array_to_string(ordered,' ');hint:='Расположи числа от меньшего к большему; повторения сохраняй.';
  when 3 then
   stimulus:=jsonb_build_object('data',data);
   case v
   when 0 then question:='Каков объём выборки?';answer:=n::text;hint:='Посчитай все числа, включая повторения.';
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
   when 1 then question:=format('Сколько чисел в выборке отличаются от %s?',xs[i]);answer:=(n-t)::text;hint:='Посчитай все числа, отличные от указанного.';
   else question:=format('Найди суммарную абсолютную частоту вариант %s и %s.',xs[i],xs[j]);answer:=(t+fs[j])::text;hint:='Сложи количества повторений двух указанных чисел.';end case;
  when 2 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
   case v%3 when 0 then question:='Найди объём выборки по таблице.';answer:=n::text;hint:='Сложи частоты всех вариант.';
   when 1 then question:=format('Найди суммарную абсолютную частоту вариант %s и %s.',xs[i],xs[j]);answer:=(t+fs[j])::text;hint:='Сложи абсолютные частоты двух указанных вариант.';
   else question:=format('Сколько чисел в выборке отличаются от %s?',xs[i]);answer:=(n-t)::text;hint:='Вычти частоту указанной варианты из общего объёма.';end case;
  when 3 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb)));question:=format('Объём выборки — %s. Найди пропущенную абсолютную частоту варианты %s.',n,xs[i]);answer:=t::text;hint:='Из объёма выборки вычти сумму известных частот.';
  end case;
 when 3 then
  stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
  if k=1 then
   p:=case when v%2=0 then t else t+fs[j] end;
   question:=case when v%2=0 then format('Выбери дробь, равную относительной частоте варианты %s.',xs[i]) else format('Выбери дробь, равную суммарной относительной частоте вариант %s и %s.',xs[i],xs[j]) end;
   good:=format('%s/%s',p,n);opts:=array[good,format('%s/%s',p+1,n),format('%s/%s',p-1,n),format('%s/%s',p,n+5)];
   hint:='Раздели нужную абсолютную частоту (или сумму частот) на объём выборки.';
  elsif k=2 then
   p:=case when v<3 then t else n-t end;
   answer_unit:=case when v%2=0 then 'ratio' else 'percent' end;
   question:=case when v<3 then format('Найди относительную частоту варианты %s.',xs[i])
      else format('Найди суммарную относительную частоту всех вариант, отличных от %s.',xs[i]) end;
   question:=question||case when answer_unit='ratio' then ' Ответ запиши дробью (обыкновенной или десятичной).' else ' Ответ запиши в процентах.' end;
   answer:=case when answer_unit='ratio' then trim_scale(p::numeric/n)::text else (p*100/n)::text end;hint:='Раздели абсолютную частоту на объём выборки; для процентов умножь результат на 100.';
  else
   case v%3 when 0 then answer_unit:='percent';question:=format('Найди суммарную относительную частоту вариант %s и %s в процентах.',xs[i],xs[j]);answer:=((t+fs[j])*100/n)::text;hint:='Сложи частоты, раздели на объём, умножь на 100.';
   when 1 then stimulus:='{}';question:=format('Относительная частота равна %s%%, объём выборки — %s. Найди абсолютную частоту.',t*100/n,n);answer:=t::text;hint:='Умножь объём на долю, записанную дробью.';
   else answer_unit:='percent';question:=format('Какой процент выборки составляют числа, отличные от %s?',xs[i]);answer:=((n-t)*100/n)::text;hint:='Вычти процент указанной варианты из 100%.';end case;
  end if;
 when 4 then
  if k=1 then stimulus:=jsonb_build_object('data',data,'table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb)));question:=format('Заполни пропуск в таблице частот: %s.',context);answer:=t::text;hint:='Посчитай указанное значение в исходных данных.';
  elsif k=2 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));p:=2+floor(random()*2)::int;
   case v%3 when 0 then question:=format('По таблице «%s» найди суммарную абсолютную частоту вариант не меньше %s.',context,xs[p]);select sum(fs[g]) into delta from generate_series(p,4) g;
   when 1 then question:=format('По таблице «%s» найди суммарную абсолютную частоту вариант меньше %s.',context,xs[p]);select sum(fs[g]) into delta from generate_series(1,p-1) g;
   else question:=format('По таблице «%s» найди суммарную абсолютную частоту вариант больше %s.',context,xs[p]);select sum(fs[g]) into delta from generate_series(p+1,4) g;end case;
   answer:=delta::text;hint:='Сложи частоты только тех вариант, которые подходят под условие.';
  else stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
   if v%2=0 then question:=format('В выборку добавили число %s ещё %s раз. Какой станет его абсолютная частота?',xs[i],extra);answer:=(t+extra)::text;hint:='Прибавь количество новых повторений к абсолютной частоте.';
   else extra:=1+floor(random()*t)::int;question:=format('Из выборки убрали %s повторений числа %s. Какой станет его абсолютная частота?',extra,xs[i]);answer:=(t-extra)::text;hint:='Вычти количество удалённых повторений из абсолютной частоты.';end if;
  end if;
 when 5 then
  case k
  when 1 then
   delta:=case when v%2=0 then extra else -least(extra,t) end;
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],to_jsonb(t+delta))));
   question:=case when v%3=0 then format('Объём выборки — %s. На сколько сумма абсолютных частот отличается от этого числа?',n) when delta>0 then format('Объём выборки — %s. На сколько сумма абсолютных частот больше объёма?',n) else format('Объём выборки — %s. На сколько сумма абсолютных частот меньше объёма?',n) end;
   answer:=abs(delta)::text;hint:='Сложи частоты и сравни сумму с объёмом.';
  when 2 then
   relative_unit:=case when v<3 then 'ratio' else 'percent' end;
   if relative_unit='ratio' then
    relative_values:=array[trim_scale(a::numeric/n),trim_scale(b::numeric/n),trim_scale(c::numeric/n),trim_scale(d::numeric/n)];
   else relative_values:=array[a*100/n,b*100/n,c*100/n,d*100/n];end if;
   if v%2=0 then
    stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb),'r',relative_values,'r_unit',relative_unit));
    question:=format('Объём выборки — %s. Заполни пропущенную абсолютную частоту.',n);answer:=t::text;
    hint:='Умножь объём выборки на относительную частоту в долях единицы.';
   else
    stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs,'r',jsonb_set(to_jsonb(relative_values),array[(i-1)::text],'null'::jsonb),'r_unit',relative_unit));
    answer_unit:=relative_unit;answer:=relative_values[i]::text;
    if relative_unit='ratio' then question:='Заполни пропущенную относительную частоту. Ответ запиши обыкновенной или десятичной дробью.';hint:='Вычти сумму известных относительных частот из 1.';
    else question:='Заполни пропущенную относительную частоту в процентах.';hint:='Вычти сумму известных процентов из 100%.';end if;
   end if;
  when 3 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs,'r',jsonb_set(to_jsonb(array[a*100/n,b*100/n,c*100/n,d*100/n]),array[(i-1)::text],to_jsonb(t*100/n+extra))));
   question:='Для какой варианты неверно указан процент?';answer:=xs[i]::text;hint:=format('Для каждой варианты проверь частоту, делённую на %s и умноженную на 100.',n);
  end case;
 when 6 then
  if k=1 then
   stimulus:=jsonb_build_object('graph',jsonb_build_object('x',xs,'f',fs));
   question:=format('По полигону частот найди абсолютную частоту варианты %s.',xs[i]);answer:=t::text;hint:='Найди варианту x на горизонтальной оси и прочитай её абсолютную частоту n.';
  elsif k=2 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs),'plot',jsonb_build_object('x',xs,'max',greatest(a,b,c,d)+2));question:='Построй полигон частот по таблице: установи высоты четырёх точек.';fmt:='plot';answer:=array_to_string(fs,' ');hint:='Высота каждой точки равна абсолютной частоте её варианты.';
  else stimulus:=jsonb_build_object('graph',jsonb_build_object('x',xs,'f',fs));
   case v%3 when 0 then question:='Найди объём выборки по полигону.';answer:=n::text;
   when 1 then question:=format('Найди суммарную абсолютную частоту вариант %s и %s.',xs[i],xs[j]);answer:=(t+fs[j])::text;
   else question:='На сколько наибольшая частота превышает наименьшую?';answer:=(greatest(a,b,c,d)-least(a,b,c,d))::text;end case;hint:='Прочитай высоты нужных точек.';
  end if;
 when 7 then
  stimulus:=jsonb_build_object(case when v%2=1 then 'graph' else 'table' end,jsonb_build_object('x',xs,'f',fs));
  case k
  when 1 then p:=2+floor(random()*2)::int;
   if v<3 then question:=format('Найди суммарную относительную частоту вариант не меньше %s в процентах.',xs[p]);select sum(fs[g]) into delta from generate_series(p,4) g;
   else question:=format('Найди суммарную относительную частоту вариант меньше %s в процентах.',xs[p]);select sum(fs[g]) into delta from generate_series(1,p-1) g;end if;
   answer_unit:='percent';answer:=(delta*100/n)::text;hint:='Сложи подходящие частоты, раздели на объём и умножь на 100.';
  when 2 then question:=format('На сколько различаются абсолютные частоты вариант %s и %s?',xs[i],xs[j]);answer:=abs(t-fs[j])::text;hint:='Вычти меньшую частоту из большей.';
  when 3 then question:='Какой вывод точно следует из данных?';
   if v%2=0 then good:=format('Объём выборки: %s.',n);opts:=array[good,format('Объём выборки: %s.',n+extra),'Все числа в выборке одинаковые.','В любой другой выборке частоты будут такими же.'];
   else good:=format('Значение %s встретилось %s раз.',xs[i],t);opts:=array[good,format('Значение %s встретилось %s раз.',xs[i],t+extra),'Все числа в выборке одинаковые.','Такая таблица описывает любую другую группу.'];end if;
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
 example:=case s when 1 then 'Из ряда 3, 1, 3 получаем 1, 3, 3. Выборка — отобранные объекты.' when 2 then 'В ряду 2, 5, 2, 2 частота числа 2 равна 3.' when 3 then 'Если n = 3, а объём выборки равен 10, раздели 3 на 10: w = 0,3 = 30%.' when 4 then 'Если результат 2 встречался трижды, его абсолютная частота равна 3.' when 5 then 'Частоты 2, 4, 4 дают объём 10; проценты — 20, 40, 40.' when 6 then 'Частоте 3 для значения 2 соответствует точка (2; 3).' else 'Если из 20 значений 5 подходят под условие, это 25%.' end;
 return jsonb_build_object('id',gen_random_uuid()::text,'topic',s,'skill',k,'variant',v,'question',question,'format',fmt,'answer_unit',answer_unit,'stimulus',stimulus,'options',choicejson,'answer',answer,'hint',hint,'example',example,'explanation',explanation);
end;$statq$;

create or replace function mathoria.stat_correct(q jsonb, submitted text) returns boolean
language plpgsql immutable set search_path=pg_catalog,mathoria as $check$
declare z text:=trim(coalesce(submitted,'')); f text:=q->>'format'; unit_kind text:=q->>'answer_unit'; denom numeric;
begin
 if length(z)>100 then return false;end if;
 if f in ('sequence','plot') then
  z:=regexp_replace(z,'[[:space:],;]+',' ','g');return z=q->>'answer';
 end if;
 if f='choice' then return z=q->>'answer';end if;
 if unit_kind='percent' then z:=trim(regexp_replace(z,'%$',''));end if;
 if unit_kind='ratio' and z ~ '^[0-9]{1,8}[[:space:]]*/[[:space:]]*[0-9]{1,8}$' then
  denom:=trim(split_part(z,'/',2))::numeric;
  if denom=0 then return false;end if;
  -- Compare exactly by cross multiplication, without rounding.
  return trim(split_part(z,'/',1))::numeric=(q->>'answer')::numeric*denom;
 end if;
 z:=replace(z,',','.');
 if z ~ '^[+-]?[0-9]{1,8}([.][0-9]{1,8})?$' then return z::numeric=(q->>'answer')::numeric;end if;
 return false;
end;$check$;

create or replace function mathoria.daily_question(p_topic int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $q$
declare raw jsonb; correct numeric; wrong numeric; opts numeric[]; candidates numeric[]; shuffled numeric[]; optionjson jsonb; ans int; stat_topic int; unit_kind text;
begin
 if p_topic between 1 and 5 then
  if p_topic=1 then raw:=mathoria.power_question_v4((array[2,3,4,5,6,7])[1+floor(random()*6)::int],(array[0,1,2,4,5,6])[1+floor(random()*6)::int])||jsonb_build_object('topic',1);
  else raw:=mathoria.study_question(p_topic,floor(random()*5)::int);end if;
 elsif p_topic=6 then
  stat_topic:=(array[2,3,4,5,6,7])[1+floor(random()*6)::int];
  raw:=mathoria.stat_question(stat_topic,case when stat_topic in (3,5) and random()<0.6 then 2 else 3 end,floor(random()*6)::int);
  -- The statistics subset must be numeric and table/graph-readable (not a plot or choice).
  if raw->>'format'<>'number' then raw:=mathoria.stat_question(2,2,floor(random()*6)::int);end if;
  raw:=raw||jsonb_build_object('topic',6,'question',replace(replace(replace(raw->>'question',
   'Ответ запиши дробью (обыкновенной или десятичной).','Выбери ответ в долях единицы.'),
   'Ответ запиши обыкновенной или десятичной дробью.','Выбери ответ в долях единицы.'),
   'Ответ запиши в процентах.','Выбери ответ в процентах.'));
 else raise exception 'Invalid daily topic';end if;
 correct:=(raw->>'answer')::numeric;
 -- Exactly four distinct values; plausible near misses, no duplicate equivalents.
 opts:=array[correct];unit_kind:=raw->>'answer_unit';
 if p_topic=6 and unit_kind='ratio' then
  select array_agg(z order by random()) into candidates from unnest(array[correct+0.04,correct-0.04,correct+0.05,correct-0.05,correct+0.10,correct-0.10,correct+0.20,correct-0.20,1-correct,correct*2]) z where z between 0 and 1;
 elsif p_topic=6 and unit_kind='percent' then
  select array_agg(z order by random()) into candidates from unnest(array[correct+4,correct-4,correct+5,correct-5,correct+10,correct-10,correct+20,correct-20,100-correct,correct*2]) z where z between 0 and 100;
 else
  select array_agg(z order by random()) into candidates from unnest(array[correct+1,correct-1,correct+2,correct-2,correct+3,correct-3,correct+4,-correct,correct*2]) z;
 end if;
 foreach wrong in array candidates loop
  if not wrong=any(opts) and (p_topic<>6 or wrong>=0) then opts:=array_append(opts,wrong);end if;
  exit when cardinality(opts)=4;
 end loop;
 select array_agg(o order by random()) into shuffled from unnest(opts) o;
 ans:=array_position(shuffled,correct);
 select jsonb_agg(jsonb_build_object('text',replace(trim_scale(o)::text,'.',',')||case when p_topic=6 and unit_kind='percent' then '%' else '' end) order by ord) into optionjson from unnest(shuffled) with ordinality u(o,ord);
 return (raw-'answer'-'hint'-'example'-'explanation'-'hint_step'-'options')||jsonb_build_object('format','choice','options',optionjson,'answer',ans::text,'explanation',coalesce(raw->>'explanation',raw->>'hint','Проверь правило.'));
end;$q$;

revoke all on function mathoria.daily_question(int) from public,anon,authenticated;
revoke all on function mathoria.stat_question(int,int,int), mathoria.stat_correct(jsonb,text) from public,anon,authenticated;
commit;
select 'Mathoria v0.11a migration OK' as result;
