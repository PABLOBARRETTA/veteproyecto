# Tasks: Gestión de Turnos

**Change**: `gestion-turnos`
**Basado en**: `02-proposal.md`, `03-spec.md`, `04-design.md`
**Modo**: Strict TDD (RED → GREEN por tarea)

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | ~950–1,150 |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR 1 → PR 2 → PR 3 → PR 4 |
| Delivery strategy | feature-branch-chain (resuelto por el usuario) |
| Chain strategy | feature-branch-chain |

Decision needed before apply: No (resuelto: feature-branch-chain)
Chained PRs recommended: Yes
Chain strategy: feature-branch-chain
400-line budget risk: High

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | Use cases + providers + invalidación | PR 1 | Base `main`; unit tests incluidos |
| 2 | Agenda accesible + cards enriquecidas | PR 2 | Base = PR 1 |
| 3 | Detalle, acciones y derivación | PR 3 | Base = PR 2 |
| 4 | Observaciones en formulario | PR 4 | Base = PR 1 |

## Phase 1: Foundation — use cases y providers

- [x] 1.1 RED: `test/features/turnos/domain/usecases/confirm_turno_usecase_test.dart` — `pendiente→confirmado`, actualiza `fechaUltimaModificacion`, `TurnoNotFoundException`, `InvalidTurnoTransitionException`.
- [x] 1.2 GREEN: crear `lib/features/turnos/domain/usecases/confirm_turno_usecase.dart` (patrón `CancelTurnoUseCase`).
- [x] 1.3 RED: `test/features/turnos/domain/usecases/mark_turno_atendido_usecase_test.dart` — `confirmado→atendido`, timestamp, inexistente, transición inválida.
- [x] 1.4 GREEN: crear `lib/features/turnos/domain/usecases/mark_turno_atendido_usecase.dart`.
- [x] 1.5 RED: ampliar `test/features/turnos/application/providers/turnos_provider_test.dart` — ambos providers resuelven; `turnoByIdProvider`/`veterinarioByIdProvider` con Hive temporal.
- [x] 1.6 GREEN: modificar `turnos_provider.dart` — `confirmTurnoUseCaseProvider`, `markTurnoAtendidoUseCaseProvider`, `turnoByIdProvider`, `veterinarioByIdProvider` (autoDispose family) y helper `invalidateTurnosProviders(...)`.

## Phase 2: Agenda accesible

- [x] 2.1 RED: `test/core/router/app_router_test.dart` — `/agenda` matchea sin error.
- [x] 2.2 GREEN: `app_router.dart` — GoRoute `/agenda` + destino "Agenda" en `HomeShell` (`_routes`/destinations).
- [x] 2.3 RED: `test/features/turnos/presentation/pages/agenda_page_test.dart` — chip por estado y nombres de mascota/veterinario con fallback al id.
- [x] 2.4 GREEN: `agenda_page.dart` — `VeteChip` (pendiente warning, confirmado info, atendido success, cancelado/ausente error), nombres vía `mascotaByIdProvider`/`veterinarioByIdProvider`; conservar acciones cancelar/ausente.

## Phase 3: Detalle y derivación

- [x] 3.1 RED: `test/features/turnos/presentation/pages/turno_detail_page_test.dart` — datos, acciones por estado, "Turno no encontrado", derivación aceptar/rechazar.
- [x] 3.2 GREEN: crear `turno_detail_page.dart` — `turnoByIdProvider(id)`, acciones válidas (REQ-005), reprogramar vía `Navigator.push(TurnoFormPage(existingTurno:))`, derivación `context.push('/consultas/nueva', extra: turno.mascotaId)`, invalidación tras mutaciones.
- [x] 3.3 RED: router test `/agenda/:id`; agenda test tap navega.
- [x] 3.4 GREEN: `app_router.dart` GoRoute `/agenda/:id`; `agenda_page.dart` `onTap` → `context.push('/agenda/${turno.id}')`.

## Phase 4: Observaciones

- [x] 4.1 RED: `test/features/turnos/presentation/pages/turno_form_page_test.dart` — persiste observaciones al crear; vacío → `null`; no editable en edición.
- [x] 4.2 GREEN: `turno_form_page.dart` — controller de observaciones (solo creación) y pasarlas a `CreateTurnoUseCase`.

## Phase 5: Verificación

- [x] 5.1 `flutter test test/features/turnos test/core/router` → 263/263 passing.
- [ ] 5.2 `flutter analyze` sin warnings. → Archivos del change sin issues; quedan 5 issues preexistentes fuera de alcance (`isar_database.dart` avoid_print, `pubspec.yaml` unnecessary_dev_dependency, `hive_database_turnos_test.dart` depend_on_referenced_packages, `vete_image_picker_test.dart` 2 unused_local_variable). No se tocan.

## Phase 6: Cobertura de escenarios pendientes (post-verify)

- [x] 6.1 REQ-001 Esc. "Navegar a Agenda": `test/core/router/app_router_test.dart` — test de widget que toca el destino "Agenda" del `NavigationBar` del `HomeShell` real y verifica navegación a `/agenda` + `AgendaPage`. RED verificado revirtiendo temporalmente `_routes[2]` a `/mascotas` (falla: espera `/agenda`, recibe `/mascotas`).
- [x] 6.2 REQ-008 Esc. "Invalidación" (refresh de agenda): `test/features/turnos/presentation/pages/agenda_page_test.dart` — flujo agenda → detalle → Confirmar → volver: la card se actualiza a `Confirmado` sin recarga manual. RED verificado quitando temporalmente `invalidateTurnosProviders(...)` en `_confirmar` (falla: la card queda en `Pendiente`).

