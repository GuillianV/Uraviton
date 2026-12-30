-- Tries 3_sans_pseudo.sql (M189). sh essai.sh DOSSIER_NEUF sans_pseudo.sql : stops with an error if someone is wrongly deleted or kept.
\set ON_ERROR_STOP on
begin;
insert into auth.users (id, email, created_at) values
	('00000000-0000-4000-8000-000000000031', 'sans_pseudo_31_jours', now() - interval '31 days'),
	('00000000-0000-4000-8000-000000000029', 'sans_pseudo_29_jours', now() - interval '29 days'),
	('00000000-0000-4000-8000-000000000400', 'joueur_400_jours', now() - interval '400 days');
insert into public.players (id, pseudo) values ('00000000-0000-4000-8000-000000000400', 'Ancien');
\echo == Avant
select email from auth.users order by email;
\ir ../../../../docs/developpeur/supabase/3_sans_pseudo.sql
\echo == Restent
select email from auth.users order by email;
do $$ begin
	if (select string_agg(email, ',' order by email) from auth.users) <> 'joueur_400_jours,sans_pseudo_29_jours'
			or not exists (select from public.players where pseudo = 'Ancien') then
		raise exception 'SANS PSEUDO RATÉ';
	end if;
	raise notice 'SANS PSEUDO BON';
end $$;
rollback;
