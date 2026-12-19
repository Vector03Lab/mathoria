-- AFTER 008_statistics.sql. All synthetic records rolled back.
begin;
do $smoke$
declare sc text; sid uuid; cid uuid; aid uuid; bid uuid; tid uuid; tok text; other_tok text; ttok text;
 r jsonb; q jsonb; qid text; z jsonb; ans text; att uuid; oldatt uuid; s int; k int; v int; i int; j int; l int; fail boolean;
begin
 select lpad(n::text,3,'0') into sc from generate_series(0,999) n where not exists(select 1 from mathoria.schools z where z.code=lpad(n::text,3,'0')) limit 1;
 if sc is null then raise exception 'No synthetic school code';end if;
 insert into mathoria.schools(code,name) values(sc,'TEMP 008') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0001','synthetic') returning id into bid;
 insert into mathoria.accounts(school_id,role,login,password_hash) values(sid,'teacher','m'||sc||'z001','synthetic') returning id into tid;
 tok:=encode(extensions.gen_random_bytes(32),'hex');other_tok:=encode(extensions.gen_random_bytes(32),'hex');ttok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(other_tok,'sha256'),'hex'),bid,now()+interval '1 hour'),
 (encode(extensions.digest(ttok,'sha256'),'hex'),tid,now()+interval '1 hour');
 -- 7*3*3*15 = 945 randomized generator checks (all formats).
 for s in 1..7 loop for k in 1..3 loop for v in 0..2 loop for i in 1..15 loop
  q:=mathoria.stat_question(s,k,v);ans:=q->>'answer';
  if q->>'question' is null or ans is null or q->>'hint' is null or not mathoria.stat_correct(q,ans) or mathoria.stat_correct(q,'not an answer') then raise exception 'Invalid template %,%,%',s,k,v;end if;
  if q->>'format'='choice' and ((ans::int) not between 1 and jsonb_array_length(q->'options')) then raise exception 'Invalid option';end if;
  if q->'stimulus' ? 'plot' and (array_length(string_to_array(ans,' '),1)<>4) then raise exception 'Invalid plot';end if;
 end loop;end loop;end loop;end loop;
 r:=public.mathoria_statistics(tok,'status');
 if r->>'stage'<>'1' or r->>'step'<>'1' then raise exception 'Initial state';end if;
 fail:=false;
 begin perform public.mathoria_statistics(tok,'start',1,4);exception when raise_exception then if sqlerrm='Stage locked' then fail:=true;else raise;end if;end;
 if not fail then raise exception 'Final accessible without mini lessons';end if;
 r:=public.mathoria_reflect(tok,'algebra-2-4',1,'save','[5,5,5]');
 if (r->>'eligible')::boolean then raise exception 'Reflection early';end if;
 -- Finish 24 mini steps and 8 final tests. First mini fails, Legend 9/10 fails.
 for s in 1..8 loop for k in 1..4 loop
  l:=case when k=4 then 10 else 4 end;
  r:=public.mathoria_statistics(tok,'start',s,k);att:=(r->>'id')::uuid;
  if s=1 and k=1 then
   -- Verify first wrong attempt stops and is restartable. Other student cannot answer it.
   fail:=false;begin perform public.mathoria_statistics(other_tok,'answer',s,k,att,r->'question'->>'id','0');exception when raise_exception then if sqlerrm='Attempt not found' then fail:=true;else raise;end if;end;
   if not fail then raise exception 'Attempt owned by another student accessible';end if;
   for j in 1..4 loop
    qid:=r->'question'->>'id';
    r:=public.mathoria_statistics(tok,'answer',s,k,att,qid,'invalid');
   end loop;
   if not (r->>'finished')::boolean or (r->>'passed')::boolean or r->>'step'<>'1' then raise exception 'Failed mini not ended';end if;
   oldatt:=att;r:=public.mathoria_statistics(tok,'restart',s,k,att);att:=(r->>'id')::uuid;
   if oldatt=att then raise exception 'No new attempt';end if;
   z:=public.mathoria_statistics(tok,'restart',s,k,oldatt);
   if z->>'id'<>att::text then raise exception 'Duplicate restart';end if;
  end if;
  for j in 1..l loop
   q:=r->'question';qid:=q->>'id';
   if qid is null or q ?| array['answer','hint','example','explanation'] then raise exception 'Missing question or leaked answer';end if;
   select questions->(j-1)->>'answer' into ans from mathoria.statistics_attempts where id=att;
   if s=1 and k=1 and j=1 then
    r:=public.mathoria_statistics(tok,'hint',s,k,att,qid);
    if r->>'hint_step'<>'1' then raise exception 'Missing hint';end if;
   end if;
   if s=8 and k=4 and j=1 then ans:='invalid';end if;
   r:=public.mathoria_statistics(tok,'answer',s,k,att,qid,ans);
   z:=public.mathoria_statistics(tok,'answer',s,k,att,qid,'invalid');
   if z->'receipt' is distinct from r->'receipt' or jsonb_array_length(z->'marks')<>j then raise exception 'Duplicate answer changed result';end if;
   if s=1 and k=1 and j=1 and r->'receipt'->>'mark'<>'hint' then raise exception 'Hint marked independent';end if;
   if j<l and (r->>'finished')::boolean then raise exception 'Premature completion';end if;
  end loop;
  if s=8 and k=4 then
   if (r->>'passed')::boolean or r->>'stage'<>'8' then raise exception 'Legend accepted 9/10';end if;
   r:=public.mathoria_statistics(tok,'restart',s,k,att);att:=(r->>'id')::uuid;
   for j in 1..10 loop
    qid:=r->'question'->>'id';select questions->(j-1)->>'answer' into ans from mathoria.statistics_attempts where id=att;
    r:=public.mathoria_statistics(tok,'answer',s,k,att,qid,ans);
   end loop;
  end if;
  if not (r->>'finished')::boolean or not (r->>'passed')::boolean then raise exception 'Pass failure %, %',s,k;end if;
  if k<4 and ((r->>'stage')::int<>s or (r->>'step')::int<>k+1) then raise exception 'Invalid mini advance';end if;
  if k=4 then
    if (r->>'stage')::int<>s+1 then raise exception 'Invalid rank advance';end if;
    if s=1 then
     r:=public.mathoria_reflect(tok,'algebra-2-4',s,'save','[4,3,5]');
     if not (r->>'done')::boolean then raise exception 'Reflection not stored';end if;
     r:=public.mathoria_reflect(tok,'algebra-2-4',s,'save','[1,1,1]');
     if (select interest from mathoria.reflections where account_id=aid and route='algebra-2-4' and stage=1)<>4 then raise exception 'Reflection overwritten';end if;
    elsif s=2 then
     r:=public.mathoria_reflect(tok,'algebra-2-4',s,'skip');
     if not (r->>'skipped')::boolean then raise exception 'Skip failed';end if;
    end if;
  end if;
 end loop;end loop;
 if exists(select 1 from mathoria.power_progress where account_id=aid) or exists(select 1 from mathoria.monomial_progress where account_id=aid) then raise exception 'Other routes modified';end if;
 if jsonb_array_length(public.mathoria_teacher_statistics(ttok))<>0 or jsonb_array_length(public.mathoria_teacher_reflections(ttok))<>0 then raise exception 'Unassigned report visible';end if;
 insert into mathoria.teacher_classes(teacher_id,school_id,class_id,subject) values(tid,sid,cid,'algebra');
 r:=public.mathoria_teacher_statistics(ttok);
 if jsonb_array_length(r)<>2 or (r->0->>'stage')::int<>9 then raise exception 'Teacher statistics incorrect';end if;
 r:=public.mathoria_teacher_reflections(ttok);
 if jsonb_array_length(r)<>2 or r->0->>'interest' is not null or r->0 ? 'login' then raise exception 'Reflection privacy error';end if;
 fail:=false;begin perform public.mathoria_teacher_reflections(tok);exception when raise_exception then if sqlerrm='Access denied' then fail:=true;else raise;end if;end;
 if not fail then raise exception 'Student accessed report';end if;
end;$smoke$;
rollback;
select 'Mathoria v0.08 smoke: OK (test data rolled back)' as result;
