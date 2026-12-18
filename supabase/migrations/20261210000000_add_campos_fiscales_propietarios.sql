-- =============================================================================
-- Campos fiscales opcionales para propietarios (clientes)
-- =============================================================================
-- Agrega CUIT y condición frente al IVA como datos opcionales, manteniendo
-- compatibilidad con los registros existentes (ambos quedan en NULL).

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

-- Refresca el cache de esquema de PostgREST.
notify pgrst, 'reload schema';
