-- =============================================================================
-- Esquema inicial completo de la base de datos de la veterinaria.
-- -----------------------------------------------------------------------------
-- Migración consolidada que reemplaza a las migraciones incrementales previas.
-- Incluye: tablas, llaves foráneas, índices, funciones de apoyo (get_mi_rol,
-- es_admin, etc.), triggers (handle_new_user, costeo de precios, timestamps) y
-- políticas de Row Level Security (RLS) por rol.
--
-- Roles de la aplicación (public.usuarios.rol):
--   - admin / administrador  -> acceso total
--   - veterinario            -> clínica, mascotas y turnos; lectura de inventario
--   - recepcionista          -> clientes, mascotas (alta), turnos y ventas
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Usuarios (perfiles; las credenciales viven en auth.users)
-- -----------------------------------------------------------------------------
create table if not exists public.usuarios (
  id uuid primary key references auth.users (id) on delete cascade,
  nombre text not null check (length(trim(nombre)) > 0),
  email text not null check (length(trim(email)) > 0),
  rol text not null check (rol in ('admin', 'administrador', 'veterinario', 'recepcionista')),
  activo boolean not null default true,
  fecha_alta timestamptz not null default now(),
  fecha_baja timestamptz,
  constraint usuarios_email_key unique (email),
  constraint usuarios_baja_coherente check (
    (activo and fecha_baja is null) or (not activo and fecha_baja is not null)
  )
);

create index if not exists usuarios_rol_activo_idx on public.usuarios (rol, activo);

-- -----------------------------------------------------------------------------
-- 2. Propietarios (clientes)
-- -----------------------------------------------------------------------------
create table if not exists public.propietarios (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(trim(nombre)) > 0),
  apellido text not null default '',
  dni text,
  telefono text not null default '',
  email text,
  direccion text,
  estado boolean not null default true,
  fecha_alta timestamptz not null default now(),
  fecha_baja timestamptz,
  constraint propietarios_baja_coherente check (
    (estado and fecha_baja is null) or (not estado and fecha_baja is not null)
  )
);

create index if not exists propietarios_nombre_idx on public.propietarios (lower(nombre), lower(apellido));
create index if not exists propietarios_estado_idx on public.propietarios (estado);

-- -----------------------------------------------------------------------------
-- 3. Mascotas
-- -----------------------------------------------------------------------------
create table if not exists public.mascotas (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(trim(nombre)) > 0),
  especie text not null
    check (especie in ('perro', 'gato', 'ave', 'reptil', 'roedor', 'otro')),
  raza text,
  sexo text not null check (sexo in ('macho', 'hembra')),
  fecha_nacimiento date,
  peso numeric(6, 2),
  foto text,
  propietario_id uuid not null references public.propietarios (id) on delete restrict,
  estado boolean not null default true,
  fecha_alta timestamptz not null default now(),
  fecha_baja timestamptz,
  constraint mascotas_baja_coherente check (
    (estado and fecha_baja is null) or (not estado and fecha_baja is not null)
  )
);

create index if not exists mascotas_propietario_id_idx on public.mascotas (propietario_id);
create index if not exists mascotas_estado_idx on public.mascotas (estado);
-- Un propietario no puede tener dos mascotas activas con el mismo nombre.
create unique index if not exists mascotas_propietario_nombre_activo_key
  on public.mascotas (propietario_id, lower(nombre))
  where estado;

-- -----------------------------------------------------------------------------
-- 4. Veterinarios
-- -----------------------------------------------------------------------------
create table if not exists public.veterinarios (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(trim(nombre)) > 0),
  especialidad text,
  matricula text,
  telefono text,
  email text,
  usuario_id uuid references public.usuarios (id) on delete set null,
  activo boolean not null default true,
  fecha_alta timestamptz not null default now(),
  fecha_baja timestamptz,
  constraint veterinarios_baja_coherente check (
    (activo and fecha_baja is null) or (not activo and fecha_baja is not null)
  )
);

create index if not exists veterinarios_activo_idx on public.veterinarios (activo);
create index if not exists veterinarios_usuario_id_idx on public.veterinarios (usuario_id);

-- -----------------------------------------------------------------------------
-- 5. Turnos
-- -----------------------------------------------------------------------------
create table if not exists public.turnos (
  id uuid primary key default gen_random_uuid(),
  mascota_id uuid not null references public.mascotas (id) on delete cascade,
  veterinario_id uuid not null references public.veterinarios (id) on delete restrict,
  fecha_hora_inicio timestamptz not null,
  fecha_hora_fin timestamptz not null,
  estado text not null default 'pendiente'
    check (estado in ('pendiente', 'confirmado', 'cancelado', 'atendido', 'ausente')),
  motivo text not null check (length(trim(motivo)) > 0),
  observaciones text,
  fecha_alta timestamptz not null default now(),
  fecha_ultima_modificacion timestamptz not null default now(),
  constraint turnos_rango_horario check (fecha_hora_fin > fecha_hora_inicio)
);

create index if not exists turnos_veterinario_inicio_idx
  on public.turnos (veterinario_id, fecha_hora_inicio);
create index if not exists turnos_mascota_id_idx on public.turnos (mascota_id);
create index if not exists turnos_fecha_inicio_idx on public.turnos (fecha_hora_inicio);

-- -----------------------------------------------------------------------------
-- 6. Lista de espera
-- -----------------------------------------------------------------------------
create table if not exists public.lista_espera (
  id uuid primary key default gen_random_uuid(),
  mascota_id uuid not null references public.mascotas (id) on delete cascade,
  veterinario_id uuid references public.veterinarios (id) on delete set null,
  motivo text,
  fecha_solicitud timestamptz not null default now(),
  estado text not null default 'esperando'
    check (estado in ('esperando', 'promovida', 'cancelada')),
  observaciones text
);

create index if not exists lista_espera_estado_solicitud_idx
  on public.lista_espera (estado, fecha_solicitud);
create index if not exists lista_espera_mascota_id_idx on public.lista_espera (mascota_id);

-- -----------------------------------------------------------------------------
-- 7. Historias clínicas (consultas)
-- -----------------------------------------------------------------------------
-- Nota: `veterinario_id` es texto libre con el nombre del profesional (así lo
-- envía la app desde el formulario), NO una FK a public.veterinarios.
create table if not exists public.historias_clinicas (
  id uuid primary key default gen_random_uuid(),
  mascota_id uuid not null references public.mascotas (id) on delete restrict,
  veterinario_id text,
  fecha_atencion timestamptz not null,
  motivo_consulta text not null check (length(trim(motivo_consulta)) > 0),
  sintomas text,
  diagnostico text,
  tratamiento text,
  observaciones text,
  estado text not null default 'pendiente'
    check (estado in ('pendiente', 'enCurso', 'finalizada')),
  activa boolean not null default true,
  adjuntos text[] not null default '{}',
  proxima_cita timestamptz,
  tipo_evento text not null default 'consultaGeneral'
    check (tipo_evento in ('consultaGeneral', 'vacunacion', 'cirugia', 'desparasitacion')),
  nombre_vacuna text,
  lote_vacuna text,
  fecha_vencimiento_vacuna timestamptz,
  protocolo_anestesia text,
  producto_desparasitante text,
  fecha_vencimiento_desparasitacion timestamptz,
  fecha_alta timestamptz not null default now(),
  fecha_baja timestamptz
);

create index if not exists historias_clinicas_mascota_fecha_idx
  on public.historias_clinicas (mascota_id, fecha_atencion desc);
create index if not exists historias_clinicas_fecha_atencion_idx
  on public.historias_clinicas (fecha_atencion);
create index if not exists historias_clinicas_activa_idx
  on public.historias_clinicas (activa);

-- -----------------------------------------------------------------------------
-- 8. Medicamentos (inventario)
-- -----------------------------------------------------------------------------
create table if not exists public.medicamentos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (length(trim(nombre)) > 0),
  descripcion text,
  laboratorio text,
  presentacion text,
  codigo_barras text,
  costo_neto numeric(12, 2) not null default 0 check (costo_neto >= 0),
  porcentaje_flete numeric(5, 2) not null default 0 check (porcentaje_flete >= 0),
  porcentaje_ganancia numeric(5, 2) not null default 0 check (porcentaje_ganancia >= 0),
  alicuota_iva numeric(5, 2) not null default 21 check (alicuota_iva >= 0),
  porcentaje_ingresos_brutos numeric(5, 2) not null default 0 check (porcentaje_ingresos_brutos >= 0),
  precio numeric(12, 2) not null default 0 check (precio >= 0),
  stock integer not null default 0 check (stock >= 0),
  stock_minimo integer not null default 0 check (stock_minimo >= 0),
  fecha_vencimiento date,
  activo boolean not null default true,
  fecha_alta timestamptz not null default now(),
  fecha_baja timestamptz,
  fecha_ultima_modificacion timestamptz not null default now(),
  constraint medicamentos_codigo_barras_key unique (codigo_barras),
  constraint medicamentos_baja_coherente check (
    (activo and fecha_baja is null) or (not activo and fecha_baja is not null)
  )
);

create index if not exists medicamentos_activos_idx on public.medicamentos (nombre) where activo;
create index if not exists medicamentos_codigo_barras_idx on public.medicamentos (codigo_barras);

-- -----------------------------------------------------------------------------
-- 9. Ventas y detalle de ventas
-- -----------------------------------------------------------------------------
create table if not exists public.ventas (
  id uuid primary key default gen_random_uuid(),
  propietario_id uuid references public.propietarios (id) on delete set null,
  usuario_id text not null check (length(trim(usuario_id)) > 0),
  fecha_venta timestamptz not null default now(),
  total numeric(12, 2) not null default 0 check (total >= 0),
  estado text not null default 'completada'
    check (estado in ('completada', 'anulada')),
  observaciones text,
  fecha_alta timestamptz not null default now(),
  fecha_ultima_modificacion timestamptz not null default now()
);

create table if not exists public.ventas_items (
  id uuid primary key default gen_random_uuid(),
  venta_id uuid not null references public.ventas (id) on delete cascade,
  medicamento_id uuid not null references public.medicamentos (id),
  nombre_medicamento text not null,
  codigo_barras text,
  cantidad integer not null check (cantidad > 0),
  precio_unitario numeric(12, 2) not null check (precio_unitario >= 0),
  subtotal numeric(12, 2) generated always as (cantidad * precio_unitario) stored,
  constraint ventas_items_medicamento_por_venta unique (venta_id, medicamento_id)
);

create index if not exists ventas_propietario_id_idx on public.ventas (propietario_id);
create index if not exists ventas_usuario_id_idx on public.ventas (usuario_id);
create index if not exists ventas_fecha_venta_idx on public.ventas (fecha_venta);
create index if not exists ventas_items_venta_id_idx on public.ventas_items (venta_id);

-- =============================================================================
-- FUNCIONES Y TRIGGERS
-- =============================================================================

-- Mantiene `fecha_ultima_modificacion` al día en cada UPDATE.
create or replace function public.touch_fecha_ultima_modificacion()
returns trigger
language plpgsql
as $$
begin
  new.fecha_ultima_modificacion := now();
  return new;
end;
$$;

drop trigger if exists medicamentos_touch_ultima_modificacion on public.medicamentos;
create trigger medicamentos_touch_ultima_modificacion
before update on public.medicamentos
for each row execute function public.touch_fecha_ultima_modificacion();

drop trigger if exists ventas_touch_ultima_modificacion on public.ventas;
create trigger ventas_touch_ultima_modificacion
before update on public.ventas
for each row execute function public.touch_fecha_ultima_modificacion();

drop trigger if exists turnos_touch_ultima_modificacion on public.turnos;
create trigger turnos_touch_ultima_modificacion
before update on public.turnos
for each row execute function public.touch_fecha_ultima_modificacion();

-- Costeo de medicamentos: costo_neto -> + flete -> + ganancia -> + IVA + IIBB.
-- El precio de venta NO se carga a mano: se recalcula en el servidor cada vez
-- que cambia alguno de los componentes. Replica la fórmula de
-- CalculadoraPrecioMedicamento (lib/features/inventario/domain/services).
create or replace function public.calcular_precio_medicamento()
returns trigger
language plpgsql
as $$
declare
  v_costo_con_flete numeric(12, 2);
  v_precio_neto_venta numeric(12, 2);
  v_alicuota_total numeric(5, 2);
begin
  v_costo_con_flete := new.costo_neto * (1 + new.porcentaje_flete / 100);
  v_precio_neto_venta := v_costo_con_flete * (1 + new.porcentaje_ganancia / 100);
  v_alicuota_total := new.alicuota_iva + new.porcentaje_ingresos_brutos;
  new.precio := round(v_precio_neto_venta * (1 + v_alicuota_total / 100), 2);
  return new;
end;
$$;

drop trigger if exists medicamentos_calcular_precio on public.medicamentos;
create trigger medicamentos_calcular_precio
before insert or update of
  costo_neto, porcentaje_flete, porcentaje_ganancia, alicuota_iva,
  porcentaje_ingresos_brutos
on public.medicamentos
for each row execute function public.calcular_precio_medicamento();

-- Venta atómica: valida stock/vencimiento/disponibilidad, descuenta stock,
-- congela precio unitario e inserta el detalle. SECURITY DEFINER para operar
-- por encima de RLS de forma controlada.
create or replace function public.registrar_venta_atomica(
  p_propietario_id uuid,
  p_usuario_id text,
  p_items jsonb,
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
begin
  if p_usuario_id is null or btrim(p_usuario_id) = '' then
    raise exception 'El usuario que registra la venta es obligatorio'
      using errcode = '22023';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'La venta debe incluir al menos un item'
      using errcode = '22023';
  end if;

  insert into public.ventas (propietario_id, usuario_id, observaciones)
  values (p_propietario_id, btrim(p_usuario_id), p_observaciones)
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

-- -----------------------------------------------------------------------------
-- Helpers de autorización (SECURITY DEFINER para evitar recursión de RLS)
-- -----------------------------------------------------------------------------

-- Devuelve el rol del usuario autenticado (auth.uid()) o NULL si no existe.
create or replace function public.get_mi_rol()
returns text
language sql
security definer
set search_path = public
stable
as $$
  select u.rol
  from public.usuarios u
  where u.id = auth.uid()
    and u.activo = true
  limit 1;
$$;

-- ¿El usuario actual es administrador?
create or replace function public.es_admin()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select coalesce(public.get_mi_rol() in ('admin', 'administrador'), false);
$$;

-- ¿El rol actual está dentro del conjunto indicado?
create or replace function public.tiene_rol(variadic p_roles text[])
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select coalesce(public.get_mi_rol() = any (p_roles), false);
$$;

-- Permite saber si hay usuarios sin exponer filas (bootstrap del primer admin).
create or replace function public.hay_usuarios()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (select 1 from public.usuarios limit 1);
$$;

-- -----------------------------------------------------------------------------
-- Trigger handle_new_user: aprovisiona el perfil en public.usuarios al crear
-- credenciales en auth.users.
--
-- El flujo actual de la app (crear_usuario / bootstrap_admin) inserta el perfil
-- explícitamente después del signUp. Para no colisionar por PK, solo
-- aprovisionamos desde metadatos cuando el signUp incluye `rol`
-- (raw_user_meta_data ->> 'rol'). Si no viene, la app hace el INSERT.
-- -----------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rol text;
  v_nombre text;
begin
  if new.raw_user_meta_data is null
     or not (new.raw_user_meta_data ? 'rol') then
    return new;
  end if;

  v_rol := lower(btrim(new.raw_user_meta_data ->> 'rol'));
  if v_rol is null or v_rol not in ('admin', 'administrador', 'veterinario', 'recepcionista') then
    v_rol := 'recepcionista';
  end if;

  v_nombre := nullif(btrim(new.raw_user_meta_data ->> 'nombre'), '');
  if v_nombre is null then
    v_nombre := split_part(lower(new.email), '@', 1);
  end if;

  insert into public.usuarios (id, nombre, email, rol, activo)
  values (new.id, v_nombre, lower(new.email), v_rol, true)
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- =============================================================================
-- ROW LEVEL SECURITY
-- =============================================================================

alter table public.usuarios enable row level security;
alter table public.propietarios enable row level security;
alter table public.mascotas enable row level security;
alter table public.veterinarios enable row level security;
alter table public.turnos enable row level security;
alter table public.lista_espera enable row level security;
alter table public.historias_clinicas enable row level security;
alter table public.medicamentos enable row level security;
alter table public.ventas enable row level security;
alter table public.ventas_items enable row level security;

-- --- usuarios ---------------------------------------------------------------
drop policy if exists usuarios_select_authenticated on public.usuarios;
create policy usuarios_select_authenticated
on public.usuarios for select to authenticated
using (id = auth.uid() or public.es_admin());

drop policy if exists usuarios_insert_authenticated on public.usuarios;
create policy usuarios_insert_authenticated
on public.usuarios for insert to authenticated
with check (id = auth.uid() or public.es_admin());

drop policy if exists usuarios_update_authenticated on public.usuarios;
create policy usuarios_update_authenticated
on public.usuarios for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists usuarios_delete_authenticated on public.usuarios;
create policy usuarios_delete_authenticated
on public.usuarios for delete to authenticated
using (public.es_admin());

-- --- propietarios (todos los roles gestionan clientes; baja física = admin) -
drop policy if exists propietarios_select on public.propietarios;
create policy propietarios_select
on public.propietarios for select to authenticated
using (true);

drop policy if exists propietarios_insert on public.propietarios;
create policy propietarios_insert
on public.propietarios for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists propietarios_update on public.propietarios;
create policy propietarios_update
on public.propietarios for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists propietarios_delete on public.propietarios;
create policy propietarios_delete
on public.propietarios for delete to authenticated
using (public.es_admin());

-- --- mascotas (recepcionista solo alta; edición/baja = admin o veterinario) --
drop policy if exists mascotas_select on public.mascotas;
create policy mascotas_select
on public.mascotas for select to authenticated
using (true);

drop policy if exists mascotas_insert on public.mascotas;
create policy mascotas_insert
on public.mascotas for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists mascotas_update on public.mascotas;
create policy mascotas_update
on public.mascotas for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario'));

drop policy if exists mascotas_delete on public.mascotas;
create policy mascotas_delete
on public.mascotas for delete to authenticated
using (public.es_admin());

-- --- veterinarios (lectura: todos; gestión: admin) ---------------------------
drop policy if exists veterinarios_select on public.veterinarios;
create policy veterinarios_select
on public.veterinarios for select to authenticated
using (true);

drop policy if exists veterinarios_insert on public.veterinarios;
create policy veterinarios_insert
on public.veterinarios for insert to authenticated
with check (public.es_admin());

drop policy if exists veterinarios_update on public.veterinarios;
create policy veterinarios_update
on public.veterinarios for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists veterinarios_delete on public.veterinarios;
create policy veterinarios_delete
on public.veterinarios for delete to authenticated
using (public.es_admin());

-- --- turnos (todos los roles operan; baja física = admin) --------------------
drop policy if exists turnos_select on public.turnos;
create policy turnos_select
on public.turnos for select to authenticated
using (true);

drop policy if exists turnos_insert on public.turnos;
create policy turnos_insert
on public.turnos for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists turnos_update on public.turnos;
create policy turnos_update
on public.turnos for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists turnos_delete on public.turnos;
create policy turnos_delete
on public.turnos for delete to authenticated
using (public.es_admin());

-- --- lista_espera (todos los roles la gestionan; baja física = admin) --------
drop policy if exists lista_espera_select on public.lista_espera;
create policy lista_espera_select
on public.lista_espera for select to authenticated
using (true);

drop policy if exists lista_espera_insert on public.lista_espera;
create policy lista_espera_insert
on public.lista_espera for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists lista_espera_update on public.lista_espera;
create policy lista_espera_update
on public.lista_espera for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario', 'recepcionista'));

drop policy if exists lista_espera_delete on public.lista_espera;
create policy lista_espera_delete
on public.lista_espera for delete to authenticated
using (public.es_admin());

-- --- historias_clinicas (solo admin y veterinario) --------------------------
drop policy if exists historias_clinicas_select on public.historias_clinicas;
create policy historias_clinicas_select
on public.historias_clinicas for select to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario'));

drop policy if exists historias_clinicas_insert on public.historias_clinicas;
create policy historias_clinicas_insert
on public.historias_clinicas for insert to authenticated
with check (public.tiene_rol('admin', 'administrador', 'veterinario'));

drop policy if exists historias_clinicas_update on public.historias_clinicas;
create policy historias_clinicas_update
on public.historias_clinicas for update to authenticated
using (public.tiene_rol('admin', 'administrador', 'veterinario'))
with check (public.tiene_rol('admin', 'administrador', 'veterinario'));

drop policy if exists historias_clinicas_delete on public.historias_clinicas;
create policy historias_clinicas_delete
on public.historias_clinicas for delete to authenticated
using (public.es_admin());

-- --- medicamentos (lectura: todos; gestión: admin) --------------------------
drop policy if exists medicamentos_select on public.medicamentos;
create policy medicamentos_select
on public.medicamentos for select to authenticated
using (true);

drop policy if exists medicamentos_insert on public.medicamentos;
create policy medicamentos_insert
on public.medicamentos for insert to authenticated
with check (public.es_admin());

drop policy if exists medicamentos_update on public.medicamentos;
create policy medicamentos_update
on public.medicamentos for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists medicamentos_delete on public.medicamentos;
create policy medicamentos_delete
on public.medicamentos for delete to authenticated
using (public.es_admin());

-- --- ventas / ventas_items --------------------------------------------------
-- La operación de venta se hace por `registrar_venta_atomica` (SECURITY
-- DEFINER). La lectura queda abierta al personal autenticado y la escritura
-- directa se reserva al administrador.
drop policy if exists ventas_select on public.ventas;
create policy ventas_select
on public.ventas for select to authenticated
using (true);

drop policy if exists ventas_insert on public.ventas;
create policy ventas_insert
on public.ventas for insert to authenticated
with check (public.es_admin());

drop policy if exists ventas_update on public.ventas;
create policy ventas_update
on public.ventas for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists ventas_delete on public.ventas;
create policy ventas_delete
on public.ventas for delete to authenticated
using (public.es_admin());

drop policy if exists ventas_items_select on public.ventas_items;
create policy ventas_items_select
on public.ventas_items for select to authenticated
using (true);

drop policy if exists ventas_items_insert on public.ventas_items;
create policy ventas_items_insert
on public.ventas_items for insert to authenticated
with check (public.es_admin());

drop policy if exists ventas_items_update on public.ventas_items;
create policy ventas_items_update
on public.ventas_items for update to authenticated
using (public.es_admin())
with check (public.es_admin());

drop policy if exists ventas_items_delete on public.ventas_items;
create policy ventas_items_delete
on public.ventas_items for delete to authenticated
using (public.es_admin());

-- =============================================================================
-- GRANTS
-- =============================================================================
grant usage on schema public to anon, authenticated;

grant select, insert, update, delete on
  public.usuarios,
  public.propietarios,
  public.mascotas,
  public.veterinarios,
  public.turnos,
  public.lista_espera,
  public.historias_clinicas,
  public.medicamentos,
  public.ventas,
  public.ventas_items
to authenticated;

revoke all on function public.registrar_venta_atomica(uuid, text, jsonb, text) from public;
grant execute on function public.registrar_venta_atomica(uuid, text, jsonb, text) to authenticated;

grant execute on function public.get_mi_rol() to authenticated;
grant execute on function public.es_admin() to authenticated;
grant execute on function public.tiene_rol(text[]) to authenticated;
grant execute on function public.hay_usuarios() to anon, authenticated;

-- Refresca el cache de esquema de PostgREST.
notify pgrst, 'reload schema';
