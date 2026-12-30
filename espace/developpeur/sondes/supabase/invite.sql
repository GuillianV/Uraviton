-- What a guest can do, tried for real (M179). sh essai.sh DOSSIER_NEUF invite.sql
-- First part, guest kept in the phone (role anon): only ping may answer. Second part, anonymous account of Supabase: same rights as a Google one.
\echo == Droits de anon (invité dans le téléphone) : tables, colonnes, fonctions
select n.nspname||'.'||c.relname as table_ouverte from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname in ('public','private') and c.relkind in ('r','v','S')
and case when c.relkind='S' then has_sequence_privilege('anon',c.oid,'USAGE,SELECT,UPDATE') and n.nspname='private'
 else has_table_privilege('anon',c.oid,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE') or has_any_column_privilege('anon',c.oid,'SELECT,INSERT,UPDATE') end;
select p.oid::regprocedure as fonction_ouverte from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('public','private') and has_function_privilege('anon',p.oid,'EXECUTE');
select has_schema_privilege('anon','private','USAGE') as schema_private_ouvert;
\echo == Les memes demandes, vraiment faites
set role anon;
select public.ping();
select public.add_record(1,1,2000,'rouge',current_date);
select public.add_feat('mur',null,null);
select public.add_friend('222222');
select public.remove_friend('Ana');
select public.renew_code();
select public.choose_ball('rouge');
select public.set_pseudo('Nobody');
select * from public.board(1,1,true);
insert into public.records (player_id,level,course,time_cs,day) values (gen_random_uuid(),1,1,2000,current_date);
insert into public.players (id,pseudo) values (gen_random_uuid(),'Nobody');
update public.records set time_cs=1;
delete from public.records;
reset role;
\echo == Compte invite Supabase : role authenticated, is_anonymous
begin;
insert into auth.users (id) values ('00000000-0000-4000-8000-0000000000aa');
select set_config('request.jwt.claims','{"sub":"00000000-0000-4000-8000-0000000000aa","role":"authenticated","is_anonymous":true}',true);
set local role authenticated;
select public.set_pseudo('Invite');
select public.add_record(1,1,2000,'rouge',current_date);
select pseudo,time_cs from public.board(1,1,false);
select public.add_friend('222222');
rollback;
