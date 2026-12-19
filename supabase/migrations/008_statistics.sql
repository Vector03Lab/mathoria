-- Mathoria 0.08. Additive migration. No changes to previously earned ranks.
begin;
set local standard_conforming_strings=on;

create table if not exists mathoria.statistics_progress(
 account_id uuid primary key references mathoria.accounts(id),
 stage int not null default 1 check(stage between 1 and 9),
 step int not null default 1 check(step between 1 and 4)
);
create table if not exists mathoria.statistics_attempts(
 id uuid primary key default gen_random_uuid(),
 account_id uuid not null references mathoria.accounts(id),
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
create unique index if not exists statistics_active_once on mathoria.statistics_attempts(account_id,stage,step) where finished_at is null;
create index if not exists statistics_attempts_lookup on mathoria.statistics_attempts(account_id,stage,step,started_at desc);
create table if not exists mathoria.reflections(
 account_id uuid not null references mathoria.accounts(id),
 school_id uuid not null,
 class_id uuid not null,
 route text not null check(route in ('algebra-1-1','algebra-1-3','algebra-2-4')),
 stage int not null check(stage between 1 and 8),
 interest int check(interest between 1 and 5),
 understanding int check(understanding between 1 and 5),
 motivation int check(motivation between 1 and 5),
 skipped boolean not null,
 created_at timestamptz not null default clock_timestamp(),
 primary key(account_id,route,stage),
 foreign key(class_id,school_id) references mathoria.classes(id,school_id),
 check((skipped and interest is null and understanding is null and motivation is null)
   or (not skipped and interest is not null and understanding is not null and motivation is not null))
);
create index if not exists reflections_class_scope on mathoria.reflections(school_id,class_id,route,stage);
alter table mathoria.statistics_progress enable row level security;
alter table mathoria.statistics_attempts enable row level security;
alter table mathoria.reflections enable row level security;
revoke all on mathoria.statistics_progress,mathoria.statistics_attempts,mathoria.reflections from public,anon,authenticated;

-- A question is built privately. No answer, rationale or hint goes to the client before checking.
create or replace function mathoria.stat_question(s int,k int,v int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $statq$
declare
 x int:=1+floor(random()*4)::int; a int:=2+floor(random()*4)::int;
 b int:=2+floor(random()*4)::int; c int:=2+floor(random()*4)::int; d int;
 xs int[]; fs int[]; data int[]; ordered int[]; n int; i int; j int; t int;
 context text; question text; hint text; example text; answer text; explanation text;
 fmt text:='number'; opts text[]; good text; shuffled text[]; choicejson jsonb;
 stimulus jsonb:='{}'; variants text[]:=array['Количество книг за месяц','Количество решённых задач','Количество верных ответов','Количество посещений библиотеки','Количество собранных моделей'];
begin
 if s is null or s not between 1 and 7 or k is null or k not between 1 and 3 or v is null or v not between 0 and 2 then raise exception 'Invalid statistics template';end if;
 d:=20-a-b-c; xs:=array[x,x+1,x+2,x+3]; fs:=array[a,b,c,d]; n:=20;
 i:=1+floor(random()*4)::int; j:=1+(i%4); t:=fs[i];
 context:=variants[1+floor(random()*array_length(variants,1))::int];
 select array_agg(xs[u] order by random()) into data from generate_series(1,4) u cross join lateral generate_series(1,fs[u]) rep;
 select array_agg(z order by z) into ordered from unnest(data) z;
 -- Use short datasets for early raw-data exercises (8 observations), preserving four distinct variants.
 if (s=1 and k in (2,3)) or (s=2 and k=1) or (s=4 and k=1) then
  fs:=array[2,1,3,2]; -- random permutation of counts
  select array_agg(z order by random()) into fs from unnest(fs) z;
  n:=8; t:=fs[i];
  select array_agg(xs[u] order by random()) into data from generate_series(1,4) u cross join lateral generate_series(1,fs[u]) rep;
  select array_agg(z order by z) into ordered from unnest(data) z;
 end if;
 case s
 when 1 then
  case k
  when 1 then
   case v
   when 0 then question:=format('В школе %s учеников. Случайно выбрали %s из них для опроса. Что является генеральной совокупностью?',a*60,b*5);good:=format('Все %s учеников школы',a*60);opts:=array[good,format('Только %s опрошенных',b*5),'Ответы на один вопрос','Любой один ученик'];hint:='Генеральная совокупность — все объекты, о которых хотим сделать вывод.';
   when 1 then question:=format('В коробке %s деталей. Для проверки случайно взяли %s. Что является выборкой?',a*25,b*3);good:=format('%s выбранных деталей',b*3);opts:=array[good,format('Все %s деталей',a*25),'Одна произвольная деталь','Номер коробки'];hint:='Выборка — часть генеральной совокупности, которую исследуют.';
   else question:='Как получить случайную выборку из всех учеников параллели?';good:='Случайно выбрать номера из полного списка';opts:=array[good,'Опросить только друзей','Взять только отличников','Спросить только присутствующих в одном кружке'];hint:='При случайном отборе каждый объект должен иметь возможность попасть в выборку.';
   end case;
  when 2 then
   stimulus:=jsonb_build_object('data',data);
   question:='Составь вариационный ряд: запиши все числа в порядке неубывания, включая повторения.';
   fmt:='sequence';answer:=array_to_string(ordered,' ');hint:='Расположи числа от меньшего к большему. Повторяющиеся значения не убирай.';
  when 3 then
   stimulus:=jsonb_build_object('data',data);
   case v
   when 0 then question:='Сколько наблюдений в выборке?';answer:=n::text;hint:='Посчитай все записанные значения, включая повторяющиеся.';
   when 1 then question:='Сколько различных вариант в выборке?';answer:='4';hint:='Варианта — отдельное значение признака. Одинаковые значения считай одним видом.';
   else question:='Какое число стоит третьим в вариационном ряду?';answer:=ordered[3]::text;hint:='Упорядочь ряд, не удаляя повторения, и найди третье число.';
   end case;
  end case;
 when 2 then
  case k
  when 1 then stimulus:=jsonb_build_object('data',data);question:=format('Найди абсолютную частоту варианты %s.',xs[i]);answer:=t::text;hint:='Посчитай, сколько раз в выборке встречается указанное число.';
  when 2 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',to_jsonb(fs)));
   if v=0 then question:='Найди объём выборки по таблице.';answer:=n::text;hint:='Объём выборки равен сумме всех абсолютных частот.';
   elsif v=1 then question:=format('Сколько наблюдений соответствуют вариантам %s и %s вместе?',xs[i],xs[j]);answer:=(t+fs[j])::text;hint:='Сложи частоты указанных вариант.';
   else question:=format('Сколько наблюдений НЕ равны варианте %s?',xs[i]);answer:=(n-t)::text;hint:='Из общего числа наблюдений вычти частоту указанной варианты.';end if;
  when 3 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb)));
   question:=format('Всего %s наблюдений. Найди пропущенную абсолютную частоту.',n);answer:=t::text;hint:='Из объёма выборки вычти сумму известных абсолютных частот.';
  end case;
 when 3 then
  stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));
  if k=1 then
   question:=format('Выбери дробь, равную относительной частоте варианты %s.',xs[i]);good:=format('%s/%s',t,n);opts:=array[good,format('%s/%s',n,t),format('%s/%s',n-t,n),format('%s/%s',t,n+5)];hint:='Относительная частота = абсолютная частота / объём выборки.';
  elsif k=2 then
   if v=1 then question:=format('Найди относительную частоту варианты %s в виде десятичной дроби.',xs[i]);answer:=trim_scale(t::numeric/n)::text;hint:='Раздели абсолютную частоту на общий объём выборки.';
   else question:=format('Сколько процентов составляет варианта %s? Введи число без знака %%.',xs[i]);answer:=(t*100/n)::text;hint:='Раздели абсолютную частоту на объём выборки и умножь на 100.';end if;
  else
   if v=0 then question:=format('Сколько процентов составляют варианты %s и %s вместе?',xs[i],xs[j]);answer:=((t+fs[j])*100/n)::text;hint:='Сложи две абсолютные частоты, раздели на общий объём и умножь на 100.';
   elsif v=1 then stimulus:='{}';question:=format('Относительная частота события равна %s%%, объём выборки %s. Найди абсолютную частоту.',t*100/n,n);answer:=t::text;hint:='Умножь объём выборки на относительную частоту, записанную дробью.';
   else question:=format('Сколько процентов наблюдений не равны %s?',xs[i]);answer:=((n-t)*100/n)::text;hint:='Вычти процент указанной варианты из 100%.';end if;
  end if;
 when 4 then
  if k=1 then stimulus:=jsonb_build_object('data',data,'table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb)));question:=format('Заполни пропуск в таблице частот для признака «%s».',context);answer:=t::text;hint:='Посчитай указанное значение в исходных данных.';
  elsif k=2 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));question:=case v when 0 then format('По таблице «%s» найди число наблюдений с результатом не меньше %s.',context,xs[3]) when 1 then format('По таблице «%s» найди число наблюдений с результатом меньше %s.',context,xs[3]) else format('По таблице «%s» найди число наблюдений с результатом больше %s.',context,xs[3]) end;answer:=(case v when 0 then fs[3]+fs[4] when 1 then fs[1]+fs[2] else fs[4] end)::text;hint:='Сначала определи подходящие варианты, затем сложи их частоты.';
  else stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs));question:=format('Таблица «%s»: добавили наблюдения (количество: %s) с результатом %s. Какой станет частота этой варианты?',context,x,xs[i]);answer:=(t+x)::text;hint:='Добавь количество новых наблюдений к соответствующей частоте.';end if;
 when 5 then
  case k
  when 1 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],to_jsonb(t+x))));
   question:='По условию было 20 наблюдений. На сколько сумма частот в таблице отличается от 20?';answer:=x::text;hint:='Найди сумму частот и сравни её с указанным объёмом.';
  when 2 then
   if v=0 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',jsonb_set(to_jsonb(fs),array[(i-1)::text],'null'::jsonb),'r',to_jsonb(array[a*5,b*5,c*5,d*5])));question:=format('Всего 20 наблюдений. Заполни пропущенную абсолютную частоту варианты %s.',xs[i]);answer:=t::text;hint:='Умножь объём выборки на относительную частоту этой варианты.';
   else stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs,'r',jsonb_set(to_jsonb(array[a*5,b*5,c*5,d*5]),array[(i-1)::text],'null'::jsonb)));question:='Заполни пропущенную относительную частоту в процентах.';answer:=(t*5)::text;hint:='Сумма относительных частот равна 100%. Можно также разделить частоту на 20.';end if;
  when 3 then
   stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs,'r',jsonb_set(to_jsonb(array[a*5,b*5,c*5,d*5]),array[(i-1)::text],to_jsonb(t*5+5))));
   question:='В одной строке таблицы неверное процентное значение. Для какой варианты допущена ошибка?';answer:=xs[i]::text;hint:='Для каждой варианты проверь: процент = частота / 20 × 100.';
  end case;
 when 6 then
  if k=1 then stimulus:=jsonb_build_object('graph',jsonb_build_object('x',xs,'f',fs));question:=format('По полигону частот найди абсолютную частоту варианты %s.',xs[i]);answer:=t::text;hint:='Найди значение на горизонтальной оси и прочитай высоту соответствующей точки.';
  elsif k=2 then stimulus:=jsonb_build_object('table',jsonb_build_object('x',xs,'f',fs),'plot',jsonb_build_object('x',xs,'max',greatest(a,b,c,d)+2));question:='Построй полигон частот по таблице: установи высоту каждой из четырёх точек.';fmt:='plot';answer:=array_to_string(fs,' ');hint:='Для каждой варианты высота точки равна её абсолютной частоте. Соедини точки по порядку.';
  else stimulus:=jsonb_build_object('graph',jsonb_build_object('x',xs,'f',fs));question:=case v when 0 then 'Найди объём выборки по полигону.' when 1 then format('Найди суммарную частоту вариант %s и %s по полигону.',xs[i],xs[j]) else 'На сколько наибольшая частота превышает наименьшую?' end;answer:=(case v when 0 then n when 1 then t+fs[j] else greatest(a,b,c,d)-least(a,b,c,d) end)::text;hint:='Прочитай высоты точек на полигоне и выполни нужное действие.';end if;
 when 7 then
  stimulus:=jsonb_build_object(case when v=1 then 'graph' else 'table' end,jsonb_build_object('x',xs,'f',fs));
  case k
  when 1 then question:=format('Какой процент наблюдений соответствует результату не меньше %s?',xs[3]);answer:=((c+d)*5)::text;hint:='Сложи частоты двух подходящих вариант и раздели на весь объём.';
  when 2 then question:=format('Для признака «%s» найди, на сколько наблюдений различаются частоты результатов %s и %s.',context,xs[i],xs[j]);answer:=abs(t-fs[j])::text;hint:='Вычти меньшую частоту из большей.';
  when 3 then question:='Какой вывод точно следует из представленных данных?';good:=format('Всего наблюдений: %s.',n);opts:=array[good,format('Всего наблюдений: %s.',n+5),'Все наблюдения имеют одинаковый результат.','В любой другой выборке частоты обязательно будут такими же.'];hint:='Вывод должен следовать именно из имеющейся выборки, без необоснованных обобщений.';
  end case;
 end case;
 if opts is not null then
  fmt:='choice';
  select array_agg(o order by random()) into shuffled from (select distinct o from unnest(opts) as u(o)) u;
  answer:=array_position(shuffled,good)::text;
  select jsonb_agg(case when s=3 and k=1 then jsonb_build_object('formula',format('\frac{%s}{%s}',split_part(z,'/',1),split_part(z,'/',2))) else jsonb_build_object('text',z) end order by ord) into choicejson from unnest(shuffled) with ordinality as u(z,ord);
  explanation:=hint;
 else
  explanation:=hint;
  if fmt='plot' then explanation:=explanation||' Высоты слева направо: '||answer||'.';end if;
 end if;
 example:=case s when 1 then 'Например, из ряда 3, 1, 3 получаем 1, 3, 3.' when 2 then 'В ряду 2, 5, 2, 2 частота числа 2 равна 3.' when 3 then '3 наблюдения из 10 — это 0,3 или 30%.' when 4 then 'Если результат 2 встречался трижды, его абсолютная частота равна 3.' when 5 then 'Частоты 2, 4, 4 дают объём 10, а проценты — 20, 40, 40.' when 6 then 'Частоте 3 для значения 2 соответствует точка (2; 3).' else 'Если из 20 наблюдений 5 подходят под условие, это 25%.' end;
 return jsonb_build_object('id',gen_random_uuid()::text,'topic',s,'skill',k,'variant',v,'question',question,'format',fmt,'stimulus',stimulus,'options',choicejson,'answer',answer,'hint',hint,'example',example,'explanation',explanation);
end;$statq$;

-- 3 focused short exercises per rank; a ten-question independent test after them.
create or replace function mathoria.stat_batch(p_stage int,p_step int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $batch$
declare outj jsonb:='[]'; j int; s int; k int; v int; total int; plan int[];  q jsonb; sig text; tries int; prior text[]:=array[]::text[];
begin
 total:=case when p_step=4 then 10 else 4 end;
 if p_step=4 then select array_agg(z order by random()) into plan from generate_series(1,3) z;
 else plan:=array[1,2,3,1];end if;
 for j in 1..total loop
  if p_stage=8 then
   s:=case when p_step=4 then case when j<=7 then (array[1,3,6,2,5,4,7])[j] else (array[2,6,7])[j-7] end
     else case p_step when 1 then (array[1,2,3,2])[j] when 2 then (array[4,5,6,5])[j] else (array[7,3,6,7])[j] end end;
   k:=case when p_step=4 then (array[1,2,2,3,3,1,3,1,1,2])[j] else 1+(j%3) end;v:=floor(random()*3)::int;
  else
   s:=p_stage;
   if p_step=4 then k:=plan[1+(j-1)%3];v:=((j-1)/3)%3;
   else k:=p_step;v:=(j-1)%3;end if;
  end if;
  for tries in 1..60 loop
   q:=mathoria.stat_question(s,k,v);
   sig:=concat(q->>'question',q->'stimulus');
   exit when not sig=any(prior);
   -- Some conceptual items are fixed. Rotate the variant before generating again.
   v:=(v+1)%3;
  end loop;
  if sig=any(prior) then
   -- For the fourth short item, a repeated concept is intentional; choices are still shuffled.
   -- Avoid an infinite loop on a finite conceptual bank.
   null;
  end if;
  prior:=array_append(prior,sig);outj:=outj||jsonb_build_array(q);
 end loop;
 return outj;
end;$batch$;

create or replace function mathoria.stat_correct(q jsonb, submitted text) returns boolean
language plpgsql immutable set search_path=pg_catalog,mathoria as $check$
declare z text:=trim(coalesce(submitted,'')); f text:=q->>'format';
begin
 if length(z)>100 then return false;end if;
 if f in ('sequence','plot') then
  z:=regexp_replace(z,'[[:space:],;]+',' ','g');return z=q->>'answer';
 end if;
 if f='choice' then return z=q->>'answer';end if;
 z:=replace(z,',','.');
 if z ~ '^[+-]?[0-9]{1,8}([.][0-9]{1,8})?$' then return z::numeric=(q->>'answer')::numeric;end if;
 return false;
end;$check$;

create or replace function mathoria.stat_view(p mathoria.statistics_progress,r mathoria.statistics_attempts,p_receipt jsonb default null) returns jsonb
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
 insert into mathoria.statistics_attempts(account_id,stage,step,review,questions) values(a.id,p_stage,p_step,is_review,mathoria.stat_batch(p_stage,p_step)) returning * into r;
 return mathoria.stat_view(p,r);
end;$state$;

-- The first completed league attempt (successful or not) is eligible; no mini-lesson survey.
-- Save/skip exactly once, with server validation and no student-facing grading.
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

create or replace function public.mathoria_teacher_reflections(p_token text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,mathoria as $report$
declare a mathoria.accounts;
begin
 a:=mathoria.actor(p_token,'teacher');
 return coalesce((select jsonb_agg(to_jsonb(r) order by r.class_name,r.route,r.stage) from (
  select c.name class_name,f.route,f.stage,count(*) filter(where not f.skipped) respondents,count(*) filter(where f.skipped) skipped,
   case when count(*) filter(where not f.skipped)>=5 then round(avg((f.interest>=4)::int)*100) end interest,
   case when count(*) filter(where not f.skipped)>=5 then round(avg((f.understanding>=4)::int)*100) end understanding,
   case when count(*) filter(where not f.skipped)>=5 then round(avg((f.motivation>=4)::int)*100) end motivation
  from mathoria.reflections f join mathoria.classes c on c.id=f.class_id and c.school_id=f.school_id
  join mathoria.teacher_classes tc on tc.teacher_id=a.id and tc.school_id=f.school_id and tc.class_id=f.class_id and tc.subject='algebra'
  where f.school_id=a.school_id group by c.name,f.route,f.stage
 ) r),'[]'::jsonb);
end;$report$;
create or replace function public.mathoria_teacher_statistics(p_token text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,mathoria as $report$
declare a mathoria.accounts;
begin
 a:=mathoria.actor(p_token,'teacher');
 return coalesce((select jsonb_agg(jsonb_build_object('login',x.login,'class_name',c.name,'stage',coalesce(p.stage,1),'step',coalesce(p.step,1)) order by c.name,x.login)
 from mathoria.accounts x join mathoria.classes c on c.id=x.class_id
 join mathoria.teacher_classes tc on tc.teacher_id=a.id and tc.school_id=a.school_id and tc.class_id=x.class_id and tc.subject='algebra'
 left join mathoria.statistics_progress p on p.account_id=x.id where x.school_id=a.school_id and x.role='student' and not x.archived),'[]'::jsonb);
end;$report$;
revoke all on function mathoria.stat_question(int,int,int),mathoria.stat_batch(int,int),mathoria.stat_correct(jsonb,text),mathoria.stat_view(mathoria.statistics_progress,mathoria.statistics_attempts,jsonb) from public,anon,authenticated;
revoke all on function public.mathoria_statistics(text,text,int,int,uuid,text,text),public.mathoria_reflect(text,text,int,text,jsonb),public.mathoria_teacher_reflections(text),public.mathoria_teacher_statistics(text) from public,anon,authenticated;
grant execute on function public.mathoria_statistics(text,text,int,int,uuid,text,text),public.mathoria_reflect(text,text,int,text,jsonb),public.mathoria_teacher_reflections(text),public.mathoria_teacher_statistics(text) to anon;
commit;
select 'Mathoria v0.08 migration OK' as result;
