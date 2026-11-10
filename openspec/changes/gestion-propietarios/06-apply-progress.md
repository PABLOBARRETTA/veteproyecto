# Apply Progress: Gestión de Propietarios

**Change:** gestion-propietarios
**Modo:** Strict TDD (RED antes de GREEN) — `flutter test`
**Estrategia de entrega:** feature-branch-chain (resuelta por el usuario)
**Fecha de actualización:** 2026-11-09

## Estado Acumulado

| Fase | Estado | Batch |
|------|--------|-------|
| Phase 1: Dominio | ✅ Completa | Batch 1 — commit `2088140` |
| Phase 2: Data & Repositorio | ✅ Completa | Batch 2 — commit `cc72cae` |
| Phase 3: Use Cases | ✅ Completa | Batch 3 — commit `5fb37c9` |
| Phase 4: Providers & Router | ✅ Completa | Batch 4 — commit `d9a1915` |
| Phase 5: UI | ✅ Completa | Batch 5 — pendiente de commit (PR5) |
| Phase 6: Verificación | ✅ Completa | Batch 5 — este documento |

## Batch 1 — Phase 1: Dominio (commit `2088140`)

Tareas 1.1–1.6 completas: `copyWith` con flags `clear*`, `PropietarioValidationException`,
`PropietarioValidator`, `PropietariosQuery`/`PagedPropietarios`/`queryPropietarios`.
33 tests de dominio en verde. Evidencia: commit `2088140` (feat(propietarios): add domain
model, validator and query). Las marcas `[x]` en `05-tasks.md` se reconciliaron en Batch 2
contra el estado real del código (baseline 153/153 en `test/features/mascotas`).

## Batch 2 — Phase 2: Data & Repositorio

### Cambios

| Archivo | Acción | Qué se hizo |
|---------|--------|-------------|
| `lib/features/mascotas/domain/repositories/i_propietarios_repository.dart` | Modified | + `getAllIncludingInactive`, `update`, `reactivate` (2.1) |
| `lib/features/mascotas/data/datasources/propietarios_dao.dart` | Modified | + `getAllPropietarios` (activos+inactivos, orden nombre case-insensitive) y `reactivatePropietario` (estado=true, fechaBaja=null) (2.3) |
| `lib/features/mascotas/data/repositories/propietarios_repository_impl.dart` | Modified | Implementa los 3 métodos: delega al DAO con mapeo entity↔collection (2.5) |
| `test/features/mascotas/data/datasources/propietarios_dao_test.dart` | Created | 6 tests DAO con Hive temporal (2.2) |
| `test/features/mascotas/data/repositories/propietarios_repository_impl_test.dart` | Created | 6 tests repo con mocktail (2.4) |

### TDD Cycle Evidence

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 2.1 | `propietarios_repository_impl_test.dart` | Unit (mocktail) | ✅ 153/153 mascotas | ✅ Compile error: métodos no definidos en repo | ✅ Interface extendida compila y pasa | ➖ (cubierto por 2.4/2.5) | ➖ Contract puro |
| 2.2 | `propietarios_dao_test.dart` | Integration (Hive) | ✅ 153/153 mascotas | ✅ Compile error: `getAllPropietarios`/`reactivatePropietario` no existen | ✅ 2/2 | ✅ +4 casos (orden case-insensitive, vacío, id inexistente, reactivado visible en activos) | ➖ None needed |
| 2.3 | `propietarios_dao_test.dart` | Integration (Hive) | ✅ 153/153 mascotas | (RED cubierto por 2.2) | ✅ 6/6 | ✅ Incluido en 2.2 | ➖ Espejo de mascotas, sin duplicación |
| 2.4 | `propietarios_repository_impl_test.dart` | Unit (mocktail) | ✅ 153/153 mascotas | ✅ Compile error: `getAllIncludingInactive`/`update`/`reactivate` no definidos | ✅ 3/3 | ✅ +3 casos (lista vacía, mapeo de opcionales nulos + estado + fechas en update, reactivate propaga false) | ➖ None needed |
| 2.5 | `propietarios_repository_impl_test.dart` | Unit (mocktail) | ✅ 153/153 mascotas | (RED cubierto por 2.4) | ✅ 6/6 | ✅ Incluido en 2.4 | ➖ None needed |

### Test Summary

- **Total tests escritos (Batch 2)**: 12 (6 DAO + 6 repo)
- **Total tests pasando**: suite completa 553/553 (`flutter test`)
- **Layers usados**: Unit mocktail (6), Integration Hive (6)
- **Approval tests**: None — sin refactoring de código existente (solo aditivo)
- **Safety net**: `flutter test test/features/mascotas` → 153/153 antes de tocar código; suite completa 553/553 al cierre
- **flutter analyze**: sin warnings nuevos (5 issues preexistentes en archivos no tocados: `isar_database.dart`, `pubspec.yaml`, `hive_database_turnos_test.dart`, `vete_image_picker_test.dart`)

### Desviaciones del Diseño

None — implementación espejo de mascotas según `04-design.md`. Nota menor: `getAllPropietarios`
ordena por `nombre` case-insensitive igual que `getAllMascotas`; el orden definitivo del listado
(apellido+nombre, REQ-006) lo aplica `queryPropietarios` en dominio, por diseño.

### Issues Found

None. Extender `IPropietariosRepository` no rompió mocks existentes (los 3 tests de use cases de
mascotas usan `Mock` de mocktail con `noSuchMethod`).

## Batch 3 — Phase 3: Use Cases

### Cambios

| Archivo | Acción | Qué se hizo |
|---------|--------|-------------|
| `lib/features/mascotas/domain/usecases/list_propietarios_usecase.dart` | Created | `ListPropietariosUseCase`: elige `getAll`/`getAllIncludingInactive` y delega en `queryPropietarios` (3.2) |
| `lib/features/mascotas/domain/usecases/update_propietario_usecase.dart` | Created | `UpdatePropietarioUseCase`: valida, verifica existencia e inmutabilidad de `fechaAlta`/`estado` (3.4) |
| `lib/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart` | Created | `ReactivatePropietarioUseCase`: valida id y delega `reactivate` (3.6) |
| `test/features/mascotas/domain/usecases/list_propietarios_usecase_test.dart` | Created | 4 tests mocktail (3.1) |
| `test/features/mascotas/domain/usecases/update_propietario_usecase_test.dart` | Created | 6 tests mocktail (3.3) |
| `test/features/mascotas/domain/usecases/reactivate_propietario_usecase_test.dart` | Created | 3 tests mocktail (3.5) |

### TDD Cycle Evidence

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 3.1/3.2 | `list_propietarios_usecase_test.dart` | Unit (mocktail) | ✅ 165/165 mascotas | ✅ Compile error: `list_propietarios_usecase.dart` inexistente | ✅ 4/4 | ✅ 4 casos (getAll, includingInactive, búsqueda+paginación, clamp) | ➖ Espejo de `ListMascotasUseCase` |
| 3.3/3.4 | `update_propietario_usecase_test.dart` | Unit (mocktail) | ✅ 165/165 mascotas | ✅ Compile error: `update_propietario_usecase.dart` inexistente | ✅ 6/6 | ✅ 6 casos (happy, id vacío, datos inválidos, inexistente, fechaAlta, estado) | ➖ Espejo de `UpdateMascotaUseCase` |
| 3.5/3.6 | `reactivate_propietario_usecase_test.dart` | Unit (mocktail) | ✅ 165/165 mascotas | ✅ Compile error: `reactivate_propietario_usecase.dart` inexistente | ✅ 3/3 | ✅ 3 casos (true, false, id vacío) | ➖ Espejo de `ReactivateMascotaUseCase` |

### Test Summary

- **Total tests escritos (Batch 3)**: 13 (4 list + 6 update + 3 reactivate)
- **Total tests pasando**: suite `test/features/mascotas` 178/178 (165 baseline + 13 nuevos)
- **Layers usados**: Unit mocktail (13)
- **Approval tests**: None — sin refactoring de código existente (solo aditivo)
- **Safety net**: `flutter test test/features/mascotas` → 165/165 antes de tocar código
- **flutter analyze**: sin warnings nuevos (5 issues preexistentes en archivos no tocados)

### Desviaciones del Diseño

None — implementación espejo de mascotas según `04-design.md`. Nota: `UpdatePropietarioUseCase`
no recibe `IPropietariosRepository` para propietario relacionado (no aplica); solo verifica
inmutabilidad de `fechaAlta` y `estado` además de la validación y existencia. La inmutabilidad
de `id` se garantiza por construcción (lookup por `propietario.id`) más el rechazo de id vacío.

### Issues Found

None.

## Batch 4 — Phase 4: Providers & Router

### Cambios

| Archivo | Acción | Qué se hizo |
|---------|--------|-------------|
| `lib/features/mascotas/presentation/providers/propietarios_provider.dart` | Modified | + `updatePropietarioUseCaseProvider`, `reactivatePropietarioUseCaseProvider`, `listPropietariosUseCaseProvider`, `propietariosPagedProvider` (autoDispose.family) y helper `invalidatePropietariosProviders` (4.2, REQ-008) |
| `lib/core/router/app_router.dart` | Modified | Ruta anidada `editar` bajo `/propietarios/:id` → `PropietarioFormPage(propietarioId: id)` (4.3) |
| `lib/features/mascotas/presentation/pages/propietario_form_page.dart` | Modified | Constructor acepta `propietarioId` opcional (mínimo para compilar la ruta; el prefill/update es Phase 5) |
| `test/features/mascotas/presentation/providers/propietarios_provider_test.dart` | Created | 9 tests con Hive temporal + ProviderContainer (4.1) |
| `test/core/router/app_router_test.dart` | Created | 2 tests de resolución de rutas con `appRouter.configuration.findMatch` (4.3) |

### TDD Cycle Evidence

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 4.1/4.2 | `propietarios_provider_test.dart` | Unit/Integration (Hive + Riverpod) | ✅ 178/178 mascotas | ✅ Compile error: `updatePropietarioUseCaseProvider`, `reactivatePropietarioUseCaseProvider`, `listPropietariosUseCaseProvider`, `propietariosPagedProvider`, `invalidatePropietariosProviders` no existen | ✅ 9/9 | ✅ 9 casos (update persiste, reactivate, wiring list, default excluye inactivos+orden, showInactive, búsqueda parcial, paginación+clamp, invalidación con id, invalidación sin id) | ➖ Espejo de mascotas; helper puro |
| 4.3 | `app_router_test.dart` | Unit (route config) | N/A (router sin tests previos) | ✅ `no routes for location: /propietarios/abc-123/editar` | ✅ 2/2 | ✅ 2 casos (editar + detalle preservado) | ➖ None needed |

### Test Summary

- **Total tests escritos (Batch 4)**: 11 (9 providers + 2 router)
- **Total tests pasando**: `flutter test test/features/mascotas test/core/router` → 189/189 (178 baseline + 11 nuevos)
- **Layers usados**: Unit/Integration Hive+Riverpod (9), Unit route config (2)
- **Approval tests**: None — sin refactoring de código existente (solo aditivo)
- **Safety net**: `flutter test test/features/mascotas` → 178/178 antes de tocar código
- **flutter analyze**: sin warnings nuevos (5 issues preexistentes en archivos no tocados)

### Desviaciones del Diseño

La invalidación (REQ-008) se expone como helper puro `invalidatePropietariosProviders(void Function(ProviderOrFamily), {String? propietarioId})` para poder testearla sin widgets. Phase 5 (UI) lo invocará como `invalidatePropietariosProviders(ref.invalidate, propietarioId: ...)`. Se agregó el parámetro `propietarioId` a `PropietarioFormPage` en esta fase (solo declarativo) porque la ruta de edición lo requiere para compilar; la lógica de prefill/update queda para Phase 5 (5.4).

### Issues Found

None.

## Batch 5 — Phase 5: UI + Phase 6: Verificación

### Cambios

| Archivo | Acción | Qué se hizo |
|---------|--------|-------------|
| `test/features/mascotas/presentation/pages/propietarios_page_test.dart` | Created | 9 tests widget (5.1): paginación REQ-007, toggle inactivos REQ-006, búsqueda con debounce REQ-005, navegación a detalle/alta REQ-001, estado vacío |
| `lib/features/mascotas/presentation/pages/propietarios_page.dart` | Modified | `propietariosPagedProvider(_buildQuery())`, debounce 300ms + min 2 chars, `FilterChip` Key('toggle-inactivos'), `_PaginationBar` local, `onTap`→detalle, FAB→alta, chip 'Inactivo' en tile (5.2) |
| `test/features/mascotas/presentation/pages/propietario_form_page_test.dart` | Created | 5 tests widget (5.3): prefill+update REQ-002, validación nombre/DNI, limpiar opcionales Esc.3, alta con éxito |
| `lib/features/mascotas/presentation/pages/propietario_form_page.dart` | Modified | Modo dual (`propietarioId` opcional), `_cargarPropietario()`, prefill controllers, save con `copyWith`+flags `clearDni/clearEmail/clearDireccion`, `invalidatePropietariosProviders`, snackbars éxito/error (5.4) |
| `test/features/mascotas/presentation/pages/propietario_detail_page_test.dart` | Modified | Re-scope de 2 approval tests de chips a `descendant(of: ListTile)` + 7 tests nuevos (5.5): baja confirmada/cancelada REQ-003, reactivar REQ-004, menú Editar, chip de estado, detalle inexistente+Volver REQ-001 Esc.2 |
| `lib/features/mascotas/presentation/pages/propietario_detail_page.dart` | Modified | `PopupMenuButton` en `VeteAppBar.actions` (Editar/Baja/Reactivar según estado), diálogo de confirmación con nombre, `_darDeBaja`/`_reactivar` con `invalidatePropietariosProviders`+snackbar+`pop()`, chip de estado Key('propietario-estado-chip'), filas Fecha de alta/baja, vista no-encontrado con Volver, catch `PropietarioValidationException` (5.6) |

### TDD Cycle Evidence

| Task | Test File | Layer | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|------|-----------|-------|------------|-----|-------|-------------|----------|
| 5.1/5.2 | `propietarios_page_test.dart` | Widget | ✅ 189/189 (mascotas+router) | ✅ 9/9 fallan (página aún espejo de solo lectura) | ✅ 9/9 | ✅ 5 grupos (paginación 2 páginas, toggle, 3 casos de búsqueda, navegación, vacío) | ➖ `_PaginationBar` local espejo |
| 5.3/5.4 | `propietario_form_page_test.dart` | Widget | ✅ 198/198 | ✅ 5/5 fallan (sin prefill/validación/limpiar) | ✅ 5/5 | ✅ 5 casos (prefill+update, nombre vacío, DNI inválido, vaciar opcionales, alta) | ➖ Espejo de `MascotaFormPage` |
| 5.5/5.6 | `propietario_detail_page_test.dart` | Widget | ✅ 203/203 (con los 14 de 5.1–5.4) | ✅ 7/7 nuevos fallan (sin menú/chip/Volver); 9 existentes siguen verdes tras re-scope | ✅ 16/16 | ✅ 6 grupos (baja confirmada, baja cancelada, reactivar, Editar, chip activo/inactivo, detalle inexistente) | ✅ Re-scope de 2 approval tests de chips a `descendant(of: ListTile)` (aprobación preservada: verdes antes y después) |

### Test Summary

- **Total tests escritos (Batch 5)**: 21 (9 page + 5 form + 7 detail nuevos; + 2 approval re-scoped)
- **Total tests pasando**: `flutter test test/features/mascotas test/core/router` → 210/210 (189 baseline + 21 nuevos)
- **Layers usados**: Widget (21)
- **Approval tests**: 2 re-scoped en detail (chips de mascota) con finder `descendant(of: ListTile)` — verdes antes y después del cambio de página
- **Safety net**: 189/189 antes de la Fase 5; 210/210 al cierre
- **flutter analyze**: sin warnings nuevos (5 issues preexistentes en archivos no tocados: `isar_database.dart`, `pubspec.yaml`, `hive_database_turnos_test.dart`, `vete_image_picker_test.dart`)

### Desviaciones del Diseño

Menor: el `Scaffold`/`VeteAppBar` del detalle se construye con `propietarioAsync.valueOrNull` para exponer el menú en `actions` mientras el body usa `.when(...)`. El menú se oculta (no se renderiza) mientras carga o ante error, evitando acciones sobre un propietario inexistente. Además se agregó la fila 'Fecha de alta' a `_DatosPersonalesCard` (el diseño solo pedía 'Fecha de baja' cuando `fechaBaja != null`); ambos son solo de lectura y no rompen approval tests.

### Issues Found

- **Fase 4 quedó sin tests en el commit `d9a1915`**: siguen sin trackear `test/core/router/` y `test/features/mascotas/presentation/providers/`. Pendiente incluir en el commit de PR5 (o commit de corrección) junto a los tests de Fase 5 (`propietarios_page_test.dart`, `propietario_form_page_test.dart`).
- Los tests de `flutter test` en PowerShell no requieren `rg`; usar grep tool.

## Workload / PR Boundary

- **Mode**: chained PR slice (feature-branch-chain)
- **Current work unit**: Unit 5 — UI pages + widget tests (cierra REQ-001..008)
- **Boundary**: Arranca sobre PR4 (providers/router); termina con 3 pages modificadas + 21 tests nuevos + 2 re-scoped. Listado para PR5.
- **Estimated review budget impact**: ~700–800 líneas (3 pages + 3 test files), por encima del presupuesto de 400 líneas; corresponde al corte final de la cadena.

## Próximo Batch

- Commit de PR5 (incluir los tests de Fase 4 sin trackear) y apertura del PR contra la base PR4.
- `sdd-verify` formal sobre el change completo (REQ-001..008).
