-- =============================================================================
-- SCRIPT UNIFICADO — Caja, Cobros y Facturación Fiscal
-- -----------------------------------------------------------------------------
-- Consolida en un único archivo, en orden correcto de dependencias:
--   * Tablas: sesiones_caja, movimientos_caja, ordenes_cobro,
--     ordenes_cobro_items y comprobantes_fiscales.
--   * Columnas fiscales (propietarios, ventas, ordenes_cobro).
--   * Índices, Politicas RLS, Grants.
--   * Bucket de Storage 'logos_clinica'.
--   * RPCs de venta atómica y registro de comprobante fiscal.
--
-- Orden: CREATE TABLE -> ALTER TABLE (columnas) -> Índices -> Foreign Keys.
-- Requiere el esquema inicial (public.propietarios, mascotas, turnos,
-- historias_clinicas, medicamentos, ventas, ventas_items, public.es_admin()
-- y public.tiene_rol()).
-- =============================================================================

-- =============================================================================
-- 1. CREACIÓN DE TABLAS (sin Foreign Keys; se agregan al final)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1.1 Sesiones de caja (apertura / cierre / arqueo)
-- -----------------------------------------------------------------------------
create table if not exists public.sesiones_caja (
  id uuid primary key default gen_random_uuid(),
  usuario_apertura_id text not null check (length(btrim(usuario_apertura_id)) > 0),
  usuario_cierre_id text,
  estado text not null default 'abierta'
    check (estado in ('abierta', 'cerrada')),
  saldo_inicial numeric(12, 2) not null default 0 check (saldo_inicial >= 0),
  saldo_final_sistema numeric(12, 2),
  saldo_final_declarado numeric(12, 2),
  diferencia numeric(12, 2),
  observaciones text,
  fecha_apertura timestamptz not null default now(),
  fecha_cierre timestamptz
);

-- -----------------------------------------------------------------------------
-- 1.2 Movimientos de caja
-- -----------------------------------------------------------------------------
create table if not exists public.movimientos_caja (
  id uuid primary key default gen_random_uuid(),
  sesion_caja_id uuid not null,
  tipo text not null check (tipo in ('ingreso', 'egreso')),
  medio_pago text not null default 'efectivo'
    check (
      medio_pago in (
        'efectivo',
        'tarjeta_debito',
        'tarjeta_credito',
        'transferencia',
        'mercado_pago'
      )
    ),
  monto numeric(12, 2) not null check (monto > 0),
  concepto text,
  venta_id uuid,
  usuario_id text not null check (length(btrim(usuario_id)) > 0),
  fecha timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 1.3 Órdenes de cobro (consulta / turno)
-- -----------------------------------------------------------------------------
create table if not exists public.ordenes_cobro (
  id uuid primary key default gen_random_uuid(),
  turno_id uuid,
  consulta_id uuid,
  propietario_id uuid not null,
  mascota_id uuid,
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

-- -----------------------------------------------------------------------------
-- 1.4 Conceptos de la orden de cobro
-- -----------------------------------------------------------------------------
create table if not exists public.ordenes_cobro_items (
  id uuid primary key default gen_random_uuid(),
  orden_cobro_id uuid not null,
  tipo text not null
    check (tipo in ('honorarios', 'medicamentos', 'vacunas')),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  cantidad integer not null default 1 check (cantidad > 0),
  precio_unitario numeric(12, 2) not null default 0
    check (precio_unitario >= 0)
);

-- -----------------------------------------------------------------------------
-- 1.5 Comprobantes fiscales ARCA
-- -----------------------------------------------------------------------------
create table if not exists public.comprobantes_fiscales (
  id uuid primary key default gen_random_uuid(),
  venta_id uuid not null,
  tipo_comprobante text not null,
  tipo_codigo integer,
  punto_venta integer not null,
  numero integer not null,
  cae text not null,
  cae_vto date not null,
  cuit_emisor text,
  condicion_iva_emisor text,
  importe_neto numeric(12, 2) not null default 0 check (importe_neto >= 0),
  importe_iva numeric(12, 2) not null default 0 check (importe_iva >= 0),
  importe_total numeric(12, 2) not null default 0 check (importe_total >= 0),
  observaciones text,
  fecha_emision timestamptz not null default now(),
  fecha_alta timestamptz not null default now(),
  constraint comprobantes_fiscales_venta_unica unique (venta_id)
);

-- =============================================================================
-- 2. ALTER TABLE — Columnas fiscales y vínculos
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 2.1 Campos fiscales del propietario (cliente)
-- -----------------------------------------------------------------------------
alter table public.propietarios
  add column if not exists cuit text,
  add column if not exists condicion_iva text
    check (
      condicion_iva is null
      or condicion_iva in (
        'consumidorFinal',
        'responsableInscripto',
        'monotributo',
        'exento'
      )
    );

-- -----------------------------------------------------------------------------
-- 2.2 Medio de pago y datos fiscales denormalizados en ventas
-- -----------------------------------------------------------------------------
alter table public.ventas
  add column if not exists medio_pago text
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
  add column if not exists tipo_comprobante text,
  add column if not exists punto_venta integer,
  add column if not exists numero_comprobante integer,
  add column if not exists cae text,
  add column if not exists cae_vto date;

-- -----------------------------------------------------------------------------
-- 2.3 Datos fiscales persistidos en órdenes de cobro
-- -----------------------------------------------------------------------------
alter table public.ordenes_cobro
  add column if not exists cae text,
  add column if not exists cae_vto date,
  add column if not exists punto_venta integer,
  add column if not exists numero_comprobante integer;

comment on column public.ordenes_cobro.cae is
  'CAE del comprobante ARCA emitido para la orden de cobro';
comment on column public.ordenes_cobro.cae_vto is
  'Fecha de vencimiento del CAE';
comment on column public.ordenes_cobro.punto_venta is
  'Punto de venta ARCA del comprobante';
comment on column public.ordenes_cobro.numero_comprobante is
  'Número del comprobante ARCA emitido';

-- -----------------------------------------------------------------------------
-- 2.4 Vínculo desde movimientos de caja hacia la orden de cobro
-- -----------------------------------------------------------------------------
alter table public.movimientos_caja
  add column if not exists orden_cobro_id uuid;

-- =============================================================================
-- 3. ÍNDICES
-- =============================================================================

-- sesiones_caja
create unique index if not exists sesiones_caja_una_abierta_idx
  on public.sesiones_caja ((estado))
  where estado = 'abierta';
create index if not exists sesiones_caja_fecha_apertura_idx
  on public.sesiones_caja (fecha_apertura);

-- movimientos_caja
create index if not exists movimientos_caja_sesion_id_idx
  on public.movimientos_caja (sesion_caja_id);
create index if not exists movimientos_caja_fecha_idx
  on public.movimientos_caja (fecha);
create index if not exists movimientos_caja_orden_cobro_id_idx
  on public.movimientos_caja (orden_cobro_id);

-- ordenes_cobro
create index if not exists ordenes_cobro_propietario_id_idx
  on public.ordenes_cobro (propietario_id);
create index if not exists ordenes_cobro_consulta_id_idx
  on public.ordenes_cobro (consulta_id);
create index if not exists ordenes_cobro_turno_id_idx
  on public.ordenes_cobro (turno_id);
create index if not exists ordenes_cobro_fecha_creacion_idx
  on public.ordenes_cobro (fecha_creacion);
create unique index if not exists ordenes_cobro_consulta_pagada_idx
  on public.ordenes_cobro (consulta_id)
  where estado = 'pagada' and consulta_id is not null;
create unique index if not exists ordenes_cobro_turno_pagada_idx
  on public.ordenes_cobro (turno_id)
  where estado = 'pagada' and turno_id is not null;
create index if not exists ordenes_cobro_numero_comprobante_idx
  on public.ordenes_cobro (punto_venta, numero_comprobante)
  where numero_comprobante is not null;

-- ordenes_cobro_items
create index if not exists ordenes_cobro_items_orden_id_idx
  on public.ordenes_cobro_items (orden_cobro_id);

-- comprobantes_fiscales
create index if not exists comprobantes_fiscales_venta_id_idx
  on public.comprobantes_fiscales (venta_id);
create index if not exists comprobantes_fiscales_fecha_emision_idx
  on public.comprobantes_fiscales (fecha_emision);

-- =============================================================================
-- 4. FOREIGN KEYS (al final, con todas las tablas ya creadas)
-- =============================================================================

-- movimientos_caja.sesion_caja_id -> sesiones_caja
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_movimientos_caja_sesion_caja'
      and conrelid = 'public.movimientos_caja'::regclass
  ) then
    alter table public.movimientos_caja
      add constraint fk_movimientos_caja_sesion_caja
      foreign key (sesion_caja_id) references public.sesiones_caja (id)
      on delete cascade;
  end if;
end $$;

-- movimientos_caja.venta_id -> ventas
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_movimientos_caja_venta'
      and conrelid = 'public.movimientos_caja'::regclass
  ) then
    alter table public.movimientos_caja
      add constraint fk_movimientos_caja_venta
      foreign key (venta_id) references public.ventas (id)
      on delete set null;
  end if;
end $$;

-- movimientos_caja.orden_cobro_id -> ordenes_cobro
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_movimientos_caja_orden_cobro'
      and conrelid = 'public.movimientos_caja'::regclass
  ) then
    alter table public.movimientos_caja
      add constraint fk_movimientos_caja_orden_cobro
      foreign key (orden_cobro_id) references public.ordenes_cobro (id)
      on delete set null;
  end if;
end $$;

-- ordenes_cobro.turno_id -> turnos
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_ordenes_cobro_turno'
      and conrelid = 'public.ordenes_cobro'::regclass
  ) then
    alter table public.ordenes_cobro
      add constraint fk_ordenes_cobro_turno
      foreign key (turno_id) references public.turnos (id)
      on delete set null;
  end if;
end $$;

-- ordenes_cobro.consulta_id -> historias_clinicas
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_ordenes_cobro_consulta'
      and conrelid = 'public.ordenes_cobro'::regclass
  ) then
    alter table public.ordenes_cobro
      add constraint fk_ordenes_cobro_consulta
      foreign key (consulta_id) references public.historias_clinicas (id)
      on delete set null;
  end if;
end $$;

-- ordenes_cobro.propietario_id -> propietarios
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_ordenes_cobro_propietario'
      and conrelid = 'public.ordenes_cobro'::regclass
  ) then
    alter table public.ordenes_cobro
      add constraint fk_ordenes_cobro_propietario
      foreign key (propietario_id) references public.propietarios (id)
      on delete restrict;
  end if;
end $$;

-- ordenes_cobro.mascota_id -> mascotas
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_ordenes_cobro_mascota'
      and conrelid = 'public.ordenes_cobro'::regclass
  ) then
    alter table public.ordenes_cobro
      add constraint fk_ordenes_cobro_mascota
      foreign key (mascota_id) references public.mascotas (id)
      on delete set null;
  end if;
end $$;

-- ordenes_cobro_items.orden_cobro_id -> ordenes_cobro
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_ordenes_cobro_items_orden'
      and conrelid = 'public.ordenes_cobro_items'::regclass
  ) then
    alter table public.ordenes_cobro_items
      add constraint fk_ordenes_cobro_items_orden
      foreign key (orden_cobro_id) references public.ordenes_cobro (id)
      on delete cascade;
  end if;
end $$;

-- comprobantes_fiscales.venta_id -> ventas
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'fk_comprobantes_fiscales_venta'
      and conrelid = 'public.comprobantes_fiscales'::regclass
  ) then
    alter table public.comprobantes_fiscales
      add constraint fk_comprobantes_fiscales_venta
      foreign key (venta_id) references public.ventas (id)
      on delete cascade;
  end if;
end $$;

-- =============================================================================
-- 5. BUCKET DE STORAGE — logos_clinica
-- =============================================================================
-- Lectura pública (el logo se muestra en comprobantes/recordatorios) y escritura
-- reservada al administrador, igual que la configuración institucional.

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

-- =============================================================================
-- 6. ROW LEVEL SECURITY
-- =============================================================================
alter table public.comprobantes_fiscales enable row level security;
alter table public.sesiones_caja enable row level security;
alter table public.movimientos_caja enable row level security;
alter table public.ordenes_cobro enable row level security;
alter table public.ordenes_cobro_items enable row level security;

-- comprobantes_fiscales: lectura abierta; escritura directa = admin
-- (la app usa la RPC SECURITY DEFINER).
drop policy if exists comprobantes_fiscales_select on public.comprobantes_fiscales;
create policy comprobantes_fiscales_select
on public.comprobantes_fiscales for select to authenticated
using (true);

drop policy if exists comprobantes_fiscales_insert on public.comprobantes_fiscales;
create policy comprobantes_fiscales_insert
on public.comprobantes_fiscales for insert to authenticated
with check (public.es_admin());

drop policy if exists comprobantes_fiscales_update on public.comprobantes_fiscales;
create policy comprobantes_fiscales_update
on public.comprobantes_fiscales for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists comprobantes_fiscales_delete on public.comprobantes_fiscales;
create policy comprobantes_fiscales_delete
on public.comprobantes_fiscales for delete to authenticated
using (public.es_admin());

-- sesiones_caja: todos los roles operan; baja = admin.
drop policy if exists sesiones_caja_select on public.sesiones_caja;
create policy sesiones_caja_select
on public.sesiones_caja for select to authenticated
using (true);

drop policy if exists sesiones_caja_insert on public.sesiones_caja;
create policy sesiones_caja_insert
on public.sesiones_caja for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists sesiones_caja_update on public.sesiones_caja;
create policy sesiones_caja_update
on public.sesiones_caja for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists sesiones_caja_delete on public.sesiones_caja;
create policy sesiones_caja_delete
on public.sesiones_caja for delete to authenticated
using (public.es_admin());

-- movimientos_caja: todos los roles operan; baja = admin.
drop policy if exists movimientos_caja_select on public.movimientos_caja;
create policy movimientos_caja_select
on public.movimientos_caja for select to authenticated
using (true);

drop policy if exists movimientos_caja_insert on public.movimientos_caja;
create policy movimientos_caja_insert
on public.movimientos_caja for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists movimientos_caja_update on public.movimientos_caja;
create policy movimientos_caja_update
on public.movimientos_caja for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists movimientos_caja_delete on public.movimientos_caja;
create policy movimientos_caja_delete
on public.movimientos_caja for delete to authenticated
using (public.es_admin());

-- ordenes_cobro: todos los roles operan; baja = admin.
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

-- ordenes_cobro_items: todos los roles operan; baja = admin.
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

-- =============================================================================
-- 7. GRANTS
-- =============================================================================
grant select, insert, update, delete on
  public.comprobantes_fiscales,
  public.sesiones_caja,
  public.movimientos_caja,
  public.ordenes_cobro,
  public.ordenes_cobro_items
to authenticated;

-- =============================================================================
-- 8. RPCs
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 8.1 Venta atómica (descuenta stock + crea detalle + medio de pago)
-- -----------------------------------------------------------------------------
drop function if exists public.registrar_venta_atomica(uuid, text, jsonb, text);

create or replace function public.registrar_venta_atomica(
  p_propietario_id uuid,
  p_usuario_id text,
  p_items jsonb,
  p_medio_pago text default 'efectivo',
  p_observaciones text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_venta_id uuid;
  v_item jsonb;
  v_medicamento public.medicamentos%rowtype;
  v_cantidad integer;
  v_total numeric(12, 2) := 0;
  v_medio_pago text;
begin
  if p_usuario_id is null or btrim(p_usuario_id) = '' then
    raise exception 'El usuario que registra la venta es obligatorio'
      using errcode = '22023';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'La venta debe incluir al menos un item'
      using errcode = '22023';
  end if;

  v_medio_pago := coalesce(nullif(btrim(p_medio_pago), ''), 'efectivo');
  if v_medio_pago not in (
    'efectivo',
    'tarjeta_debito',
    'tarjeta_credito',
    'transferencia',
    'mercado_pago'
  ) then
    raise exception 'Medio de pago inválido: %', v_medio_pago
      using errcode = '22023';
  end if;

  insert into public.ventas (propietario_id, usuario_id, medio_pago, observaciones)
  values (p_propietario_id, btrim(p_usuario_id), v_medio_pago, p_observaciones)
  returning id into v_venta_id;

  for v_item in select value from jsonb_array_elements(p_items) as t(value)
  loop
    v_cantidad := (v_item ->> 'cantidad')::integer;

    if v_cantidad is null or v_cantidad <= 0 then
      raise exception 'La cantidad debe ser mayor a cero'
        using errcode = '22023';
    end if;

    select * into v_medicamento
    from public.medicamentos
    where id = (v_item ->> 'medicamento_id')::uuid
    for update;

    if not found then
      raise exception 'El medicamento no existe'
        using errcode = '23503';
    end if;

    if not v_medicamento.activo then
      raise exception 'El medicamento % no está disponible', v_medicamento.nombre
        using errcode = '23514';
    end if;

    if v_medicamento.fecha_vencimiento is not null
       and v_medicamento.fecha_vencimiento < current_date then
      raise exception 'El medicamento % está vencido', v_medicamento.nombre
        using errcode = '23514';
    end if;

    if v_medicamento.stock < v_cantidad then
      raise exception 'Stock insuficiente para %', v_medicamento.nombre
        using errcode = '23514';
    end if;

    update public.medicamentos
    set stock = stock - v_cantidad
    where id = v_medicamento.id;

    insert into public.ventas_items (
      venta_id,
      medicamento_id,
      nombre_medicamento,
      codigo_barras,
      cantidad,
      precio_unitario
    )
    values (
      v_venta_id,
      v_medicamento.id,
      v_medicamento.nombre,
      v_medicamento.codigo_barras,
      v_cantidad,
      v_medicamento.precio
    );

    v_total := v_total + (v_cantidad * v_medicamento.precio);
  end loop;

  update public.ventas set total = v_total where id = v_venta_id;

  return v_venta_id;
end;
$$;

revoke all on function public.registrar_venta_atomica(uuid, text, jsonb, text, text) from public;
grant execute on function public.registrar_venta_atomica(uuid, text, jsonb, text, text) to authenticated;

-- -----------------------------------------------------------------------------
-- 8.2 Registrar comprobante fiscal (inserta comprobante + denormaliza venta)
-- -----------------------------------------------------------------------------
create or replace function public.registrar_comprobante_fiscal(
  p_venta_id uuid,
  p_tipo_comprobante text,
  p_tipo_codigo integer,
  p_punto_venta integer,
  p_numero integer,
  p_cae text,
  p_cae_vto date,
  p_cuit_emisor text,
  p_condicion_iva_emisor text,
  p_importe_neto numeric,
  p_importe_iva numeric,
  p_importe_total numeric,
  p_observaciones text default null,
  p_fecha_emision timestamptz default now()
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  if p_venta_id is null then
    raise exception 'La venta es obligatoria'
      using errcode = '22023';
  end if;
  if p_cae is null or btrim(p_cae) = '' then
    raise exception 'El CAE es obligatorio'
      using errcode = '22023';
  end if;

  insert into public.comprobantes_fiscales (
    venta_id,
    tipo_comprobante,
    tipo_codigo,
    punto_venta,
    numero,
    cae,
    cae_vto,
    cuit_emisor,
    condicion_iva_emisor,
    importe_neto,
    importe_iva,
    importe_total,
    observaciones,
    fecha_emision
  )
  values (
    p_venta_id,
    p_tipo_comprobante,
    p_tipo_codigo,
    p_punto_venta,
    p_numero,
    btrim(p_cae),
    p_cae_vto,
    p_cuit_emisor,
    p_condicion_iva_emisor,
    p_importe_neto,
    p_importe_iva,
    p_importe_total,
    p_observaciones,
    coalesce(p_fecha_emision, now())
  )
  on conflict (venta_id) do update set
    tipo_comprobante = excluded.tipo_comprobante,
    tipo_codigo = excluded.tipo_codigo,
    punto_venta = excluded.punto_venta,
    numero = excluded.numero,
    cae = excluded.cae,
    cae_vto = excluded.cae_vto,
    cuit_emisor = excluded.cuit_emisor,
    condicion_iva_emisor = excluded.condicion_iva_emisor,
    importe_neto = excluded.importe_neto,
    importe_iva = excluded.importe_iva,
    importe_total = excluded.importe_total,
    observaciones = excluded.observaciones,
    fecha_emision = excluded.fecha_emision
  returning id into v_id;

  update public.ventas
  set
    tipo_comprobante = p_tipo_comprobante,
    punto_venta = p_punto_venta,
    numero_comprobante = p_numero,
    cae = btrim(p_cae),
    cae_vto = p_cae_vto
  where id = p_venta_id;

  return v_id;
end;
$$;

revoke all on function public.registrar_comprobante_fiscal(
  uuid, text, integer, integer, integer, text, date, text, text,
  numeric, numeric, numeric, text, timestamptz
) from public;
grant execute on function public.registrar_comprobante_fiscal(
  uuid, text, integer, integer, integer, text, date, text, text,
  numeric, numeric, numeric, text, timestamptz
) to authenticated;

-- =============================================================================
-- 9. REFRESCO DE CACHÉ DE ESQUEMA
-- =============================================================================
notify pgrst, 'reload schema';
