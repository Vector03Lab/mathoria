-- Mathoria 0.14a. Save each cafe shift; resume across reloads/devices.
-- Run the whole migration, including the rollback-only smoke scenario.
begin;
alter table mathoria.cafe_runs add column if not exists answers jsonb not null default '[]'::jsonb;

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
 if v_size>20 then raise exception 'Too many shifts';end if;
 for v_i in 0..v_size-1 loop
  if v_lives=0 then raise exception 'Answers after cafe closed';end if;
  v_question:=p_questions->v_i;v_stock:=p_answers->v_i;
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
 v_finish boolean:=false;v_done boolean;v_score int;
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
 into v_best,v_achievement;
 v_reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=v_today);
 v_meta:=jsonb_build_object('best',v_best,'perfect_done',v_achievement,'reward_today',v_reward);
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
   or coalesce(p_answers->>'shift','')!~'^[0-9]{1,2}$' then raise exception 'Invalid cafe checkpoint';end if;
  v_shift:=(p_answers->>'shift')::int;
  if v_shift not between 1 and 20 then raise exception 'Invalid cafe shift';end if;
  if v_shift<=v_size then
   -- First submission wins, even if another device repeats it with different stock.
   v_progress:=coalesce(r.result,mathoria.cafe_tally_v14a(r.questions,r.answers));
   return v_progress||v_meta||jsonb_build_object('id',r.id,'answers',r.answers,'result',r.result);
  end if;
  if v_shift<>v_size+1 or r.result is not null then raise exception 'Cafe shift out of sequence';end if;
  if jsonb_typeof(p_answers->'stock') is distinct from 'array' then raise exception 'Invalid stock';end if;
  r.answers:=r.answers||jsonb_build_array(p_answers->'stock');
  v_progress:=mathoria.cafe_tally_v14a(r.questions,r.answers);
  v_finish:=(v_progress->>'lives')::int=0 or (v_progress->>'shifts')::int=20;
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
 if v_finish then
  v_score:=(v_progress->>'score')::int;
  v_done:=(v_progress->>'perfect')::int=20;
  insert into mathoria.cafe_best as b(account_id,best,perfect_done) values(a.id,v_score,v_done)
   on conflict(account_id) do update set best=greatest(b.best,excluded.best),perfect_done=b.perfect_done or excluded.perfect_done
   returning best,perfect_done into v_best,v_achievement;
  if v_score>=30 then
   insert into mathoria.arcade_food(account_id,local_day) values(a.id,v_today) on conflict do nothing;
   v_earned:=found;
  end if;
  v_reward:=exists(select 1 from mathoria.arcade_food f where f.account_id=a.id and f.local_day=v_today);
  v_meta:=jsonb_build_object('best',v_best,'perfect_done',v_achievement,'reward_today',v_reward);
  r.result:=v_progress||v_meta||jsonb_build_object('earned',v_earned);
 end if;
 update mathoria.cafe_runs c set answers=r.answers,result=r.result where c.account_id=a.id and c.id=r.id;
 if p_action='finish' then return r.result;end if;
 return v_progress||v_meta||jsonb_build_object('id',r.id,'answers',r.answers,'result',r.result);
end;$cafe$;
revoke all on function mathoria.cafe_tally_v14a(jsonb,jsonb),public.mathoria_cafe(text,text,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.mathoria_cafe(text,text,uuid,jsonb) to anon;

-- Test with synthetic accounts, never real children. Roll back test data only.
savepoint cafe_resume_smoke;
do $smoke$
declare sc text;sid uuid;cid uuid;aid uuid;bid uuid;tok text;tok2 text;btok text;
 r jsonb;s jsonb;qs jsonb;stock jsonb;old_answer jsonb;runid uuid;newid uuid;i int;fail boolean;
begin
 select lpad(g::text,3,'0') into sc from generate_series(0,999) g where not exists(select 1 from mathoria.schools h where h.code=lpad(g::text,3,'0')) limit 1;
 insert into mathoria.schools(code,name) values(sc,'TEMP 014a') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0001','synthetic') returning id into bid;
 tok:=encode(extensions.gen_random_bytes(32),'hex');tok2:=encode(extensions.gen_random_bytes(32),'hex');btok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(tok2,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(btok,'sha256'),'hex'),bid,now()+interval '1 hour');
 -- Two devices have the same run, same generated questions, same confirmed checkpoints.
 r:=public.mathoria_cafe(tok,'start');runid:=(r->>'id')::uuid;
 if r->>'shifts'<>'0' or r->>'lives'<>'3' or (r->'questions'->0)?'need' then raise exception 'Initial state invalid';end if;
 select questions into qs from mathoria.cafe_runs where id=runid;
 fail:=false;begin perform public.mathoria_cafe(btok,'resume',runid);exception when raise_exception then fail:=true;end;if not fail then raise exception 'Foreign run accessible';end if;
 fail:=false;begin perform public.mathoria_cafe(tok,'checkpoint',runid,jsonb_build_object('shift',2,'stock',qs->1->'need'));exception when raise_exception then fail:=true;end;if not fail then raise exception 'Skipped shift accepted';end if;
 for i in 1..14 loop
  stock:=case when i=4 then to_jsonb(array_fill(0,array[jsonb_array_length(qs->(i-1)->'need')])) else qs->(i-1)->'need' end;
  r:=public.mathoria_cafe(tok,'checkpoint',runid,jsonb_build_object('shift',i,'stock',stock));
  if (r->>'shifts')::int<>i then raise exception 'Shift not saved';end if;
 end loop;
 if r->>'lives'<>'2' or r->>'perfect'<>'13' then raise exception 'Score/lives not preserved';end if;
 s:=public.mathoria_cafe(tok2,'start');
 if s->>'id'<>runid::text or s->'answers'<>r->'answers' or s->>'shifts'<>'14' or s->>'score'<>r->>'score' or s->>'lives'<>'2' then raise exception 'Resume at shift 15 failed';end if;
 if s->'questions'<>(select jsonb_agg(q-'need' order by ord) from jsonb_array_elements(qs) with ordinality j(q,ord)) then raise exception 'Questions changed on resume';end if;
 s:=public.mathoria_cafe(tok2,'status');
 if s->>'active'<>'true' or s->>'shifts'<>'14' then raise exception 'Resume status missing';end if;
 old_answer:=r->'answers'->3;
 s:=public.mathoria_cafe(tok2,'checkpoint',runid,jsonb_build_object('shift',4,'stock',qs->3->'need'));
 if s->'answers'->3<>old_answer or s->>'lives'<>'2' or s->>'score'<>r->>'score' then raise exception 'Duplicate overwrote saved answer';end if;
 fail:=false;begin perform public.mathoria_cafe(tok2,'finish',runid,'[]');exception when raise_exception then fail:=true;end;if not fail then raise exception 'Stale batch erased checkpoints';end if;
 for i in 15..20 loop
  r:=public.mathoria_cafe(tok2,'checkpoint',runid,jsonb_build_object('shift',i,'stock',qs->(i-1)->'need'));
 end loop;
 if r->'result'->>'shifts'<>'20' or r->'result'->>'earned'<>'true' or r->'result'->>'perfect'<>'19' or r->'result'->>'lives'<>'2' then raise exception 'Final result incorrect';end if;
 s:=public.mathoria_cafe(tok,'finish',runid);
 if s<>r->'result' then raise exception 'Duplicate finish changed result';end if;
 if public.mathoria_cafe(tok,'status')->>'active'<>'false' then raise exception 'Completed run remained active';end if;
 if public.mathoria_arcade(tok,'status')->>'reward_today'<>'true' then raise exception 'Shared reward missing';end if;
 r:=public.mathoria_cafe(tok,'start');newid:=(r->>'id')::uuid;
 if newid=runid or r->>'shifts'<>'0' then raise exception 'New attempt invalid';end if;
 select questions into qs from mathoria.cafe_runs where id=newid;
 fail:=false;begin perform public.mathoria_cafe(tok,'checkpoint',runid,jsonb_build_object('shift',1,'stock',qs->0->'need'));exception when raise_exception then fail:=true;end;if not fail then raise exception 'Old run overwrote new run';end if;
 fail:=false;begin perform public.mathoria_cafe(tok,'checkpoint',newid,'{"shift":1,"stock":[99,99,99]}');exception when raise_exception then fail:=true;end;if not fail then raise exception 'Excess portions accepted';end if;
 for i in 1..3 loop
  r:=public.mathoria_cafe(tok,'checkpoint',newid,jsonb_build_object('shift',i,'stock',to_jsonb(array_fill(0,array[jsonb_array_length(qs->(i-1)->'need')]))));
 end loop;
 if r->'result'->>'lives'<>'0' or r->'result'->>'shifts'<>'3' or r->'result'->>'earned'<>'false' then raise exception 'Loss did not close run';end if;
 r:=public.mathoria_cafe(tok,'start');newid:=(r->>'id')::uuid;
 select questions into qs from mathoria.cafe_runs where id=newid;
 for i in 1..4 loop
  r:=public.mathoria_cafe(tok,'checkpoint',newid,jsonb_build_object('shift',i,'stock',qs->(i-1)->'need'));
 end loop;
 s:=public.mathoria_cafe(tok,'finish',newid);
 if s->>'shifts'<>'4' or s->>'score'<>r->>'score' or s->>'earned'<>'false' then raise exception 'Manual finish/duplicate reward invalid';end if;
 if public.mathoria_cafe(btok,'status')->>'best'<>'0' then raise exception 'Foreign score changed';end if;
end;$smoke$;
rollback to savepoint cafe_resume_smoke;
release savepoint cafe_resume_smoke;
commit;
select 'Mathoria v0.14a cafe resume migration and smoke OK' as result;
