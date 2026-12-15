-- Optional check AFTER 004. Run the whole file, not a selected fragment.
-- All synthetic records are rolled back, including when any check raises an error.
begin;
do $$
declare sc text; sid uuid; cid uuid; aid uuid; tok text; res jsonb; q jsonb; qid text; oldqid text; ans text; i int; j int; rejected boolean;
begin
 select lpad(n::text,3,'0') into sc from generate_series(0,999) n where not exists(select 1 from mathoria.schools s where s.code=lpad(n::text,3,'0')) limit 1;
 if sc is null then raise exception 'No free synthetic school code';end if;
 insert into mathoria.schools(code,name) values(sc,'TEMP v0.04 test') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic-not-a-real-password') returning id into aid;
 tok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values(encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour');
 for i in 1..8 loop
  for j in 1..40 loop
   q:=mathoria.power_question_v4(i);
   if q->>'question' is null or q->>'answer' is null or q->>'answer' !~ '^-?[0-9]+$' or q->>'hint' is null or q->>'example' is null then raise exception 'Invalid generated question, stage %',i;end if;
  end loop;
 end loop;
 res:=public.mathoria_power_v4(tok,'status',null,null,null);
 if (res->>'stage')::int is distinct from 1 then raise exception 'Initial stage';end if;
 rejected:=false;
 begin perform public.mathoria_power_v4(tok,'next',2,null,null);exception when raise_exception then if sqlerrm='Stage locked' then rejected:=true;else raise;end if;end;
 if not rejected then raise exception 'Locked level was accessible';end if;
 res:=public.mathoria_power_v4(tok,'next',1,null,null);qid:=res->'question'->>'id';
 if (res->'question') ?| array['answer','hint','example','explanation'] then raise exception 'Question leaks answer';end if;
 res:=public.mathoria_power_v4(tok,'hint',1,null,qid);
 if (res->>'hint_step')::int is distinct from 1 or res->>'hint' is null then raise exception 'Hint step 1';end if;
 res:=public.mathoria_power_v4(tok,'hint',1,null,qid);
 if (res->>'hint_step')::int is distinct from 2 or res->>'example' is null then raise exception 'Hint step 2';end if;
 select pending->>'answer' into ans from mathoria.power_progress where account_id=aid;
 res:=public.mathoria_power_v4(tok,'answer',1,ans,qid);
 if (res->'feedback'->>'correct')::boolean is distinct from true or (res->'feedback'->>'independent')::boolean is distinct from false then raise exception 'Assisted answer counted';end if;
 for i in 1..9 loop
  res:=public.mathoria_power_v4(tok,'next',1,null,null);qid:=res->'question'->>'id';
  select pending->>'answer' into ans from mathoria.power_progress where account_id=aid;
  res:=public.mathoria_power_v4(tok,'answer',1,ans,qid);
  if i<9 and (res->>'stage')::int is distinct from 1 then raise exception 'Premature advancement';end if;
 end loop;
 if (res->>'stage')::int is distinct from 2 or (res->>'passed')::boolean is distinct from true or jsonb_array_length(res->'history')<>10 then raise exception 'Advancement failed';end if;
 res:=public.mathoria_power_v4(tok,'answer',1,'999999999',qid);
 if (res->>'stage')::int is distinct from 2 or (res->>'passed')::boolean is distinct from true then raise exception 'Duplicate request not idempotent';end if;
 res:=public.mathoria_power_v4(tok,'next',2,null,null);oldqid:=res->'question'->>'id';
 res:=public.mathoria_power_v4(tok,'next',1,null,null);qid:=res->'question'->>'id';
 if (res->>'review')::boolean is distinct from true then raise exception 'Review not recognized';end if;
 select pending->>'answer' into ans from mathoria.power_review where account_id=aid and stage=1;
 res:=public.mathoria_power_v4(tok,'answer',1,ans,qid);
 res:=public.mathoria_power_v4(tok,'next',2,null,null);
 if res->'question'->>'id' is distinct from oldqid or (res->>'stage')::int is distinct from 2 then raise exception 'Review affected main route';end if;
 -- Fail a complete attempt and verify that next cannot silently reset it.
 update mathoria.power_progress set history='[]',details='[]',pending=null,assisted=false,last_feedback=null where account_id=aid;
 for i in 1..10 loop
  res:=public.mathoria_power_v4(tok,'next',2,null,null);qid:=res->'question'->>'id';
  res:=public.mathoria_power_v4(tok,'answer',2,'999999999',qid);
 end loop;
 if not (res->>'finished')::boolean or (res->>'passed')::boolean then raise exception 'Failed attempt not finished';end if;
 res:=public.mathoria_power_v4(tok,'next',2,null,null);
 if not (res->>'finished')::boolean then raise exception 'Unexpected reset';end if;
 res:=public.mathoria_power_v4(tok,'next',2,null,qid);
 if jsonb_array_length(res->'history')<>0 or res->'question' is null then raise exception 'Retry failed';end if;
 rejected:=false;
 begin perform public.mathoria_power_v4('invalid-token','status',null,null,null);exception when raise_exception then if sqlerrm='Access denied' then rejected:=true;else raise;end if;end;
 if not rejected then raise exception 'Invalid token accepted';end if;
end;$$;
rollback;
select 'Mathoria v0.04b smoke: OK (test data rolled back)' as result;
