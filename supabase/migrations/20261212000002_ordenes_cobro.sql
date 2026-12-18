-- -----------------------------------------------------------------------------
-- Fase 2: órdenes de cobro (consulta / turno) y su vínculo con caja.
-- -----------------------------------------------------------------------------

-- -----------------------------------------------------------------------------
-- 1. Órdenes de cobro
-- -----------------------------------------------------------------------------
create table if not exists public.ordenes_cobro (
  id uuid primary key default gen_random_uuid(),
  turno_id uuid references public.turnos (id) on delete set null,
  consulta_id uuid references public.historias_clinicas (id) on delete set null,
  propietario_id uuid not null references public.propietarios (id)
    on delete restrict,
  mascota_id uuid references public.mascotas (id) on delete set null,
  estado text not null default 'pendiente'
    check (estado in ('pendiente', 'pagada', 'anulada')),
  medio_pago text
    check (
      medio_pago is null
      or medio_pago in (
        'efectivo',
        'tarjeta_debito',
        'tarjeta_credito',
        'transferencia',
        'mercado_pago'
      )
    ),
  total numeric(12, 2) not null default 0 check (total >= 0),
  observaciones text,
  usuario_id text,
  fecha_creacion timestamptz not null default now(),
  fecha_pago timestamptz
);

create index if not exists ordenes_cobro_propietario_id_idx
  on public.ordenes_cobro (propietario_id);
create index if not exists ordenes_cobro_consulta_id_idx
  on public.ordenes_cobro (consulta_id);
create index if not exists ordenes_cobro_turno_id_idx
  on public.ordenes_cobro (turno_id);
create index if not exists ordenes_cobro_fecha_creacion_idx
  on public.ordenes_cobro (fecha_creacion);

-- Evita cobrar dos veces la misma consulta o turno mientras la orden esté paga.
create unique index if not exists ordenes_cobro_consulta_pagada_idx
  on public.ordenes_cobro (consulta_id)
  where estado = 'pagada' and consulta_id is not null;
create unique index if not exists ordenes_cobro_turno_pagada_idx
  on public.ordenes_cobro (turno_id)
  where estado = 'pagada' and turno_id is not null;

-- -----------------------------------------------------------------------------
-- 2. Conceptos de la orden
-- -----------------------------------------------------------------------------
create table if not exists public.ordenes_cobro_items (
  id uuid primary key default gen_random_uuid(),
  orden_cobro_id uuid not null
    references public.ordenes_cobro (id) on delete cascade,
  tipo text not null
    check (tipo in ('honorarios', 'medicamentos', 'vacunas')),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  cantidad integer not null default 1 check (cantidad > 0),
  precio_unitario numeric(12, 2) not null default 0
    check (precio_unitario >= 0)
);

create index if not exists ordenes_cobro_items_orden_id_idx
  on public.ordenes_cobro_items (orden_cobro_id);

-- -----------------------------------------------------------------------------
-- 3. Vínculo desde movimientos de caja
-- -----------------------------------------------------------------------------
alter table public.movimientos_caja
  add column if not exists orden_cobro_id uuid
    references public.ordenes_cobro (id) on delete set null;

create index if not exists movimientos_caja_orden_cobro_id_idx
  on public.movimientos_caja (orden_cobro_id);

-- -----------------------------------------------------------------------------
-- 4. RLS
-- -----------------------------------------------------------------------------
alter table public.ordenes_cobro enable row level security;
alter table public.ordenes_cobro_items enable row level security;

drop policy if exists ordenes_cobro_select on public.ordenes_cobro;
create policy ordenes_cobro_select
on public.ordenes_cobro for select to authenticated
using (true);

drop policy if exists ordenes_cobro_insert on public.ordenes_cobro;
create policy ordenes_cobro_insert
on public.ordenes_cobro for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists ordenes_cobro_update on public.ordenes_cobro;
create policy ordenes_cobro_update
on public.ordenes_cobro for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists ordenes_cobro_delete on public.ordenes_cobro;
create policy ordenes_cobro_delete
on public.ordenes_cobro for delete to authenticated
using (public.es_admin());

drop policy if exists ordenes_cobro_items_select on public.ordenes_cobro_items;
create policy ordenes_cobro_items_select
on public.ordenes_cobro_items for select to authenticated
using (true);

drop policy if exists ordenes_cobro_items_insert on public.ordenes_cobro_items;
create policy ordenes_cobro_items_insert
on public.ordenes_cobro_items for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists ordenes_cobro_items_update on public.ordenes_cobro_items;
create policy ordenes_cobro_items_update
on public.ordenes_cobro_items for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists ordenes_cobro_items_delete on public.ordenes_cobro_items;
create policy ordenes_cobro_items_delete
on public.ordenes_cobro_items for delete to authenticated
using (public.es_admin());

-- -----------------------------------------------------------------------------
-- 5. Grants
-- -----------------------------------------------------------------------------
grant select, insert, update, delete on
  public.ordenes_cobro,
  public.ordenes_cobro_items
to authenticated;

notify pgrst, 'reload schema';
