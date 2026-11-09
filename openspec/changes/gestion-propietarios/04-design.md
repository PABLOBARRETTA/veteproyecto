# Design: Gestión de Propietarios

**Change**: `gestion-propietarios`
**Basado en**: `02-proposal.md`, `03-spec.md`
**Fecha**: 2026-11-09

## Technical Approach

Replicar el patrón ya validado en mascotas: lógica de listado pura y testeable (`PropietariosQuery` + `PagedPropietarios` + `queryPropietarios`), use cases delgados sobre el repositorio, providers Riverpod que invalidan en cada mutación, y UI con debounce de 300 ms, filtro de inactivos y paginación de 20. `PropietarioFormPage` pasa a modo dual (alta/edición) y el detalle gana acciones Editar/Baja/Reactivar. Todo es aditivo sobre Hive; no hay cambios de esquema.

## Architecture Decisions

| Decisión | Alternativas | Elección y rationale |
|----------|--------------|----------------------|
| Filtrado/paginación | Filtrar en la página como hoy; filtrar en DAO | `queryPropietarios` puro en dominio: testeable sin Hive ni widgets y consistente con `queryMascotas` |
| Limpiar opcionales en edición | Sentinel `Object?`; `copyWith` con nullable sin distinguir | Flags `clearDni/clearEmail/clearDireccion/clearFechaBaja`, mismo patrón que `MascotasQuery.clearPropietario` |
| Validación de edición | Solo validators del form; duplicar en use case | `PropietarioValidator` + `PropietarioValidationException` en dominio: reglas reutilizables y testeables (REQ-002) |
| Navegación | `Navigator.push` actual | `go_router` (`context.push`) para alinearse con mascotas y con la ruta `/propietarios/:id/editar` |
| Barra de paginación | Extraer widget compartido y tocar mascotas | Copia local `_PaginationBar` en propietarios: evita regresión en el módulo de mascotas ya verificado |
| Lectura con inactivos | Nuevo método en repo | `getAllIncludingInactive()` espejo de mascotas; `getAll()` sigue devolviendo solo activos para no romper dropdowns |

## Data Flow

```
PropietariosPage (query local + debounce)
        │ watch
        ▼
propietariosPagedProvider(PropietariosQuery)
        │ read
        ▼
ListPropietariosUseCase ──→ IPropietariosRepository
        │                        │ getAll / getAllIncludingInactive
        │                        ▼
        │                  PropietariosDao (Hive)
        ▼
queryPropietarios(...) ──→ PagedPropietarios ──→ UI (tiles + paginación)
```

Mutaciones (crear/editar/baja/reactivar) → use case → repo → DAO, y luego `ref.invalidate` de `propietariosListProvider`, `propietariosPagedProvider` y `getPropietarioByIdProvider(id)`.

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/features/mascotas/domain/entities/propietario.dart` | Modify | `copyWith` con flags `clear*` para limpiar opcionales |
| `lib/features/mascotas/domain/exceptions/propietario_exceptions.dart` | Create | `PropietarioValidationException(message, field)` |
| `lib/features/mascotas/domain/usecases/propietario_validator.dart` | Create | nombre/apellido/teléfono obligatorios, DNI 7-8 dígitos opcional |
| `lib/features/mascotas/domain/usecases/propietarios_query.dart` | Create | Query, resultado paginado y `queryPropietarios` |
| `lib/features/mascotas/domain/usecases/list_propietarios_usecase.dart` | Create | Devuelve `PagedPropietarios` |
| `lib/features/mascotas/domain/usecases/update_propietario_usecase.dart` | Create | Valida, verifica existencia e inmutabilidad de `id/fechaAlta/estado` |
| `lib/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart` | Create | Reactiva por id |
| `lib/features/mascotas/domain/repositories/i_propietarios_repository.dart` | Modify | `getAllIncludingInactive`, `update`, `reactivate` |
| `lib/features/mascotas/data/datasources/propietarios_dao.dart` | Modify | `getAllPropietarios`, `reactivatePropietario` |
| `lib/features/mascotas/data/repositories/propietarios_repository_impl.dart` | Modify | Implementa los tres métodos nuevos |
| `lib/features/mascotas/presentation/providers/propietarios_provider.dart` | Modify | Providers de update/reactivate/list paginado |
| `lib/features/mascotas/presentation/pages/propietarios_page.dart` | Modify | `onTap`→detalle, debounce, toggle inactivos, paginación, acciones |
| `lib/features/mascotas/presentation/pages/propietario_form_page.dart` | Modify | `propietarioId` opcional, prefill y update |
| `lib/features/mascotas/presentation/pages/propietario_detail_page.dart` | Modify | Menú Editar/Baja/Reactivar + chip de estado |
| `lib/core/router/app_router.dart` | Modify | Ruta anidada `:id/editar` |
| `test/features/mascotas/**` | Create | Tests de query, use cases, repo, widgets y páginas |

## Interfaces / Contracts

```dart
const int defaultPropietariosPageSize = 20;
const int minPropietarioSearchLength = 2;

class PropietariosQuery {
  final String search;
  final bool showInactive;
  final int page;
  final int pageSize;
  String get normalizedSearch; // trim().toLowerCase()
  PropietariosQuery copyWith({String? search, bool? showInactive, int? page});
}

class PagedPropietarios {
  final List<Propietario> items;
  final int totalItems, page, pageSize, totalPages;
  bool get hasPreviousPage;
  bool get hasNextPage;
  int get firstItemNumber;
  int get lastItemNumber;
}

PagedPropietarios queryPropietarios({
  required List<Propietario> propietarios,
  required PropietariosQuery query,
});

// Propietario.copyWith
Propietario copyWith({
  String? nombre, String? apellido, String? telefono,
  String? dni, String? email, String? direccion,
  bool clearDni = false, bool clearEmail = false,
  bool clearDireccion = false, bool clearFechaBaja = false,
});

abstract interface class IPropietariosRepository {
  Future<List<Propietario>> getAllIncludingInactive();
  Future<Propietario> update(Propietario propietario);
  Future<bool> reactivate(String id);
}
```

Búsqueda: parcial, case-insensitive sobre `nombre`, `apellido` y `dni`, con mínimo 2 caracteres. Orden por `apellido` y luego `nombre`. `page` se clampa a `[1, totalPages]` (REQ-007).

## Testing Strategy

| Layer | Qué probar | Approach |
|-------|-----------|----------|
| Unit | `queryPropietarios`: búsqueda por nombre/apellido/DNI, min 2, toggle inactivos, orden, paginación y clamp | `test/.../propietarios_query_test.dart`, datos en memoria |
| Unit | `Update/Reactivate/ListPropietariosUseCase` y `PropietarioValidator` | mocktail sobre `IPropietariosRepository` |
| Unit | `copyWith` con flags `clear*` | `propietario_test.dart` |
| Integration | `PropietariosRepositoryImpl` + DAO Hive (update, inactivos, reactivar) | `Hive.init` temporal, espejo de tests de mascotas |
| Widget | `PropietariosPage` (búsqueda debounced, toggle, paginación, onTap), form (prefill/validación) y detalle (acciones) | `ProviderScope` con overrides, `wrapWithMaterialApp` |

Strict TDD: RED antes de GREEN en cada rebanada (dominio → datos → UI).

## Migration / Rollout

No migration required. Baja lógica reversible; sin cambios de esquema ni migración de datos. Rollback por rebanada.

## Open Questions

None.
