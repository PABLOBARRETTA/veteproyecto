# Propuesta: Gestión de Propietarios

**Fecha**: 2026-11-09
**Proyecto**: veteproyecto
**Change**: gestion-propietarios
**Estado**: Propuesta Formal (pendiente de aprobación)

## Intent

El módulo de propietarios quedó incompleto frente a mascotas: existe alta, listado básico y detalle, pero **no hay navegación lista→detalle**, **no hay edición**, **no hay baja/reactivación desde UI**, y el listado no tiene búsqueda con debounce ni paginación. Esto obliga a reescribir registros por duplicado y deja datos imposibles de corregir. Buscamos paridad funcional con `gestion-pacientes-mascotas` para cerrar "Gestión de Clientes".

## Scope

### In Scope
- Navegación lista→detalle (`onTap` en tile; la ruta `/propietarios/:id` ya existe).
- Modo edición en `PropietarioFormPage` (prefill + `UpdatePropietarioUseCase` + ruta `/propietarios/:id/editar`).
- Baja lógica y reactivación desde detalle/lista (`DeletePropietarioUseCase` + nuevo `ReactivatePropietarioUseCase`).
- Listado con búsqueda debounced (nombre/apellido/DNI), toggle "incluir inactivos" y paginación.
- Invalidación de providers tras crear/editar/borrar/reactivar.
- Tests Strict TDD: usecases, query/paginación, repositorio y widgets/páginas.

### Out of Scope
- Cambios de entidad/esquema (dni, dirección y estado ya existen).
- Unicidad/validación de DNI contra RENAPER, geolocalización, export, roles/autenticación.
- Rediseño visual (se reutiliza Kanagawa).
- Migración de datos existentes.

## Capabilities

### New Capabilities
- `gestion-propietarios`: CRUD completo de propietarios (alta, edición, baja/reactivación), listado con búsqueda, filtro de inactivos y paginación, más navegación al detalle.

### Modified Capabilities
- None. No cambia el comportamiento especificado de `gestion-pacientes-mascotas` ni de `completar-campos-mascotas-propietarios`; este change consume propietarios sin alterar sus requisitos.

## Approach

Replicar el patrón ya validado en mascotas: entidad pura `PropietariosQuery` + `PagedPropietarios` + `queryPropietarios` (filtro/búsqueda/paginación testeables sin UI), `ListPropietariosUseCase`, repositorio con `getAllIncludingInactive`/`update`/`reactivate`, providers Riverpod y UI en `propietarios_page` con debounce ~300ms. `PropietarioFormPage` acepta `propietarioId` opcional para edición. El detalle agrega acciones Editar / Dar de baja / Reactivar. Strict TDD (RED antes de GREEN).

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/mascotas/domain/entities/propietario.dart` | Modified | `copyWith` null-safe para limpiar opcionales en edición |
| `lib/features/mascotas/domain/usecases/` | New | `update_propietario_usecase`, `reactivate_propietario_usecase`, `propietarios_query`, `list_propietarios_usecase` |
| `lib/features/mascotas/domain/repositories/i_propietarios_repository.dart` | Modified | `getAllIncludingInactive`, `update`, `reactivate` |
| `lib/features/mascotas/data/datasources/propietarios_dao.dart` | Modified | lectura incluyendo inactivos + reactivación |
| `lib/features/mascotas/data/repositories/propietarios_repository_impl.dart` | Modified | implementar nuevos métodos |
| `lib/features/mascotas/presentation/providers/propietarios_provider.dart` | Modified | providers de update/reactivate/query paginada |
| `lib/features/mascotas/presentation/pages/propietarios_page.dart` | Modified | navegación, debounce, filtro inactivos, paginación, acciones |
| `lib/features/mascotas/presentation/pages/propietario_form_page.dart` | Modified | modo edición con prefill |
| `lib/features/mascotas/presentation/pages/propietario_detail_page.dart` | Modified | acciones editar/baja/reactivar |
| `lib/core/router/app_router.dart` | Modified | ruta `:id/editar` |
| `test/features/mascotas/**` | New/Modified | tests de usecases, query, repositorio y UI |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Regresión de compatibilidad Hive | Low | Campos ya nullable; tests de `fromMap`/`toMap` existentes |
| Duplicados de propietario/DNI | Med | Fuera de alcance MVP; documentar y validar formato ya implementado |
| Invalidación de providers inconsistente | Med | Invalidar `propietariosListProvider` + `getPropietarioByIdProvider(id)` en cada mutación |
| Deuda de tests en capas nuevas | Med | Strict TDD por rebanada; suite por usecase/query |

## Rollback Plan

Revertir los commits por rebanada (entregables independientes). Todos los cambios son aditivos sobre Hive: la baja es lógica y reversible, y no se altera el esquema ni se migran datos, por lo que un rollback no produce pérdida de información.

## Dependencies

- Patrón y convenciones de `gestion-pacientes-mascotas`.
- Hive, Riverpod y go_router ya configurados.
- Widgets `VeteAppBar`, `VeteCard`, `VeteChip`, `MascotaInfoCard`/`InfoRow`.

## Success Criteria

- [ ] Desde el listado se navega al detalle de un propietario.
- [ ] Se puede editar un propietario existente y los cambios persisten.
- [ ] Se puede dar de baja y reactivar un propietario; el estado se refleja en UI.
- [ ] El listado permite búsqueda (nombre/apellido/DNI) con debounce, ver inactivos y paginar.
- [ ] Tests en verde y `flutter analyze` sin warnings.
