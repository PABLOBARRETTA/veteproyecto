# Apply Progress: Gestión de Turnos

**Change**: gestion-turnos
**Modo**: Strict TDD (RED verificado antes de GREEN) — `flutter test`
**Estrategia de entrega**: feature-branch-chain (resuelta por el usuario)
**Artifact store**: openspec (filesystem) + Engram
**Fecha**: 2026-11-10

## Work Unit 1 (PR 1) — Use cases + providers + invalidación

### Completed Tasks
- [x] 1.1 RED confirm_turno_usecase_test.dart
- [x] 1.2 GREEN confirm_turno_usecase.dart
- [x] 1.3 RED mark_turno_atendido_usecase_test.dart
- [x] 1.4 GREEN mark_turno_atendido_usecase.dart
- [x] 1.5 RED ampliación turnos_provider_test.dart
- [x] 1.6 GREEN turnos_provider.dart (2 providers de use case, turnoByIdProvider, veterinarioByIdProvider, invalidateTurnosProviders)

### TDD Cycle Evidence
| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 1.1/1.2 | confirm_turno_usecase_test.dart | Unit | OK 25/25 | OK Compile error (archivo inexistente) | OK 7/7 | OK 4 estados inválidos + timestamp | OK Sin duplicación |
| 1.3/1.4 | mark_turno_atendido_usecase_test.dart | Unit | OK 25/25 | OK Compile error (archivo inexistente) | OK 7/7 | OK 4 estados inválidos + timestamp | OK Sin duplicación |
| 1.5/1.6 | turnos_provider_test.dart | Unit | OK 5/5 previos | OK Providers indefinidos | OK 10/10 | OK seed + null | OK Mismo patrón existente |

## Work Unit 2 (PR 2) — Agenda accesible + cards enriquecidas

- [x] 2.1 RED `/agenda` matchea sin error.
- [x] 2.2 GREEN GoRoute `/agenda` + destino "Agenda" en HomeShell.
- [x] 2.3 RED chip por estado + nombres/fallback.
- [x] 2.4 GREEN VeteChip + mascotaByIdProvider/veterinarioByIdProvider.

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 2.1/2.2 | app_router_test.dart | Router | OK 9/9 | OK GoException: no routes for /agenda | OK 3/3 | ➖ Single | Sin duplicación |
| 2.3/2.4 | agenda_page_test.dart | Widget | OK 9/9 | OK 0 chips y 0 nombres | OK 13/13 | OK 5 estados + nombres + fallback | Card>Padding>Column (overflow 140px) |

## Work Unit 3 (PR 3) — Detalle, acciones y derivación

- [x] 3.1 RED turno_detail_page_test.dart (15 tests).
- [x] 3.2 GREEN turno_detail_page.dart + invalidación.
- [x] 3.3 RED router `/agenda/:id` + tap en card.
- [x] 3.4 GREEN GoRoute anidada + InkWell onTap.

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 3.1/3.2 | turno_detail_page_test.dart | Widget | OK 13/13 | OK Compile error (página inexistente) | OK 15/15 | OK 5 estados + no encontrado + derivación | `dart format`; extracción subwidgets |
| 3.3/3.4 | app_router_test.dart + agenda_page_test.dart | Router + Widget | OK 13/13 | OK GoException /agenda/abc-123 + tap sin navegación | OK 15/15 | OK ruta anidada + tap | `dart format` |

## Work Unit 4 (PR 4) — Observaciones en formulario

- [x] 4.1 RED turno_form_page_test.dart (trim, vacío→null, solo espacios→null, no editable en edición).
- [x] 4.2 GREEN turno_form_page.dart (controller + campo + normalización).

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 4.1/4.2 | turno_form_page_test.dart | Widget | OK 8/8 | OK 3/4 por key inexistente; el 4º pasado se endureció → RED confirmado | OK 12/12 | OK 4 casos | helper `_completarFormularioCreacion` |

## Work Unit 5 (PR 5) — Cobertura post-verify: bottom nav + refresh agenda

### Completed Tasks
- [x] 6.1 RED→GREEN: `test/core/router/app_router_test.dart` — test de widget que renderiza el `appRouter` real con `ProviderScope` (fakes de repos y `mascotasPagedProvider`/`propietariosListProvider`), toca el destino "Agenda" del `NavigationBar` y verifica `routeInformationProvider.value.uri.path == '/agenda'` + `AgendaPage` visible. Cubre REQ-001 Esc. "Navegar a Agenda".
- [x] 6.2 RED→GREEN: `test/features/turnos/presentation/pages/agenda_page_test.dart` — nuevo harness con rutas reales `/agenda` + `/agenda/:id` (AgendaPage + TurnoDetailPage con repos falsos); flujo: card `Pendiente` → tap → Confirmar → `pageBack()` → la misma card muestra `Confirmado` y ya no `Pendiente`. Cubre REQ-008 Esc. "Invalidación" (refresh de agenda sin recarga manual).

### TDD Cycle Evidence (Work Unit 5)
| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 6.1 | test/core/router/app_router_test.dart | Widget (router real) | OK 1/1 router + 13/13 agenda | OK revirtiendo `_routes[2]` a `/mascotas`: espera `/agenda`, recibe `/mascotas` | OK 265/265 suite | ➖ Single (un destino) | Fakes mínimos; sin duplicación con agenda tests |
| 6.2 | test/features/turnos/presentation/pages/agenda_page_test.dart | Widget (integración agenda↔detalle) | OK 11/11 agenda | OK quitando `invalidateTurnosProviders(...)` de `_confirmar`: card queda en `Pendiente` (0 "Confirmado") | OK 265/265 suite | ➖ Single flujo (confirm) | Harness dedicado reutiliza fakes existentes |

### Test Summary (Work Unit 5)
- Tests escritos: 2 nuevos (1 Router widget + 1 Widget integración)
- Suite: 265/265 passing en `flutter test test/features/turnos test/core/router` (antes 263/263)
- `flutter analyze` (2 archivos de test): No issues found
- Sin cambios de producción (los RED se hicieron con ediciones temporales revertidas vía `git checkout`; `git status` de `app_router.dart` y `turno_detail_page.dart` limpio).

### Files Changed (Work Unit 5)
| File | Action |
|------|--------|
| test/core/router/app_router_test.dart | Modified (+ fakes + testWidgets REQ-001 bottom nav) |
| test/features/turnos/presentation/pages/agenda_page_test.dart | Modified (+ `_buildAgendaDetalleHarness` + test REQ-008 refresh) |
| openspec/changes/gestion-turnos/05-tasks.md | Modified ([x] Fase 6) |

### Deviations from Design (Work Unit 5)
- Tareas de cobertura sobre comportamiento ya implementado y estáticamente verificado; no requirieron cambios de producción. El RED se demostró deshabilitando temporalmente la conducta (nav target e invalidación) y restaurando el archivo con `git checkout` (evidencia arriba). No se dejó código de producción modificado.

### Issues Found (Work Unit 5)
- None. Se mantienen los 5 issues preexistentes fuera de alcance documentados en 5.2.

## Acumulado

### Test Summary
- WU1: 16 tests nuevos, 238/238. WU2: 4 nuevos, 242/242. WU3: 17 nuevos, 259/259. WU4: 4 nuevos, 263/263. WU5: 2 nuevos, 265/265.
- Fase 5.1 verificada. Fase 5.2: archivos del change limpios; 5 issues preexistentes ajenos documentados.

### Remaining Tasks
- [ ] Fase 5.2: `flutter analyze` project-wide sin warnings — bloqueada por 5 issues preexistentes fuera de alcance (requiere decisión del usuario).

### Workload / PR Boundary
- Mode: chained PR slice (feature-branch-chain)
- Current work unit: Unit 5 — Cobertura post-verify (tests only)
- Boundary: agrega 2 tests de widget (bottom nav → /agenda; refresh de agenda tras confirmar en detalle). No toca producción, ni router, ni páginas.
- Chain: PR #5 target = rama del PR #1 (o PR #3 si se prefiere continuidad de agenda/detalle). No se creó commit ni PR (requiere pedido explícito del usuario).

### Status
19/20 tasks complete (Fases 1–4 y 6 completas, 5.1 verificada). Re-verificación post Fase 6: REQ-001 compliant y REQ-008 compliant (excepto reprogramar); 5.2 sigue abierta por issues preexistentes.
