-- PASSÉ chez Supabase le 30/12/2026, 84 sur 84, rien n'en reste. Three fake players try the rules of 1_tables.sql, then everything is undone.
-- To run after 1_tables.sql and BEFORE the first real player. It ends with an error ON PURPOSE: that is what undoes it.
-- Good: « ESSAI BON : n sur n ». « ESSAI RATÉ » gives the list. Any other error: not tried.

-- Asks as this player (null: not connected), as the API would. Gives the answer, or the code of the error.
create function pg_temp.ask(who uuid, question text) returns text language plpgsql as $$
declare
	answer text;
begin
	perform set_config('request.jwt.claims',
		case when who is null then '{}' else json_build_object('sub', who, 'role', 'authenticated')::text end, true);
	perform set_config('request.jwt.claim.sub', coalesce(who::text, ''), true);
	execute 'set local role ' || case when who is null then 'anon' else 'authenticated' end;
	execute question into answer;
	execute 'reset role';
	return coalesce(answer, 'nothing');
exception when others then
	return 'error ' || sqlstate;
end $$;

do $$
declare
	ana constant uuid := '00000000-0000-4000-8000-00000000000a';
	bob constant uuid := '00000000-0000-4000-8000-00000000000b';
	eve constant uuid := '00000000-0000-4000-8000-00000000000e';
	denied constant text := 'error 42501';
	ana_code text;
	bob_code text;
	line text[];
	got text;
	total integer := 0;
	wrong text := '';
	tests text[];
begin
	if exists (select from public.players) then
		raise exception 'ESSAI PAS LANCÉ : il y a déjà des joueurs';
	end if;
	insert into auth.users (id, email) values
		(ana, 'ana@example.invalid'), (bob, 'bob@example.invalid'), (eve, 'eve@example.invalid');

	-- Who, question, expected answer. CODE_ANA and CODE_BOB: their first codes.
	tests := array[
		-- Not connected: nothing but ping
		['', 'select public.ping()', '1'],
		['', 'select count(*) from public.players', denied],
		['', 'select count(*) from public.friend_codes', denied],
		['', 'select count(*) from public.friendships', denied],
		['', 'select count(*) from public.records', denied],
		['', 'select count(*) from public.player_feats', denied],
		['', 'select public.set_pseudo(''Nobody'')', denied],
		['', 'select count(*) from public.board(1, 1, false)', denied],
		['', 'select public.delete_account()', denied],
		-- Pseudo
		['ana', 'select count(*) from public.board(1, 1, false)', 'error P0001'],
		['ana', 'select public.set_pseudo(''a b'')', 'invalid'],
		['ana', 'select public.set_pseudo(null)', 'invalid'],
		['ana', 'select public.set_pseudo(''Ana'')', 'ok'],
		['bob', 'select public.set_pseudo(''ANA'')', 'taken'],
		['bob', 'select public.set_pseudo(''Bébé'')', 'ok'],
		['eve', 'select public.set_pseudo(''Eve'')', 'ok'],
		['ana', 'select code ~ ''^[2-9BCDFGHJKMNP-TV-XZ]{6}$'' from public.friend_codes', 'true'],
		-- Before being friends: only their own lines
		['ana', 'select string_agg(pseudo, '','') from public.players', 'Ana'],
		['ana', 'select count(*) from public.friend_codes', '1'],
		['ana', 'select count(*) from public.friend_codes where code = ''CODE_BOB''', '0'],
		['ana', 'select hidden from public.players', denied],
		['ana', 'select seen_on from public.players', denied],
		-- Friends
		['ana', 'select public.add_friend(''CODE_ANA'')', 'self'],
		['ana', 'select public.add_friend(''000000'')', 'unknown'],
		['ana', 'select public.add_friend(null)', 'unknown'],
		['ana', 'select public.add_friend(lower('' CODE_BOB ''))', 'added'],
		['bob', 'select public.add_friend(''CODE_ANA'')', 'already'],
		['ana', 'select string_agg(pseudo, '','' order by pseudo) from public.players', 'Ana,Bébé'],
		['bob', 'select string_agg(pseudo, '','' order by pseudo) from public.players', 'Ana,Bébé'],
		['eve', 'select string_agg(pseudo, '','') from public.players', 'Eve'],
		['eve', 'select count(*) from public.friendships', '0'],
		['ana', 'select count(*) from public.friend_codes', '1'],
		-- Records
		['ana', 'select public.add_record(1, 1, 699, ''rouge'', current_date)', 'too_fast'],
		['ana', 'select public.add_record(1, 1, -5, ''rouge'', current_date)', 'too_fast'],
		['ana', 'select public.add_record(1, 1, null, ''rouge'', current_date)', 'refused'],
		['ana', 'select public.add_record(9, 1, 2000, ''rouge'', current_date)', 'refused'],
		['ana', 'select public.add_record(1, 2, 2000, ''rouge'', current_date)', 'refused'],
		['ana', 'select public.add_record(1, 1, 2000, ''licorne'', current_date)', 'refused'],
		['ana', 'select public.add_record(1, 1, 2000, ''rouge'', current_date + 2)', 'refused'],
		['ana', 'select public.add_record(1, 1, 2000, ''rouge'', ''2020-01-01'')', 'refused'],
		['ana', 'select public.add_record(1, 1, 2000, ''rouge'', current_date)', 'kept'],
		['ana', 'select public.add_record(1, 1, 2000, ''rouge'', current_date)', 'kept'],
		['ana', 'select public.add_record(1, 1, 1900, null, current_date)', 'kept'],
		['ana', 'select public.add_record(1, 1, 2100, ''rouge'', current_date)', 'kept'],
		['ana', 'select public.add_record(1, 1, 2200, ''rouge'', current_date)', 'not_better'],
		['ana', 'select string_agg(time_cs::text, '','' order by time_cs) from public.records', '1900,2000,2100'],
		['bob', 'select count(*) from public.records', '0'],
		['bob', 'select public.add_record(1, 1, 1800, ''bleue'', current_date)', 'kept'],
		['eve', 'select public.add_record(1, 1, 1500, ''rouge'', current_date)', 'kept'],  -- she never played: no check can tell
		['ana', 'select string_agg(place || pseudo || time_cs || case when is_me then ''*'' else '''' end, '' '' order by place) from public.board(1, 1, false)', '1Eve1500 2Bébé1800 3Ana1900*'],
		['ana', 'select string_agg(place || pseudo || time_cs || case when is_me then ''*'' else '''' end, '' '' order by place) from public.board(1, 1, true)', '1Bébé1800 2Ana1900*'],
		['eve', 'select string_agg(pseudo, '','') from public.board(1, 1, true)', 'Eve'],
		-- The date: only on my own line
		['ana', 'select string_agg(pseudo || (day = current_date), '','') from public.board(1, 1, false) where day is not null', 'Anatrue'],
		['ana', 'select string_agg(pseudo || (day = current_date), '','') from public.board(1, 1, true) where day is not null', 'Anatrue'],
		-- Nobody writes a table, not even their own lines
		['ana', 'insert into public.records (player_id, level, course, time_cs, day) values (''00000000-0000-4000-8000-00000000000a'', 1, 1, 1, current_date) returning 1', denied],
		['ana', 'update public.records set time_cs = 1 returning 1', denied],
		['ana', 'delete from public.records returning 1', denied],
		['ana', 'update public.players set pseudo = ''Hop'' returning 1', denied],
		['ana', 'insert into public.friendships values (''00000000-0000-4000-8000-00000000000a'', ''00000000-0000-4000-8000-00000000000e'') returning 1', denied],
		['ana', 'delete from public.friendships returning 1', denied],
		['ana', 'update public.friend_codes set code = ''AAAAAA'' returning 1', denied],
		['ana', 'insert into public.player_feats values (''00000000-0000-4000-8000-00000000000a'', ''mur'') returning 1', denied],
		['ana', 'select count(*) from private.tries', denied],
		['ana', 'select private.may_try(''friend'', 1000, ''1 second'')', denied],
		['ana', 'select private.new_code()', denied],
		-- Feats and balls
		['ana', 'select public.choose_ball(''agate'')', 'refused'],
		['ana', 'select public.add_feat(''licorne'', 1, current_date)', 'refused'],
		['ana', 'select public.add_feat(''mur'', null, null)', 'kept'],
		['ana', 'select public.choose_ball(''agate'')', 'chosen'],
		['bob', 'select ball from public.players where pseudo = ''Ana''', 'agate'],
		['bob', 'select count(*) from public.player_feats', '0'],
		-- A new code: the old one stops, the friends stay
		['ana', 'select length(public.renew_code())', '6'],
		['eve', 'select public.add_friend(''CODE_ANA'')', 'unknown'],
		['ana', 'select count(*) from public.friendships', '1'],
		-- Remove
		['eve', 'select public.remove_friend(''Ana'')', 'unknown'],
		['eve', 'select public.remove_friend(''Personne'')', 'unknown'],
		['bob', 'select public.remove_friend(''ana'')', 'removed'],
		['ana', 'select string_agg(pseudo, '','') from public.players', 'Ana'],
		['ana', 'select public.add_friend(''CODE_BOB'')', 'added']
	];
	foreach line slice 1 in array tests loop
		if ana_code is null then  -- only once: Ana changes it later
			select code into ana_code from public.friend_codes where player_id = ana;
		end if;
		select code into bob_code from public.friend_codes where player_id = bob;
		got := pg_temp.ask(
			case line[1] when 'ana' then ana when 'bob' then bob when 'eve' then eve end,
			replace(replace(line[2], 'CODE_ANA', coalesce(ana_code, '')), 'CODE_BOB', coalesce(bob_code, '')));
		total := total + 1;
		if got is distinct from line[3] then
			wrong := wrong || format(E'\n- %s : %s\n  attendu %s, reçu %s', line[1], line[2], line[3], got);
		end if;
	end loop;

	-- 500 codes: every allowed sign comes, no other
	select string_agg(distinct sign, '' order by sign) into got
		from (select private.new_code() as code from generate_series(1, 500)) codes,
		lateral regexp_split_to_table(code, '') as sign;
	total := total + 1;
	if got <> '23456789BCDFGHJKMNPQRSTVWXZ' then
		wrong := wrong || E'\n- signes des codes : ' || got;
	end if;

	-- Guessing codes: 10 tries an hour, then even the right code is refused; an hour later it works again
	delete from private.tries where player_id = eve;
	for i in 1..10 loop
		got := pg_temp.ask(eve, 'select public.add_friend(''000000'')');
	end loop;
	got := got || ' ' || pg_temp.ask(eve, format('select public.add_friend(%L)', bob_code));
	update private.tries set started_at = started_at - interval '1 hour' where player_id = eve;
	got := got || ' ' || pg_temp.ask(eve, format('select public.add_friend(%L)', bob_code));
	total := total + 1;
	if got <> 'unknown too_many added' then
		wrong := wrong || E'\n- codes devinés : ' || got;
	end if;

	-- Hidden by hand: out of the world list, still among friends
	update public.players set hidden = true where id = eve;
	got := pg_temp.ask(ana, 'select string_agg(pseudo, '','' order by place) from public.board(1, 1, false)')
		|| ' ' || pg_temp.ask(bob, 'select string_agg(pseudo, '','' order by place) from public.board(1, 1, true)');
	total := total + 1;
	if got <> 'Bébé,Ana Eve,Bébé,Ana' then
		wrong := wrong || E'\n- joueur caché : ' || got;
	end if;

	-- 60 faster players: Ana, 62nd, gets the first 50, the one just ahead of her, and herself
	insert into auth.users (id, email)
		select md5('fast' || n)::uuid, 'fast' || n || '@example.invalid' from generate_series(1, 60) n;
	insert into public.players (id, pseudo) select md5('fast' || n)::uuid, 'Fast' || n from generate_series(1, 60) n;
	insert into public.records (player_id, level, course, time_cs, ball, day)
		select md5('fast' || n)::uuid, 1, 1, 1000 + n, 'rouge', current_date from generate_series(1, 60) n;
	got := pg_temp.ask(ana, 'select count(*) || '' '' || string_agg(place || pseudo, '','' order by place)
		filter (where place in (1, 50) or place > 50) from public.board(1, 1, false)');
	delete from auth.users where email like 'fast%';
	total := total + 1;
	if got <> '52 1Fast1,50Fast50,61Bébé,62Ana' then
		wrong := wrong || E'\n- au-delà des 50 : ' || got;
	end if;

	-- Deleting: only the caller goes, nothing of them stays, and the session still open can create nothing again
	perform pg_temp.ask(ana, 'select public.delete_account()');
	got := concat_ws(' ',
		(select count(*) from auth.users where id in (ana, bob, eve)),
		(select count(*) from public.players),
		(select count(*) from public.friend_codes where player_id = ana),
		(select count(*) from public.records where player_id = ana),
		(select count(*) from public.player_feats where player_id = ana),
		(select count(*) from public.friendships where ana in (player_a, player_b)),
		(select count(*) from private.tries where player_id = ana),
		pg_temp.ask(ana, 'select public.set_pseudo(''Retour'')'),
		pg_temp.ask(ana, 'select count(*) from public.board(1, 1, false)'));
	total := total + 1;
	if got <> '2 2 0 0 0 0 0 error 23503 error P0001' then
		wrong := wrong || E'\n- compte supprimé : ' || got;
	end if;

	if wrong = '' then
		raise exception 'ESSAI BON : % sur %. Tout est annulé, cette erreur est voulue.', total, total;
	end if;
	raise exception 'ESSAI RATÉ :%', wrong;
end $$;
