-- =============================================================================
-- Variante A: gestión unificada de usuarios y veterinarios
--
-- La Agenda y los formularios de turno/lista de espera obtienen los
-- veterinarios activos desde la tabla `usuarios` (rol = 'veterinario') y los
-- mapean a su perfil profesional en `veterinarios` (por `usuario_id`).
--
-- La política previa de SELECT en `usuarios` solo permitía leer el propio
-- perfil o hacerlo como administrador. Eso dejaba a recepcionistas y
-- veterinarios sin poder poblar el dropdown de la Agenda. Esta migración
-- habilita lectura de los usuarios con rol `veterinario` a cualquier usuario
-- autenticado (solo se expone nombre/email/rol/estado; las credenciales viven
-- en Supabase Auth).
--
-- `veterinarios` ya permite SELECT a authenticated, por lo que el mapeo por
-- `usuario_id` también funciona para todos los roles.
-- =============================================================================

drop policy if exists usuarios_select_authenticated on public.usuarios;
create policy usuarios_select_authenticated
on public.usuarios for select to authenticated
using (
  id = auth.uid()
  or rol = 'veterinario'
  or public.es_admin()
);
