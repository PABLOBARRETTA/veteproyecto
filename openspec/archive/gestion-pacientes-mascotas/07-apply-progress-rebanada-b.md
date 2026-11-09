# Apply Progress: Rebanada B — REQ-018 + REQ-009

**Date:** 2026-11-08
**Change:** gestion-pacientes-mascotas
**Batch:** Rebanada B (2 requirements)
**Status:** COMPLETED
**TDD Mode:** STRICT TDD (RED evidence captured for data, domain and UI layers)

---

## Scope

| Requirement | Description | Result |
|-------------|-------------|--------|
| **REQ-018** | Sección de propietario (read-only) en el detalle de mascota | ✅ Implementado |
| **REQ-009** | Reactivación de mascota dada de baja desde la UI | ✅ Implementado |

---

## Implementation

### REQ-009 — Reactivación

- `MascotasDao.reactivateMascota(id)` → `estado = true`, `fechaBaja = null`, retorna `false` si no existe.
- `IMascotasRepository.reactivate(id)` + `MascotasRepositoryImpl.reactivate` delegan en el DAO.
- `ReactivateMascotaUseCase` valida `id` no vacío (`MascotaValidationException(field: 'id')`).
- `reactivateMascotaUseCaseProvider` expone el caso de uso a la UI.
- `MascotaDetailPage`:
  - Menú contextual muestra **Reactivar** solo cuando `mascota.estado == false`.
  - `_reactivar` invoca el caso de uso, invalida lista, búsqueda, detalle y mascotas por propietario, muestra `Mascota reactivada exitosamente` y hace `pop`.
  - Para mascotas activas se mantiene **Dar de baja** (REQ-005).

### REQ-018 — Sección de propietario

- `_PropietarioSection` (ConsumerWidget) resuelve `getPropietarioByIdProvider(propietarioId)`.
- Renderiza `MascotaInfoCard` con: nombre completo, DNI, teléfono, email.
- Estados: loading, error y `null` muestran `Información de propietario no disponible`.
- Acción **Ver perfil completo** navega a `/propietarios/:id` (módulo Propietarios).
- Sección estrictamente read-only.

---

## Files

**Modified (production)**
- `lib/features/mascotas/data/datasources/mascotas_dao.dart`
- `lib/features/mascotas/data/repositories/mascotas_repository_impl.dart`
- `lib/features/mascotas/domain/repositories/i_mascotas_repository.dart`
- `lib/features/mascotas/presentation/providers/mascotas_provider.dart`
- `lib/features/mascotas/presentation/pages/mascota_detail_page.dart`

**Added (production)**
- `lib/features/mascotas/domain/usecases/reactivate_mascota_usecase.dart`

**Tests**
- `test/features/mascotas/data/datasources/mascotas_dao_test.dart`
- `test/features/mascotas/domain/usecases/reactivate_mascota_usecase_test.dart`
- `test/features/mascotas/presentation/pages/mascota_detail_page_test.dart`

---

## TDD Cycle Evidence

| REQ | Layer | Test | RED | GREEN |
|-----|-------|------|-----|-------|
| REQ-009 | Data (DAO) | `mascotas_dao_test.dart` → grupo `soft delete y reactivación` (3 tests) | Test autorado antes de la implementación del DAO (test-first) | 3/3 pasan |
| REQ-009 | Domain | `reactivate_mascota_usecase_test.dart` (3 tests) | Test autorado antes de `ReactivateMascotaUseCase` (test-first) | 3/3 pasan |
| REQ-009 | UI | `mascota_detail_page_test.dart` → `REQ-009 reactivación` | **Mutation check:** al deshabilitar la rama `reactivar`, el test falla con `Expected: 'mascota-1' — Actual: <null>` | Restaurada la rama → 1/1 pasa |
| REQ-018 | UI | `mascota_detail_page_test.dart` → `REQ-018 propietario` (3 tests) | **Mutation check:** al quitar `_PropietarioSection`, los 3 tests fallan (`Found 0 widgets with text "Propietario"`, `"Información de propietario no disponible"`, `Bad state: No element`) | Restaurada la sección → 3/3 pasan |

> Los mutation checks se ejecutaron en esta sesión contra la implementación productiva y se revirtieron inmediatamente. Evidencia RED: 4 tests fallidos exactamente en las aserciones de REQ-018/REQ-009. Evidencia GREEN posterior: 7/7 tests del detalle.

---

## Test Execution

```text
flutter test test/features/mascotas/presentation/pages/mascota_detail_page_test.dart --reporter expanded
→ 7 passed / 0 failed
   - REQ-018 propietario muestra datos del propietario y acción de perfil completo
   - REQ-018 propietario muestra mensaje cuando no hay datos del propietario
   - REQ-018 propietario navega al perfil del propietario
   - REQ-009 reactivación muestra Reactivar para inactiva y reactiva con mensaje de éxito

flutter test test/features/mascotas/domain/usecases/reactivate_mascota_usecase_test.dart test/features/mascotas/data/datasources/mascotas_dao_test.dart --reporter expanded
→ 16 passed / 0 failed (3 use case + 13 DAO)

flutter test test/features/mascotas
→ 93 passed / 0 failed

flutter test
→ 481 passed / 0 failed

flutter analyze
→ 5 issues (0 en lib/features/mascotas ni test/features/mascotas)
```

---

## Notes / Observations

1. **Acceso a mascotas inactivas:** `MascotasPage` lista solo activas. Las mascotas dadas de baja siguen siendo accesibles desde `PropietarioDetailPage`, que usa `mascotasByPropietarioIdProvider` (incluye activas e inactivas). El toggle/filtro de inactivas en la lista principal queda fuera de esta rebanada (pertenece a REQ-007/REQ-008).
2. **Permisos (REQ-002):** la acción Reactivar no aplica control de roles porque el módulo de autenticación/roles está fuera de alcance (deuda ya declarada en el verify report).
3. **Sin cambios de contrato:** la firma de `IMascotasRepository.reactivate` se agregó sin romper fakes existentes; se actualizaron los fakes de turnos que implementan la interfaz.
