# Tasks: Gestión de Pacientes (Mascotas) — Reconciliado

**Change:** gestion-pacientes-mascotas
**Project:** veteproyecto (Flutter Web)
**Fecha original:** 2026-06-08
**Última reconciliación:** 2026-11-08 (Rebanadas A/B/C cerradas)
**Estado:** ALCANCE FUNCIONAL COMPLETO — A, B y C implementadas y verificadas; quedan sólo tareas de polish/infra (NFR, responsive, a11y, E2E)

---

## Reconciliación de alcance (IMPORTANTE)

El plan original asumía **Drift + IndexedDB** para persistencia y **Reactive Forms** para formularios. La implementación real NO usa ninguna de las dos cosas:

| Área | Plan original | Implementación real |
|------|---------------|---------------------|
| Persistencia | Drift ORM + IndexedDB | **Hive** (`hive` / `hive_flutter`) con `Box<Map>` |
| Modelos de datos | Tablas Drift + `.g.dart` | **Colecciones Hive** con `toMap()` / `fromMap()` manual |
| Formularios | `reactive_forms` / `FormGroup` | **Form nativo de Flutter** (`Form`, `TextFormField`, `GlobalKey<FormState>`) |
| Errores de dominio | `Either<Failure, T>` (dartz) | **Excepciones de dominio** (`MascotaValidationException`) |
| Base de datos | `AppDatabase` / `schemaVersion` | `openHiveDatabase()` en `lib/core/database/isar_database.dart` (nombre legado) |

**Decisión:** NO se migra a Drift ni a Reactive Forms. Este documento se reconcilia con Hive y Form nativo.

---

## Estado de Rebanadas de Corrección (2026-11-08)

| Rebanada | Alcance | Estado | Evidencia |
|----------|---------|--------|-----------|
| **A** | REQ-016 (propietario existe/activo), enums a `domain`, invalidación post-baja, feedback de éxito | ✅ **CERRADA** | `08-verify-report.md` § Rebanada A; tests de create/update con propietario inexistente e inactivo |
| **B** | REQ-018 (sección de propietario en detalle), REQ-009 (reactivación de mascota desde UI) | ✅ **CERRADA** | `07-apply-progress-rebanada-b.md`; 3 DAO + 3 use case + 4 widget tests |
| **C** | REQ-007 (paginación), REQ-008 (filtro por propietario + toggle inactivas), REQ-010/011/012 (búsqueda nombre/ID/propietario con debounce) | ✅ **CERRADA** | `07-apply-progress-rebanada-c.md`; `mascotas_query_test.dart` 16, `list_mascotas_usecase_test.dart` 4, `mascotas_page_test.dart` 8 |

**Resultado consolidado:** `flutter test test/features/mascotas` → **125/125 passed**; `flutter test` → **513/513 passed**; `flutter analyze` → **5 issues preexistentes (0 en `lib/features/mascotas` ni `test/features/mascotas`)**.

### Archivos reales relevantes

```
lib/core/database/isar_database.dart        # openHiveDatabase(): abre cajas mascotas/propietarios/...
lib/core/database/database_connection.dart  # legado Drift, comentado
lib/core/database/app_database.dart         # stub legado
lib/features/mascotas/domain/entities/enums.dart        # Especie y Sexo (movidos en Rebanada A)
lib/features/mascotas/data/models/mascotas_table.dart       # MascotaCollection (Hive map)
lib/features/mascotas/data/models/propietarios_table.dart   # PropietarioCollection (Hive map)
lib/features/mascotas/data/datasources/mascotas_dao.dart
lib/features/mascotas/data/datasources/propietarios_dao.dart
lib/features/mascotas/data/repositories/mascotas_repository_impl.dart
lib/features/mascotas/data/repositories/propietarios_repository_impl.dart
lib/features/mascotas/domain/entities/mascota.dart
lib/features/mascotas/domain/entities/propietario.dart
lib/features/mascotas/domain/exceptions/mascota_exceptions.dart
lib/features/mascotas/domain/usecases/*.dart
lib/features/mascotas/presentation/pages/*.dart
lib/features/mascotas/presentation/providers/*.dart
```

---

## Task Summary (estado real)

| Phase | Tasks | Estado |
|-------|-------|--------|
| 1. Foundation | 5 | Completada (con piezas legadas de Drift) |
| 2. Data Layer (Hive) | 5 | Completada |
| 3. Domain Layer | 6 | Completada (gaps de entidad y validaciones cerrados) |
| 4. Repository | 3 | Completada (mappers inline; Propietarios real, no mock) |
| 5. Presentation (Form nativo) | 12 | Completada en funcionalidad (CRUD, edición, paginación, filtros y búsqueda); restan polish (responsive, card dedicado, skeletons, helpers) |
| 6. Integration & Testing | 4 | Completada en tests unit/widget; pendiente E2E (`TASK-035`) |
| 7. Polish | 3 | Pendiente (responsive fino, a11y, documentación) |

---

## Phase 1: Foundation

### TASK-001: Estructura Clean Architecture
- [x] `lib/features/mascotas/{data,domain,presentation}`
- [x] `data/{models,datasources,repositories}`
- [x] `domain/{entities,repositories,usecases}`
- [x] `presentation/{pages,providers,widgets}`
- [x] `lib/core/{ui,utils,errors}`

### TASK-002: Dependencias
- [x] `hive`, `hive_flutter`
- [x] `flutter_riverpod`
- [x] `go_router`
- [x] `uuid`, `intl`, `dartz`
- [x] `image_picker`, `image`, `file_picker`
- [x] `mocktail`, `flutter_test`
- [ ] `drift` / `drift_dev`: NO usados (retirados)
- [ ] `reactive_forms`: presente en `pubspec.yaml` pero NO usado por el formulario de Mascota

### TASK-003: Configuración de code generation
- [x] `build.yaml` existe
- [x] `hive_generator` para colecciones de Turnos (adapters generados)
- [ ] Configuración `drift_dev` en `build.yaml`: legado, no aplica a Mascotas
- [x] Mascota/Propietario usan `toMap`/`fromMap` manuales (sin codegen)

### TASK-004: Utilidades core
- [x] `lib/core/ui/responsive_breakpoints.dart`
- [x] `lib/core/ui/app_theme.dart`
- [x] `lib/core/utils/date_formatters.dart`
- [ ] `number_formatters.dart`: no existe como archivo separado (formateo de peso inline en UI)

### TASK-005: Conexión de base de datos
- [x] `openHiveDatabase()` inicializa Hive y abre cajas
- [x] Cajas: `mascotas`, `propietarios`, `consultas`, `veterinarios`, `turnos`, `lista_espera`
- [x] `main.dart` llama `await openHiveDatabase()`
- [ ] Conexión Drift/IndexedDB: descartada (archivo comentado por compatibilidad histórica)

---

## Phase 2: Data Layer (Hive)

### TASK-006: Colecciones de datos
- [x] `MascotaCollection` con: id, nombre, especie, raza, sexo, fechaNacimiento, peso, foto, propietarioId, estado, fechaAlta, fechaBaja
- [x] `PropietarioCollection` con: id, nombre, apellido, dni, telefono, email, direccion, estado, fechaAlta, fechaBaja
- [x] `Especie` (perro, gato, ave, reptil, roedor, otro)
- [x] `Sexo` (macho, hembra)
- [x] Serialización `toMap` / `fromMap` con compatibilidad hacia atrás
- [x] IDs UUID y `fechaAlta` por defecto en constructores

### TASK-007: Inicialización de Hive
- [x] `openHiveDatabase()` en `lib/core/database/isar_database.dart`
- [x] Registro de adapters de Turnos
- [x] Logs en modo desarrollo
- [x] Sin migraciones de schema (Hive map-based)

### TASK-008: MascotasDao
- [x] `insertMascota`
- [x] `getMascotaById`
- [x] `getAllActiveMascotas` (ordenadas por nombre)
- [x] `getAllMascotas` (activas + inactivas, ordenadas por nombre — Rebanada C)
- [x] `getAllActivas` (alias para StorageMonitor)
- [x] `getMascotasByPropietario` (solo activas)
- [x] `getMascotasByPropietarioId` (activas + inactivas)
- [x] `softDeleteMascota` (estado=false + fechaBaja)
- [x] `countActiveMascotas`
- [ ] `searchByNombre` en DAO: la búsqueda se resuelve en el repository (filtro en memoria)
- [ ] `watch*` (streams): no aplica al patrón actual con Hive + FutureProvider

### TASK-009: PropietariosDao
- [x] `insertPropietario`
- [x] `getPropietarioById`
- [x] `getAllActivePropietarios`
- [x] `softDeletePropietario`
- [x] `countActivePropietarios`
- [x] No es mock: el módulo de Propietarios está implementado (páginas y repository reales)

### TASK-010: Code generation
- [x] No se requiere para Mascota/Propietario (mapas manuales)
- [x] `hive_generator` cubre los adapters de Turnos
- [x] La configuración `drift_dev` de `build.yaml` es legado y no participa del flujo de Mascotas

---

## Phase 3: Domain Layer

### TASK-011: Entidad Mascota
- [x] Inmutable (`@immutable`)
- [x] Campos completos del dominio
- [x] Constructor con named parameters
- [x] `age` (años cumplidos)
- [x] `ageDescription` ("6 años 3 meses")
- [x] `isActive`
- [x] `copyWith()` (id, propietarioId y fechaAlta inmutables)
- [x] `toString`, `==`, `hashCode`
- [x] `Mascota.empty()`
- [x] Tests: `test/features/mascotas/domain/entities/mascota_test.dart`

### TASK-012: Entidad Propietario
- [x] Entidad inmutable de dominio
- [x] Campos: id, nombre, apellido, dni, telefono, email, direccion, estado, fechaAlta, fechaBaja
- [x] `copyWith()`
- [x] Tests: `test/features/mascotas/domain/entities/propietario_test.dart`

### TASK-013: Interface de repositorio
- [x] `IMascotasRepository` con getAll, getAllIncludingInactive, getById, getByPropietario, getByPropietarioId, searchByNombre, filterByEspecie, create, update, delete, count
- [x] `IPropietariosRepository`
- [ ] `Either<Failure, T>`: no adoptado; se usan excepciones de dominio

### TASK-014: CreateMascotaUseCase
- [x] Valida nombre requerido y máximo 50
- [x] Valida propietarioId requerido
- [x] Valida peso > 0, <= 999.99 y máximo 2 decimales
- [x] Valida fechaNacimiento no futura
- [x] Lanza `MascotaValidationException`
- [x] Tests: `create_mascota_usecase_test.dart`

### TASK-015: UpdateMascotaUseCase
- [x] Archivo `update_mascota_usecase.dart`
- [x] Valida id requerido
- [x] Valida existencia de la mascota
- [x] Impide cambiar `propietarioId`
- [x] Impide cambiar `fechaAlta`
- [x] Reutiliza validaciones de Create
- [x] Tests: `update_mascota_usecase_test.dart`

### TASK-016: Otros use cases
- [x] `GetMascotasUseCase`
- [x] `GetMascotaByIdUseCase` (valida id no vacío)
- [x] `ListMascotasUseCase` (REQ-007/008/010-012: paginación, filtro, búsqueda)
- [x] `queryMascotas` / `MascotasQuery` / `PagedMascotas` (lógica pura de filtrado y paginación)
- [x] `DeleteMascotaUseCase` (valida id no vacío)
- [x] `SearchMascotasUseCase` (normaliza query)
- [ ] `GetMascotaWithPropietarioUseCase`: no existe; el detalle resuelve propietario por provider separado
- [ ] `WatchMascotasByPropietarioUseCase`: no aplica al patrón actual (sin streams)

---

## Phase 4: Repository

### TASK-017: Mappers
- [x] Mapeo `MascotaCollection <-> Mascota` inline en `MascotasRepositoryImpl`
- [x] Mapeo `PropietarioCollection <-> Propietario` inline en `PropietariosRepositoryImpl`
- [ ] Archivo dedicado `mascota_mapper.dart`: no existe (no es necesario con el patrón actual)

### TASK-018: MascotasRepositoryImpl
- [x] Implementa `IMascotasRepository`
- [x] Usa `MascotasDao`
- [x] create / update / delete / getById / getAll / search / filter / count
- [x] `searchByNombre` y `filterByEspecie` filtran en memoria sobre activas
- [ ] Manejo `Either<Failure, T>`: no adoptado

### TASK-019: Repository de Propietarios
- [x] `PropietariosRepositoryImpl` real (no mock)
- [x] create / delete / getById / getAll / search / count
- [x] `MockPropietarioRepositoryImpl`: no fue necesario

---

## Phase 5: Presentation (Form nativo)

### TASK-020: Providers Riverpod
- [x] `mascotasDaoProvider`, `mascotasRepositoryProvider`
- [x] `getMascotasUseCaseProvider`, `createMascotaUseCaseProvider`, `updateMascotaUseCaseProvider`, `deleteMascotaUseCaseProvider`, `searchMascotasUseCaseProvider`
- [x] `mascotasListProvider`, `mascotasSearchProvider`, `mascotaByIdProvider`, `mascotasByPropietarioIdProvider`
- [x] `listMascotasUseCaseProvider` y `mascotasPagedProvider` (autoDispose family por `MascotasQuery`)
- [x] `propietarios*` providers
- [ ] Code generation `@riverpod`: no usada (providers manuales)

### TASK-021: GoRouter
- [x] `/mascotas`
- [x] `/mascotas/nueva`
- [x] `/mascotas/:id`
- [x] `/propietarios`, `/propietarios/nuevo`
- [x] `/consultas/nueva`
- [x] `HomeShell` con navegación inferior
- [x] `/mascotas/:id/editar`: implementado (GoRoute anidado + `MascotaFormPage(mascotaId:)`)
- [ ] `/login` y redirect de auth: fuera de alcance actual

### TASK-022: Lista de Mascotas
- [x] Búsqueda por nombre (con debounce de 300 ms y mínimo 2 caracteres)
- [x] Búsqueda por ID y por nombre de propietario
- [x] Empty state "No hay mascotas registradas"
- [x] ListView con tile por mascota
- [x] FAB "Nueva Mascota"
- [x] Filtro por propietario
- [x] Toggle "Incluir inactivas"
- [x] Navegación automática al detalle cuando la búsqueda coincide con un ID exacto
- [ ] Layout responsive DataTable/GridView

### TASK-023: Card/Tile de mascota
- [x] Tile con nombre, especie, sexo, raza
- [x] Navegación a detalle
- [ ] Widget `MascotaCard` dedicado con foto/estado/acciones

### TASK-024: Paginación y baja desde lista
- [x] Paginación (20 por página, con conteo y navegación)
- [ ] Infinite scroll
- [x] Baja lógica desde detalle (con confirmación)
- [ ] Dialog de confirmación reutilizable

### TASK-025: Detalle de Mascota
- [x] Header con avatar, nombre, especie y estado
- [x] Datos generales (raza, sexo, fecha nacimiento + edad, peso)
- [x] Datos de registro (alta/baja)
- [x] Acción "Dar de baja" con confirmación
- [x] Tab Historia Clínica
- [x] Sección de propietario embebida (`_PropietarioSection`, REQ-018)
- [x] Acción "Editar" en el menú del detalle (navega a `/mascotas/:id/editar`)

### TASK-026: Formulario — setup nativo
- [x] `Form` + `GlobalKey<FormState>`
- [x] `TextEditingController` para nombre, raza, peso
- [x] Estado local para especie, sexo, propietario, fecha y foto
- [x] Validación en submit
- [x] Manejo de `MascotaValidationException` con SnackBar
- [x] Reset de estado `_guardando` en éxito y error

### TASK-027: Formulario — campos básicos
- [x] Nombre (required, max 50)
- [x] Especie (dropdown)
- [x] Raza (opcional, max 50)
- [x] Sexo (dropdown)
- [x] Fecha de nacimiento (date picker, no futura)
- [x] Peso (numérico, > 0, <= 999.99)
- [x] Foto (base64 con `VeteImagePicker`)

### TASK-028: Formulario — propietario
- [x] Dropdown nativo de propietarios
- [x] Carga vía `propietariosListProvider`
- [x] Validación de selección obligatoria
- [ ] Autocomplete/búsqueda por nombre o DNI
- [x] Dropdown disabled en modo edición (`onChanged: _isEdit ? null : ...`)

### TASK-029: Formulario — submit
- [x] Alta de mascota
- [x] Navegación de vuelta al listado
- [x] Invalidación de `mascotasListProvider`
- [x] Manejo de error de validación y error inesperado
- [x] Modo edición (prefill desde `mascotaByIdProvider` + `UpdateMascotaUseCase`)
- [ ] Botón "Cancelar" explícito

### TASK-030: Error UI
- [x] SnackBars inline en form y detalle
- [ ] Helpers compartidos `showSuccessSnackBar` / `showErrorSnackBar`
- [ ] `ErrorDialog` / `ErrorMessage` reutilizables

### TASK-031: Loading states
- [x] `CircularProgressIndicator` en list/detail/form
- [ ] Skeletons con shimmer
- [ ] Tiempo mínimo de carga

---

## Phase 6: Integration & Testing

### TASK-032: DI en main.dart
- [x] `WidgetsFlutterBinding.ensureInitialized()`
- [x] `await openHiveDatabase()`
- [x] `ProviderScope`
- [x] `MaterialApp.router` con `appRouter`
- [x] Theme aplicado
- [ ] Seed de propietarios mock: no aplica (módulo real)

### TASK-033: Unit tests de use cases
- [x] `CreateMascotaUseCase` (happy path + validaciones)
- [x] `UpdateMascotaUseCase` (happy path + inmutabilidad + validaciones)
- [x] `DeleteMascotaUseCase`
- [x] `GetMascotaByIdUseCase`
- [x] `SearchMascotasUseCase`
- [x] `ListMascotasUseCase` y `queryMascotas` (paginación, filtro, búsqueda, ID exacto)
- [x] Entidad `Mascota` (age, ageDescription, isActive, empty, equality, toString)

### TASK-034: Widget tests
- [x] `MascotaDetailPage`
- [x] `MascotaDetailHeader`
- [x] `MascotaInfoCard`
- [x] `PropietarioDetailPage`
- [x] `MascotasPage` (paginación, filtros, debounce, ID exacto, estados vacíos)
- [x] `MascotaFormPage` (alta + edición)
- [ ] `MascotaCard` / `MascotaTile` dedicado (el tile vive inline en `MascotasPage`)
- [ ] Delete confirmation dialog como widget reutilizable (cubierto por test de detalle)

### TASK-035: Integration tests
- [ ] Flujo alta → lista
- [ ] Flujo edición
- [ ] Flujo baja lógica

---

## Phase 7: Polish

### TASK-036: Responsive
- [x] `ResponsiveBreakpoints` disponible
- [ ] Lista responsive DataTable/GridView/ListView
- [ ] Formulario en 2 columnas en desktop
- [ ] Verificación en mobile/tablet/desktop

### TASK-037: Accesibilidad
- [ ] Semantics labels
- [ ] Contraste WCAG AA
- [ ] Navegación por teclado
- [ ] Screen reader

### TASK-038: Documentación
- [ ] `lib/features/mascotas/README.md`
- [ ] Dartdoc de APIs públicas
- [ ] Diagramas de flujo

---

## Gaps reales cerrados en esta reconciliación

1. **Entidad `Mascota`**
   - `@immutable`
   - `age`, `ageDescription`, `isActive`
   - `Mascota.empty()`
   - `==`, `hashCode`, `toString`
   - `copyWith` documentado con campos inmutables

2. **Validaciones en Use Cases**
   - `MascotaValidationException` (`lib/features/mascotas/domain/exceptions/mascota_exceptions.dart`)
   - `MascotaValidator` compartido (`lib/features/mascotas/domain/usecases/mascota_validator.dart`)
   - `CreateMascotaUseCase`: nombre, propietario, peso y fecha
   - `UpdateMascotaUseCase`: id, existencia, propietario inmutable, fechaAlta inmutable
   - `DeleteMascotaUseCase` y `GetMascotaByIdUseCase`: id no vacío
   - `SearchMascotasUseCase`: normalización de query
   - `updateMascotaUseCaseProvider` agregado

3. **Formulario nativo**
   - Validadores de nombre/raza (máx 50) y peso (> 0, <= 999.99)
   - Captura de `MascotaValidationException`
   - Reset de `_guardando` en `finally`

4. **Tests**
   - Nuevos tests de entidad y de los cinco use cases
   - Suite de Mascotas: **125 tests, todos pasando** (incluye Rebanadas A/B/C)

---

## Pendientes reales (no bloqueantes para el alcance funcional)

- Infinite scroll (la paginación por páginas ya está implementada)
- `MascotaCard` / `MascotaTile` dedicado y widget test aislado
- Skeletons de carga y helpers de error compartidos (`showSuccessSnackBar` / `showErrorSnackBar`)
- Integration tests E2E (`TASK-035`)
- Responsive avanzado (DataTable/GridView en desktop, form a 2 columnas)
- Accesibilidad (semantics, contraste, teclado, screen reader)
- Documentación del módulo (`README.md`, Dartdoc)
- NFR de performance y compatibilidad de browsers (medición manual)

---

## Cómo ejecutar la suite

```bash
flutter test test/features/mascotas
flutter test
flutter analyze
```

**Resultado de la reconciliación (2026-11-07):**
- `flutter test test/features/mascotas` → **69/69 tests passed**
- `flutter test` (suite completa) → **457/457 tests passed**
- `flutter analyze lib/features/mascotas test/features/mascotas` → **No issues found**

**Resultado tras Rebanada C (2026-11-08):**
- `flutter test test/features/mascotas` → **125/125 tests passed**
- `flutter test` (suite completa) → **513/513 tests passed**
- `flutter analyze` → **5 issues preexistentes, 0 en `lib/features/mascotas` ni `test/features/mascotas`**
