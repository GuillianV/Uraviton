-- Deletes the accounts older than 30 days that never chose a pseudo: Google gave their mail, but no line in players.
-- Run by hand once a month, in the SQL Editor (LISEZMOI.md). Changes no table, can be run again at any time.
-- Answers how many went away, never who.

with gone as (
	delete from auth.users u
	where u.created_at < now() - interval '30 days'
	and not exists (select from public.players p where p.id = u.id)
	returning 1
)
select count(*) as comptes_effaces from gone;
