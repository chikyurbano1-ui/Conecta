-- Cada persona escribe solo en su carpeta: <bucket>/<su id>/<archivo>.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('avatars', 'avatars', true, 2097152, array['image/jpeg','image/png','image/webp']),
  ('portfolio', 'portfolio', true, 5242880, array['image/jpeg','image/png','image/webp']),
  ('credentials', 'credentials', false, 5242880, array['image/jpeg','image/png','application/pdf']);

create policy conecta_fotos_propias on storage.objects for all to authenticated
  using (bucket_id in ('avatars','portfolio') and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id in ('avatars','portfolio') and (storage.foldername(name))[1] = auth.uid()::text
              and public.is_active_user());

-- Documentos: privados y sin reemplazo ni borrado, para que no cambien tras revisarlos.
create policy conecta_documentos_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'credentials' and (storage.foldername(name))[1] = auth.uid()::text
              and public.is_active_user());
create policy conecta_documentos_ver on storage.objects for select to authenticated
  using (bucket_id = 'credentials'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));
