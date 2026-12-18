-- =============================================================================
-- Fase 1 - Módulo Caja y Cobros
-- -----------------------------------------------------------------------------
-- Incluye:
--   * Medio de pago en ventas.
--   * Comprobantes fiscales ARCA (CAE, vencimiento, punto de venta, número).
--   * Sesiones de caja (apertura/cierre/arqueo) y movimientos de caja.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Medio de pago en ventas + columnas fiscales denormalizadas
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
-- 2. Comprobantes fiscales ARCA
-- -----------------------------------------------------------------------------
create table if not exists public.comprobantes_fiscales (
  id uuid primary key default gen_random_uuid(),
  venta_id uuid not null references public.ventas (id) on delete cascade,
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

create index if not exists comprobantes_fiscales_venta_id_idx
  on public.comprobantes_fiscales (venta_id);
create index if not exists comprobantes_fiscales_fecha_emision_idx
  on public.comprobantes_fiscales (fecha_emision);

-- -----------------------------------------------------------------------------
-- 3. Sesiones de caja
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

-- Una sola sesión abierta a la vez (a nivel global de la caja).
create unique index if not exists sesiones_caja_una_abierta_idx
  on public.sesiones_caja ((estado))
  where estado = 'abierta';

create index if not exists sesiones_caja_fecha_apertura_idx
  on public.sesiones_caja (fecha_apertura);

-- -----------------------------------------------------------------------------
-- 4. Movimientos de caja
-- -----------------------------------------------------------------------------
create table if not exists public.movimientos_caja (
  id uuid primary key default gen_random_uuid(),
  sesion_caja_id uuid not null references public.sesiones_caja (id)
    on delete cascade,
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
  venta_id uuid references public.ventas (id) on delete set null,
  usuario_id text not null check (length(btrim(usuario_id)) > 0),
  fecha timestamptz not null default now()
);

create index if not exists movimientos_caja_sesion_id_idx
  on public.movimientos_caja (sesion_caja_id);
create index if not exists movimientos_caja_fecha_idx
  on public.movimientos_caja (fecha);

-- -----------------------------------------------------------------------------
-- 5. RPC venta atómica (ahora con medio de pago)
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
-- 6. RPC registrar comprobante fiscal (inserta comprobante + denormaliza venta)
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

-- -----------------------------------------------------------------------------
-- 7. RLS
-- -----------------------------------------------------------------------------
alter table public.comprobantes_fiscales enable row level security;
alter table public.sesiones_caja enable row level security;
alter table public.movimientos_caja enable row level security;

-- comprobantes_fiscales: lectura abierta; escritura directa = admin (la app usa
-- la RPC SECURITY DEFINER).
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

-- -----------------------------------------------------------------------------
-- 8. Grants
-- -----------------------------------------------------------------------------
grant select, insert, update, delete on
  public.comprobantes_fiscales,
  public.sesiones_caja,
  public.movimientos_caja
to authenticated;

-- Refresca el cache de esquema de PostgREST.
notify pgrst, 'reload schema';
