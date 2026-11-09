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
| Phase 3: Use Cases | ✅ Completa | Batch 3 — este documento |
| Phase 4: Providers & Router | ⬜ Pendiente | — |
| Phase 5: UI | ⬜ Pendiente | — |
| Phase 6: Verificación | ⬜ Pendiente | — |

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

## Workload / PR Boundary

- **Mode**: chained PR slice (feature-branch-chain)
- **Current work unit**: Unit 3 — Use cases list/update/reactivate
- **Boundary**: Arranca sobre PR2 (data + repo, commit `cc72cae`); termina con 3 use cases + 13 tests. Listado para PR3.
- **Estimated review budget impact**: ~200 líneas (prod + tests), dentro del presupuesto de la rebanada.

## Próximo Batch

- Phase 4: Providers & Router (4.1–4.3) — base de este work unit.
