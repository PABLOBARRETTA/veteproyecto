# Propuesta: Gestión de Turnos

**Fecha**: 2026-11-09
**Proyecto**: veteproyecto
**Change**: gestion-turnos
**Estado**: Propuesta Formal (pendiente de aprobación)
**Basado en**: módulo `lib/features/turnos/` del change archivado `agenda-turnos`

## Intent

El módulo de turnos quedó **desconectado e incompleto** a nivel de gestión:

- `AgendaPage` **no está registrada en el router** (`app_router.dart` solo cablea `/mascotas`, `/propietarios`, `/consultas/nueva`): la UI de turnos es inaccesible.
- No existe acción para **confirmar** un turno ni para **marcarlo atendido**: las transiciones `pendiente→confirmado` y `confirmado→atendido` son válidas en el dominio (`turno_estado.dart`), pero no tienen caso de uso ni UI. Un turno queda `pendiente` para siempre.
- No hay **página de detalle** de turno (patrón ya presente en mascotas y propietarios); las cards de agenda solo muestran motivo y hora.

Buscamos paridad de gestión con `gestion-pacientes-mascotas` y `gestion-propietarios`.

## Scope

### In Scope
- Ruta `/agenda` + destino "Agenda" en `NavigationBar` (cablea UI existente).
- `ConfirmTurnoUseCase` y `MarkTurnoAtendidoUseCase` + providers Riverpod.
- `TurnoDetailPage`: mascota, veterinario, estado, horario, motivo, observaciones y auditoría; acciones por estado (confirmar, cancelar, ausente, atendido, reprogramar).
- Cards de agenda enriquecidas (chip de estado + nombres de mascota/veterinario); tap navega al detalle.
- Al marcar `Atendido`: ofrecer abrir `/consultas/nueva` pre-cargada con `mascotaId` (navegación manual, nunca creación automática).
- Campo `observaciones` en `TurnoFormPage`.
- Tests Strict TDD: use cases nuevos, providers, widgets/páginas.

### Out of Scope
- CRUD de veterinarios (hoy solo dev-seed) → cambio separado futuro.
- Cambiar veterinario/mascota/motivo de un turno existente (restricción de dominio vigente).
- Notificaciones, horarios laborales, filtro por estado en agenda, migración `Consulta.veterinario`.

## Capabilities

### New Capabilities
- `gestion-turnos`: ciclo de vida completo de turnos desde UI — agenda accesible, confirmación, atención, detalle y derivación a consulta.

### Modified Capabilities
- None. No altera requisitos de `agenda-turnos`: las transiciones ya eran válidas (REQ-004); este change las completa con casos de uso y UI.

## Approach

Replicar el patrón validado en mascotas/propietarios: use cases finos (transición de estado + persistencia vía repositorio), providers con invalidación de `turnosByRangoFechaProvider` y `turnoByIdProvider` tras cada mutación, detalle con family provider, navegación go_router y widgets Kanagawa existentes. La derivación a consulta reusa la ruta `/consultas/nueva` con `extra: mascotaId`. Strict TDD (RED antes de GREEN).

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/core/router/app_router.dart` | Modified | Ruta `/agenda` + destino en NavigationBar |
| `lib/features/turnos/domain/usecases/` | New | `confirm_turno_usecase.dart`, `mark_turno_atendido_usecase.dart` |
| `lib/features/turnos/application/providers/turnos_provider.dart` | Modified | Providers de confirmar/atendido + `turnoByIdProvider` |
| `lib/features/turnos/presentation/pages/turno_detail_page.dart` | New | Detalle con acciones por estado |
| `lib/features/turnos/presentation/pages/agenda_page.dart` | Modified | Cards con estado/nombres, tap→detalle, acciones |
| `lib/features/turnos/presentation/pages/turno_form_page.dart` | Modified | Campo observaciones |
| `test/features/turnos/**` | New/Modified | Tests de use cases y UI |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Invalidación inconsistente de providers | Med | Invalidar rango + `turnoByIdProvider(id)` en cada mutación |
| Presupuesto de review (>400 líneas) | Med | Entregar por rebanadas (router+use cases / detalle / agenda) |
| Derivación a consulta malinterpretada | Low | Decisión cerrada: solo navegación manual, sin creación automática |

## Rollback Plan

Cambios 100% aditivos (use cases, página y rutas nuevas; sin migraciones Hive ni cambios de esquema). Revertir commits por rebanada no produce pérdida de datos.

## Dependencies

- Patrón y convenciones de `gestion-propietarios` (detalle, invalidación, Strict TDD).
- Ruta `/consultas/nueva` con `extra` mascotaId ya existente.
- Hive, Riverpod, go_router y widgets Kanagawa ya configurados.

## Success Criteria

- [ ] La Agenda es accesible desde la barra de navegación inferior.
- [ ] Un turno `pendiente` se confirma y luego se marca `atendido` desde UI.
- [ ] El detalle del turno muestra datos completos y acciones según estado.
- [ ] Al atender, se ofrece abrir la consulta pre-cargada con la mascota.
- [ ] Tests en verde y `flutter analyze` sin warnings.
