-- Tres tipos de prestador, documentos por tipo y revisión por administradores.
alter type provider_type add value if not exists 'professional';

alter table credentials drop constraint credentials_kind_check;
alter table credentials add constraint credentials_kind_check
  check (kind in ('certificate', 'local_photo', 'local_permit', 'independent_proof'));

create or replace function reset_local_verification() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update credentials set status = 'pending', reviewed_by = null, reviewed_at = null
  where professional_id = new.user_id and kind in ('local_photo', 'local_permit')
    and status = 'verified';
  return new;
end $$;

-- Único camino para aprobar o rechazar un documento.
create function review_credential(p_id uuid, p_approve boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() or p_approve is null then raise exception 'no autorizado'; end if;
  update credentials
  set status = case when p_approve then 'verified' else 'rejected' end::verification_status,
      reviewed_by = auth.uid(), reviewed_at = now()
  where id = p_id and status = 'pending';
  if not found then raise exception 'documento no disponible'; end if;
end $$;
revoke execute on function review_credential(uuid, boolean) from public, anon;
grant execute on function review_credential(uuid, boolean) to authenticated;
