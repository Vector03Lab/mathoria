-- Mathoria v0.15a: mail difficulty only. Current questions and pupils' progress stay untouched.
-- Run the entire script. Test fixtures are local variables; no pupil account is created.
begin;
create or replace function mathoria.game15_question(p_game text,p_round int) returns jsonb
language plpgsql volatile set search_path=pg_catalog,mathoria as $q$
declare
 b int;n int;t int;k int;d int;u int;kind int; lim int;
 cards jsonb;solution jsonb;
begin
 if p_round<1 then raise exception 'Invalid round';end if;
 if p_game='mail' then
  -- Only square/cube arithmetic at the beginning. Introduce digit cycles in stages.
  if p_round<=10 then
   b:=2+floor(random()*8)::int;n:=2;
  elsif p_round<=20 then
   if random()<0.6 then b:=2+floor(random()*4)::int;n:=3;
   else b:=2+floor(random()*8)::int;n:=2;end if;
  elsif p_round<=35 then
   b:=(array[0,1,5,6])[1+floor(random()*4)::int];n:=2+floor(random()*9)::int;
  elsif p_round<=50 then
   b:=(array[4,9])[1+floor(random()*2)::int];n:=2+floor(random()*9)::int;
  elsif p_round<=70 then
   b:=(array[2,3,7,8])[1+floor(random()*4)::int];n:=4+floor(random()*9)::int;
  else
   b:=10+floor(random()*40)::int;n:=6+floor(random()*19)::int;
  end if;
  return jsonb_build_object('base',b,'exponent',n,'answer',mathoria.mail15_digit(b,n));
 elsif p_game<>'lab' then raise exception 'Unknown game';end if;
 b:=(array[2,3,5])[1+floor(random()*3)::int];
 n:=2+floor(random()*4)::int;
 k:=2+floor(random()*3)::int;
 d:=1+floor(random()*3)::int;
 u:=1+floor(random()*3)::int;
 kind:=case when p_round<=20 then (p_round-1)/4+1 else 1+floor(random()*5)::int end;
 if kind=1 then
  lim:=2;t:=n+k+d;solution:='[1,2]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','mul','e',k),jsonb_build_object('id',2,'op','mul','e',d),jsonb_build_object('id',3,'op','mul','e',k+1),jsonb_build_object('id',4,'op','mul','e',d+2),jsonb_build_object('id',5,'op','mul','e',k+d));
 elsif kind=2 then
  lim:=2;if k=d then k:=k+1;end if;n:=n+2;t:=n+k-d;solution:='[1,2]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','mul','e',k),jsonb_build_object('id',2,'op','div','e',d),jsonb_build_object('id',3,'op','mul','e',k+1),jsonb_build_object('id',4,'op','div','e',d+1),jsonb_build_object('id',5,'op','div','e',d+2));
 elsif kind=3 then
  lim:=2;t:=(n+k)*2;solution:='[1,2]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','mul','e',k),jsonb_build_object('id',2,'op','pow','e',2),jsonb_build_object('id',3,'op','mul','e',k+1),jsonb_build_object('id',4,'op','pow','e',3),jsonb_build_object('id',5,'op','div','e',d));
 else
  lim:=3;
  if kind=4 then n:=n+3;else n:=-d;end if;
  t:=(n-k)*2+u;if t=n then u:=u+1;t:=(n-k)*2+u;end if;
  solution:='[1,2,3]';
  cards:=jsonb_build_array(jsonb_build_object('id',1,'op','div','e',k),jsonb_build_object('id',2,'op','pow','e',2),jsonb_build_object('id',3,'op','mul','e',u),jsonb_build_object('id',4,'op','div','e',k+1),jsonb_build_object('id',5,'op','pow','e',3),jsonb_build_object('id',6,'op','mul','e',u+2));
 end if;
 -- Randomized card order. Multiple valid sequences are intentionally accepted.
 select jsonb_agg(z order by random()) into cards from jsonb_array_elements(cards) t0(z);
 return jsonb_build_object('base',b,'start',n,'target',t,'limit',lim,'kind',kind,'cards',cards,'solution',solution);
end;$q$;
-- Retain the existing private generator's access policy.
revoke all on function mathoria.game15_question(text,int) from public,anon,authenticated;

-- Smoke: verify all difficulty bands, modular answers, and unchanged lab recipes.
do $smoke$
declare i int;j int;b int;n int;k int;q jsonb;v numeric;
begin
 for i in 1..100 loop
  for j in 1..20 loop
   q:=mathoria.game15_question('mail',i);
   b:=(q->>'base')::int;n:=(q->>'exponent')::int;
   v:=1;for k in 1..n loop v:=v*b;end loop;
   if (q->>'answer')::int<>mod(v,10)::int then
    raise exception 'Incorrect last digit, round %',i;
   end if;
   if i<=10 then
    if b not between 2 and 9 or n<>2 then raise exception 'Invalid square round %',i;end if;
   elsif i<=20 then
    if not ((n=2 and b between 2 and 9) or (n=3 and b between 2 and 5)) then raise exception 'Invalid square/cube round %',i;end if;
   elsif i<=35 then
    if b not in (0,1,5,6) or n not between 2 and 10 then raise exception 'Invalid fixed digit round %',i;end if;
   elsif i<=50 then
    if b not in (4,9) or n not between 2 and 10 then raise exception 'Invalid parity round %',i;end if;
   elsif i<=70 then
    if b not in (2,3,7,8) or n not between 4 and 12 then raise exception 'Invalid cycle round %',i;end if;
   elsif b not between 10 and 49 or n not between 6 and 24 then raise exception 'Invalid two-digit round %',i;
   end if;
  end loop;
  q:=mathoria.game15_question('lab',i);
  if mathoria.lab15_evaluate(q,q->'solution')<>(q->>'target')::int then raise exception 'Unsolvable lab round %',i;end if;
 end loop;
end;$smoke$;
commit;
select 'Mathoria v0.15a mail balance and smoke OK' as result;
