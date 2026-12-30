-- CONECTA · Etapa 1 · esquema inicial (PostgreSQL / Supabase)
-- Dinero: enteros en la unidad mínima de la moneda (CLP no tiene decimales).
-- Comisión: puntos base (1000 = 10 %).

-- ---------- Tipos ----------
create type price_type as enum ('fixed', 'from', 'quote');
create type booking_status as enum ('pending', 'accepted', 'rejected', 'in_progress', 'completed', 'cancelled');
create type verification_status as enum ('unverified', 'pending', 'verified', 'rejected');
create type report_status as enum ('open', 'reviewing', 'resolved', 'dismissed');

-- ---------- Catálogos ----------
create table countries (
  code text primary key check (code ~ '^[A-Z]{2}$'),
  name text not null,
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  default_locale text not null,
  commission_bps int not null default 1000 check (commission_bps between 0 and 3000)
);

create table comunas (
  id bigint generated always as identity primary key,
  country_code text not null references countries,
  region text not null,
  name text not null,
  unique (country_code, region, name)
);

create table categories (
  id bigint generated always as identity primary key,
  slug text not null unique check (slug ~ '^[a-z0-9-]+$'),
  name text not null,
  sort_order int not null default 0,
  is_active boolean not null default true
);

-- ---------- Cuentas ----------
-- Datos visibles para otros usuarios con sesión.
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 120),
  avatar_path text,
  comuna_id bigint references comunas,
  suspended_at timestamptz,
  created_at timestamptz not null default now()
);

-- Datos privados: solo el dueño y los administradores.
create table private_profiles (
  user_id uuid primary key references profiles on delete cascade,
  phone text check (phone is null or phone ~ '^\+[0-9]{8,15}$')
);

-- Los administradores se agregan solo desde el panel de Supabase (SQL).
create table admins (
  user_id uuid primary key references profiles on delete cascade,
  created_at timestamptz not null default now()
);

create table professional_profiles (
  user_id uuid primary key references profiles on delete cascade,
  headline text not null check (char_length(headline) between 3 and 80),
  bio text not null default '' check (char_length(bio) <= 2000),
  comuna_id bigint references comunas,
  is_published boolean not null default false,
  identity_status verification_status not null default 'unverified',
  rating_avg numeric(3,2) not null default 0,
  rating_count int not null default 0,
  created_at timestamptz not null default now()
);

create table credentials (
  id uuid primary key default gen_random_uuid(),
  professional_id uuid not null references professional_profiles on delete cascade,
  title text not null check (char_length(title) between 3 and 120),
  document_path text not null,
  status verification_status not null default 'pending',
  reviewed_by uuid references admins,
  reviewed_at timestamptz
);

-- ---------- Oferta ----------
create table services (
  id uuid primary key default gen_random_uuid(),
  professional_id uuid not null references professional_profiles on delete cascade,
  category_id bigint not null references categories,
  title text not null check (char_length(title) between 3 and 100),
  description text not null default '' check (char_length(description) <= 2000),
  price_type price_type not null,
  price_amount bigint check (price_amount > 0),
  currency_code text not null default 'CLP' check (currency_code ~ '^[A-Z]{3}$'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  check ((price_type = 'quote') = (price_amount is null))
);
create index on services (category_id) where is_active;
create index on services (professional_id);

create table portfolio_photos (
  id uuid primary key default gen_random_uuid(),
  professional_id uuid not null references professional_profiles on delete cascade,
  path text not null,
  caption text check (char_length(caption) <= 200),
  created_at timestamptz not null default now()
);

create table availability (
  professional_id uuid not null references professional_profiles on delete cascade,
  weekday smallint not null check (weekday between 0 and 6),
  start_time time not null,
  end_time time not null,
  primary key (professional_id, weekday, start_time),
  check (end_time > start_time)
);

create table favorites (
  user_id uuid not null references profiles on delete cascade,
  professional_id uuid not null references professional_profiles on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, professional_id)
);

-- ---------- Contrataciones ----------
create table bookings (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references profiles,
  professional_id uuid not null references professional_profiles,
  service_id uuid not null references services,
  status booking_status not null default 'pending',
  scheduled_at timestamptz not null,
  note text not null default '' check (char_length(note) <= 1000),
  price_amount bigint check (price_amount > 0),       -- null = presupuesto pendiente
  currency_code text not null,
  commission_bps int not null,                        -- copia fija al contratar
  created_at timestamptz not null default now(),
  check (client_id <> professional_id)
);
create index on bookings (client_id, created_at desc);
create index on bookings (professional_id, created_at desc);

create table reviews (
  booking_id uuid primary key references bookings,
  client_id uuid not null references profiles,
  professional_id uuid not null references professional_profiles,
  rating smallint not null check (rating between 1 and 5),
  comment text not null default '' check (char_length(comment) <= 1000),
  photo_path text,
  is_hidden boolean not null default false,
  created_at timestamptz not null default now()
);

-- ---------- Chat, seguridad y avisos ----------
create table conversations (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references profiles,
  professional_id uuid not null references professional_profiles,
  created_at timestamptz not null default now(),
  unique (client_id, professional_id),
  check (client_id <> professional_id)
);

create table messages (
  id bigint generated always as identity primary key,
  conversation_id uuid not null references conversations on delete cascade,
  sender_id uuid not null references profiles,
  body text check (char_length(body) between 1 and 2000),
  photo_path text,
  created_at timestamptz not null default now(),
  check (body is not null or photo_path is not null)
);
create index on messages (conversation_id, created_at);

create table user_blocks (
  blocker_id uuid not null references profiles on delete cascade,
  blocked_id uuid not null references profiles on delete cascade,
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create table reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references profiles,
  reported_user_id uuid not null references profiles,
  review_booking_id uuid references reviews,
  reason text not null check (char_length(reason) between 5 and 1000),
  status report_status not null default 'open',
  created_at timestamptz not null default now()
);

create table notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references profiles on delete cascade,
  kind text not null,
  payload jsonb not null default '{}',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table promotions (
  id uuid primary key default gen_random_uuid(),
  country_code text not null references countries,
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  check (ends_at > starts_at)
);

-- ---------- Funciones ----------
create function is_admin() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from admins where user_id = auth.uid()) $$;

create function is_active_user() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from profiles where id = auth.uid() and suspended_at is null) $$;

create function is_blocked_between(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from user_blocks
     where (blocker_id = a and blocked_id = b) or (blocker_id = b and blocked_id = a)) $$;

-- Publicado y sin suspensión.
create function is_listed(p uuid) returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from professional_profiles pp join profiles pr on pr.id = pp.user_id
     where pp.user_id = p and pp.is_published and pr.suspended_at is null) $$;

-- ¿Hay una contratación o conversación entre esta persona y yo?
create function shares_contact(p uuid) returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from bookings where (client_id = p and professional_id = auth.uid())
                                           or (professional_id = p and client_id = auth.uid()))
       or exists (select 1 from conversations where (client_id = p and professional_id = auth.uid())
                                           or (professional_id = p and client_id = auth.uid())) $$;

create function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, full_name)
  values (new.id, left(coalesce(new.raw_user_meta_data ->> 'full_name', ''), 120));
  insert into private_profiles (user_id) values (new.id);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- El precio y la comisión los fija el servidor, nunca la app.
create function create_booking(p_service uuid, p_scheduled_at timestamptz, p_note text default '')
returns uuid language plpgsql security definer set search_path = public as $$
declare s record; new_id uuid;
begin
  if not is_active_user() then raise exception 'cuenta no autorizada'; end if;
  if p_scheduled_at is null or p_scheduled_at <= now() then raise exception 'la fecha debe ser futura'; end if;

  select sv.*, co.commission_bps into s
  from services sv
  join professional_profiles pp on pp.user_id = sv.professional_id and pp.is_published
  join profiles pr on pr.id = pp.user_id and pr.suspended_at is null
  join comunas cm on cm.id = pp.comuna_id
  join countries co on co.code = cm.country_code
  where sv.id = p_service and sv.is_active;

  if not found then raise exception 'servicio no disponible'; end if;
  if s.professional_id = auth.uid() then raise exception 'no puedes contratarte a ti mismo'; end if;
  if is_blocked_between(auth.uid(), s.professional_id) then raise exception 'usuario bloqueado'; end if;

  insert into bookings (client_id, professional_id, service_id, scheduled_at, note,
                        price_amount, currency_code, commission_bps)
  values (auth.uid(), s.professional_id, s.id, p_scheduled_at, coalesce(p_note, ''),
          case when s.price_type = 'fixed' then s.price_amount end, s.currency_code, s.commission_bps)
  returning id into new_id;
  return new_id;
end $$;

-- El profesional propone el precio cuando es "desde" o "presupuesto".
create function quote_booking(p_booking uuid, p_amount bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_active_user() or p_amount is null or p_amount <= 0 then raise exception 'no autorizado'; end if;
  update bookings set price_amount = p_amount
  where id = p_booking and professional_id = auth.uid() and status = 'pending';
  if not found then raise exception 'no autorizado'; end if;
end $$;

-- Único camino para cambiar el estado de un trabajo.
-- El profesional acepta/rechaza/inicia; el CLIENTE confirma que terminó.
create function change_booking_status(p_booking uuid, p_new booking_status) returns void
language plpgsql security definer set search_path = public as $$
declare b bookings; is_client boolean; is_pro boolean; ok boolean;
begin
  if not is_active_user() then raise exception 'cuenta no autorizada'; end if;
  select * into b from bookings where id = p_booking for update;
  if not found then raise exception 'no autorizado'; end if;
  is_client := b.client_id = auth.uid();
  is_pro := b.professional_id = auth.uid();
  if not (is_client or is_pro) then raise exception 'no autorizado'; end if;

  ok := case
    when b.status = 'pending'     and p_new = 'accepted'    then is_pro and b.price_amount is not null
    when b.status = 'pending'     and p_new = 'rejected'    then is_pro
    when b.status = 'accepted'    and p_new = 'in_progress' then is_pro
    when b.status = 'in_progress' and p_new = 'completed'   then is_client
    when b.status in ('pending', 'accepted') and p_new = 'cancelled' then true
    else false
  end;
  if not ok then raise exception 'cambio de estado no permitido'; end if;
  update bookings set status = p_new where id = p_booking;
end $$;

create function refresh_rating() returns trigger
language plpgsql security definer set search_path = public as $$
declare pid uuid := coalesce(new.professional_id, old.professional_id);
begin
  update professional_profiles set
    rating_count = (select count(*) from reviews where professional_id = pid and not is_hidden),
    rating_avg = coalesce((select avg(rating) from reviews where professional_id = pid and not is_hidden), 0)
  where user_id = pid;
  return null;
end $$;
create trigger reviews_rating after insert or update or delete on reviews
  for each row execute function refresh_rating();

-- ---------- Permisos ----------
-- Se parte de cero: se quita todo y se concede solo lo necesario.
revoke all on all tables in schema public from anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

grant execute on function is_admin(), is_active_user(), is_blocked_between(uuid, uuid),
  is_listed(uuid), shares_contact(uuid) to anon, authenticated;
grant execute on function create_booking(uuid, timestamptz, text),
  quote_booking(uuid, bigint), change_booking_status(uuid, booking_status) to authenticated;

grant select on countries, comunas, categories, professional_profiles, services,
  portfolio_photos, availability, reviews, promotions to anon, authenticated;
grant select on profiles to anon, authenticated;
grant select on private_profiles, admins, credentials, favorites, bookings, conversations,
  messages, user_blocks, reports, notifications to authenticated;

grant update (full_name, avatar_path, comuna_id) on profiles to authenticated;
grant update (phone) on private_profiles to authenticated;
grant insert (user_id, headline, bio, comuna_id, is_published) on professional_profiles to authenticated;
grant update (headline, bio, comuna_id, is_published) on professional_profiles to authenticated;
grant insert (professional_id, title, document_path) on credentials to authenticated;
grant insert, update, delete on services, portfolio_photos, availability to authenticated;
grant insert, delete on favorites, user_blocks to authenticated;
grant insert (booking_id, client_id, professional_id, rating, comment, photo_path) on reviews to authenticated;
grant insert (client_id, professional_id) on conversations to authenticated;
grant insert (conversation_id, sender_id, body, photo_path) on messages to authenticated;
grant insert (reporter_id, reported_user_id, review_booking_id, reason) on reports to authenticated;
grant update (read_at) on notifications to authenticated;

-- ---------- Row Level Security ----------
do $$ declare t text; begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table %I enable row level security', t);
  end loop;
end $$;

create policy read_all on countries for select using (true);
create policy read_all on comunas for select using (true);
create policy read_all on categories for select using (is_active or is_admin());
create policy read_all on promotions for select using (now() between starts_at and ends_at or is_admin());

-- Solo se ven: uno mismo, profesionales publicados y contrapartes de un trabajo o chat.
create policy read_profiles on profiles for select using (
  id = auth.uid() or is_admin() or is_listed(id) or shares_contact(id));
create policy update_own on profiles for update
  using (id = auth.uid() and is_active_user()) with check (id = auth.uid());

create policy read_own on private_profiles for select using (user_id = auth.uid() or is_admin());
create policy update_own on private_profiles for update
  using (user_id = auth.uid() and is_active_user()) with check (user_id = auth.uid());

create policy read_own on admins for select using (user_id = auth.uid());

create policy read_published on professional_profiles for select
  using (is_listed(user_id) or shares_contact(user_id) or user_id = auth.uid() or is_admin());
create policy insert_own on professional_profiles for insert
  with check (user_id = auth.uid() and is_active_user());
create policy update_own on professional_profiles for update
  using (user_id = auth.uid() and is_active_user()) with check (user_id = auth.uid());

create policy read_own on credentials for select using (professional_id = auth.uid() or is_admin());
create policy insert_own on credentials for insert
  with check (professional_id = auth.uid() and is_active_user());

create policy read_public on services for select using (
  professional_id = auth.uid() or is_admin()
  or (is_active and is_listed(professional_id)));
create policy write_own on services for all
  using (professional_id = auth.uid() and is_active_user())
  with check (professional_id = auth.uid() and is_active_user());

create policy read_public on portfolio_photos for select using (
  professional_id = auth.uid() or is_listed(professional_id));
create policy write_own on portfolio_photos for all
  using (professional_id = auth.uid() and is_active_user())
  with check (professional_id = auth.uid() and is_active_user());

create policy read_public on availability for select using (true);
create policy write_own on availability for all
  using (professional_id = auth.uid() and is_active_user())
  with check (professional_id = auth.uid() and is_active_user());

create policy own on favorites for all
  using (user_id = auth.uid()) with check (user_id = auth.uid() and is_active_user());

create policy read_participant on bookings for select
  using (auth.uid() in (client_id, professional_id) or is_admin());

create policy read_visible on reviews for select
  using (not is_hidden or client_id = auth.uid() or is_admin());
create policy insert_verified on reviews for insert with check (
  client_id = auth.uid() and is_active_user() and exists (
    select 1 from bookings b where b.id = reviews.booking_id and b.status = 'completed'
      and b.client_id = auth.uid() and b.professional_id = reviews.professional_id));

create policy read_participant on conversations for select
  using (auth.uid() in (client_id, professional_id));
create policy insert_client on conversations for insert with check (
  client_id = auth.uid() and is_active_user()
  and not is_blocked_between(client_id, professional_id)
  and is_listed(professional_id));

create policy read_participant on messages for select using (exists (
  select 1 from conversations c where c.id = messages.conversation_id
    and auth.uid() in (c.client_id, c.professional_id)));
create policy insert_participant on messages for insert with check (
  sender_id = auth.uid() and is_active_user() and exists (
    select 1 from conversations c where c.id = messages.conversation_id
      and auth.uid() in (c.client_id, c.professional_id)
      and not is_blocked_between(c.client_id, c.professional_id)));

create policy own on user_blocks for all
  using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

create policy read_own on reports for select using (reporter_id = auth.uid() or is_admin());
create policy insert_own on reports for insert
  with check (reporter_id = auth.uid() and is_active_user());

create policy read_own on notifications for select using (user_id = auth.uid());
create policy update_own on notifications for update
  using (user_id = auth.uid()) with check (user_id = auth.uid());
