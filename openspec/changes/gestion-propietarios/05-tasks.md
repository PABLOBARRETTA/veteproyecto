# Tasks: Gestión de Propietarios

**Change:** gestion-propietarios
**Basado en:** `02-proposal.md`, `03-spec.md`, `04-design.md`
**Fecha:** 2026-11-09
**Modo:** Strict TDD (RED antes de GREEN) — `flutter test`

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | ~1600–1900 (prod + tests) |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR1 dominio → PR2 datos/repo → PR3 use cases → PR4 providers/router → PR5 UI |
| Delivery strategy | ask-on-risk |
| Chain strategy | feature-branch-chain (resuelto por el usuario) |

Decision needed before apply: Resuelta — feature-branch-chain
Chained PRs recommended: Yes
Chain strategy: feature-branch-chain (resuelto por el usuario)
400-line budget risk: High

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | Dominio puro (copyWith, exceptions, validator, query) | PR 1 | base `main`; tests incluidos |
| 2 | Data + repositorio (DAO, impl, interface) | PR 2 | base PR1 |
| 3 | Use cases list/update/reactivate | PR 3 | base PR2 |
| 4 | Providers Riverpod + ruta `:id/editar` | PR 4 | base PR3 |
| 5 | UI pages + widget tests | PR 5 | base PR4; cierra REQ-001..008 |

## Phase 1: Dominio (Foundation)

- [x] 1.1 Test `propietario_test.dart`: flags `clearDni/clearEmail/clearDireccion/clearFechaBaja` (REQ-002 Esc.3).
- [x] 1.2 Modificar `domain/entities/propietario.dart` con `copyWith` null-safe hasta pasar test.
- [x] 1.3 Crear `domain/exceptions/propietario_exceptions.dart` (`PropietarioValidationException(message, field)`) + test.
- [x] 1.4 Crear `domain/usecases/propietario_validator.dart` (nombre/apellido/teléfono obligatorios, DNI 7-8 dígitos opcional) + test.
- [x] 1.5 Test `propietarios_query_test.dart`: búsqueda parcial nombre/apellido/DNI, min 2, toggle inactivos, orden apellido+nombre, paginación y clamp (REQ-005/006/007).
- [x] 1.6 Crear `domain/usecases/propietarios_query.dart` (`PropietariosQuery`, `PagedPropietarios`, `queryPropietarios`, `defaultPropietariosPageSize=20`, `minPropietarioSearchLength=2`).

## Phase 2: Data & Repositorio

- [x] 2.1 Extender `domain/repositories/i_propietarios_repository.dart`: `getAllIncludingInactive`, `update`, `reactivate`.
- [x] 2.2 Test DAO: `getAllPropietarios` (activos+inactivos) y `reactivatePropietario` (estado=true, fechaBaja=null).
- [x] 2.3 Implementar en `data/datasources/propietarios_dao.dart` hasta pasar test.
- [x] 2.4 Test `propietarios_repository_impl_test.dart`: mapeo entity↔collection + delegación de los 3 métodos.
- [x] 2.5 Implementar en `data/repositories/propietarios_repository_impl.dart`.

## Phase 3: Use Cases

- [x] 3.1 Test `list_propietarios_usecase_test.dart` (mocktail) → `PagedPropietarios`.
- [x] 3.2 Crear `domain/usecases/list_propietarios_usecase.dart`.
- [x] 3.3 Test `update_propietario_usecase_test.dart`: validación, existencia, inmutabilidad `id/fechaAlta/estado`.
- [x] 3.4 Crear `domain/usecases/update_propietario_usecase.dart`.
- [x] 3.5 Test `reactivate_propietario_usecase_test.dart` (REQ-004).
- [x] 3.6 Crear `domain/usecases/reactivate_propietario_usecase.dart`.

## Phase 4: Providers & Router

- [x] 4.1 Test de providers: `updatePropietarioUseCaseProvider`, `reactivatePropietarioUseCaseProvider`, `propietariosPagedProvider`.
- [x] 4.2 Implementar en `presentation/providers/propietarios_provider.dart` + invalidación de `propietariosListProvider`/`propietariosPagedProvider`/`getPropietarioByIdProvider(id)` (REQ-008).
- [x] 4.3 Añadir ruta anidada `/propietarios/:id/editar` en `lib/core/router/app_router.dart`.

## Phase 5: UI

- [x] 5.1 Test `propietarios_page_test.dart`: `onTap`→detalle, debounce 300ms, toggle inactivos, paginación (REQ-001/005/006/007).
- [x] 5.2 Modificar `presentation/pages/propietarios_page.dart` (incluye `_PaginationBar` local y chip de estado).
- [x] 5.3 Test `propietario_form_page_test.dart`: prefill, validación y limpiar opcionales (REQ-002).
- [x] 5.4 Modificar `presentation/pages/propietario_form_page.dart` con `propietarioId` opcional.
- [x] 5.5 Test `propietario_detail_page_test.dart`: acciones Editar/Baja/Reactivar + confirmación (REQ-003/004).
- [x] 5.6 Modificar `presentation/pages/propietario_detail_page.dart`.

## Phase 6: Verificación

- [x] 6.1 `flutter test test/features/mascotas` → 100% verde.
- [x] 6.2 `flutter analyze` sin warnings nuevos.
