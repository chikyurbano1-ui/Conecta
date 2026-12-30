-- Solo alguien involucrado puede saber si existe un bloqueo.
create or replace function is_blocked_between(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = public as
$$ select auth.uid() in (a, b) and exists (select 1 from user_blocks
     where (blocker_id = a and blocked_id = b) or (blocker_id = b and blocked_id = a)) $$;
