-- =============================================================================
-- Bucket de Storage para el logo institucional de la clínica
-- -----------------------------------------------------------------------------
-- Lectura pública (el logo se muestra en comprobantes/recordatorios) y escritura
-- reservada al administrador, igual que la tabla clinica_config.
-- =============================================================================

insert into storage.buckets (id, name, public)
values ('logos_clinica', 'logos_clinica', true)
on conflict (id) do update set public = excluded.public;

drop policy if exists logos_clinica_select on storage.objects;
create policy logos_clinica_select
on storage.objects for select
using (bucket_id = 'logos_clinica');

drop policy if exists logos_clinica_insert on storage.objects;
create policy logos_clinica_insert
on storage.objects for insert to authenticated
with check (bucket_id = 'logos_clinica' and public.es_admin());

drop policy if exists logos_clinica_update on storage.objects;
create policy logos_clinica_update
on storage.objects for update to authenticated
using (bucket_id = 'logos_clinica' and public.es_admin())
with check (bucket_id = 'logos_clinica' and public.es_admin());

drop policy if exists logos_clinica_delete on storage.objects;
create policy logos_clinica_delete
on storage.objects for delete to authenticated
using (bucket_id = 'logos_clinica' and public.es_admin());
