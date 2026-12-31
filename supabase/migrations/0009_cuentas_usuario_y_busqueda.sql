-- Tipo de cuenta, nombre de usuario, categorías buscables y directorio.
alter table profiles
  add column account_kind text not null default 'member' check (account_kind in ('member', 'company')),
  add column username text unique check (username ~ '^[a-z0-9._]{3,20}$');
grant update (username) on profiles to authenticated;

create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_phone text := new.raw_user_meta_data ->> 'phone';
  v_comuna text := new.raw_user_meta_data ->> 'comuna_id';
  v_user text := lower(new.raw_user_meta_data ->> 'username');
  v_comuna_id bigint;
begin
  if v_comuna ~ '^[0-9]{1,9}$' then
    select id into v_comuna_id from comunas where id = v_comuna::bigint;
  end if;
  if v_user !~ '^[a-z0-9._]{3,20}$' or exists (select 1 from profiles where username = v_user) then
    v_user := null;
  end if;
  insert into profiles (id, full_name, comuna_id, username, account_kind)
  values (new.id, left(coalesce(new.raw_user_meta_data ->> 'full_name', ''), 120), v_comuna_id, v_user,
          case when new.raw_user_meta_data ->> 'account_kind' = 'company' then 'company' else 'member' end);
  insert into private_profiles (user_id, phone)
  values (new.id, case when v_phone ~ '^\+[0-9]{8,15}$' then v_phone end);
  return new;
end $$;

create function username_available(p_username text) returns boolean
language sql stable security definer set search_path = public as
$$ select not exists (select 1 from profiles where username = lower(p_username)) $$;
revoke execute on function username_available(text) from public;
grant execute on function username_available(text) to anon, authenticated;

-- Intentos de ingreso por usuario. Solo la usa la función del servidor.
create table login_attempts (
  id bigint generated always as identity primary key,
  username text not null,
  created_at timestamptz not null default now()
);
create index on login_attempts (username, created_at);
alter table login_attempts enable row level security;
revoke all on login_attempts from anon, authenticated;

alter table categories add column keywords text not null default '';
insert into categories (slug, name, sort_order) values ('salud', 'Salud', 44)
on conflict (slug) do nothing;
update categories c set keywords = k.words
from (values
  ('salud', 'dentista kinesiologo psicologo enfermera nutricionista medico'),
  ('electricidad', 'electricista'), ('gasfiteria', 'gasfiter fontanero plomero destape'),
  ('barberia', 'barbero corte barba'), ('peluqueria', 'peluquero estilista corte pelo tintura'),
  ('mecanica', 'mecanico auto taller'), ('construccion', 'maestro albanil constructor remodelacion'),
  ('pintura', 'pintor'), ('carpinteria', 'carpintero mueblista'), ('soldadura', 'soldador herrero'),
  ('cerrajeria', 'cerrajero llaves'), ('jardineria', 'jardinero poda'), ('limpieza', 'aseo nana'),
  ('celulares', 'telefono pantalla tecnico'), ('computadores', 'notebook pc tecnico'),
  ('informatica', 'programador redes soporte'), ('profesionales', 'abogado contador arquitecto ingeniero'),
  ('fotografia', 'fotografo'), ('clases', 'profesor tutor'), ('transporte', 'chofer conductor'),
  ('fletes', 'mudanza camion'), ('mascotas', 'veterinario perro gato')
) as k(slug, words)
where c.slug = k.slug;

alter table professional_profiles add column category_id bigint references categories;
grant insert (category_id) on professional_profiles to authenticated;
grant update (category_id) on professional_profiles to authenticated;

-- Solo se listan quienes tienen aprobados los documentos de su tipo.
create or replace function is_listed(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from professional_profiles pp join profiles pr on pr.id = pp.user_id
    where pp.user_id = p and pp.is_published and pr.suspended_at is null
      and not exists (
        select 1 from unnest(case pp.provider_type::text
            when 'business' then array['local_photo', 'local_permit']
            when 'professional' then array['certificate']
            else array['independent_proof'] end) as required(kind)
        where not exists (select 1 from credentials c
          where c.professional_id = p and c.kind = required.kind and c.status = 'verified')))
$$;

create function search_providers(p_category bigint default null, p_query text default '')
returns table (id uuid, name text, headline text, bio text, comuna text,
               category text, provider_type text, address text)
language sql stable security definer set search_path = public as $$
  select pp.user_id, pr.full_name, pp.headline, pp.bio, cm.name, ca.name,
         pp.provider_type::text, pp.business_address
  from professional_profiles pp
  join profiles pr on pr.id = pp.user_id
  left join comunas cm on cm.id = pp.comuna_id
  left join categories ca on ca.id = pp.category_id
  where is_listed(pp.user_id)
    and (p_category is null or pp.category_id = p_category)
    and (coalesce(trim(p_query), '') = '' or position(
      translate(lower(trim(p_query)), 'áéíóúüñ', 'aeiouun') in
      translate(lower(concat_ws(' ', pr.full_name, pp.headline, ca.name, ca.keywords)),
                'áéíóúüñ', 'aeiouun')) > 0)
  order by pp.rating_avg desc, pr.full_name
  limit 50
$$;
revoke execute on function search_providers(bigint, text) from public;
grant execute on function search_providers(bigint, text) to anon, authenticated;
