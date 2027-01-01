-- Categorías que exigen título.
alter table categories add column requires_title boolean not null default false;
update categories set name = 'Otros de salud', requires_title = true,
  keywords = 'medico matrona fonoaudiologo' where slug = 'salud';
update categories set sort_order = 999 where slug = 'otros';
insert into categories (slug, name, sort_order, requires_title, keywords) values
  ('dentista', 'Dentista', 46, true, 'odontologo dientes'),
  ('kinesiologia', 'Kinesiología', 47, true, 'kinesiologo'),
  ('psicologia', 'Psicología', 48, true, 'psicologo terapia'),
  ('nutricion', 'Nutrición', 49, true, 'nutricionista dieta'),
  ('enfermeria', 'Enfermería', 50, true, 'enfermera enfermero'),
  ('abogados', 'Abogados', 51, true, 'abogado legal')
on conflict (slug) do nothing;

create or replace function is_listed(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from professional_profiles pp
    join profiles pr on pr.id = pp.user_id
    left join categories ca on ca.id = pp.category_id
    where pp.user_id = p and pp.is_published and pr.suspended_at is null
      and not exists (
        select 1 from unnest(
          case pp.provider_type::text
            when 'business' then array['local_photo', 'local_permit']
            when 'professional' then array['certificate']
            else array['independent_proof'] end
          || case when ca.requires_title then array['certificate'] else array[]::text[] end
        ) as required(kind)
        where not exists (select 1 from credentials c
          where c.professional_id = p and c.kind = required.kind and c.status = 'verified')))
$$;

-- Solo se puede contratar a quien está verificado y visible.
create function check_booking_provider() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not is_listed(new.professional_id) then raise exception 'servicio no disponible'; end if;
  return new;
end $$;
revoke execute on function check_booking_provider() from public, anon, authenticated;
create trigger booking_provider_listed before insert on bookings
  for each row execute function check_booking_provider();

-- Abre (o devuelve) la conversación entre quien llama y otra persona.
create function open_conversation(p_other uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); found_id uuid;
begin
  if not is_active_user() or p_other is null or p_other = me then raise exception 'no autorizado'; end if;
  if is_blocked_between(me, p_other) then raise exception 'usuario bloqueado'; end if;
  select id into found_id from conversations
  where (client_id = me and professional_id = p_other)
     or (client_id = p_other and professional_id = me) limit 1;
  if found_id is not null then return found_id; end if;
  if is_listed(p_other)
     or exists (select 1 from bookings where client_id = me and professional_id = p_other) then
    insert into conversations (client_id, professional_id) values (me, p_other) returning id into found_id;
  elsif exists (select 1 from bookings where client_id = p_other and professional_id = me) then
    insert into conversations (client_id, professional_id) values (p_other, me) returning id into found_id;
  else
    raise exception 'no autorizado';
  end if;
  return found_id;
end $$;

create function my_conversations()
returns table (id uuid, other_id uuid, other_name text, last_body text)
language sql stable security definer set search_path = public as $$
  select c.id, o.id, o.full_name,
         (select m.body from messages m where m.conversation_id = c.id order by m.id desc limit 1)
  from conversations c
  join profiles o on o.id = case when c.client_id = auth.uid() then c.professional_id else c.client_id end
  where auth.uid() in (c.client_id, c.professional_id)
  order by (select max(m.id) from messages m where m.conversation_id = c.id) desc nulls last
$$;

create function my_bookings()
returns table (id uuid, status text, scheduled_at timestamptz, note text, price_amount bigint,
               service text, other_id uuid, other_name text, i_am_client boolean)
language sql stable security definer set search_path = public as $$
  select b.id, b.status::text, b.scheduled_at, b.note, b.price_amount, s.title,
         o.id, o.full_name, b.client_id = auth.uid()
  from bookings b
  join services s on s.id = b.service_id
  join profiles o on o.id = case when b.client_id = auth.uid() then b.professional_id else b.client_id end
  where auth.uid() in (b.client_id, b.professional_id)
  order by b.created_at desc
$$;
revoke execute on function open_conversation(uuid), my_conversations(), my_bookings() from public, anon;
grant execute on function open_conversation(uuid), my_conversations(), my_bookings() to authenticated;

-- Mensajes en vivo (respeta las políticas de acceso).
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table messages;
  end if;
end $$;
