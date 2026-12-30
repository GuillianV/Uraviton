-- APPLIQUÉ le 30/12/2026 par l'administrateur (migration « joueurs_amis_records »). Ne se change plus : tout changement est un nouveau fichier SQL.
-- Uraviton: players, friends, records. Explained in plain French in docs/developpeur/multijoueur.md.
--
-- Three locks:
--   1. No table can be written from the game: it only calls the functions of the end of this file.
--   2. Row level security: a direct read gives the caller their own rows, and the pseudo and ball of their friends.
--   3. The functions that see more live in "private", a schema that the API does not serve. Those of "public" only call them.
-- No function takes the id of a player: the caller is always auth.uid(), read from the signed session.
-- A refusal is a returned word, not an error: an error would undo the count of the tries.
-- Run it once, on an empty project. It is one transaction: all or nothing.

begin;

create schema private;
revoke all on schema private from public, anon, authenticated;

---------------------------------------------------------------- What the game knows. A new level or feat = a line here.

-- course: goes up when a level changes enough for its old times to be unfair.
-- min_time_cs: below it, a time is impossible. Garden: 264 m in a straight line at 35.5 m/s = 7.4 s.
create table private.courses (
	level smallint not null,
	course smallint not null,
	min_time_cs integer not null check (min_time_cs > 0),
	primary key (level, course)
);
insert into private.courses values (1, 1, 700);

-- The same as Feats.ALL in jeu/regles/hauts_faits.gd. ball: the one that it gives.
create table private.feats (
	feat text primary key,
	ball text unique
);
insert into private.feats values
	('arrivee', 'jaune'), ('minute', 'bleue'), ('sans_chute', 'pasteque'),
	('mat_en_vol', 'ballon'), ('mur', 'agate'), ('grand_vol', 'galet');

---------------------------------------------------------------- The tables of the players. All go away with the account.

create table public.players (
	id uuid primary key references auth.users on delete cascade,
	pseudo text not null check (pseudo ~ '^[A-Za-z0-9À-ÖØ-öø-ÿ]{3,12}$'),
	ball text not null default 'rouge',
	hidden boolean not null default false,  -- set by hand: no longer in the world list
	seen_on date not null default current_date  -- only to delete the accounts unused for two years
);
create unique index players_pseudo on public.players (lower(pseudo));

-- Apart from players: a friend may read my line there, never my code.
create table public.friend_codes (
	player_id uuid primary key references public.players on delete cascade,
	code text not null unique
);

-- One line for two friends, the smaller id first: friendship always goes both ways.
create table public.friendships (
	player_a uuid not null references public.players on delete cascade,
	player_b uuid not null references public.players on delete cascade,
	primary key (player_a, player_b),
	check (player_a < player_b)
);
create index friendships_b on public.friendships (player_b);

-- The three best times of each player on each course, in hundredths of a second as in the game.
create table public.records (
	id bigint generated always as identity primary key,
	player_id uuid not null references public.players on delete cascade,
	level smallint not null,
	course smallint not null,
	time_cs integer not null,
	ball text,  -- null: a time from before the game kept it
	day date not null,  -- of the phone
	received_at timestamptz not null default now(),
	foreign key (level, course) references private.courses,
	unique (player_id, level, course, time_cs, day)  -- the same time sent twice counts once
);
create index records_board on public.records (level, course, player_id, time_cs);

create table public.player_feats (
	player_id uuid not null references public.players on delete cascade,
	feat text not null references private.feats,
	level smallint,  -- null: a feat from before the game kept it
	day date,
	primary key (player_id, feat)
);

-- How many times each player did something lately. On auth.users: a pseudo is tried before the player exists.
create table private.tries (
	player_id uuid not null references auth.users on delete cascade,
	action text not null,
	started_at timestamptz not null,
	used integer not null,
	primary key (player_id, action)
);

---------------------------------------------------------------- Who reads what. Nobody writes.

alter table public.players enable row level security;
alter table public.friend_codes enable row level security;
alter table public.friendships enable row level security;
alter table public.records enable row level security;
alter table public.player_feats enable row level security;

revoke all on public.players, public.friend_codes, public.friendships, public.records, public.player_feats
	from public, anon, authenticated;
revoke all on private.courses, private.feats, private.tries from public, anon, authenticated;

grant select (id, pseudo, ball) on public.players to authenticated;  -- not hidden, not seen_on
grant select on public.friend_codes, public.friendships, public.records, public.player_feats to authenticated;

create policy "me and my friends" on public.players for select to authenticated using (
	id = (select auth.uid())
	or id in (select player_b from public.friendships where player_a = (select auth.uid()))
	or id in (select player_a from public.friendships where player_b = (select auth.uid()))
);
create policy "my code" on public.friend_codes for select to authenticated
	using (player_id = (select auth.uid()));
create policy "my friendships" on public.friendships for select to authenticated
	using ((select auth.uid()) in (player_a, player_b));
create policy "my times" on public.records for select to authenticated
	using (player_id = (select auth.uid()));
create policy "my feats" on public.player_feats for select to authenticated
	using (player_id = (select auth.uid()));

---------------------------------------------------------------- Helpers

-- The caller, who must have a pseudo. A deleted account stops here, even if its session still runs.
create function private.me() returns uuid language plpgsql security definer set search_path = '' as $$
begin
	update public.players set seen_on = current_date where id = auth.uid() and seen_on < current_date;
	if not exists (select from public.players where id = auth.uid()) then
		raise exception 'no player';
	end if;
	return auth.uid();
end $$;

-- Counts one try. False: too many of them since p_every.
create function private.may_try(p_action text, p_most integer, p_every interval) returns boolean
language sql security definer set search_path = '' as $$
	insert into private.tries as t values (auth.uid(), p_action, now(), 1)
	on conflict (player_id, action) do update set
		started_at = case when t.started_at <= now() - p_every then now() else t.started_at end,
		used = case when t.started_at <= now() - p_every then 1 else least(t.used, p_most) + 1 end
	returning used <= p_most;
$$;

-- Six signs out of 27: no 0, O, 1, I, L, and no vowel nor Y, so that no code is a word.
-- 243 = 9 x 27: from there on, some signs would come more often.
create function private.new_code() returns text language plpgsql set search_path = '' as $$
declare
	signs constant text := '23456789BCDFGHJKMNPQRSTVWXZ';
	bytes bytea;
	fresh text;
begin
	loop
		bytes := uuid_send(gen_random_uuid());  -- its first six bytes are pure chance
		fresh := '';
		for place in 0..5 loop
			exit when get_byte(bytes, place) >= 243;
			fresh := fresh || substr(signs, get_byte(bytes, place) % 27 + 1, 1);
		end loop;
		if length(fresh) = 6 and not exists (select from public.friend_codes where code = fresh) then
			return fresh;
		end if;
	end loop;
end $$;

create function private.is_ball(p_ball text) returns boolean language sql security definer set search_path = '' as $$
	select p_ball = 'rouge' or exists (select from private.feats where ball = p_ball);
$$;

-- The day comes from the phone: not before the game existed, not after tomorrow (the phone may be ahead of UTC).
create function private.is_day(p_day date) returns boolean language sql set search_path = '' as $$
	select p_day between date '2026-12-29' and current_date + 1;
$$;

---------------------------------------------------------------- What the game can ask

-- First time: creates the player and their code. Then: changes the pseudo. -> ok, invalid, taken, too_many
create function private.set_pseudo(p_pseudo text) returns text
language plpgsql security definer set search_path = '' as $$
declare
	wanted text := normalize(trim(p_pseudo), NFC);
begin
	if auth.uid() is null then
		raise exception 'not connected';
	end if;
	if not private.may_try('pseudo', 20, '1 hour') then
		return 'too_many';
	end if;
	if wanted is null or wanted !~ '^[A-Za-z0-9À-ÖØ-öø-ÿ]{3,12}$' then
		return 'invalid';
	end if;
	begin
		insert into public.players (id, pseudo) values (auth.uid(), wanted)
			on conflict (id) do update set pseudo = excluded.pseudo;
	exception when unique_violation then
		return 'taken';
	end;
	insert into public.friend_codes values (auth.uid(), private.new_code()) on conflict (player_id) do nothing;
	return 'ok';
end $$;

-- The old code stops working at once; the friends stay. -> the new code, or too_many
create function private.renew_code() returns text
language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
	fresh text := private.new_code();
begin
	if not private.may_try('new_code', 5, '1 day') then
		return 'too_many';
	end if;
	update public.friend_codes set code = fresh where player_id = me;
	return fresh;
end $$;

-- Friends at once, both ways. A wrong code counts as a try. -> added, already, self, unknown, full, too_many
create function private.add_friend(p_code text) returns text
language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
	friend uuid;
begin
	if not private.may_try('friend', 10, '1 hour') then
		return 'too_many';
	end if;
	select player_id into friend from public.friend_codes
		where code = upper(regexp_replace(p_code, '[^A-Za-z0-9]', '', 'g'));
	if friend is null then
		return 'unknown';
	elsif friend = me then
		return 'self';
	elsif exists (select from public.friendships
			where player_a = least(me, friend) and player_b = greatest(me, friend)) then
		return 'already';
	elsif (select count(*) from public.friendships where me in (player_a, player_b)) >= 100
			or (select count(*) from public.friendships where friend in (player_a, player_b)) >= 100 then
		return 'full';
	end if;
	insert into public.friendships values (least(me, friend), greatest(me, friend)) on conflict do nothing;
	return 'added';
end $$;

-- Both ways too. Someone who is not a friend and someone who does not exist get the same answer. -> removed, unknown
create function private.remove_friend(p_pseudo text) returns text
language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
begin
	delete from public.friendships f using public.players p
		where lower(p.pseudo) = lower(p_pseudo) and p.id <> me
		and f.player_a = least(me, p.id) and f.player_b = greatest(me, p.id);
	return case when found then 'removed' else 'unknown' end;
end $$;

-- Sending the same time again changes nothing: the phone can retry. -> kept, not_better, too_fast, refused, too_many
create function private.add_record(p_level integer, p_course integer, p_time_cs integer, p_ball text, p_day date)
returns text language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
	min_cs integer;
begin
	if not private.may_try('record', 30, '10 minutes') then
		return 'too_many';
	end if;
	select min_time_cs into min_cs from private.courses where level = p_level and course = p_course;
	if min_cs is null or p_time_cs is null or p_time_cs > 360000
			or private.is_day(p_day) is not true or private.is_ball(p_ball) is false then
		return 'refused';
	end if;
	if p_time_cs < min_cs then
		return 'too_fast';
	end if;
	insert into public.records (player_id, level, course, time_cs, ball, day)
		values (me, p_level, p_course, p_time_cs, p_ball, p_day) on conflict do nothing;
	delete from public.records where id in (
		select id from public.records where player_id = me and level = p_level and course = p_course
		order by time_cs, received_at, id offset 3);
	return case when exists (select from public.records where player_id = me and level = p_level
		and course = p_course and time_cs = p_time_cs and day = p_day) then 'kept' else 'not_better' end;
end $$;

-- level and day may be null: an old feat. -> kept, refused, too_many
create function private.add_feat(p_feat text, p_level integer, p_day date) returns text
language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
begin
	if not private.may_try('feat', 60, '10 minutes') then
		return 'too_many';
	end if;
	if not exists (select from private.feats where feat = p_feat)
			or (p_level is not null and not exists (select from private.courses where level = p_level))
			or private.is_day(p_day) is false then
		return 'refused';
	end if;
	insert into public.player_feats values (me, p_feat, p_level, p_day) on conflict do nothing;
	return 'kept';
end $$;

-- Only the first ball, or one that a feat gave. -> chosen, refused
create function private.choose_ball(p_ball text) returns text
language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
begin
	update public.players set ball = p_ball where id = me and (p_ball = 'rouge' or exists (
		select from public.player_feats h join private.feats f using (feat)
		where h.player_id = me and f.ball = p_ball));
	return case when found then 'chosen' else 'refused' end;
end $$;

-- The best time of each. Friends: me and mine. World: the first 50, then the one just ahead of me and me if I am further.
-- day: only on my line. The others never get the date of someone.
create function private.board(p_level integer, p_course integer, p_friends boolean)
returns table (place bigint, pseudo text, ball text, time_cs integer, day date, is_me boolean)
language plpgsql security definer set search_path = '' as $$
declare
	me uuid := private.me();
begin
	return query
	with best as (
		select distinct on (r.player_id) r.player_id, p.pseudo, r.ball, r.time_cs, r.day, r.received_at, r.id
		from public.records r join public.players p on p.id = r.player_id
		where r.level = p_level and r.course = p_course
		and case when p_friends then p.id = me or exists (select from public.friendships f
				where f.player_a = least(me, p.id) and f.player_b = greatest(me, p.id))
			else not p.hidden end
		order by r.player_id, r.time_cs, r.received_at, r.id
	), ranked as (
		select row_number() over (order by b.time_cs, b.received_at, b.id) as rank, b.* from best b
	)
	select k.rank, k.pseudo, k.ball, k.time_cs, case when k.player_id = me then k.day end, k.player_id = me from ranked k
	where p_friends or k.rank <= 50
		or k.rank - (select mine.rank from ranked mine where mine.player_id = me) in (-1, 0)
	order by k.rank;
end $$;

-- The account at Supabase, and by cascade every line about it. No undo.
create function private.delete_account() returns void language sql security definer set search_path = '' as $$
	delete from auth.users where id = auth.uid();
$$;

---------------------------------------------------------------- The doors of the API: one line each, no right of their own

create function public.set_pseudo(p_pseudo text) returns text language sql set search_path = ''
	as $$ select private.set_pseudo(p_pseudo) $$;
create function public.renew_code() returns text language sql set search_path = ''
	as $$ select private.renew_code() $$;
create function public.add_friend(p_code text) returns text language sql set search_path = ''
	as $$ select private.add_friend(p_code) $$;
create function public.remove_friend(p_pseudo text) returns text language sql set search_path = ''
	as $$ select private.remove_friend(p_pseudo) $$;
create function public.add_record(p_level integer, p_course integer, p_time_cs integer, p_ball text, p_day date)
	returns text language sql set search_path = ''
	as $$ select private.add_record(p_level, p_course, p_time_cs, p_ball, p_day) $$;
create function public.add_feat(p_feat text, p_level integer, p_day date) returns text language sql set search_path = ''
	as $$ select private.add_feat(p_feat, p_level, p_day) $$;
create function public.choose_ball(p_ball text) returns text language sql set search_path = ''
	as $$ select private.choose_ball(p_ball) $$;
create function public.board(p_level integer, p_course integer, p_friends boolean)
	returns table (place bigint, pseudo text, ball text, time_cs integer, day date, is_me boolean)
	language sql set search_path = '' as $$ select * from private.board(p_level, p_course, p_friends) $$;
create function public.delete_account() returns void language sql set search_path = ''
	as $$ select private.delete_account() $$;
-- Asked by our server a few times a day, so that the free project is not paused. The only door open without an account.
create function public.ping() returns integer language sql set search_path = '' as $$ select 1 $$;

-- By default, everyone may call a new function: closed, then opened one by one.
revoke execute on all functions in schema private from public, anon, authenticated;
revoke execute on function
	public.set_pseudo, public.renew_code, public.add_friend, public.remove_friend, public.add_record, public.add_feat,
	public.choose_ball, public.board, public.delete_account, public.ping
	from public, anon, authenticated;

grant usage on schema private to authenticated;
grant execute on function
	private.set_pseudo, private.renew_code, private.add_friend, private.remove_friend, private.add_record, private.add_feat,
	private.choose_ball, private.board, private.delete_account
	to authenticated;
grant execute on function
	public.set_pseudo, public.renew_code, public.add_friend, public.remove_friend, public.add_record, public.add_feat,
	public.choose_ball, public.board, public.delete_account
	to authenticated;
grant execute on function public.ping to anon;

commit;
