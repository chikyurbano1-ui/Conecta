-- Cómo dijo el cliente que pagará. Solo informativo: la app no cobra.
alter table bookings add column payment_method text not null default 'cash'
  check (payment_method in ('cash', 'mercado_pago', 'banco_estado', 'tenpo'));

drop function create_booking(uuid, timestamptz, text);
create function create_booking(p_service uuid, p_scheduled_at timestamptz, p_note text default '',
                               p_payment text default 'cash')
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
                        price_amount, currency_code, commission_bps, payment_method)
  values (auth.uid(), s.professional_id, s.id, p_scheduled_at, coalesce(p_note, ''),
          case when s.price_type = 'fixed' then s.price_amount end, s.currency_code, s.commission_bps, p_payment)
  returning id into new_id;
  return new_id;
end $$;
revoke execute on function create_booking(uuid, timestamptz, text, text) from public, anon;
grant execute on function create_booking(uuid, timestamptz, text, text) to authenticated;

drop function my_bookings();
create function my_bookings()
returns table (id uuid, status text, scheduled_at timestamptz, note text, price_amount bigint,
               service text, other_id uuid, other_name text, i_am_client boolean, payment_method text)
language sql stable security definer set search_path = public as $$
  select b.id, b.status::text, b.scheduled_at, b.note, b.price_amount, s.title,
         o.id, o.full_name, b.client_id = auth.uid(), b.payment_method
  from bookings b
  join services s on s.id = b.service_id
  join profiles o on o.id = case when b.client_id = auth.uid() then b.professional_id else b.client_id end
  where auth.uid() in (b.client_id, b.professional_id)
  order by b.created_at desc
$$;
revoke execute on function my_bookings() from public, anon;
grant execute on function my_bookings() to authenticated;
