-- -----------------------------------------------------------------------------
-- Persistencia fiscal en órdenes de cobro.
-- -----------------------------------------------------------------------------
-- Guarda los datos del comprobante ARCA emitido para una orden de cobro para
-- poder reimprimir el recibo como comprobante fiscal sin consultar el web
-- service ni depender de la tabla de ventas.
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

create index if not exists ordenes_cobro_numero_comprobante_idx
  on public.ordenes_cobro (punto_venta, numero_comprobante)
  where numero_comprobante is not null;

notify pgrst, 'reload schema';
