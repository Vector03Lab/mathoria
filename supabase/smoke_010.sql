-- After v0.10 migration. All test data rolled back.
begin;
do $smoke$
declare sc text;sid uuid;cid uuid;aid uuid;bid uuid;tid uuid;tok text;btok text;ttok text;
 r jsonb; q jsonb; d date; tm timestamptz; p mathoria.student_pet; i int; j int; k int; fail boolean;
begin
 select lpad(g::text,3,'0') into sc from generate_series(0,999) g where not exists(select 1 from mathoria.schools h where h.code=lpad(g::text,3,'0')) limit 1;
 if sc is null then raise exception 'No synthetic school code';end if;
 insert into mathoria.schools(code,name) values(sc,'TEMP 010') returning id into sid;
 insert into mathoria.classes(school_id,name,grade) values(sid,'7Т',7) returning id into cid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0000','synthetic') returning id into aid;
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(sid,cid,'student','m'||sc||'z0001','synthetic') returning id into bid;
 insert into mathoria.accounts(school_id,role,login,password_hash) values(sid,'teacher','m'||sc||'z001','synthetic') returning id into tid;
 tok:=encode(extensions.gen_random_bytes(32),'hex');btok:=encode(extensions.gen_random_bytes(32),'hex');ttok:=encode(extensions.gen_random_bytes(32),'hex');
 insert into mathoria.sessions(token_hash,account_id,expires_at) values
 (encode(extensions.digest(tok,'sha256'),'hex'),aid,now()+interval '1 hour'),
 (encode(extensions.digest(btok,'sha256'),'hex'),bid,now()+interval '1 hour'),
 (encode(extensions.digest(ttok,'sha256'),'hex'),tid,now()+interval '1 hour');
 r:=public.mathoria_home(tok);
 if r->>'route' is not null or r->>'stage'<>'1' or r->'pet'->>'adopted'<>'false' then raise exception 'Initial home invalid';end if;
 insert into mathoria.monomial_progress(account_id,stage) values(aid,4);
 r:=public.mathoria_home(tok,'algebra-1-3');
 if r->>'route'<>'algebra-1-3' or r->>'stage'<>'4' then raise exception 'Home progress mismatch';end if;
 r:=public.mathoria_home(tok);if r->>'route'<>'algebra-1-3' then raise exception 'Last route lost';end if;
 r:=public.mathoria_home(btok);if r->>'route' is not null then raise exception 'Another student route leaked';end if;
 fail:=false;begin perform public.mathoria_home(tok,'algebra-8-9');exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Invalid route accepted';end if;
 r:=public.mathoria_pet(tok);if r->>'adopted'<>'false' then raise exception 'Initial pet invalid';end if;
 fail:=false;begin perform public.mathoria_pet(tok,'feed');exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Feed before adoption';end if;
 r:=public.mathoria_pet(tok,'adopt');if r->>'adopted'<>'true' or r->>'level'<>'0' or r->>'food'<>'1' then raise exception 'Adoption invalid';end if;
 select adopted_at into tm from mathoria.student_pet where account_id=aid;
 perform public.mathoria_pet(tok,'adopt');
 if (select adopted_at from mathoria.student_pet where account_id=aid)<>tm then raise exception 'Re-adoption reset age';end if;
 r:=public.mathoria_pet(tok,'feed');if r->>'food'<>'0' or r->>'fed_today'<>'true' then raise exception 'Food not consumed';end if;
 r:=public.mathoria_pet(tok,'feed');if r->>'food'<>'0' then raise exception 'Duplicate food';end if;
 r:=public.mathoria_pet(tok,'play');if r->>'played_today'<>'true' then raise exception 'Play not saved';end if;
 r:=public.mathoria_pet(btok);if r->>'adopted'<>'false' then raise exception 'Pet leaked to other student';end if;
 r:=public.mathoria_home(tok);if r->'pet'->>'food'<>'0' then raise exception 'Home stale pet';end if;
 d:=(clock_timestamp() at time zone 'Asia/Almaty')::date;
 select * into p from mathoria.student_pet where account_id=aid;
 r:=mathoria.pet_view(p,d+1,tm+interval '41 days');
 if r->>'level'<>'0' or r->>'next_days'<>'1' or r->>'food'<>'1' then raise exception 'Day 41 invalid';end if;
 r:=mathoria.pet_view(p,d+42,tm+interval '42 days');
 if r->>'level'<>'1' or r->>'next_days'<>'42' then raise exception 'Day 42 invalid';end if;
 r:=mathoria.pet_view(p,d+168,tm+interval '168 days');
 if r->>'level'<>'4' or r->>'next_days' is not null then raise exception 'Adult invalid';end if;
 fail:=false;begin perform public.mathoria_pet(ttok,'adopt');exception when raise_exception then fail:=true;end;
 if not fail then raise exception 'Teacher adopted pet';end if;
 for i in 1..8 loop for j in 0..7 loop
  q:=mathoria.power_question_v4(i,j);if coalesce(q->>'question','')='' or coalesce(q->>'answer','')='' then raise exception 'Power factory invalid';end if;
  q:=mathoria.monomial_question_v4(i,j);if coalesce(q->>'question','')='' or coalesce(q->>'answer','')='' then raise exception 'Monomial factory invalid';end if;
 end loop;end loop;
 for i in 1..5 loop for j in 0..4 loop
  q:=mathoria.study_question(i,j);if coalesce(q->>'question','')='' or coalesce(q->>'answer','')='' then raise exception 'Study factory invalid';end if;
  q:=mathoria.walk_question(i,j);if coalesce(q->>'question','')='' or coalesce(q->>'answer','')='' then raise exception 'Walk factory invalid';end if;
 end loop;end loop;
 q:=mathoria.study_question(4,3);if q->>'question'<>'Упрости выражение и укажи коэффициент при x' then raise exception 'Ambiguous polynomial prompt';end if;
 for i in 1..7 loop for j in 1..3 loop for k in 0..5 loop
  q:=mathoria.stat_question(i,j,k);if not mathoria.stat_correct(q,q->>'answer') then raise exception 'Statistics factory invalid';end if;
 end loop;end loop;end loop;
end;$smoke$;
rollback;
select 'Mathoria v0.10 smoke OK' as result;
