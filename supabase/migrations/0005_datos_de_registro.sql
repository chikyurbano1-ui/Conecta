-- Guarda teléfono y comuna enviados al registrarse. Los datos inválidos se
-- ignoran para que nunca impidan crear la cuenta.
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_phone text := new.raw_user_meta_data ->> 'phone';
  v_comuna text := new.raw_user_meta_data ->> 'comuna_id';
  v_comuna_id bigint;
begin
  if v_comuna ~ '^[0-9]{1,9}$' then
    select id into v_comuna_id from comunas where id = v_comuna::bigint;
  end if;
  insert into profiles (id, full_name, comuna_id)
  values (new.id, left(coalesce(new.raw_user_meta_data ->> 'full_name', ''), 120), v_comuna_id);
  insert into private_profiles (user_id, phone)
  values (new.id, case when v_phone ~ '^\+[0-9]{8,15}$' then v_phone end);
  return new;
end $$;
