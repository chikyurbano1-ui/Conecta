-- Motivo del rechazo.
alter table credentials add column reject_reason text not null default ''
  check (char_length(reject_reason) <= 200);

drop function review_credential(uuid, boolean);
create function review_credential(p_id uuid, p_approve boolean, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() or p_approve is null then raise exception 'no autorizado'; end if;
  update credentials
  set status = case when p_approve then 'verified' else 'rejected' end::verification_status,
      reject_reason = case when p_approve then '' else left(trim(coalesce(p_reason, '')), 200) end,
      reviewed_by = auth.uid(), reviewed_at = now()
  where id = p_id and status = 'pending';
  if not found then raise exception 'documento no disponible'; end if;
end $$;
revoke execute on function review_credential(uuid, boolean, text) from public, anon;
grant execute on function review_credential(uuid, boolean, text) to authenticated;

create or replace function notify_document_review() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status <> old.status and new.status in ('verified', 'rejected') then
    insert into notifications (user_id, kind, payload)
    values (new.professional_id, 'document_' || new.status, jsonb_build_object('text',
      case when new.status = 'verified' then 'Aprobado: ' || new.title
           else 'Rechazado: ' || new.title
                || case when new.reject_reason <> '' then '. Motivo: ' || new.reject_reason else '' end
                || '. Sube otra foto en Mi cuenta.' end));
  end if;
  return new;
end $$;

-- Reseñas visibles de un profesional, con el primer nombre del autor.
create function provider_reviews(p_id uuid)
returns table (booking_id uuid, author_id uuid, author text, rating smallint, comment text)
language sql stable security definer set search_path = public as $$
  select r.booking_id, r.client_id, split_part(p.full_name, ' ', 1), r.rating, r.comment
  from reviews r join profiles p on p.id = r.client_id
  where r.professional_id = p_id and not r.is_hidden and (is_listed(p_id) or p_id = auth.uid())
  order by r.created_at desc
  limit 50
$$;
revoke execute on function provider_reviews(uuid) from public;
grant execute on function provider_reviews(uuid) to anon, authenticated;

create function notify_review_received() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (user_id, kind, payload)
  values (new.professional_id, 'review',
    jsonb_build_object('text', 'Recibiste una reseña de ' || new.rating || ' estrellas.'));
  return new;
end $$;
create trigger notify_new_review after insert on reviews
  for each row execute function notify_review_received();

-- Las denuncias avisan a los administradores.
create function notify_report() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (user_id, kind, payload)
  select a.user_id, 'report', jsonb_build_object('text',
    'Denuncia contra ' || (select full_name from profiles where id = new.reported_user_id)
    || ': ' || new.reason)
  from admins a;
  return new;
end $$;
create trigger notify_new_report after insert on reports
  for each row execute function notify_report();
