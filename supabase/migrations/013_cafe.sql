-- Mathoria v0.13: additive café arcade and combined smoke test.
-- Run the ENTIRE file in a new Supabase SQL Editor query.
begin;

create table if not exists mathoria.cafe_runs(
 account_id uuid primary key references mathoria.accounts(id),
 id uuid not null unique default gen_random_uuid(),
 questions jsonb not null,
 result jsonb,
 started_at timestamptz not null default clock_timestamp()
);
create table if not exists mathoria.cafe_best(
 account_id uuid primary key references mathoria.accounts(id),
 best int not null default 0 check (best>=0),
 perfect_done boolean not null default false
);
alter table mathoria.cafe_runs enable row level security;
alter table mathoria.cafe_best enable row level security;
revoke all on mathoria.cafe_runs,mathoria.cafe_best from public,anon,authenticated;

-- Food ids are stable 1..4; kitchen and order display permutations are independent.
create or replace function mathoria.cafe_question(p_round int)
returns jsonb language plpgsql volatile set search_path=pg_catalog,mathoria as $q$
declare
 v_mode text; v_total int; v_kind int:=4; v_freq int[]; v_orders int[]:='{}';
 v_display int[]; v_kitchen int[]; v_left int; v_id int; v_i int; v_j int;
 v_target int:=0; v_forced int:=0; v_missing int; v_entries jsonb:='[]'; v_value int;
begin
 if p_round is null or p_round not between 1 and 20 then raise exception 'Invalid cafe shift';end if;
 if p_round<=3 then v_mode:='tickets';v_kind:=case when p_round=3 then 4 else 3 end;v_total:=6+2*p_round;
 elsif p_round<=6 then v_mode:='absolute';v_total:=12+2*(p_round-3);
 elsif p_round<=9 then v_mode:='percent';v_total:=(array[20,25,50])[p_round-6];
  -- Examples where interchanging p and N is useful: 30% of 20, 16% of 25, 18% of 50.
  v_forced:=(array[6,4,9])[p_round-6];
 elsif p_round<=12 then v_mode:='ratio';v_total:=(array[20,25,50])[p_round-9];
 elsif p_round<=15 then v_mode:='missing';v_total:=20+2*(p_round-13);
 elsif p_round<=18 then v_mode:='polygon';v_total:=18+2*(p_round-16);
 else
  v_mode:=(array['percent','ratio','missing','polygon'])[1+floor(random()*4)::int];
  v_total:=case when v_mode in ('percent','ratio') then (array[20,25,50])[1+floor(random()*3)::int] else 24 end;
 end if;
 v_freq:=array_fill(1,array[v_kind]);
 v_left:=v_total-v_kind;
 if v_forced>0 then
  v_target:=1+floor(random()*v_kind)::int;
  v_freq[v_target]:=v_forced;v_left:=v_left-v_forced+1;
 end if;
 for v_i in 1..v_left loop
  v_id:=1+floor(random()*v_kind)::int;
  while v_id=v_target loop v_id:=1+floor(random()*v_kind)::int;end loop;
  v_freq[v_id]:=v_freq[v_id]+1;
 end loop;
 select array_agg(i order by random()) into v_display from generate_series(1,v_kind) as g(i);
 select array_agg(i order by random()) into v_kitchen from generate_series(1,v_kind) as g(i);
 if v_kitchen=v_display then v_kitchen:=array_append(v_kitchen[2:v_kind],v_kitchen[1]);end if;
 if v_mode='polygon' then
  select array_agg(i order by i) into v_display from generate_series(1,v_kind) as g(i);
  if v_kitchen=v_display then v_kitchen:=array_append(v_kitchen[2:v_kind],v_kitchen[1]);end if;
 end if;
 v_missing:=1+floor(random()*v_kind)::int;
 for v_i in 1..v_kind loop
  v_id:=v_display[v_i];
  v_value:=case when v_mode in ('percent','ratio') then v_freq[v_id]*100/v_total
   when v_mode='missing' and v_id=v_missing then null else v_freq[v_id] end;
  v_entries:=v_entries||jsonb_build_array(jsonb_build_object('id',v_id,'value',v_value));
  for v_j in 1..v_freq[v_i] loop v_orders:=array_append(v_orders,v_i);end loop;
 end loop;
 select array_agg(i order by random()) into v_orders from unnest(v_orders) as u(i);
 return jsonb_build_object('mode',v_mode,'total',v_total,'need',v_freq,'kitchen',v_kitchen,
   'entries',case when v_mode='tickets' then '[]'::jsonb else v_entries end,
   'orders',case when v_mode='tickets' then to_jsonb(v_orders) else '[]'::jsonb end,
   'time',case when v_mode='tickets' then 30 when v_mode in ('absolute','missing','polygon') then 35 else 45 end);
end;$q$;

create or replace function public.mathoria_cafe(p_token text,p_action text default 'status',p_run uuid default null,p_answers jsonb default null)
returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $cafe$
declare
 a mathoria.accounts;r mathoria.cafe_runs;
 v_today date; v_best int; v_achievement boolean; v_reward boolean; v_earned boolean:=false;
 v_questions jsonb; v_question jsonb; v_stock jsonb; v_size int; v_i int; v_j int; v_kind int;
 v_portion int; v_total int; v_need int; v_sum int; v_served int; v_lives int:=3;
 v_score int:=0; v_guests int:=0; v_perfect int:=0; v_done boolean;
begin
 if p_action is null or p_action not in ('status','start','finish') then raise exception 'Invalid cafe action';end if;
 a:=mathoria.actor(p_token,'student');
 v_today:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
 if p_action='status' then
  select coalesce((select b.best from mathoria.cafe_best b where b.account_id=a.id),0),
         coalesce((select b.perfect_done from mathoria.cafe_best b where b.account_id=a.id),false)
  into v_best,v_achievement;
  return jsonb_build_object('best',v_best,'perfect_done',v_achievement,'reward_today',exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=v_today));
 end if;
 -- Serialize across devices and across both arcade reward paths.
 select * into a from mathoria.accounts where id=a.id and not archived for update;
 if a.id is null or a.role<>'student' then raise exception 'Access denied';end if;
 if p_action='start' then
  select jsonb_agg(mathoria.cafe_question(i) order by i) into v_questions from generate_series(1,20) as g(i);
  insert into mathoria.cafe_runs(account_id,id,questions) values(a.id,gen_random_uuid(),v_questions)
   on conflict(account_id) do update set id=excluded.id,questions=excluded.questions,result=null,started_at=clock_timestamp()
   returning * into r;
  select jsonb_agg(q-'need' order by i) into v_questions from jsonb_array_elements(r.questions) with ordinality as j(q,i);
  return jsonb_build_object('id',r.id,'questions',v_questions);
 end if;
 select * into r from mathoria.cafe_runs c where c.account_id=a.id and c.id=p_run for update;
 if r.id is null then raise exception 'Cafe attempt not found';end if;
 if r.result is not null then return r.result;end if;
 if p_answers is null or jsonb_typeof(p_answers)<>'array' then raise exception 'Invalid cafe answers';end if;
 v_size:=jsonb_array_length(p_answers);
 if v_size>20 then raise exception 'Too many shifts';end if;
 for v_i in 0..v_size-1 loop
  if v_lives=0 then raise exception 'Answers after cafe closed';end if;
  v_question:=r.questions->v_i;v_stock:=p_answers->v_i;
  v_kind:=jsonb_array_length(v_question->'need');v_total:=(v_question->>'total')::int;
  if jsonb_typeof(v_stock)<>'array' then raise exception 'Invalid stock';end if;
  if jsonb_array_length(v_stock)<>v_kind then raise exception 'Invalid stock size';end if;
  v_sum:=0;v_served:=0;
  for v_j in 0..v_kind-1 loop
   if jsonb_typeof(v_stock->v_j)<>'number' or (v_stock->>v_j)!~'^[0-9]{1,2}$' then raise exception 'Invalid portion';end if;
   v_portion:=(v_stock->>v_j)::int;v_need:=(v_question->'need'->>v_j)::int;
   v_sum:=v_sum+v_portion;v_served:=v_served+least(v_portion,v_need);
  end loop;
  if v_sum>v_total then raise exception 'Too many portions';end if;
  v_guests:=v_guests+v_served;v_score:=v_score+v_served;
  if v_served=v_total then v_perfect:=v_perfect+1;v_score:=v_score+5;
  else v_lives:=v_lives-1;end if;
 end loop;
 v_done:=v_size=20 and v_perfect=20;
 insert into mathoria.cafe_best as b(account_id,best,perfect_done) values(a.id,v_score,v_done)
 on conflict(account_id) do update set best=greatest(b.best,excluded.best),perfect_done=b.perfect_done or excluded.perfect_done
 returning best,perfect_done into v_best,v_achievement;
 -- Shared daily extra food: at most one portion across ALL arcades.
 if v_score>=30 then
  insert into mathoria.arcade_food(account_id,local_day) values(a.id,v_today) on conflict do nothing;
  v_earned:=found;
 end if;
 v_reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=v_today);
 r.result:=jsonb_build_object('score',v_score,'best',v_best,'guests',v_guests,'perfect',v_perfect,'shifts',v_size,'lives',v_lives,'perfect_done',v_achievement,'earned',v_earned,'reward_today',v_reward);
 update mathoria.cafe_runs set result=r.result where account_id=a.id;
 return r.result;
end;$cafe$;

revoke all on function mathoria.cafe_question(int),public.mathoria_cafe(text,text,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.mathoria_cafe(text,text,uuid,jsonb) to anon;

-- Atomic migration smoke. Synthetic rows are rolled back before commit.
savepoint cafe_smoke;
do $smoke$
declare sc text;sid uuid;cid uuid;aid uuid;bid uuid;tid uuid;tok text;btok text;ttok text;
 r jsonb;q jsonb;qs jsonb;ans jsonb;runid uuid;v_i int;v_j int;v_k int;v_n int;v_sum int;v_id int;v_val int;v_expected int;fail boolean;
begin
 for v_i in 1..20 loop
  for v_j in 1..30 loop
   q:=mathoria.cafe_question(v_i);v_n:=(q->>'total')::int;
   select sum(x::int) into v_sum from jsonb_array_elements_text(q->'need') as t(x);
   if v_sum<>v_n then raise exception 'Cafe total invalid';end if;
   v_k:=jsonb_array_length(q->'need');
   if (select count(distinct x) from jsonb_array_elements_text(q->'kitchen') as t(x))<>v_k then raise exception 'Cafe kitchen invalid';end if;
   if q->>'mode'='tickets' then
    if jsonb_array_length(q->'orders')<>v_n then raise exception 'Ticket count invalid';end if;
    for v_id in 1..v_k loop
     select count(*) into v_sum from jsonb_array_elements_text(q->'orders') as t(x) where x::int=v_id;
     if v_sum<>(q->'need'->>(v_id-1))::int then raise exception 'Ticket frequency invalid';end if;
    end loop;
   else
    if jsonb_array_length(q->'entries')<>v_k then raise exception 'Entries invalid';end if;
    for v_id in 1..v_k loop
     select (e->>'value')::int into v_val from jsonb_array_elements(q->'entries') as t(e) where (e->>'id')::int=v_id;
     if v_val is null and q->>'mode'<>'missing' then raise exception 'Unexpected missing entry';end if;
     if v_val is not null then
      v_expected:=(q->'need'->>(v_id-1))::int;
      if q->>'mode' in ('percent','ratio') then
       if v_val*v_n<>v_expected*100 then raise exception 'Noninteger percent';end if;
      elsif v_val<>v_expected then raise exception 'Absolute value invalid';end if;
     end if;
    end loop;
    if q->>'mode'='missing' and (select count(*) from jsonb_array_elements(q->'entries') as t(e) where e->>'value' is null)<>1 then raise exception 'Missing frequency count';end if;
   end if;
  end loop;
 end loop;
 select lpad(g::text,3,'0') into sc from generate_series(0,999) g where not exists(select 1 from mathoria.schools h where h.code=lpad(g::text,3,'0')) limit 1;
 insert into mathoria.schools(code,name) values(sc,'TEMP 013') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0001','synthetic') returning id into bid;
 insert into mathoria.accounts(school_id,role,login,password_hash) values(sid,'teacher','m'||sc||'z001','synthetic') returning id into tid;
 tok:=encode(extensions.gen_random_bytes(32),'hex');btok:=encode(extensions.gen_random_bytes(32),'hex');ttok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(btok,'sha256'),'hex'),bid,now()+interval '1 hour'),
 (encode(extensions.digest(ttok,'sha256'),'hex'),tid,now()+interval '1 hour');
 r:=public.mathoria_cafe(tok,'status');if r->>'best'<>'0' then raise exception 'Initial record';end if;
 r:=public.mathoria_cafe(tok,'start');runid:=(r->>'id')::uuid;
 if jsonb_array_length(r->'questions')<>20 or ((r->'questions'->0) ? 'need') then raise exception 'Public questions invalid';end if;
 fail:=false;begin perform public.mathoria_cafe(btok,'finish',runid,'[]');exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Foreign cafe accessible';end if;
 select questions into qs from mathoria.cafe_runs where id=runid;
 select jsonb_agg(q0->'need' order by i) into ans from jsonb_array_elements(qs) with ordinality as t(q0,i);
 r:=public.mathoria_cafe(tok,'finish',runid,ans);
 if r->>'perfect'<>'20' or r->>'lives'<>'3' or r->>'perfect_done'<>'true' or r->>'earned'<>'true' then raise exception 'Perfect game incorrect';end if;
 if (r->>'score')::int<>(r->>'guests')::int+100 then raise exception 'Cafe score incorrect';end if;
 q:=public.mathoria_cafe(tok,'finish',runid,'[]');if q<>r then raise exception 'Duplicate submission changed result';end if;
 if (public.mathoria_arcade(tok,'status')->>'reward_today')<>'true' then raise exception 'Shared reward missing';end if;
 if (public.mathoria_arcade(tok,'status')->>'best')<>'0' then raise exception 'Lines record modified';end if;
 if (public.mathoria_cafe(btok,'status')->>'best')<>'0' then raise exception 'Other student record modified';end if;
 r:=public.mathoria_cafe(tok,'start');runid:=(r->>'id')::uuid;
 select questions into qs from mathoria.cafe_runs where id=runid;
 fail:=false;begin perform public.mathoria_cafe(tok,'finish',runid,'[[99,99,99]]');exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Excessive portions accepted';end if;
 select jsonb_agg(q0->'need' order by i) into ans from jsonb_array_elements(qs) with ordinality as t(q0,i) where i<=4;
 r:=public.mathoria_cafe(tok,'finish',runid,ans);
 if (r->>'score')::int<30 or r->>'earned'<>'false' then raise exception 'Duplicate daily reward';end if;
 r:=public.mathoria_cafe(tok,'start');runid:=(r->>'id')::uuid;
 select questions into qs from mathoria.cafe_runs where id=runid;
 ans:='[]';for v_i in 0..2 loop
  v_k:=jsonb_array_length(qs->v_i->'need');
  ans:=ans||jsonb_build_array(to_jsonb(array_fill(0,array[v_k])));
 end loop;
 r:=public.mathoria_cafe(tok,'finish',runid,ans);
 if r->>'score'<>'0' or r->>'lives'<>'0' or r->>'earned'<>'false' or r->>'perfect_done'<>'true' then raise exception 'Three errors or saved achievement invalid';end if;
 fail:=false;begin perform public.mathoria_cafe(ttok,'start');exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Teacher may not play';end if;
end;$smoke$;
rollback to savepoint cafe_smoke;
release savepoint cafe_smoke;
commit;
select 'Mathoria v0.13 cafe migration and smoke OK' as result;
