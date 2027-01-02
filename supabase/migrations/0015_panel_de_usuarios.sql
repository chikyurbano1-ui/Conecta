-- Panel de usuarios: ver, suspender por días y eliminar.
alter table profiles add column suspended_until timestamptz;

create function not_suspended(p_at timestamptz, p_until timestamptz) returns boolean
language sql stable as $$ select p_at is null or (p_until is not null and p_until <= now()) $$;
grant execute on function not_suspended(timestamptz, timestamptz) to anon, authenticated;

create or replace function is_active_user() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from profiles where id = auth.uid()
     and not_suspended(suspended_at, suspended_until)) $$;

create or replace function is_listed(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from professional_profiles pp
    join profiles pr on pr.id = pp.user_id
    left join categories ca on ca.id = pp.category_id
    where pp.user_id = p and pp.is_published and not_suspended(pr.suspended_at, pr.suspended_until)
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

create or replace function create_booking(p_service uuid, p_scheduled_at timestamptz, p_note text default '',
                               p_payment text default 'cash')
returns uuid language plpgsql security definer set search_path = public as $$
declare s record; new_id uuid;
begin
  if not is_active_user() then raise exception 'cuenta no autorizada'; end if;
  if p_scheduled_at is null or p_scheduled_at <= now() then raise exception 'la fecha debe ser futura'; end if;

  select sv.*, co.commission_bps into s
  from services sv
  join professional_profiles pp on pp.user_id = sv.professional_id and pp.is_published
  join profiles pr on pr.id = pp.user_id and not_suspended(pr.suspended_at, pr.suspended_until)
  join comunas cm on cm.id = pp.comuna_id
  join countries co on co.code = cm.country_code
  where sv.id = p_service and sv.is_active;

  if not found then raise exception 'servicio no disponible'; end if;
  if s.professional_id = auth.uid() then raise exception 'no puedes contratarte a ti mismo'; end if;
  if is_blocked_between(auth.uid(), s.professional_id) then raise exception 'usuario bloqueado'; end if;

  insert into bookings (client_id, professional_id, service_id, scheduled_at, note,
                        price_amount, currency_code, commission_bps, payment_method)
  values (auth.uid(), s.professional_id, s.id, p_scheduled_at, coalesce(p_note, ''),
          case when s.price_type = 'fixed' then s.price_amount end, s.currency_code, s.commission_bps, p_payment)
  returning id into new_id;
  return new_id;
end $$;

create function admin_users()
returns table (id uuid, name text, username text, email text, phone text, category text,
               is_admin boolean, suspended boolean, suspended_until timestamptz, bookings bigint)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.username::text, u.email::text, pv.phone::text, c.name,
         exists(select 1 from admins a where a.user_id = p.id),
         not not_suspended(p.suspended_at, p.suspended_until), p.suspended_until,
         (select count(*) from bookings b where p.id in (b.client_id, b.professional_id))
  from profiles p
  join auth.users u on u.id = p.id
  left join private_profiles pv on pv.user_id = p.id
  left join professional_profiles pp on pp.user_id = p.id
  left join categories c on c.id = pp.category_id
  where public.is_admin()
  order by p.full_name
$$;
revoke execute on function admin_users() from public, anon;
grant execute on function admin_users() to authenticated;

-- p_days: null quita la suspensión, 0 es sin fecha de término.
create function admin_set_suspension(p_user uuid, p_days int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() or exists (select 1 from admins where user_id = p_user) or p_days < 0 then
    raise exception 'no autorizado';
  end if;
  update profiles set
    suspended_at = case when p_days is null then null else now() end,
    suspended_until = case when p_days > 0 then now() + make_interval(days => p_days) end
  where id = p_user;
  if not found then raise exception 'usuario no existe'; end if;
  insert into notifications (user_id, kind, payload)
  values (p_user, 'suspension', jsonb_build_object('text',
    case when p_days is null then 'Tu cuenta volvió a estar activa.'
         when p_days = 0 then 'Tu cuenta fue suspendida. Escribe a Ayuda y soporte.'
         else 'Tu cuenta fue suspendida por ' || p_days || ' días.' end));
end $$;
revoke execute on function admin_set_suspension(uuid, int) from public, anon;
grant execute on function admin_set_suspension(uuid, int) to authenticated;

create function admin_delete_user(p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() or p_user is null or exists (select 1 from admins where user_id = p_user) then
    raise exception 'no autorizado';
  end if;
  delete from reports where p_user in (reporter_id, reported_user_id)
    or review_booking_id in (select booking_id from reviews where p_user in (client_id, professional_id));
  delete from reviews where p_user in (client_id, professional_id);
  delete from bookings where p_user in (client_id, professional_id);
  delete from conversations where p_user in (client_id, professional_id);
  delete from messages where sender_id = p_user;
  delete from support_messages where p_user in (user_id, sender_id);
  delete from auth.users where id = p_user;
end $$;
revoke execute on function admin_delete_user(uuid) from public, anon;
grant execute on function admin_delete_user(uuid) to authenticated;

-- Para borrar también las fotos de una cuenta eliminada.
create policy conecta_admin_listar on storage.objects for select to authenticated
  using (bucket_id in ('avatars', 'portfolio', 'credentials') and public.is_admin());
create policy conecta_admin_borrar on storage.objects for delete to authenticated
  using (bucket_id in ('avatars', 'portfolio', 'credentials') and public.is_admin());
