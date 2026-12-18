-- =============================================================================
-- Configuración institucional de la clínica
-- -----------------------------------------------------------------------------
-- Fila única (id = 1) con los datos que aparecen en recordatorios, comprobantes
-- e historia clínica exportada. La escribe únicamente el administrador.
-- =============================================================================

create table if not exists public.clinica_config (
  id integer primary key default 1 check (id = 1),
  nombre text not null
    default 'Vete Proyecto' check (length(btrim(nombre)) > 0),
  telefono text not null default '',
  direccion text,
  cuit text,
  email text,
  logo_url text,
  updated_at timestamptz not null default now()
);

-- Semilla por defecto para que la app siempre tenga una fila.
insert into public.clinica_config (id, nombre, telefono)
values (1, 'Vete Proyecto', '02302-456891')
on conflict (id) do nothing;

-- -----------------------------------------------------------------------------
-- RLS
-- -----------------------------------------------------------------------------
alter table public.clinica_config enable row level security;

drop policy if exists clinica_config_select on public.clinica_config;
create policy clinica_config_select
on public.clinica_config for select to authenticated
using (true);

drop policy if exists clinica_config_insert on public.clinica_config;
create policy clinica_config_insert
on public.clinica_config for insert to authenticated
with check (public.es_admin());

drop policy if exists clinica_config_update on public.clinica_config;
create policy clinica_config_update
on public.clinica_config for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists clinica_config_delete on public.clinica_config;
create policy clinica_config_delete
on public.clinica_config for delete to authenticated
using (public.es_admin());

grant select, insert, update, delete on public.clinica_config to authenticated;

-- Refresca el cache de esquema de PostgREST.
notify pgrst, 'reload schema';
