begin;
create or replace function public.mathoria_reset_password(p_token text,p_id uuid,p_password text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'admin');if p_password is null or length(p_password)<7 or p_password in ('1234567','12345678','password','qwerty123') or octet_length(p_password)>72 then raise exception 'Invalid password';end if;update mathoria.accounts set password_hash=extensions.crypt(p_password,extensions.gen_salt('bf',12)) where id=p_id and school_id=a.school_id and role='student' and not archived;if not found then raise exception 'Access denied';end if;delete from mathoria.sessions where account_id=p_id;delete from mathoria.login_limits where login=(select login from mathoria.accounts where id=p_id);insert into mathoria.audit(actor,target,action) values(a.id,p_id,'reset_password');return '{}'::jsonb;end;$$;
create or replace function mathoria.provision(p_school uuid,p_role text,p_class uuid default null) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$declare sc text; lg text; pw text; digits int; i int; b bytea;begin
 select code into strict sc from mathoria.schools where id=p_school;
 if p_role not in ('student','teacher') or p_role is null then raise exception 'Invalid role';end if;
 digits:=case when p_role='student' then 4 else 3 end;
 if p_role='student' and not exists(select 1 from mathoria.classes where id=p_class and school_id=p_school and grade=7) then raise exception 'Invalid class';end if;
 if p_role='teacher' and p_class is not null then raise exception 'Invalid class';end if;
 pw:=''; for i in 1..(case when p_role='student' then 8 else 12 end) loop pw:=pw||substr('abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789',1+get_byte(extensions.gen_random_bytes(1),0)%length('abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'),1); end loop;
 for i in 1..100 loop
 b:=extensions.gen_random_bytes(4);lg:='m'||sc||chr(97+get_byte(b,0)%26)||lpad(((get_byte(b,1)*65536+get_byte(b,2)*256+get_byte(b,3))%case when digits=4 then 10000 else 1000 end)::text,digits,'0');
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(p_school,p_class,p_role,lg,extensions.crypt(pw,extensions.gen_salt('bf',12))) on conflict(login) do nothing;
 if found then return jsonb_build_object('login',lg,'password',pw);end if;end loop;raise exception 'Login generation failed';end;$$;

create or replace function public.mathoria_profile(p_token text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts; cname text;begin
 begin a:=mathoria.actor(p_token); exception when raise_exception then return null; end;
 select name into cname from mathoria.classes where id=a.class_id;
 return jsonb_build_object('id',a.id,'role',a.role,'login',a.login,'class_name',cname);end;$$;
revoke all on function public.mathoria_profile(text) from public,anon,authenticated;
grant execute on function public.mathoria_profile(text) to anon;

create table if not exists mathoria.power_progress(account_id uuid primary key references mathoria.accounts, stage integer not null default 1 check(stage between 1 and 9), history jsonb not null default '[]', pending jsonb, assisted boolean not null default false);
revoke all on mathoria.power_progress from public,anon,authenticated;
create or replace function public.mathoria_power(p_token text,p_action text default 'next',p_answer text default null,p_question text default null) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$
declare a mathoria.accounts; r mathoria.power_progress; n int; m int; b int; question text; ans text; hint text; feedback jsonb; threshold int; correct boolean; qid text;
begin
 a:=mathoria.actor(p_token,'student');
 insert into mathoria.power_progress(account_id) values(a.id) on conflict do nothing;
 select * into r from mathoria.power_progress where account_id=a.id for update;
 if p_action='hint' or p_action='answer' then
  if r.pending is null or p_question is distinct from r.pending->>'id' then raise exception 'Stale question';end if;
  if p_action='hint' then r.assisted:=true;feedback:=jsonb_build_object('hint',r.pending->>'hint');
  else
   correct:=trim(coalesce(p_answer,''))=r.pending->>'answer';
   r.history:=r.history||jsonb_build_array(correct and not r.assisted);
   if jsonb_array_length(r.history)>10 then r.history:=r.history-0;end if;
   threshold:=(array[7,7,8,8,8,9,9,9])[r.stage];
   feedback:=jsonb_build_object('correct',correct,'answer',r.pending->>'answer','independent',correct and not r.assisted);
   if jsonb_array_length(r.history)=10 and (select count(*) from jsonb_array_elements(r.history) x where x='true'::jsonb)>=threshold then r.stage:=r.stage+1;r.history:='[]';feedback:=feedback||jsonb_build_object('advanced',true);end if;
   r.pending:=null;r.assisted:=false;
  end if;
 elsif p_action<>'next' or p_action is null then raise exception 'Invalid action';end if;
 if r.stage<=8 and r.pending is null then
  n:=2+floor(random()*5)::int;m:=2+floor(random()*4)::int;b:=2+floor(random()*4)::int;
  case r.stage
   when 1 then question:=format('Каков показатель степени %s^%s?',b,n);ans:=n::text;hint:='Показатель — число над основанием.';
   when 2 then n:=2+floor(random()*3)::int;question:=format('Вычисли %s^%s.',b,n);ans:=power(b::numeric,n)::bigint::text;hint:='Умножь основание само на себя нужное число раз.';
   when 3 then if random()<0.5 then question:=format('a^%s · a^%s = a^? (введи показатель)',n,m);ans:=(n+m)::text;hint:='При умножении показатели складываются.';else question:=format('a^%s / a^%s = a^? (a ≠ 0)',n+m,m);ans:=n::text;hint:='При делении показатели вычитаются.';end if;
   when 4 then question:=format('(a^%s)^%s = a^? (введи показатель)',n,m);ans:=(n*m)::text;hint:='При возведении степени в степень показатели перемножаются.';
   when 5 then if random()<0.5 then question:=format('(a · b)^%s = a^%s · b^? (введи показатель)',n,n);else question:=format('(a / b)^%s = a^%s / b^? (b ≠ 0)',n,n);end if;ans:=n::text;hint:='Степень применяется к каждому множителю или к числителю и знаменателю.';
   when 6 then if random()<0.4 then question:=format('Вычисли %s^0.',b);ans:='1';hint:='Ненулевое число в нулевой степени равно единице.';else question:=format('%s^(-%s) = 1 / ? (введи знаменатель)',b,m);ans:=power(b::numeric,m)::bigint::text;hint:='Отрицательный показатель означает обратное число.';end if;
   when 7 then question:=format('(a^%s · a^%s)^%s = a^? (введи показатель)',n,m,b);ans:=((n+m)*b)::text;hint:='Сначала сложи показатели внутри скобок, затем умножь на внешний показатель.';
   when 8 then question:=format('(a^%s)^%s / a^%s = a^? (a ≠ 0)',n,m,b);ans:=(n*m-b)::text;hint:='Сначала перемножь показатели в числителе, затем вычти показатель знаменателя.';
  end case;
  r.pending:=jsonb_build_object('id',gen_random_uuid()::text,'question',question,'answer',ans,'hint',hint);
 end if;
 update mathoria.power_progress set stage=r.stage,history=r.history,pending=r.pending,assisted=r.assisted where account_id=a.id;
 return jsonb_build_object('stage',r.stage,'history',r.history,'question',r.pending-'answer'-'hint','feedback',feedback,'assisted',r.assisted);
end;$$;
revoke all on function public.mathoria_power(text,text,text,text) from public,anon,authenticated;
grant execute on function public.mathoria_power(text,text,text,text) to anon;
create or replace function public.mathoria_teacher_powers(p_token text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts;begin
 a:=mathoria.actor(p_token,'teacher');
 return coalesce((select jsonb_agg(jsonb_build_object('login',x.login,'class_name',c.name,'stage',coalesce(p.stage,1),'attempts',coalesce(jsonb_array_length(p.history),0),'independent',coalesce((select count(*) from jsonb_array_elements(p.history) v where v='true'::jsonb),0)) order by c.name,x.login) from mathoria.accounts x join mathoria.classes c on c.id=x.class_id join mathoria.teacher_classes t on t.class_id=c.id and t.teacher_id=a.id and t.subject='algebra' and t.school_id=a.school_id left join mathoria.power_progress p on p.account_id=x.id where x.school_id=a.school_id and x.role='student' and not x.archived),'[]'::jsonb);end;$$;
revoke all on function public.mathoria_teacher_powers(text) from public,anon,authenticated;
grant execute on function public.mathoria_teacher_powers(text) to anon;
commit;
