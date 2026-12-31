-- Independiente (sin dirección) o negocio con local (dirección y foto a revisar).
create type provider_type as enum ('independent', 'business');

alter table professional_profiles
  add column provider_type provider_type not null default 'independent',
  add column business_address text check (char_length(business_address) between 5 and 200),
  add constraint address_by_type check ((provider_type = 'business') = (business_address is not null));
grant insert (provider_type, business_address) on professional_profiles to authenticated;
grant update (provider_type, business_address) on professional_profiles to authenticated;

alter table credentials
  add column kind text not null default 'certificate' check (kind in ('certificate', 'local_photo')),
  add column created_at timestamptz not null default now();
grant insert (kind) on credentials to authenticated;

-- Cada quien solo puede declarar documentos de su propia carpeta.
drop policy insert_own on credentials;
create policy insert_own on credentials for insert with check (
  professional_id = auth.uid() and is_active_user()
  and document_path like auth.uid()::text || '/%');

-- Si cambia el local, hay que volver a revisarlo.
create function reset_local_verification() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update credentials set status = 'pending', reviewed_by = null, reviewed_at = null
  where professional_id = new.user_id and kind = 'local_photo' and status = 'verified';
  return new;
end $$;
revoke execute on function reset_local_verification() from public, anon, authenticated;
create trigger local_changed after update on professional_profiles for each row
  when (old.business_address is distinct from new.business_address
        or old.comuna_id is distinct from new.comuna_id)
  execute function reset_local_verification();
