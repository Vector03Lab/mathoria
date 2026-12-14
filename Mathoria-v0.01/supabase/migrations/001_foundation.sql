-- Draft for a NEW Supabase project. Never run against Graphikomania.
begin;
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create schema mathoria;
revoke all on schema mathoria from public, anon, authenticated;
create table mathoria.schools(id uuid primary key default gen_random_uuid(),code text unique not null check(code ~ '^[0-9]{3}$'),name text not null);
create table mathoria.classes(id uuid primary key default gen_random_uuid(),school_id uuid not null references mathoria.schools, name text not null, grade int not null check(grade between 1 and 11),unique(school_id,name),unique(id,school_id));
create table mathoria.accounts(id uuid primary key default gen_random_uuid(),school_id uuid not null references mathoria.schools, class_id uuid,role text not null check(role in ('student','teacher','admin')),login text unique not null,password_hash text not null,archived boolean not null default false,created_at timestamptz default now(),foreign key(class_id,school_id) references mathoria.classes(id,school_id),check((role='student')=(class_id is not null)),check(case role when 'student' then login ~ '^m[0-9]{3}[a-z][0-9]{4}$' when 'teacher' then login ~ '^m[0-9]{3}[a-z][0-9]{3}$' else login ~ '^admin-[a-z0-9-]+$' end),unique(id,school_id));
create table mathoria.teacher_classes(teacher_id uuid not null,school_id uuid not null,class_id uuid not null,subject text not null check(subject in ('algebra','geometry')),primary key(teacher_id,class_id,subject),foreign key(teacher_id,school_id) references mathoria.accounts(id,school_id),foreign key(class_id,school_id) references mathoria.classes(id,school_id));
create table mathoria.sessions(token_hash text primary key,account_id uuid not null references mathoria.accounts,expires_at timestamptz not null);
create index on mathoria.sessions(account_id);
create table mathoria.login_limits(login text primary key,attempts int not null,window_start timestamptz not null);
create table mathoria.audit(id bigint generated always as identity primary key,actor uuid references mathoria.accounts,target uuid references mathoria.accounts,action text not null,at timestamptz default now());
-- No direct client table access, including password hashes.
revoke all on all tables in schema mathoria from public,anon,authenticated;
create function mathoria.actor(p_token text,p_role text default null) returns mathoria.accounts language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$
declare a mathoria.accounts;begin
 select x.* into a from mathoria.accounts x join mathoria.sessions s on s.account_id=x.id where s.token_hash=encode(extensions.digest(p_token,'sha256'),'hex') and s.expires_at>now() and not x.archived;
 if a.id is null or (p_role is not null and a.role<>p_role) then raise exception 'Access denied';end if;return a;end;$$;
create function public.mathoria_login(p_login text,p_password text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$
declare a mathoria.accounts; lim mathoria.login_limits; tok text; cname text;begin
 p_login:=lower(trim(p_login));if p_login is null or p_password is null or length(p_login)>40 or octet_length(p_password)>72 then return null;end if;
 -- Only existing logins occupy the rate-limit table; perimeter IP throttling still required.
 select * into a from mathoria.accounts where login=p_login for update;
 if a.id is null then return null;end if;
 insert into mathoria.login_limits values(p_login,0,now()) on conflict do nothing;
 select * into lim from mathoria.login_limits where login=p_login for update;
 if lim.window_start<now()-interval '15 minutes' then update mathoria.login_limits set attempts=0,window_start=now() where login=p_login;lim.attempts:=0;end if;
 if lim.attempts>=8 then return null;end if;
 if a.archived or extensions.crypt(p_password,a.password_hash)<>a.password_hash then update mathoria.login_limits set attempts=attempts+1 where login=p_login;return null;end if;
 delete from mathoria.login_limits where login=p_login;
 delete from mathoria.sessions where account_id=a.id and expires_at<=now();
 tok:=encode(extensions.gen_random_bytes(32),'hex');insert into mathoria.sessions values(encode(extensions.digest(tok,'sha256'),'hex'),a.id,now()+interval '8 hours');
 select name into cname from mathoria.classes where id=a.class_id;
 return jsonb_build_object('token',tok,'profile',jsonb_build_object('id',a.id,'role',a.role,'login',a.login,'class_name',cname));end;$$;
create function public.mathoria_logout(p_token text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$begin delete from mathoria.sessions where token_hash=encode(extensions.digest(p_token,'sha256'),'hex');return '{}'::jsonb;end;$$;
create function public.mathoria_students(p_token text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'admin');return coalesce((select jsonb_agg(jsonb_build_object('id',x.id,'login',x.login,'class_name',c.name,'archived',x.archived) order by c.name,x.login) from mathoria.accounts x join mathoria.classes c on c.id=x.class_id where x.school_id=a.school_id and x.role='student'),'[]'::jsonb);end;$$;
create function public.mathoria_admin_classes(p_token text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'admin');return coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name) order by name) from mathoria.classes where school_id=a.school_id and grade=7),'[]'::jsonb);end;$$;
create function public.mathoria_teacher_classes(p_token text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'teacher');return coalesce((select jsonb_agg(jsonb_build_object('name',c.name,'subject',t.subject)) from mathoria.teacher_classes t join mathoria.classes c on c.id=t.class_id where t.teacher_id=a.id and t.school_id=a.school_id),'[]'::jsonb);end;$$;
create function public.mathoria_reset_password(p_token text,p_id uuid,p_password text) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'admin');if p_password is null or length(p_password)<12 or octet_length(p_password)>72 then raise exception 'Invalid password';end if;update mathoria.accounts set password_hash=extensions.crypt(p_password,extensions.gen_salt('bf',12)) where id=p_id and school_id=a.school_id and role='student' and not archived;if not found then raise exception 'Access denied';end if;delete from mathoria.sessions where account_id=p_id;delete from mathoria.login_limits where login=(select login from mathoria.accounts where id=p_id);insert into mathoria.audit(actor,target,action) values(a.id,p_id,'reset_password');return '{}'::jsonb;end;$$;
create function public.mathoria_transfer(p_token text,p_id uuid,p_class uuid) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'admin');if not exists(select 1 from mathoria.classes where id=p_class and school_id=a.school_id and grade=7) then raise exception 'Access denied';end if;update mathoria.accounts set class_id=p_class where id=p_id and school_id=a.school_id and role='student' and not archived;if not found then raise exception 'Access denied';end if;insert into mathoria.audit(actor,target,action) values(a.id,p_id,'transfer');return '{}'::jsonb;end;$$;
create function public.mathoria_archive(p_token text,p_id uuid) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria as $$declare a mathoria.accounts;begin a:=mathoria.actor(p_token,'admin');update mathoria.accounts set archived=true where id=p_id and school_id=a.school_id and role='student' and not archived;if not found then raise exception 'Access denied';end if;delete from mathoria.sessions where account_id=p_id;insert into mathoria.audit(actor,target,action) values(a.id,p_id,'archive');return '{}'::jsonb;end;$$;
-- Private provisioning helper: database operator only until v0.02 admin provisioning UI.
create function mathoria.provision(p_school uuid,p_role text,p_class uuid default null) returns jsonb language plpgsql security definer set search_path=pg_catalog,mathoria,extensions as $$declare sc text; lg text; pw text; digits int; i int; b bytea;begin
 select code into strict sc from mathoria.schools where id=p_school;
 if p_role not in ('student','teacher') or p_role is null then raise exception 'Invalid role';end if;
 digits:=case when p_role='student' then 4 else 3 end;
 if p_role='student' and not exists(select 1 from mathoria.classes where id=p_class and school_id=p_school and grade=7) then raise exception 'Invalid class';end if;
 if p_role='teacher' and p_class is not null then raise exception 'Invalid class';end if;
 pw:=encode(extensions.gen_random_bytes(12),'hex');
 for i in 1..100 loop
 b:=extensions.gen_random_bytes(4);lg:='m'||sc||chr(97+get_byte(b,0)%26)||lpad(((get_byte(b,1)*65536+get_byte(b,2)*256+get_byte(b,3))%case when digits=4 then 10000 else 1000 end)::text,digits,'0');
 insert into mathoria.accounts(school_id,class_id,role,login,password_hash) values(p_school,p_class,p_role,lg,extensions.crypt(pw,extensions.gen_salt('bf',12))) on conflict(login) do nothing;
 if found then return jsonb_build_object('login',lg,'password',pw);end if;end loop;raise exception 'Login generation failed';end;$$;
revoke all on all functions in schema mathoria from public,anon,authenticated;
-- Explicit grants for this migration only.
do $$declare f record;begin for f in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('mathoria_login','mathoria_logout','mathoria_students','mathoria_admin_classes','mathoria_teacher_classes','mathoria_reset_password','mathoria_transfer','mathoria_archive') loop execute format('revoke all on function %s from public,anon,authenticated',f.sig);execute format('grant execute on function %s to anon',f.sig);end loop;end;$$;
commit;
