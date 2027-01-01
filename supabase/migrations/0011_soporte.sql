-- Chat de soporte: un hilo por persona, que responde cualquier administrador.
create table support_messages (
  id bigint generated always as identity primary key,
  user_id uuid not null references profiles on delete cascade,
  sender_id uuid not null references profiles,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index on support_messages (user_id, id);
alter table support_messages enable row level security;
revoke all on support_messages from anon, authenticated;
grant select on support_messages to authenticated;
grant insert (user_id, sender_id, body) on support_messages to authenticated;

create policy read_own on support_messages for select
  using (user_id = auth.uid() or is_admin());
-- Sin exigir cuenta activa: una persona suspendida también puede pedir ayuda.
create policy insert_own on support_messages for insert
  with check (sender_id = auth.uid() and (user_id = auth.uid() or is_admin()));

create function support_threads()
returns table (user_id uuid, name text, last_body text, waiting boolean)
language sql stable security definer set search_path = public as $$
  select m.user_id, p.full_name, m.body, m.sender_id = m.user_id
  from (select distinct on (s.user_id) s.* from support_messages s
        order by s.user_id, s.id desc) m
  join profiles p on p.id = m.user_id
  where is_admin()
  order by m.id desc
$$;
revoke execute on function support_threads() from public, anon;
grant execute on function support_threads() to authenticated;

do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table support_messages;
  end if;
end $$;
