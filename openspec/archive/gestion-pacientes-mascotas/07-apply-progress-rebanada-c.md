# Apply Progress: Rebanada C — REQ-007 + REQ-008 + REQ-010/011/012

**Date:** 2026-11-08
**Change:** gestion-pacientes-mascotas
**Batch:** Rebanada C (3 requirements)
**Status:** COMPLETED
**TDD Mode:** STRICT TDD (RED evidence captured at domain, data and UI layers)

---

## Scope

| Requirement | Description | Result |
|-------------|-------------|--------|
| **REQ-007** | Paginación del listado de mascotas | ✅ Implementado |
| **REQ-008** | Filtro por propietario y toggle de inactivas | ✅ Implementado |
| **REQ-010/011/012** | Búsqueda por nombre, ID y propietario con debounce | ✅ Implementado |

---

## Implementation

### REQ-007 — Paginación

- `queryMascotas(...)` (lógica pura) ordena por `nombre.toLowerCase()` y pagina con `pageSize` configurable (`defaultMascotasPageSize = 20`).
- `MascotasQuery` (search, propietarioId, showInactive, page, pageSize) con `copyWith`, `==` y `hashCode`.
- `PagedMascotas` expone `items`, `totalItems`, `page`, `pageSize`, `totalPages`, `exactIdMatch`, `isEmpty`, `hasPreviousPage`, `hasNextPage`, `firstItemNumber`, `lastItemNumber`.
- La página se clampea al rango válido; `totalPages = 0` cuando no hay resultados.
- UI: barra de paginación con primera/anterior/siguiente/última y texto `Página X de Y`.
- Conteo: `Mostrando 1-20 de 25` en multi-página y `Mostrando N de N` en página única.

### REQ-008 — Filtro por propietario + inactivas

- `MascotasDao.getAllMascotas()` devuelve activas + inactivas ordenadas por nombre.
- `IMascotasRepository.getAllIncludingInactive()` implementado en `MascotasRepositoryImpl`.
- `ListMascotasUseCase` decide `getAllIncludingInactive()` vs `getAll()` según `showInactive`.
- UI: `DropdownButton<String?>` con "Todos los propietarios" + propietarios reales; `FilterChip` "Incluir inactivas"; botón "Quitar filtro".
- Conteo con filtro activo: `Mostrando N mascotas de Nombre Apellido`.
- Tile muestra chip "Inactiva" para mascotas dadas de baja.

### REQ-010/011/012 — Búsqueda con debounce

- `_onSearchChanged` espera 300 ms; si el texto tiene < 2 caracteres, la búsqueda aplicada queda vacía.
- `queryMascotas` busca por:
  - nombre de mascota (contiene, case-insensitive),
  - ID exacto o prefijo,
  - nombre/apellido de propietario (contiene).
- Si la búsqueda coincide con un ID completo, la UI navega automáticamente a `/mascotas/:id`, con guarda `_lastExactIdNavigated` para evitar loops.
- Mensajes vacíos diferenciados: sin datos, sin resultados por nombre, sin resultados por propietario.

---

## Files

**Added (production)**
- `lib/features/mascotas/domain/usecases/mascotas_query.dart`
- `lib/features/mascotas/domain/usecases/list_mascotas_usecase.dart`

**Modified (production)**
- `lib/features/mascotas/data/datasources/mascotas_dao.dart`
- `lib/features/mascotas/domain/repositories/i_mascotas_repository.dart`
- `lib/features/mascotas/data/repositories/mascotas_repository_impl.dart`
- `lib/features/mascotas/presentation/providers/mascotas_provider.dart`
- `lib/features/mascotas/presentation/pages/mascotas_page.dart` (reescritura)
- `lib/features/mascotas/presentation/pages/mascota_detail_page.dart`
- `lib/features/mascotas/presentation/pages/mascota_form_page.dart`

**Tests**
- `test/features/mascotas/domain/usecases/mascotas_query_test.dart` (nuevo, 16)
- `test/features/mascotas/domain/usecases/list_mascotas_usecase_test.dart` (nuevo, 4)
- `test/features/mascotas/data/datasources/mascotas_dao_test.dart` (+2)
- `test/features/mascotas/data/repositories/mascotas_repository_impl_test.dart` (nuevo, 2)
- `test/features/mascotas/presentation/pages/mascotas_page_test.dart` (nuevo, 8)
- `test/features/turnos/presentation/pages/turno_form_page_test.dart` (fake actualizado)
- `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` (fake actualizado)

---

## TDD Cycle Evidence

| REQ | Layer | Test | RED | GREEN |
|-----|-------|------|-----|-------|
| REQ-007/010-012 | Domain (lógica pura) | `mascotas_query_test.dart` (16 tests) | Falla de compilación: `queryMascotas`/`MascotasQuery` inexistentes (test-first) | 16/16 pasan |
| REQ-008 | Data (DAO + repo) | `mascotas_dao_test.dart` (+2) y `mascotas_repository_impl_test.dart` (2) | `getAllMascotas`/`getAllIncludingInactive` inexistentes (test-first) | 17/17 pasan |
| REQ-007/008/010-012 | Domain (use case) | `list_mascotas_usecase_test.dart` (4 tests) | `ListMascotasUseCase` inexistente (test-first) | 4/4 pasan |
| REQ-007/008/010-012 | UI | `mascotas_page_test.dart` (8 tests) | **RED real:** 8/8 fallan contra la página antigua (faltan keys `mascotas-search-field`, `toggle-inactivas`, `filtro-propietario`, `pagina-siguiente` y textos de conteo) | 8/8 pasan |

> Durante el ciclo UI, el test de limpieza de filtro falló (`Expected: null — Actual: 'p1'`) porque `mascotasPagedProvider` era `FutureProvider.family` y cacheaba la query inicial. Se cambió a `FutureProvider.autoDispose.family`, lo que además evita acumular combinaciones de filtros en memoria. GREEN posterior: 8/8.

---

## Test Execution

```text
flutter test test/features/mascotas/presentation/pages/mascotas_page_test.dart --reporter compact
→ RED inicial: 0 passed / 8 failed
→ GREEN final: 8 passed / 0 failed

flutter test test/features/mascotas --reporter compact
→ 125 passed / 0 failed

flutter test --reporter compact
→ 513 passed / 0 failed

flutter analyze
→ 5 issues preexistentes (isar_database avoid_print, pubspec hive dev dependency,
  path_provider_platform_interface en test, 2 unused local variables en vete_image_picker_test)
→ 0 issues en lib/features/mascotas ni test/features/mascotas
```

---

## Notes / Observations

1. **Compatibilidad:** se conservaron `mascotasListProvider` y `mascotasSearchProvider` porque `mascota_detail_page_test.dart` (harness `_ListProbe`) y `turno_form_page_test.dart` dependen de ellos.
2. **Invalidación:** `mascota_detail_page.dart` y `mascota_form_page.dart` ahora invalidan también `mascotasPagedProvider` tras baja, reactivación, alta y edición.
3. **autoDispose:** usar `autoDispose.family` evita que cada combinación de búsqueda/filtro/página quede cacheada indefinidamente.
4. **Fakes de turnos:** al agregar `getAllIncludingInactive()` a `IMascotasRepository`, se actualizaron los dos fakes que `implements` la interfaz. Los mocks de mocktail no requirieron cambios.
