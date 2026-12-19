-- Run after 009_daily_and_statistics.sql. Synthetic records only, rolled back.
begin;
do $smoke$
declare sc text; sid uuid; cid uuid; cid2 uuid; aid uuid; bid uuid; tid uuid; tok text; btok text; ttok text;
 q jsonb; r jsonb; z jsonb; batch jsonb; prev jsonb; ans text; att uuid; qid text;
 i int; j int; k int; s int; v int; n int; fail boolean; today date; perfect jsonb;
begin
 select lpad(g::text,3,'0') into sc from generate_series(0,999) g where not exists(select 1 from mathoria.schools h where h.code=lpad(g::text,3,'0')) limit 1;
 insert into mathoria.schools(code,name) values(sc,'TEMP 009') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7У',7) returning id into cid2;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid2,'student','m'||sc||'z0001','synthetic') returning id into bid;
 insert into mathoria.accounts(school_id,role,login,password_hash) values(sid,'teacher','m'||sc||'z001','synthetic') returning id into tid;
 insert into mathoria.teacher_classes values(tid,sid,cid,'algebra');
 tok:=encode(extensions.gen_random_bytes(32),'hex');btok:=encode(extensions.gen_random_bytes(32),'hex');ttok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(btok,'sha256'),'hex'),bid,now()+interval '1 hour'),
 (encode(extensions.digest(ttok,'sha256'),'hex'),tid,now()+interval '1 hour');
 -- Test every new variant, 1260 generated examples.
 for s in 1..7 loop for k in 1..3 loop for v in 0..5 loop for i in 1..10 loop
  q:=mathoria.stat_question(s,k,v);ans:=q->>'answer';
  if q->>'question' is null or ans is null or not mathoria.stat_correct(q,ans) or mathoria.stat_correct(q,'wrong') then raise exception 'Invalid stat %,%,%',s,k,v;end if;
  if q->>'format'='choice' and (jsonb_array_length(q->'options')<>4 or ans::int not between 1 and 4) then raise exception 'Invalid options';end if;
  if q->>'format'='sequence' then
   select string_agg(y,' ' order by y::int) into ans from jsonb_array_elements_text(q->'stimulus'->'data') y;
   if ans<>q->>'answer' then raise exception 'Incorrect sorted answer';end if;
  end if;
 end loop;end loop;end loop;end loop;
 for s in 1..8 loop for k in 1..4 loop
  batch:=mathoria.stat_batch(s,k);n:=case when k=4 then 10 else 4 end;
  if jsonb_array_length(batch)<>n or (select count(distinct mathoria.stat_signature(y)) from jsonb_array_elements(batch) y)<>n then raise exception 'Duplicate or incomplete batch';end if;
 end loop;end loop;
 -- A failed mini-step ends; a restart gets an independent new attempt.
 r:=public.mathoria_statistics(tok,'start',1,1);att:=(r->>'id')::uuid;
 for i in 1..4 loop r:=public.mathoria_statistics(tok,'answer',1,1,att,r->'question'->>'id','wrong');end loop;
 if not (r->>'finished')::boolean or (r->>'passed')::boolean then raise exception 'Wrong answers did not finish';end if;
 select questions into prev from mathoria.statistics_attempts where id=att;
 r:=public.mathoria_statistics(tok,'restart',1,1,att);
 if r->>'id'=att::text then raise exception 'No new attempt';end if;
 select questions into batch from mathoria.statistics_attempts where id=(r->>'id')::uuid;
 if exists(select 1 from jsonb_array_elements(prev) a cross join jsonb_array_elements(batch) b where mathoria.stat_signature(a)=mathoria.stat_signature(b)) then raise exception 'Repeated visible task after restart';end if;
 -- Daily question pool exclusively distinct topics and four numeric choices.
 for i in 1..40 loop
  batch:=mathoria.daily_batch(date '2026-12-19');if (select count(distinct y->>'topic') from jsonb_array_elements(batch) y)<>5 then raise exception 'Daily topics not distinct';end if;
  if exists(select 1 from jsonb_array_elements(batch) y where (y->>'topic')::int>5) then raise exception 'Unfinished quarter included';end if;
  batch:=mathoria.daily_batch(date '2026-12-28');
  if (select count(distinct y->>'topic') from jsonb_array_elements(batch) y)<>5 then raise exception 'Daily topics not distinct II quarter';end if;
  for j in 1..6 loop
   q:=mathoria.daily_question(j);
   if jsonb_array_length(q->'options')<>4 or (q->>'answer')::int not between 1 and 4 or (select count(distinct y->>'text') from jsonb_array_elements(q->'options') y)<>4 then raise exception 'Invalid daily options';end if;
  end loop;
 end loop;
 r:=public.mathoria_daily(tok,'status');if r->>'id' is not null then raise exception 'Status created an attempt';end if;
 r:=public.mathoria_daily(tok,'start');att:=(r->>'id')::uuid;
 z:=public.mathoria_daily(tok,'start');if z->>'id'<>att::text then raise exception 'Second daily attempt';end if;
 fail:=false;begin perform public.mathoria_daily(btok,'answer',att,r->'question'->>'id',1);exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Another student accessed attempt';end if;
 for i in 1..5 loop
  q:=r->'question';qid:=q->>'id';
  if qid is null or q ?| array['answer','hint','explanation','example'] or r ? 'review' then raise exception 'Answer leaked before completion';end if;
  select questions->(i-1)->>'answer' into ans from mathoria.daily_attempts where id=att;
  r:=public.mathoria_daily(tok,'answer',att,qid,ans::int);
  z:=public.mathoria_daily(tok,'answer',att,qid,1);if z->>'count'<>i::text then raise exception 'Duplicate answer advanced count';end if;
 end loop;
 if not (r->>'finished')::boolean or r->>'score'<>'5' or jsonb_array_length(r->'review')<>5 or r->'streak'->>'current'<>'1' then raise exception 'Daily result incorrect: %',r;end if;
 z:=public.mathoria_daily(tok,'start');if z->>'id'<>att::text or z->>'score'<>'5' then raise exception 'Completed attempt changed';end if;
 z:=public.mathoria_teacher_daily(ttok);if jsonb_array_length(z)<>1 or z->0->>'score'<>'5' then raise exception 'Teacher scope/result invalid';end if;
 fail:=false;begin perform public.mathoria_teacher_daily(tok);exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Student teacher report access';end if;
 -- Independent calendar fixture: Friday, optional Saturday, Monday, missed Tuesday, Wednesday.
 today:=date '2026-01-07';perfect:='[{"correct":true},{"correct":true},{"correct":true},{"correct":true},{"correct":true}]';
 batch:=mathoria.daily_batch(today);
 insert into mathoria.daily_attempts(account_id,school_id,class_id,local_day,questions,answers,finished_at)
 select bid,sid,cid2,d,batch,perfect,now() from unnest(array[date '2026-01-02',date '2026-01-03',date '2026-01-05',date '2026-01-07']) d;
 if mathoria.daily_streak(bid,date '2026-01-05')->>'current'<>'3' or mathoria.daily_streak(bid,date '2026-01-06')->>'current'<>'3' or mathoria.daily_streak(bid,today)->>'current'<>'1' or mathoria.daily_streak(bid,today)->>'best'<>'3' then raise exception 'Incorrect streak calendar';end if;
end;$smoke$;
rollback;
select 'Mathoria v0.09 smoke OK' as result;
