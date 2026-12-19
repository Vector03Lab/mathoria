-- Mathoria 0.09: new question batches only; previous attempts and achievements are preserved.
begin;
set local standard_conforming_strings=on;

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
  when 2 then stimulus:=jsonb_build_object('data',data);question:='Составь вариационный ряд: расположи все числа по неубыванию, включая повторения.';fmt:='sequence';answer:=array_to_string(ordered,' ');hint:='Расположи числа от меньшего к большему; повторения сохраняй.';
  when 3 then
   stimulus:=jsonb_build_object('data',data);
   case v
   when 0 then question:='Сколько наблюдений в выборке?';answer:=n::text;hint:='Посчитай все наблюдения, включая повторения.';
   when 1 then question:='Сколько различных вариант в выборке?';answer:=m::text;hint:='Считай каждое различное значение один раз.';
   when 2 then p:=2+floor(random()*(n-2))::int;question:=format('Какое число стоит на позиции №%s в вариационном ряду?',p);answer:=ordered[p]::text;hint:='Упорядочь числа и найди указанную позицию.';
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
   question:=case when v%3=0 then format('Найди долю наблюдений %s %s в виде десятичной дроби.',case when v<3 then 'со значением' else 'не равных' end,xs[i]) else format('Сколько процентов наблюдений %s %s? Введи число без знака %%.',case when v<3 then 'со значением' else 'не равных' end,xs[i]) end;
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
  when 2 then question:=format('Для признака «%s» на сколько наблюдений различаются частоты результатов %s и %s?',context,xs[i],xs[j]);answer:=abs(t-fs[j])::text;hint:='Вычти меньшую частоту из большей.';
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

-- Compare actual visible content, disregarding shuffled choice order and UUID.
create or replace function mathoria.stat_signature(q jsonb) returns text language sql immutable set search_path=pg_catalog,mathoria as $sig$
 select concat(q->>'question', '|',coalesce((q->'stimulus')::text,''));
$sig$;
create or replace function mathoria.stat_batch(p_stage int,p_step int,p_previous jsonb) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $batch$
declare outj jsonb:='[]'; j int; s int; k int; v int; total int; plan int[]; variants int[]; q jsonb; sig text; tries int; prior text[]:=array[]::text[]; seen text[]; old text[];
begin
 total:=case when p_step=4 then 10 else 4 end;
 select coalesce(array_agg(mathoria.stat_signature(z)),array[]::text[]) into old from jsonb_array_elements(coalesce(p_previous,'[]')) z;
 select array_agg(z order by random()) into plan from generate_series(1,3) z;
 select array_agg(z order by random()) into variants from generate_series(0,5) z;
 for j in 1..total loop
  if p_stage=8 then
   s:=case when p_step=4 then (array[1,3,6,2,5,4,7,2,6,7])[j] else case p_step when 1 then (array[1,2,3,2])[j] when 2 then (array[4,5,6,5])[j] else (array[7,3,6,7])[j] end end;
   k:=case when p_step=4 then (array[1,2,2,3,3,1,3,1,1,2])[j] else 1+(j%3) end;
   v:=variants[1+(j-1)%6];
  else
   s:=p_stage;
   if p_step=4 then k:=plan[1+(j-1)%3];v:=variants[1+((j-1)/3)%6];else k:=p_step;v:=variants[j];end if;
  end if;
  for tries in 1..150 loop
   q:=mathoria.stat_question(s,k,v);sig:=mathoria.stat_signature(q);
   exit when not sig=any(prior) and (tries>100 or not sig=any(old));
   v:=(v+1)%6;
  end loop;
  if sig=any(prior) then raise exception 'Could not produce distinct statistics tasks';end if;
  prior:=array_append(prior,sig);outj:=outj||jsonb_build_array(q);
 end loop;
 return outj;
end;$batch$;
create or replace function mathoria.stat_batch(p_stage int,p_step int) returns jsonb language sql volatile set search_path=pg_catalog,mathoria as $batch$
 select mathoria.stat_batch(p_stage,p_step,'[]'::jsonb)
$batch$;
create or replace function public.mathoria_statistics(p_token text,p_action text default 'status',p_stage int default null,p_step int default null,p_attempt uuid default null,p_question text default null,p_answer text default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $state$
declare a mathoria.accounts; p mathoria.statistics_progress; r mathoria.statistics_attempts; q jsonb; receipt jsonb; idx int; good boolean; is_review boolean; need int; done boolean; pass boolean;
begin
 a:=mathoria.actor(p_token,'student');
 insert into mathoria.statistics_progress(account_id) values(a.id) on conflict do nothing;
 select * into p from mathoria.statistics_progress where account_id=a.id for update;
 if p_action='status' then return jsonb_build_object('stage',p.stage,'step',p.step);end if;
 if p_action is null or p_action not in ('start','restart','hint','answer') or p_stage is null or p_stage not between 1 and 8 or p_step is null or p_step not between 1 and 4 then raise exception 'Invalid action';end if;
 if p_action in ('hint','answer','restart') then
  select * into r from mathoria.statistics_attempts where id=p_attempt and account_id=a.id and stage=p_stage and step=p_step for update;
  if r.id is null then raise exception 'Attempt not found';end if;
  if p_action='answer' then
   select z into receipt from jsonb_array_elements(r.answers) z where z->>'id'=p_question;
   if receipt is not null then return mathoria.stat_view(p,r,receipt);end if;
  end if;
  if p_action<>'restart' then
   if r.finished_at is not null then return mathoria.stat_view(p,r);end if;
   idx:=jsonb_array_length(r.answers);q:=r.questions->idx;
   if q->>'id' is distinct from p_question then return mathoria.stat_view(p,r);end if;
   if p_action='hint' then
    update mathoria.statistics_attempts set hint_step=least(hint_step+1,2) where id=r.id returning * into r;
    return mathoria.stat_view(p,r);
   end if;
   good:=mathoria.stat_correct(q,p_answer);
   receipt:=jsonb_build_object('id',q->>'id','correct',good,'independent',good and r.hint_step=0,'mark',case when not good then 'error' when r.hint_step>0 then 'hint' else 'ok' end,'answer',q->>'answer','explanation',q->>'explanation','question',q-'answer'-'hint'-'example'-'explanation');
   r.answers:=r.answers||jsonb_build_array(receipt);
   done:=jsonb_array_length(r.answers)=jsonb_array_length(r.questions);
   need:=case when r.step<4 then 3 else (array[7,7,8,8,8,9,9,10])[r.stage] end;
   pass:=done and (select count(*) from jsonb_array_elements(r.answers) z where z->>'mark'='ok')>=need;
   update mathoria.statistics_attempts set answers=r.answers,hint_step=0,finished_at=case when done then clock_timestamp() end,passed=case when done then pass end where id=r.id returning * into r;
   if pass and not r.review and p.stage=r.stage and p.step=r.step then
    if p.step=4 then p.stage:=p.stage+1;p.step:=1;else p.step:=p.step+1;end if;
    update mathoria.statistics_progress set stage=p.stage,step=p.step where account_id=a.id;
   end if;
   return mathoria.stat_view(p,r,receipt);
  end if;
  if r.finished_at is null then return mathoria.stat_view(p,r);end if;
 end if;
 -- No task or final can be started ahead of the current server-verified milestone.
 if p_stage>p.stage or (p_stage=p.stage and p_step>p.step) then raise exception 'Stage locked';end if;
 is_review:=p_stage<p.stage or (p_stage=p.stage and p_step<p.step);
 select * into r from mathoria.statistics_attempts where account_id=a.id and stage=p_stage and step=p_step order by (finished_at is null) desc,started_at desc,id desc limit 1 for update;
 if r.id is not null and (r.finished_at is null or p_action='start' or r.id is distinct from p_attempt) then return mathoria.stat_view(p,r);end if;
 insert into mathoria.statistics_attempts(account_id,stage,step,review,questions) values(a.id,p_stage,p_step,is_review,mathoria.stat_batch(p_stage,p_step,coalesce((select jsonb_agg(z.item) from (select questions from mathoria.statistics_attempts where account_id=a.id and stage=p_stage order by started_at desc limit 6) prev cross join lateral jsonb_array_elements(prev.questions) z(item)),'[]'::jsonb))) returning * into r;
 return mathoria.stat_view(p,r);
end;$state$;


-- Daily challenge: one immutable attempt per local calendar day.
create table if not exists mathoria.daily_attempts(
 id uuid primary key default gen_random_uuid(),
 account_id uuid not null references mathoria.accounts(id),
 school_id uuid not null,
 class_id uuid not null,
 local_day date not null,
 started_at timestamptz not null default clock_timestamp(),
 finished_at timestamptz,
 questions jsonb not null check(jsonb_array_length(questions)=5),
 answers jsonb not null default '[]' check(jsonb_array_length(answers)<=5),
 unique(account_id,local_day),
 foreign key(class_id,school_id) references mathoria.classes(id,school_id),
 check(finished_at is null or jsonb_array_length(answers)=5)
);
alter table mathoria.daily_attempts enable row level security;
revoke all on mathoria.daily_attempts from public,anon,authenticated;
create index if not exists daily_class_date on mathoria.daily_attempts(school_id,class_id,local_day);

-- Existing I-quarter task families. No dependence on new, unreleased adventures.
-- From 28 Dec 2026, the existing Statistics bank enters the pool for completed II quarter.
-- The pool can be expanded separately when new sections ship.
create or replace function mathoria.daily_question(p_topic int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $q$
declare raw jsonb; correct numeric; wrong numeric; opts numeric[]; candidates numeric[]; shuffled numeric[]; optionjson jsonb; ans int;
begin
 if p_topic between 1 and 5 then
  if p_topic=1 then raw:=mathoria.power_question_v4((array[2,3,4,5,6,7])[1+floor(random()*6)::int],(array[0,1,2,4,5,6])[1+floor(random()*6)::int])||jsonb_build_object('topic',1);
  else raw:=mathoria.study_question(p_topic,floor(random()*5)::int);end if;
 elsif p_topic=6 then
  raw:=mathoria.stat_question((array[2,3,4,5,6,7])[1+floor(random()*6)::int],3, floor(random()*6)::int);
  -- The statistics subset must be numeric and table/graph-readable (not a plot or choice).
  if raw->>'format'<>'number' then raw:=mathoria.stat_question(2,2,floor(random()*6)::int);end if;
  raw:=raw||jsonb_build_object('topic',6);
 else raise exception 'Invalid daily topic';end if;
 correct:=(raw->>'answer')::numeric;
 -- Exactly four distinct values; plausible near misses, no duplicate equivalents.
 opts:=array[correct];
 select array_agg(z order by random()) into candidates from unnest(array[correct+1,correct-1,correct+2,correct-2,correct+3,correct-3,correct+4,-correct,correct*2]) z;
 foreach wrong in array candidates loop
  if not wrong=any(opts) and (p_topic<>6 or wrong>=0) then opts:=array_append(opts,wrong);end if;
  exit when cardinality(opts)=4;
 end loop;
 select array_agg(o order by random()) into shuffled from unnest(opts) o;
 ans:=array_position(shuffled,correct);
 select jsonb_agg(jsonb_build_object('text',replace(trim_scale(o)::text,'.',',')) order by ord) into optionjson from unnest(shuffled) with ordinality u(o,ord);
 return (raw-'answer'-'hint'-'example'-'explanation'-'hint_step'-'options')||jsonb_build_object('format','choice','options',optionjson,'answer',ans::text,'explanation',coalesce(raw->>'explanation',raw->>'hint','Проверь правило.'));
end;$q$;
create or replace function mathoria.daily_batch(p_day date) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $batch$
declare outj jsonb; max_topic int:=case when p_day>=date '2026-12-28' then 6 else 5 end;
begin
 select jsonb_agg(mathoria.daily_question(t) order by random()) into outj from (select v t from generate_series(1,max_topic) v order by random() limit 5) pick;
 return outj;
end;$batch$;

-- Perfect-day streak. Weekends are optional; perfect weekend attempts count,
-- missing or imperfect weekend attempts do not break it. A missed/failed weekday does.
-- An unfinished current day does not erase yesterday's streak until the day ends.
create or replace function mathoria.daily_streak(p_id uuid,p_day date) returns jsonb
language plpgsql stable set search_path=pg_catalog,mathoria as $streak$
declare rowj record; cursor_day date; run int:=0; best int:=0; last_day date; gap_day date; current_run int:=0;
begin
 for rowj in select local_day,finished_at,answers from mathoria.daily_attempts where account_id=p_id and local_day<=p_day and finished_at is not null order by local_day loop
  if last_day is not null then
   gap_day:=last_day+1;
   -- A gap of >= 3 days must contain a weekday (except the endpoints).
   if rowj.local_day-last_day>3 then run:=0;
   else while gap_day<rowj.local_day loop
    if extract(isodow from gap_day)<6 then run:=0;end if;gap_day:=gap_day+1;
   end loop;end if;
  end if;
  if (select count(*) from jsonb_array_elements(rowj.answers) z where z->>'correct'='true')=5 then run:=run+1;best:=greatest(best,run);
  elsif extract(isodow from rowj.local_day)<6 then run:=0;end if;
  last_day:=rowj.local_day;
 end loop;
 current_run:=run;
 if last_day is not null then
  gap_day:=last_day+1;
  if p_day-last_day>3 then current_run:=0;
  else while gap_day<p_day loop
   if extract(isodow from gap_day)<6 then current_run:=0;end if;gap_day:=gap_day+1;
  end loop;end if;
 end if;
 return jsonb_build_object('current',current_run,'best',best);
end;$streak$;

create or replace function mathoria.daily_public(r mathoria.daily_attempts,p_day date) returns jsonb
language plpgsql stable set search_path=pg_catalog,mathoria as $view$
declare countj int:=jsonb_array_length(r.answers); result jsonb; q jsonb;
begin
 result:=jsonb_build_object('day',p_day,'id',r.id,'count',countj,'finished',r.finished_at is not null,'streak',mathoria.daily_streak(r.account_id,p_day));
 if r.finished_at is null then
  q:=r.questions->countj;
  return result||jsonb_build_object('question',q-'answer'-'explanation'-'hint'-'example');
 end if;
 return result||jsonb_build_object('score',(select count(*) from jsonb_array_elements(r.answers) z where z->>'correct'='true'),
 'review',(select jsonb_agg((qj-'hint'-'example')||jsonb_build_object('chosen',r.answers->((ord-1)::int)->>'chosen','correct',r.answers->((ord-1)::int)->>'correct'='true') order by ord) from jsonb_array_elements(r.questions) with ordinality u(qj,ord)));
end;$view$;

create or replace function public.mathoria_daily(p_token text,p_action text default 'status',p_attempt uuid default null,p_question text default null,p_choice int default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $daily$
declare a mathoria.accounts;r mathoria.daily_attempts;today date;q jsonb;idx int;ans jsonb;
begin
 if p_action is null or p_action not in ('status','start','answer') then raise exception 'Invalid action';end if;
 a:=mathoria.actor(p_token,'student');
 select * into a from mathoria.accounts where id=a.id and not archived for update;
 if a.id is null or a.role<>'student' then raise exception 'Access denied';end if;
 today:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
 select * into r from mathoria.daily_attempts where account_id=a.id and local_day=today for update;
 if p_action='status' then
  if r.id is null then return jsonb_build_object('day',today,'id',null,'count',0,'finished',false,'streak',mathoria.daily_streak(a.id,today));end if;
  return mathoria.daily_public(r,today);
 end if;
 if p_action='start' then
  if r.id is null then insert into mathoria.daily_attempts(account_id,school_id,class_id,local_day,questions) values(a.id,a.school_id,a.class_id,today,mathoria.daily_batch(today)) returning * into r;end if;
  return mathoria.daily_public(r,today);
 end if;
 -- Reject yesterday's expired or another account's attempt; no reopening old attempts.
 if r.id is null or p_attempt is distinct from r.id then raise exception 'Attempt not found for today';end if;
 if r.finished_at is not null then return mathoria.daily_public(r,today);end if;
 idx:=jsonb_array_length(r.answers);q:=r.questions->idx;
 if p_question is distinct from q->>'id' then return mathoria.daily_public(r,today);end if;
 if p_choice is null or p_choice not between 1 and jsonb_array_length(q->'options') then raise exception 'Invalid answer';end if;
 ans:=jsonb_build_object('id',p_question,'chosen',p_choice,'correct',p_choice::text=q->>'answer');
 update mathoria.daily_attempts set answers=answers||jsonb_build_array(ans),finished_at=case when idx=4 then clock_timestamp() else null end where id=r.id returning * into r;
 return mathoria.daily_public(r,today);
end;$daily$;

create or replace function public.mathoria_teacher_daily(p_token text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,mathoria as $teacher$
declare a mathoria.accounts;today date;
begin
 a:=mathoria.actor(p_token,'teacher');today:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
 return coalesce((select jsonb_agg(to_jsonb(r) order by r.class_name,r.login) from (
 select x.login,c.name class_name,mathoria.daily_streak(x.id,today) streak,
  case when d.id is null then 'not_started' when d.finished_at is null then 'in_progress' else 'finished' end state,
  case when d.finished_at is not null then (select count(*) from jsonb_array_elements(d.answers) z where z->>'correct'='true') end score,
  coalesce(jsonb_array_length(d.answers),0) answered,
  (select count(*) from mathoria.daily_attempts h where h.account_id=x.id and h.local_day between today-29 and today and h.finished_at is not null) completed_30
 from mathoria.accounts x join mathoria.classes c on c.id=x.class_id
 join mathoria.teacher_classes tc on tc.teacher_id=a.id and tc.school_id=a.school_id and tc.class_id=c.id and tc.subject='algebra'
 left join mathoria.daily_attempts d on d.account_id=x.id and d.local_day=today and d.class_id=c.id
 where x.school_id=a.school_id and x.role='student' and not x.archived
 ) r),'[]'::jsonb);
end;$teacher$;
revoke all on function mathoria.stat_question(int,int,int),mathoria.stat_signature(jsonb),mathoria.stat_batch(int,int,jsonb),mathoria.stat_batch(int,int),mathoria.daily_question(int),mathoria.daily_batch(date),mathoria.daily_streak(uuid,date),mathoria.daily_public(mathoria.daily_attempts,date) from public,anon,authenticated;
revoke all on function public.mathoria_daily(text,text,uuid,text,int),public.mathoria_teacher_daily(text) from public,anon,authenticated;
grant execute on function public.mathoria_daily(text,text,uuid,text,int),public.mathoria_teacher_daily(text) to anon;
commit;
select 'Mathoria v0.09 migration OK' as result;
