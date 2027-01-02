-- Zonas: por ahora solo está abierta la Región Metropolitana de Santiago.
alter table comunas add column is_active boolean not null default false;
update comunas set is_active = true where region = 'Metropolitana de Santiago';

-- Cada persona ve lo de su región; sin sesión, Santiago.
create or replace function search_providers(p_category bigint default null, p_query text default '')
returns table (id uuid, name text, headline text, bio text, comuna text,
               category text, provider_type text, address text)
language sql stable security definer set search_path = public as $$
  select pp.user_id, pr.full_name, pp.headline, pp.bio, cm.name, ca.name,
         pp.provider_type::text, pp.business_address
  from professional_profiles pp
  join profiles pr on pr.id = pp.user_id
  join comunas cm on cm.id = pp.comuna_id
  left join categories ca on ca.id = pp.category_id
  where is_listed(pp.user_id)
    and cm.region = coalesce(
      (select c.region from profiles me join comunas c on c.id = me.comuna_id
       where me.id = auth.uid() and c.is_active),
      'Metropolitana de Santiago')
    and (p_category is null or pp.category_id = p_category)
    and (coalesce(trim(p_query), '') = '' or position(
      translate(lower(trim(p_query)), 'áéíóúüñ', 'aeiouun') in
      translate(lower(concat_ws(' ', pr.full_name, pp.headline, ca.name, ca.keywords)),
                'áéíóúüñ', 'aeiouun')) > 0)
  order by pp.rating_avg desc, pr.full_name
  limit 50
$$;
