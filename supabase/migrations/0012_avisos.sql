-- Avisos dentro de la app: revisión de documentos y respuestas de soporte.
create function notify_document_review() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status <> old.status and new.status in ('verified', 'rejected') then
    insert into notifications (user_id, kind, payload)
    values (new.professional_id, 'document_' || new.status, jsonb_build_object('text',
      case when new.status = 'verified' then 'Aprobado: ' || new.title
           else 'Rechazado: ' || new.title || '. Sube otra foto en Mi cuenta.' end));
  end if;
  return new;
end $$;
create trigger notify_review after update of status on credentials
  for each row execute function notify_document_review();

create function notify_support_reply() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.sender_id <> new.user_id then
    insert into notifications (user_id, kind, payload)
    values (new.user_id, 'support_reply',
      jsonb_build_object('text', 'Soporte te respondió. Míralo en Ayuda y soporte.'));
  end if;
  return new;
end $$;
create trigger notify_reply after insert on support_messages
  for each row execute function notify_support_reply();

-- Rechazos anteriores que la persona todavía no ha corregido.
insert into notifications (user_id, kind, payload)
select c.professional_id, 'document_rejected',
  jsonb_build_object('text', 'Rechazado: ' || c.title || '. Sube otra foto en Mi cuenta.')
from credentials c
where c.status = 'rejected'
  and not exists (select 1 from credentials n where n.professional_id = c.professional_id
                  and n.kind = c.kind and n.created_at > c.created_at);
