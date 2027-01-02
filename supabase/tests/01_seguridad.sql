-- Pruebas de seguridad. Los usuarios creados aquí existen solo en la base de pruebas.
\set ON_ERROR_STOP on
\set ana '''00000000-0000-0000-0000-00000000000a'''
\set beto '''00000000-0000-0000-0000-00000000000b'''
\set carla '''00000000-0000-0000-0000-00000000000c'''

create function expect_error(q text, label text) returns void language plpgsql as $$
begin
  begin execute q; exception when others then raise notice 'OK  %', label; return; end;
  raise exception 'FALLO: % (la operación fue permitida)', label;
end $$;
create function expect_rows(q text, n bigint, label text) returns void language plpgsql as $$
declare got bigint;
begin
  execute 'with x as (' || q || ') select count(*) from x' into got;
  if got <> n then raise exception 'FALLO: % (esperado %, obtenido %)', label, n, got; end if;
  raise notice 'OK  %', label;
end $$;
grant execute on function expect_error(text, text), expect_rows(text, bigint, text) to anon, authenticated;

-- ana = profesional, beto = cliente, carla = tercera persona
insert into auth.users (id) values (:ana), (:beto), (:carla);

set role authenticated;
select set_config('request.jwt.claim.sub', :ana, false);
insert into professional_profiles (user_id, headline, comuna_id, is_published)
  select :ana, 'Gasfíter', id, true from comunas where name = 'Peñalolén';
reset role;
select expect_rows('select 1 from search_providers()', 0, 'sin documentos aprobados no se lista');
insert into credentials (professional_id, title, document_path, kind, status)
  values (:ana, 'Inicio de actividades', :ana || '/i.jpg', 'independent_proof', 'verified');
select expect_rows($q$select 1 from search_providers(null, 'gasfiter')$q$, 1, 'la búsqueda encuentra al verificado');
set role authenticated;
insert into services (id, professional_id, category_id, title, price_type, price_amount)
  select '11111111-1111-1111-1111-111111111111', :ana, id, 'Cambio de llave', 'fixed', 50000
  from categories where slug = 'gasfiteria';
update private_profiles set phone = '+56900000000' where user_id = :ana;

select expect_error($q$update professional_profiles set identity_status = 'verified'$q$, 'nadie se verifica a sí mismo');
select expect_error($q$update professional_profiles set rating_avg = 5$q$, 'nadie edita su puntuación');
select expect_error(format($q$insert into admins (user_id) values (%L)$q$, :ana), 'nadie se hace administrador');
select expect_error($q$update profiles set suspended_at = null$q$, 'nadie levanta su suspensión');

select set_config('request.jwt.claim.sub', :beto, false);
select expect_rows('select 1 from private_profiles where phone is not null', 0, 'el teléfono ajeno no se ve');
select expect_error($q$insert into bookings (client_id, professional_id, service_id, scheduled_at, currency_code, commission_bps)
  select client_id, professional_id, service_id, scheduled_at, currency_code, 0 from bookings$q$,
  'no se insertan contrataciones saltando la función');
select expect_rows(format('select 1 from profiles where id = %L', '00000000-0000-0000-0000-00000000000c'), 0, 'no se ven los clientes ajenos');
select create_booking('11111111-1111-1111-1111-111111111111', now() + interval '1 day');
select expect_rows('select 1 from bookings where price_amount = 50000 and commission_bps = 1000', 1, 'precio y comisión los fija el servidor');
select expect_error($q$update bookings set price_amount = 1$q$, 'el cliente no cambia el precio');
select expect_error($q$select change_booking_status((select id from bookings), 'accepted')$q$, 'el cliente no acepta por el profesional');
select expect_error(format($q$insert into reviews (booking_id, client_id, professional_id, rating)
  select id, client_id, professional_id, 5 from bookings$q$), 'sin reseña antes de completar');

select set_config('request.jwt.claim.sub', :carla, false);
select expect_rows('select 1 from bookings', 0, 'un tercero no ve la contratación');
select expect_error($q$select change_booking_status('22222222-2222-2222-2222-222222222222', 'cancelled')$q$, 'un tercero no cambia estados');

select set_config('request.jwt.claim.sub', :ana, false);
select change_booking_status((select id from bookings), 'accepted');
select change_booking_status((select id from bookings), 'in_progress');
select expect_error($q$select change_booking_status((select id from bookings), 'completed')$q$, 'el profesional no se autocompleta el trabajo');

select set_config('request.jwt.claim.sub', :beto, false);
select change_booking_status((select id from bookings), 'completed');
insert into reviews (booking_id, client_id, professional_id, rating)
  select id, client_id, professional_id, 4 from bookings;
select expect_rows('select 1 from professional_profiles where rating_avg = 4 and rating_count = 1', 1, 'la puntuación se calcula sola');
select expect_error($q$insert into reviews (booking_id, client_id, professional_id, rating)
  select id, client_id, professional_id, 5 from bookings$q$, 'una sola reseña por trabajo');

insert into conversations (client_id, professional_id) values (:beto, :ana);
insert into messages (conversation_id, sender_id, body) select id, :beto, 'Hola' from conversations;
select expect_error(format($q$insert into messages (conversation_id, sender_id, body)
  select id, %L, 'falso' from conversations$q$, :ana), 'no se envían mensajes a nombre de otro');

select set_config('request.jwt.claim.sub', :carla, false);
select expect_rows('select 1 from messages', 0, 'un tercero no lee el chat');
select expect_rows(format('select 1 where is_blocked_between(%L, %L)', '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b'), 0, 'un tercero no consulta bloqueos ajenos');

select set_config('request.jwt.claim.sub', :ana, false);
insert into user_blocks values (:ana, :beto);
select set_config('request.jwt.claim.sub', :beto, false);
select expect_error(format($q$insert into messages (conversation_id, sender_id, body)
  select id, %L, 'insisto' from conversations$q$, :beto), 'un usuario bloqueado no puede escribir');

reset role;
update profiles set suspended_at = now() where id = :beto;
set role authenticated;
select expect_error($q$select create_booking('11111111-1111-1111-1111-111111111111', now() + interval '1 day')$q$, 'una cuenta suspendida no contrata');

reset role;
update profiles set suspended_at = now() where id = :ana;
set role anon;
select set_config('request.jwt.claim.sub', '', false);
select expect_rows('select 1 from services', 0, 'un profesional suspendido desaparece');
reset role;
update profiles set suspended_at = null where id = :ana;
set role anon;
select set_config('request.jwt.claim.sub', '', false);
select expect_rows('select 1 from profiles', 1, 'sin sesión solo se ven profesionales publicados');
select expect_error('select 1 from private_profiles', 'sin sesión no hay datos privados');
select expect_error('select 1 from messages', 'sin sesión no hay chat');
select expect_error($q$select create_booking('11111111-1111-1111-1111-111111111111', now() + interval '1 day')$q$, 'sin sesión no se contrata');
reset role;

-- Datos enviados al registrarse (0005).
insert into auth.users (id, raw_user_meta_data) values
  ('99999999-9999-9999-9999-999999999991',
   jsonb_build_object('full_name', 'Registro', 'phone', '+56911112222',
                      'comuna_id', (select min(id) from comunas))),
  ('99999999-9999-9999-9999-999999999992',
   '{"full_name":"Malo","phone":"abc","comuna_id":"999999999"}');
do $$ begin
  if not exists (select 1 from profiles p join private_profiles pp on pp.user_id = p.id
                 where p.id = '99999999-9999-9999-9999-999999999991'
                   and p.comuna_id is not null and pp.phone = '+56911112222') then
    raise exception 'el registro no guardó teléfono y comuna';
  end if;
  if not exists (select 1 from profiles p join private_profiles pp on pp.user_id = p.id
                 where p.id = '99999999-9999-9999-9999-999999999992'
                   and p.comuna_id is null and pp.phone is null) then
    raise exception 'datos inválidos mal tratados';
  end if;
end $$;

-- Tipo de profesional y foto del local (0006).
insert into professional_profiles (user_id, headline, provider_type, business_address)
values ('99999999-9999-9999-9999-999999999991', 'Taller', 'business', 'Calle de Prueba 123');
set role authenticated;
select set_config('request.jwt.claim.sub', '99999999-9999-9999-9999-999999999991', false);
select expect_error($q$insert into credentials (professional_id, title, document_path, kind)
  values ('99999999-9999-9999-9999-999999999991', 'Foto', 'otra-persona/x.jpg', 'local_photo')$q$,
  'no se puede usar el archivo de otra persona');
insert into credentials (professional_id, title, document_path, kind)
values ('99999999-9999-9999-9999-999999999991', 'Foto del local',
        '99999999-9999-9999-9999-999999999991/a.jpg', 'local_photo');
select expect_error($q$update credentials set status = 'verified'$q$, 'nadie se verifica solo');
select expect_error($q$update professional_profiles set provider_type = 'independent'
  where user_id = '99999999-9999-9999-9999-999999999991'$q$, 'un independiente no guarda dirección');
reset role;
update credentials set status = 'verified' where kind = 'local_photo';
update professional_profiles set business_address = 'Otra Calle 456'
where user_id = '99999999-9999-9999-9999-999999999991';
do $$ begin
  if exists (select 1 from credentials where kind = 'local_photo' and status = 'verified') then
    raise exception 'cambiar la dirección debe pedir nueva revisión';
  end if;
end $$;

-- Revisión de documentos (0007).
update credentials set status = 'pending';
set role authenticated;
select set_config('request.jwt.claim.sub', '99999999-9999-9999-9999-999999999991', false);
select expect_error(format('select review_credential(%L, true)', id), 'solo un administrador aprueba')
  from credentials limit 1;
reset role;
insert into admins (user_id) values ('99999999-9999-9999-9999-999999999992');
set role authenticated;
select set_config('request.jwt.claim.sub', '99999999-9999-9999-9999-999999999992', false);
select review_credential(id, true) from credentials;
reset role;
do $$ begin
  if exists (select 1 from credentials where status <> 'verified') then
    raise exception 'el administrador no pudo aprobar';
  end if;
end $$;

-- Cuentas y nombre de usuario (0009).
insert into auth.users (id, raw_user_meta_data) values
  ('99999999-9999-9999-9999-999999999993', '{"username":"Mi.Local","account_kind":"company"}'),
  ('99999999-9999-9999-9999-999999999994', '{"username":"mi.local"}');
do $$ begin
  if not exists (select 1 from profiles where username = 'mi.local' and account_kind = 'company')
     or (select username from profiles where id = '99999999-9999-9999-9999-999999999994') is not null then
    raise exception 'usuario o tipo de cuenta mal guardado';
  end if;
end $$;
set role anon;
select expect_error('select 1 from login_attempts', 'nadie lee los intentos de ingreso');
reset role;

-- Contratación, chat y título (0010).
insert into auth.users (id) values ('88888888-8888-8888-8888-888888888881'),
  ('88888888-8888-8888-8888-888888888882'), ('88888888-8888-8888-8888-888888888883');
insert into professional_profiles (user_id, headline, comuna_id, is_published, category_id)
  select '88888888-8888-8888-8888-888888888881', 'Dentista',
         (select min(id) from comunas), true, id from categories where slug = 'dentista';
insert into credentials (professional_id, title, document_path, kind, status)
values ('88888888-8888-8888-8888-888888888881', 'Inicio', '88888888-8888-8888-8888-888888888881/a', 'independent_proof', 'verified');
do $$ begin
  if is_listed('88888888-8888-8888-8888-888888888881') then raise exception 'dentista sin título quedó visible'; end if;
end $$;
insert into credentials (professional_id, title, document_path, kind, status)
values ('88888888-8888-8888-8888-888888888881', 'Título', '88888888-8888-8888-8888-888888888881/t', 'certificate', 'verified');
set role authenticated;
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888882', false);
select open_conversation('88888888-8888-8888-8888-888888888881');
insert into messages (conversation_id, sender_id, body)
  select open_conversation('88888888-8888-8888-8888-888888888881'), '88888888-8888-8888-8888-888888888882', 'Hola';
select expect_rows('select 1 from my_conversations()', 1, 'el cliente ve su chat');
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888883', false);
select expect_rows('select 1 from my_conversations()', 0, 'un tercero no ve el chat');
select expect_rows('select 1 from my_bookings()', 0, 'un tercero no ve trabajos');
select expect_error($q$select open_conversation('88888888-8888-8888-8888-888888888882')$q$, 'no se escribe a clientes desconocidos');
reset role;

-- Soporte (0011).
set role authenticated;
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888882', false);
insert into support_messages (user_id, sender_id, body)
values ('88888888-8888-8888-8888-888888888882', '88888888-8888-8888-8888-888888888882', 'Ayuda');
select expect_rows('select 1 from support_threads()', 0, 'solo administradores ven la bandeja');
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888883', false);
select expect_rows('select 1 from support_messages', 0, 'nadie lee el soporte ajeno');
select expect_error($q$insert into support_messages (user_id, sender_id, body)
  values ('88888888-8888-8888-8888-888888888882', '88888888-8888-8888-8888-888888888883', 'x')$q$,
  'no se escribe en el soporte de otro');
select set_config('request.jwt.claim.sub', '99999999-9999-9999-9999-999999999992', false);
select expect_rows('select 1 from support_threads() where waiting', 1, 'el administrador ve quién espera');
insert into support_messages (user_id, sender_id, body)
values ('88888888-8888-8888-8888-888888888882', '99999999-9999-9999-9999-999999999992', 'Hola');
reset role;

-- Avisos (0012).
set role authenticated;
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888882', false);
select expect_rows($q$select 1 from notifications where kind = 'support_reply'$q$, 1, 'llega el aviso de soporte');
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888883', false);
select expect_rows($q$select 1 from notifications where kind = 'support_reply'$q$, 0, 'nadie lee avisos ajenos');
reset role;
do $$ begin
  if not exists (select 1 from notifications where kind like 'document_%') then
    raise exception 'FALLO: la revisión de documentos no avisó';
  end if;
end $$;

-- Reseñas y denuncias (0013).
set role authenticated;
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888883', false);
select expect_error($q$insert into reviews (booking_id, client_id, professional_id, rating)
  values (gen_random_uuid(), '88888888-8888-8888-8888-888888888883', '88888888-8888-8888-8888-888888888881', 5)$q$,
  'no se reseña sin un trabajo completado');
insert into reports (reporter_id, reported_user_id, reason)
values ('88888888-8888-8888-8888-888888888883', '88888888-8888-8888-8888-888888888881', 'perfil falso');
select set_config('request.jwt.claim.sub', '99999999-9999-9999-9999-999999999992', false);
select expect_rows($q$select 1 from notifications where kind = 'report'$q$, 1, 'la denuncia avisa al administrador');
reset role;

-- Forma de pago (0014).
do $$ begin
  if exists (select 1 from bookings where payment_method <> 'cash') then
    raise exception 'FALLO: las contrataciones sin forma de pago deben quedar en efectivo';
  end if;
end $$;

-- Panel de usuarios (0015).
set role authenticated;
select set_config('request.jwt.claim.sub', '88888888-8888-8888-8888-888888888883', false);
select expect_rows('select 1 from admin_users()', 0, 'solo administradores ven usuarios');
select expect_error($q$select admin_delete_user('88888888-8888-8888-8888-888888888882')$q$, 'un usuario no elimina cuentas');
select expect_error($q$select admin_set_suspension('88888888-8888-8888-8888-888888888882', 1)$q$, 'un usuario no suspende');
select set_config('request.jwt.claim.sub', '99999999-9999-9999-9999-999999999992', false);
select expect_error($q$select admin_delete_user('99999999-9999-9999-9999-999999999992')$q$, 'no se elimina un administrador');
select admin_set_suspension('88888888-8888-8888-8888-888888888881', 7);
select expect_rows($q$select 1 from admin_users() where id = '88888888-8888-8888-8888-888888888881' and suspended$q$, 1, 'queda suspendida');
select expect_rows($q$select 1 from search_providers() where id = '88888888-8888-8888-8888-888888888881'$q$, 0, 'suspendida no aparece');
select admin_set_suspension('88888888-8888-8888-8888-888888888881', null);
select admin_delete_user('88888888-8888-8888-8888-888888888881');
reset role;
do $$ begin
  if exists (select 1 from profiles where id = '88888888-8888-8888-8888-888888888881') then
    raise exception 'FALLO: la cuenta no se eliminó';
  end if;
end $$;

-- Comunas (0016).
do $$ begin
  if (select count(*) from comunas) <> 346 then
    raise exception 'FALLO: Chile tiene 346 comunas';
  end if;
end $$;

-- Zonas (0017).
do $$ begin
  if (select count(*) from comunas where is_active) <> 52 then
    raise exception 'FALLO: la Región Metropolitana tiene 52 comunas';
  end if;
end $$;
