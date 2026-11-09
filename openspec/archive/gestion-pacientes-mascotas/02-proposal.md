# Proposal: Gestión de Pacientes (Mascotas)

**Change:** gestion-pacientes-mascotas  
**Author:** sdd-propose agent  
**Date:** 2026-06-07  
**Status:** PENDING APPROVAL  
**Previous Phase:** Exploration completed

---

## Executive Summary

Este cambio implementa el módulo fundacional de Gestión de Pacientes (Mascotas) para el sistema veterinario VeteProyecto, estableciendo la arquitectura base que será replicada en módulos futuros. El módulo permitirá registrar, modificar, dar de baja (soft delete) y buscar mascotas, con persistencia offline usando SQLite y una arquitectura limpia que aísla la lógica de negocio médica del framework Flutter.

La propuesta consolida las decisiones técnicas exploradas previamente: Clean Architecture de 3 capas, Riverpod 2.x para gestión de estado, y Drift como ORM type-safe sobre SQLite. Estas elecciones priorizan **robustez y mantenibilidad** sobre simplicidad inicial, reconociendo que un sistema médico veterinario requiere validaciones estrictas, trazabilidad de datos, y escalabilidad para futuros módulos (Historia Clínica, Turnos, Vacunación).

El módulo establecerá patrones reutilizables de CRUD, validación de formularios, y manejo de relaciones (mascota ↔ propietario) que serán la base arquitectónica del sistema completo.

---

## Architectural Decisions

### 1. Architecture Pattern: Clean Architecture (Simplified, 3 Layers)

**Decision:** Implementar Clean Architecture con 3 capas claramente separadas:
- **Domain Layer (Core):** Entidades de negocio, casos de uso, interfaces de repositorios
- **Data Layer:** Implementaciones de repositorios, modelos de base de datos (Drift), data sources
- **Presentation Layer:** UI (páginas, widgets), providers de Riverpod, view models

**Justificación:**
- **Aislamiento de lógica médica:** Las reglas de negocio veterinario (validaciones de peso, edad, relaciones mascota-propietario, estados de salud) quedan en el dominio, independientes del framework Flutter
- **Testabilidad:** Los casos de uso son funciones puras testables sin dependencias de UI o BD
- **Escalabilidad:** Otros módulos (Historia Clínica, Vacunación, Turnos) seguirán el mismo patrón, facilitando onboarding de nuevos desarrolladores
- **Cambio de tecnología sin romper todo:** Si en el futuro se cambia de Riverpod a Bloc, o de SQLite a Hive, solo se reescribe una capa

**Tradeoffs:**
- ✅ **Ganamos:** Separación clara de responsabilidades, código más mantenible a largo plazo, tests más simples
- ❌ **Perdemos:** Más archivos iniciales (boilerplate), curva de aprendizaje para desarrolladores júnior, overhead para CRUDs ultra-simples
- **Decisión:** Aceptamos el costo inicial porque un sistema médico **no puede tomar atajos en robustez**. La deuda técnica en sistemas de salud es peligrosa.

**Simplificaciones respecto a Clean Architecture ortodoxo:**
- No usaremos una capa de "entities" separada de "models" cuando sean idénticos
- No crearemos interfaces para data sources (solo para repositories)
- No implementaremos patrones complejos como "failure objects" por ahora (usaremos exceptions estándar)

---

### 2. State Management: Riverpod 2.x

**Decision:** Usar Riverpod 2.x con code generation (`riverpod_generator`) para gestión de estado global y local.

**Justificación:**
- **Type-safety en tiempo de compilación:** Los providers generados con `@riverpod` detectan errores de tipos antes de ejecutar
- **Dependency Injection nativo:** Los casos de uso y repositorios se inyectan automáticamente a través de providers, facilitando testing y modularización
- **Testabilidad superior:** Los providers son fáciles de mockear con `ProviderContainer` y `overrides`
- **Escalabilidad:** Family providers permiten parametrizar (ej: `mascotasByPropietarioProvider(propietarioId)`)
- **Debugging mejorado:** Devtools de Riverpod permiten inspeccionar estado en tiempo real

**Tradeoffs:**
- ✅ **Ganamos:** Menos bugs de estado, código más declarativo, DI gratis, excelente integración con Clean Architecture
- ❌ **Perdemos:** Curva de aprendizaje (conceptos de ref, watch, read), dependencia de code generation (`build_runner`), más setup inicial
- **Decisión:** Riverpod es **la opción más robusta** para sistemas médicos donde errores de estado pueden tener consecuencias serias. La inversión en aprendizaje se paga con mantenibilidad.

**Alternativas descartadas:**
- **Provider (original):** Menos type-safe, sin DI automático
- **Bloc:** Más verboso, setup más complejo para CRUDs simples
- **GetX:** Malas prácticas (service locator), difícil de testear

**Estrategia de providers:**
```dart
// Repository providers (singleton)
@riverpod
MascotaRepository mascotaRepository(MascotaRepositoryRef ref) { ... }

// Use case providers (auto-dispose)
@riverpod
CreateMascota createMascota(CreateMascotaRef ref) { ... }

// State providers (auto-dispose con family)
@riverpod
Future<List<Mascota>> mascotasByPropietario(
  MascotasByPropietarioRef ref, 
  String propietarioId
) async { ... }

// Form state providers (auto-dispose)
@riverpod
class MascotaFormController extends _$MascotaFormController {
  // Maneja estado del formulario con reactive_forms
}
```

---

### 3. Data Persistence: SQLite + Drift

**Decision:** Usar SQLite como base de datos local con Drift como ORM type-safe.

**Justificación:**
- **Modelo relacional necesario:** Las relaciones entre Mascota ↔ Propietario ↔ Citas ↔ Historia Clínica son inherentemente relacionales. SQLite es el estándar de facto.
- **Type-safety en queries:** Drift genera código Dart type-safe para todas las queries, eliminando errores de SQL en runtime
- **Migraciones robustas:** Drift tiene un sistema de migraciones versionado que previene pérdida de datos en actualizaciones
- **Offline-first por defecto:** SQLite es local, no requiere conexión a internet (crítico para clínicas veterinarias en zonas rurales)
- **Performance:** Drift compila queries a SQL optimizado, con soporte para índices, transacciones y queries complejas

**Tradeoffs:**
- ✅ **Ganamos:** Integridad referencial (FK constraints), queries type-safe, migraciones automáticas, excelente performance
- ❌ **Perdemos:** Setup inicial más complejo (code generation), curva de aprendizaje de Drift DSL, más archivos generados
- **Decisión:** La integridad de datos médicos **no es negociable**. Drift previene bugs de base de datos que con sqflite serían runtime errors.

**Alternativas descartadas:**
- **sqflite (raw):** Propenso a errores de SQL manual, sin type-safety
- **Hive:** No soporta relaciones complejas, sin integridad referencial
- **Isar:** Más nuevo, menos maduro, problemas de compatibilidad reportados

**Esquema de base de datos:**
```dart
@DataClassName('MascotaData')
class Mascotas extends Table {
  TextColumn get id => text()(); // UUID primary key
  TextColumn get nombre => text().withLength(min: 1, max: 100)();
  TextColumn get especie => text()(); // Enum: perro, gato, ave, reptil, otro
  TextColumn get raza => text().nullable().withLength(max: 100)();
  TextColumn get sexo => text()(); // Enum: macho, hembra
  DateTimeColumn get fechaNacimiento => dateTime().nullable()();
  RealColumn get peso => real().nullable().check(peso.isBiggerThanValue(0))();
  TextColumn get fotoPath => text().nullable()();
  BoolColumn get estado => boolean().withDefault(const Constant(true))();
  
  // Foreign key to Propietarios table
  TextColumn get propietarioId => text().references(Propietarios, #id)();
  
  // Audit fields
  DateTimeColumn get fechaAlta => dateTime()();
  DateTimeColumn get fechaBaja => dateTime().nullable()();
  
  @override
  Set<Column> get primaryKey => {id};
  
  @override
  List<Set<Column>> get uniqueKeys => [
    {nombre, propietarioId}, // Un propietario no puede tener dos mascotas con el mismo nombre
  ];
}

// Índices para búsquedas frecuentes
@TableIndex(name: 'mascotas_propietario_idx', columns: {#propietarioId})
@TableIndex(name: 'mascotas_nombre_idx', columns: {#nombre})
@TableIndex(name: 'mascotas_estado_idx', columns: {#estado})
class MascotasIndex extends Table {
  // Drift auto-genera estos índices
}
```

---

### 4. Form Validation: Reactive Forms

**Decision:** Usar `reactive_forms` para manejo de formularios complejos de creación/edición de mascotas.

**Justificación:**
- **Validaciones declarativas:** Las reglas de validación se definen en el modelo del formulario, no esparcidas en la UI
- **Testabilidad:** Los formularios reactivos son testables sin widgets (`FormGroup` es una clase Dart pura)
- **Validaciones cross-field:** Reactive Forms facilita validaciones que dependen de múltiples campos (ej: "si especie == 'perro', raza es obligatoria")
- **UX mejorada:** Validación en tiempo real con mensajes de error claros, sin necesidad de builders complejos
- **Escalabilidad:** Cuando agreguemos formularios médicos complejos (Historia Clínica con 20+ campos), Reactive Forms escala mejor que Flutter Form

**Tradeoffs:**
- ✅ **Ganamos:** Código de validación centralizado, tests más simples, mejor UX, preparados para formularios médicos complejos
- ❌ **Perdemos:** Dependencia adicional, sintaxis diferente a Flutter Form estándar, curva de aprendizaje
- **Decisión:** Los formularios médicos tendrán validaciones complejas (ej: peso según especie, edad vs vacunas). Reactive Forms está diseñado para esto.

**Alternativas descartadas:**
- **Flutter Form + validators:** Suficiente para formularios simples, pero se vuelve inmanejable con 10+ campos y validaciones cross-field
- **FormBuilder (form_builder_validators):** Menos type-safe que Reactive Forms

**Estructura del formulario:**
```dart
FormGroup buildMascotaForm({Mascota? initial}) {
  return FormGroup({
    'nombre': FormControl<String>(
      value: initial?.nombre ?? '',
      validators: [Validators.required, Validators.maxLength(100)],
    ),
    'especie': FormControl<String>(
      value: initial?.especie ?? 'perro',
      validators: [Validators.required],
    ),
    'raza': FormControl<String>(value: initial?.raza),
    'sexo': FormControl<String>(
      value: initial?.sexo ?? 'macho',
      validators: [Validators.required],
    ),
    'fechaNacimiento': FormControl<DateTime>(
      value: initial?.fechaNacimiento,
      validators: [DateValidators.notInFuture],
    ),
    'peso': FormControl<double>(
      value: initial?.peso,
      validators: [Validators.min(0.1), Validators.max(500)],
    ),
    'propietarioId': FormControl<String>(
      value: initial?.propietarioId ?? '',
      validators: [Validators.required],
    ),
  }, validators: [
    MascotaFormValidators.razaObligatoriaParaPerrosYGatos,
  ]);
}
```

---

### 5. Navigation: GoRouter

**Decision:** Usar GoRouter para navegación declarativa entre pantallas del módulo Mascotas.

**Justificación:**
- **Routing declarativo:** Las rutas se definen de forma centralizada con paths explícitos (`/mascotas`, `/mascotas/:id`, `/mascotas/new`)
- **Deep linking preparado:** GoRouter facilita deep links cuando necesitemos abrir una mascota específica desde una notificación o URL
- **Type-safe navigation:** Con code generation (`go_router_builder`), la navegación es type-safe en tiempo de compilación
- **Redirects y guards:** Facilita proteger rutas (ej: validar que el propietario existe antes de crear mascota)
- **Integración con Riverpod:** GoRouter + Riverpod se integran excelentemente para acceder a estado global durante redirects

**Tradeoffs:**
- ✅ **Ganamos:** Código de navegación más limpio, deep linking gratis, rutas centralizadas, preparados para web
- ❌ **Perdemos:** Dependencia adicional, setup inicial más complejo que Navigator.push
- **Decisión:** El sistema crecerá a 10+ pantallas (Mascotas, Propietarios, Citas, Historia Clínica). GoRouter escala mejor que Navigator imperative.

**Alternativas descartadas:**
- **Navigator 2.0 (imperative):** Suficiente para apps simples, pero se vuelve inmanejable con navegación compleja
- **auto_route:** Similar a GoRouter pero menos mantenido

**Estructura de rutas:**
```dart
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      redirect: (context, state) => '/mascotas',
    ),
    GoRoute(
      path: '/mascotas',
      builder: (context, state) => const MascotasListPage(),
      routes: [
        GoRoute(
          path: 'new',
          builder: (context, state) {
            final propietarioId = state.uri.queryParameters['propietarioId'];
            return MascotaFormPage(propietarioId: propietarioId);
          },
        ),
        GoRoute(
          path: ':id',
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return MascotaDetailPage(mascotaId: id);
          },
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return MascotaFormPage(mascotaId: id);
              },
            ),
          ],
        ),
      ],
    ),
  ],
);
```

---

## Technical Approach

### Module Structure

```
lib/
├── core/                                   # Shared infrastructure
│   ├── database/
│   │   ├── app_database.dart              # Drift database definition
│   │   ├── app_database.g.dart            # Generated by drift_dev
│   │   └── tables/
│   │       ├── mascotas_table.dart        # Mascotas table schema
│   │       └── propietarios_table.dart    # Propietarios table schema (stub)
│   ├── di/
│   │   └── providers.dart                 # Global providers (database, etc.)
│   ├── errors/
│   │   ├── exceptions.dart                # Custom exceptions
│   │   └── failures.dart                  # Business failures (optional)
│   └── utils/
│       ├── validators.dart                # Custom validators for reactive_forms
│       └── date_helpers.dart              # Date formatting, age calculation
│
├── features/
│   └── mascotas/
│       ├── data/
│       │   ├── models/
│       │   │   └── mascota_model.dart     # Drift data class → Domain entity mapping
│       │   ├── datasources/
│       │   │   └── mascota_local_datasource.dart  # Drift DAO
│       │   └── repositories/
│       │       └── mascota_repository_impl.dart   # Implements domain interface
│       │
│       ├── domain/
│       │   ├── entities/
│       │   │   └── mascota.dart           # Immutable business entity
│       │   ├── repositories/
│       │   │   └── mascota_repository.dart  # Abstract interface
│       │   └── usecases/
│       │       ├── create_mascota.dart
│       │       ├── update_mascota.dart
│       │       ├── delete_mascota.dart    # Soft delete (set estado = false)
│       │       ├── get_mascota_by_id.dart
│       │       ├── get_mascotas_by_propietario.dart
│       │       ├── search_mascotas.dart   # By nombre (partial match)
│       │       └── get_all_mascotas.dart  # With optional filters
│       │
│       └── presentation/
│           ├── pages/
│           │   ├── mascotas_list_page.dart      # Main list with search
│           │   ├── mascota_detail_page.dart     # Read-only detail view
│           │   └── mascota_form_page.dart       # Create/Edit (shared)
│           │
│           ├── widgets/
│           │   ├── mascota_card.dart            # List item widget
│           │   ├── mascota_search_bar.dart      # Search input with debounce
│           │   ├── mascota_form_fields.dart     # Reusable form fields
│           │   ├── especie_dropdown.dart        # Dropdown for especies
│           │   └── empty_mascotas_view.dart     # Empty state illustration
│           │
│           └── providers/
│               ├── mascota_providers.dart       # Data providers (list, detail)
│               ├── mascota_providers.g.dart     # Generated by riverpod_generator
│               ├── mascota_form_controller.dart # Form state management
│               └── mascota_form_controller.g.dart
│
├── shared/
│   └── widgets/
│       ├── loading_indicator.dart
│       ├── error_view.dart
│       └── confirmation_dialog.dart
│
└── main.dart                              # App initialization, GoRouter setup
```

**Principios de organización:**
1. **Feature-first:** Cada módulo (mascotas, propietarios, citas) es independiente
2. **Layer separation:** data/domain/presentation nunca se cruzan (dependencias van hacia adentro)
3. **Shared vs Core:** `core/` es infraestructura técnica, `shared/` son widgets/utils de UI reutilizables
4. **Generated files:** Los `.g.dart` se crean con `build_runner`, nunca se editan manualmente

---

### Database Schema (Drift)

**Tabla Mascotas:**
```dart
import 'package:drift/drift.dart';

@DataClassName('MascotaData')
class Mascotas extends Table {
  // Primary key
  TextColumn get id => text()();
  
  // Required fields
  TextColumn get nombre => text().withLength(min: 1, max: 100)();
  TextColumn get especie => text()(); // perro, gato, ave, reptil, exotico, otro
  TextColumn get sexo => text()(); // macho, hembra
  BoolColumn get estado => boolean().withDefault(const Constant(true))();
  
  // Optional descriptive fields
  TextColumn get raza => text().nullable().withLength(max: 100)();
  DateTimeColumn get fechaNacimiento => dateTime().nullable()();
  RealColumn get peso => real().nullable().check(peso.isBiggerThanValue(0))();
  TextColumn get fotoPath => text().nullable()(); // Local file path
  
  // Foreign key
  TextColumn get propietarioId => text().references(Propietarios, #id)();
  
  // Audit fields
  DateTimeColumn get fechaAlta => dateTime()();
  DateTimeColumn get fechaBaja => dateTime().nullable()();
  
  @override
  Set<Column> get primaryKey => {id};
  
  @override
  List<Set<Column>> get uniqueKeys => [
    {nombre, propietarioId}, // Un propietario no puede tener dos mascotas con el mismo nombre
  ];
}

// Índices para optimizar queries frecuentes
@TableIndex(name: 'mascotas_propietario_idx', columns: {#propietarioId})
@TableIndex(name: 'mascotas_nombre_idx', columns: {#nombre})
@TableIndex(name: 'mascotas_estado_idx', columns: {#estado})
class MascotasIndices extends Table {}
```

**Tabla Propietarios (stub para desarrollo):**
```dart
@DataClassName('PropietarioData')
class Propietarios extends Table {
  TextColumn get id => text()();
  TextColumn get nombre => text().withLength(min: 1, max: 100)();
  TextColumn get apellido => text().withLength(min: 1, max: 100)();
  TextColumn get dni => text().withLength(max: 20)();
  TextColumn get telefono => text().withLength(max: 20)();
  TextColumn get email => text().nullable()();
  TextColumn get direccion => text().nullable()();
  BoolColumn get estado => boolean().withDefault(const Constant(true))();
  DateTimeColumn get fechaAlta => dateTime()();
  
  @override
  Set<Column> get primaryKey => {id};
}
```

**Database class:**
```dart
@DriftDatabase(tables: [Mascotas, Propietarios])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  
  @override
  int get schemaVersion => 1;
  
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Future migrations will go here
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'veteproyecto.sqlite'));
    return NativeDatabase(file);
  });
}
```

**Queries generadas automáticamente por Drift:**
- `mascotasDao.getAllMascotas()` → `SELECT * FROM mascotas`
- `mascotasDao.getMascotaById(id)` → `SELECT * FROM mascotas WHERE id = ?`
- `mascotasDao.getMascotasByPropietario(propietarioId)` → `SELECT * FROM mascotas WHERE propietario_id = ?`
- `mascotasDao.searchMascotasByNombre(query)` → `SELECT * FROM mascotas WHERE nombre LIKE ?`
- `mascotasDao.insertMascota(mascota)` → `INSERT INTO mascotas ...`
- `mascotasDao.updateMascota(mascota)` → `UPDATE mascotas SET ... WHERE id = ?`
- `mascotasDao.deleteMascota(id)` → Soft delete: `UPDATE mascotas SET estado = 0, fecha_baja = ? WHERE id = ?`

---

### Use Cases (Domain Layer)

Cada use case es una clase con un método `call()` que ejecuta una operación de negocio.

#### 1. CreateMascota
```dart
class CreateMascota {
  final MascotaRepository repository;
  
  CreateMascota(this.repository);
  
  Future<Mascota> call({
    required String nombre,
    required String especie,
    required String sexo,
    required String propietarioId,
    String? raza,
    DateTime? fechaNacimiento,
    double? peso,
    String? fotoPath,
  }) async {
    // Validaciones de negocio
    _validateNombre(nombre);
    _validateEspecie(especie);
    _validateSexo(sexo);
    _validateFechaNacimiento(fechaNacimiento);
    _validatePeso(peso);
    await _validatePropietarioExists(propietarioId);
    
    // Crear entidad
    final mascota = Mascota(
      id: const Uuid().v4(),
      nombre: nombre.trim(),
      especie: especie,
      raza: raza?.trim(),
      sexo: sexo,
      fechaNacimiento: fechaNacimiento,
      peso: peso,
      fotoPath: fotoPath,
      estado: true,
      propietarioId: propietarioId,
      fechaAlta: DateTime.now(),
      fechaBaja: null,
    );
    
    return repository.create(mascota);
  }
  
  void _validateNombre(String nombre) {
    if (nombre.trim().isEmpty) {
      throw ValidationException('El nombre es obligatorio');
    }
    if (nombre.length > 100) {
      throw ValidationException('El nombre no puede superar 100 caracteres');
    }
  }
  
  void _validateFechaNacimiento(DateTime? fecha) {
    if (fecha != null && fecha.isAfter(DateTime.now())) {
      throw ValidationException('La fecha de nacimiento no puede ser futura');
    }
  }
  
  void _validatePeso(double? peso) {
    if (peso != null && peso <= 0) {
      throw ValidationException('El peso debe ser mayor a 0');
    }
    if (peso != null && peso > 500) {
      throw ValidationException('El peso no puede superar 500 kg');
    }
  }
  
  Future<void> _validatePropietarioExists(String propietarioId) async {
    final exists = await repository.propietarioExists(propietarioId);
    if (!exists) {
      throw ValidationException('El propietario no existe');
    }
  }
}
```

**Inputs:**
- `nombre` (String, required): 1-100 caracteres
- `especie` (String, required): Enum value
- `sexo` (String, required): "macho" | "hembra"
- `propietarioId` (String, required): Must exist in DB
- `raza` (String, optional)
- `fechaNacimiento` (DateTime, optional): Cannot be in future
- `peso` (double, optional): > 0 and <= 500
- `fotoPath` (String, optional)

**Outputs:**
- `Mascota` entity with generated UUID

**Business Rules:**
- Nombre is trimmed and validated
- FechaNacimiento cannot be in future
- Peso must be positive if provided
- PropietarioId must reference existing propietario
- FechaAlta is auto-set to now()
- Estado defaults to true

---

#### 2. UpdateMascota
```dart
class UpdateMascota {
  final MascotaRepository repository;
  
  UpdateMascota(this.repository);
  
  Future<Mascota> call({
    required String id,
    String? nombre,
    String? especie,
    String? raza,
    String? sexo,
    DateTime? fechaNacimiento,
    double? peso,
    String? fotoPath,
  }) async {
    // Get existing mascota
    final existing = await repository.getById(id);
    if (existing == null) {
      throw NotFoundException('Mascota no encontrada');
    }
    
    // Validate new values
    if (nombre != null) _validateNombre(nombre);
    if (fechaNacimiento != null) _validateFechaNacimiento(fechaNacimiento);
    if (peso != null) _validatePeso(peso);
    
    // Create updated entity
    final updated = existing.copyWith(
      nombre: nombre?.trim(),
      especie: especie,
      raza: raza?.trim(),
      sexo: sexo,
      fechaNacimiento: fechaNacimiento,
      peso: peso,
      fotoPath: fotoPath,
    );
    
    return repository.update(updated);
  }
}
```

**Inputs:**
- `id` (String, required): Must exist
- All other fields optional (only update provided fields)

**Outputs:**
- Updated `Mascota` entity

**Business Rules:**
- Same validations as CreateMascota
- Cannot update `propietarioId` (would require separate "transfer" use case)
- Cannot update `fechaAlta` (immutable audit field)

---

#### 3. DeleteMascota (Soft Delete)
```dart
class DeleteMascota {
  final MascotaRepository repository;
  
  DeleteMascota(this.repository);
  
  Future<void> call(String id) async {
    final mascota = await repository.getById(id);
    if (mascota == null) {
      throw NotFoundException('Mascota no encontrada');
    }
    
    if (!mascota.estado) {
      throw ValidationException('La mascota ya está inactiva');
    }
    
    // Soft delete: set estado = false, fechaBaja = now()
    final deleted = mascota.copyWith(
      estado: false,
      fechaBaja: DateTime.now(),
    );
    
    await repository.update(deleted);
  }
}
```

**Inputs:**
- `id` (String, required)

**Outputs:**
- `void` (throws exceptions on error)

**Business Rules:**
- Never deletes from DB (soft delete only)
- Sets `estado = false` and `fechaBaja = DateTime.now()`
- Cannot delete already inactive mascota
- Preserves all data for historical reference (historial de atención)

---

#### 4. GetMascotaById
```dart
class GetMascotaById {
  final MascotaRepository repository;
  
  GetMascotaById(this.repository);
  
  Future<Mascota?> call(String id) async {
    return repository.getById(id);
  }
}
```

**Inputs:** `id` (String)  
**Outputs:** `Mascota?` (null if not found)  
**Business Rules:** Returns inactive mascotas too (filter in UI if needed)

---

#### 5. GetMascotasByPropietario
```dart
class GetMascotasByPropietario {
  final MascotaRepository repository;
  
  GetMascotasByPropietario(this.repository);
  
  Future<List<Mascota>> call({
    required String propietarioId,
    bool includeInactive = false,
  }) async {
    final mascotas = await repository.getByPropietario(propietarioId);
    
    if (!includeInactive) {
      return mascotas.where((m) => m.estado).toList();
    }
    
    return mascotas;
  }
}
```

**Inputs:**
- `propietarioId` (String, required)
- `includeInactive` (bool, default: false)

**Outputs:** `List<Mascota>` sorted by fechaAlta DESC

**Business Rules:**
- By default, only returns active mascotas
- Can optionally include inactive ones (for history)

---

#### 6. SearchMascotas
```dart
class SearchMascotas {
  final MascotaRepository repository;
  
  SearchMascotas(this.repository);
  
  Future<List<Mascota>> call({
    required String query,
    bool includeInactive = false,
  }) async {
    if (query.trim().isEmpty) {
      return [];
    }
    
    final results = await repository.searchByNombre(query.trim());
    
    if (!includeInactive) {
      return results.where((m) => m.estado).toList();
    }
    
    return results;
  }
}
```

**Inputs:**
- `query` (String, required): Partial match on nombre
- `includeInactive` (bool, default: false)

**Outputs:** `List<Mascota>` matching query

**Business Rules:**
- Case-insensitive search
- Partial matching (LIKE '%query%')
- Empty query returns empty list

---

#### 7. GetAllMascotas
```dart
class GetAllMascotas {
  final MascotaRepository repository;
  
  GetAllMascotas(this.repository);
  
  Future<List<Mascota>> call({
    bool includeInactive = false,
    String? especieFilter,
  }) async {
    var mascotas = await repository.getAll();
    
    if (!includeInactive) {
      mascotas = mascotas.where((m) => m.estado).toList();
    }
    
    if (especieFilter != null) {
      mascotas = mascotas.where((m) => m.especie == especieFilter).toList();
    }
    
    // Sort by nombre
    mascotas.sort((a, b) => a.nombre.compareTo(b.nombre));
    
    return mascotas;
  }
}
```

**Inputs:**
- `includeInactive` (bool, default: false)
- `especieFilter` (String, optional)

**Outputs:** `List<Mascota>` sorted by nombre

**Business Rules:**
- Defaults to active only
- Optional filter by especie
- Sorted alphabetically by nombre

---

### State Management Design (Riverpod)

**Provider hierarchy:**

```dart
// 1. Database provider (singleton, never disposes)
@Riverpod(keepAlive: true)
AppDatabase appDatabase(AppDatabaseRef ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
}

// 2. Repository provider (singleton)
@Riverpod(keepAlive: true)
MascotaRepository mascotaRepository(MascotaRepositoryRef ref) {
  final db = ref.watch(appDatabaseProvider);
  return MascotaRepositoryImpl(MascotaLocalDataSource(db));
}

// 3. Use case providers (auto-dispose)
@riverpod
CreateMascota createMascota(CreateMascotaRef ref) {
  return CreateMascota(ref.watch(mascotaRepositoryProvider));
}

@riverpod
UpdateMascota updateMascota(UpdateMascotaRef ref) {
  return UpdateMascota(ref.watch(mascotaRepositoryProvider));
}

@riverpod
DeleteMascota deleteMascota(DeleteMascotaRef ref) {
  return DeleteMascota(ref.watch(mascotaRepositoryProvider));
}

// 4. Data providers (auto-dispose with family)
@riverpod
Future<List<Mascota>> mascotasList(MascotasListRef ref) async {
  final getAllUseCase = GetAllMascotas(ref.watch(mascotaRepositoryProvider));
  return getAllUseCase(includeInactive: false);
}

@riverpod
Future<List<Mascota>> mascotasByPropietario(
  MascotasByPropietarioRef ref,
  String propietarioId,
) async {
  final useCase = GetMascotasByPropietario(ref.watch(mascotaRepositoryProvider));
  return useCase(propietarioId: propietarioId);
}

@riverpod
Future<Mascota?> mascotaDetail(
  MascotaDetailRef ref,
  String mascotaId,
) async {
  final useCase = GetMascotaById(ref.watch(mascotaRepositoryProvider));
  return useCase(mascotaId);
}

// 5. Search provider (auto-dispose, debounced)
@riverpod
Future<List<Mascota>> mascotasSearch(
  MascotasSearchRef ref,
  String query,
) async {
  // Debounce: cancel if query changes within 300ms
  final link = ref.keepAlive();
  Timer(const Duration(milliseconds: 300), () => link.close());
  
  if (query.trim().isEmpty) return [];
  
  final useCase = SearchMascotas(ref.watch(mascotaRepositoryProvider));
  return useCase(query: query);
}

// 6. Form state provider (stateful, auto-dispose)
@riverpod
class MascotaFormController extends _$MascotaFormController {
  FormGroup? _form;
  
  @override
  FormGroup build({String? mascotaId}) {
    // If editing, load existing mascota
    if (mascotaId != null) {
      ref.watch(mascotaDetailProvider(mascotaId)).whenData((mascota) {
        if (mascota != null) {
          _form = _buildForm(mascota);
        }
      });
    }
    
    return _form ?? _buildForm(null);
  }
  
  FormGroup _buildForm(Mascota? initial) {
    return FormGroup({
      'nombre': FormControl<String>(
        value: initial?.nombre ?? '',
        validators: [Validators.required, Validators.maxLength(100)],
      ),
      'especie': FormControl<String>(
        value: initial?.especie ?? 'perro',
        validators: [Validators.required],
      ),
      'raza': FormControl<String>(value: initial?.raza),
      'sexo': FormControl<String>(
        value: initial?.sexo ?? 'macho',
        validators: [Validators.required],
      ),
      'fechaNacimiento': FormControl<DateTime>(
        value: initial?.fechaNacimiento,
        validators: [_dateNotInFuture],
      ),
      'peso': FormControl<double>(
        value: initial?.peso,
        validators: [Validators.min(0.1), Validators.max(500)],
      ),
      'propietarioId': FormControl<String>(
        value: initial?.propietarioId ?? '',
        validators: [Validators.required],
      ),
    });
  }
  
  Future<void> submit() async {
    if (_form?.valid != true) {
      _form?.markAllAsTouched();
      throw ValidationException('Formulario inválido');
    }
    
    final values = _form!.value;
    
    if (mascotaId == null) {
      // Create
      await ref.read(createMascotaProvider).call(
        nombre: values['nombre'] as String,
        especie: values['especie'] as String,
        raza: values['raza'] as String?,
        sexo: values['sexo'] as String,
        fechaNacimiento: values['fechaNacimiento'] as DateTime?,
        peso: values['peso'] as double?,
        propietarioId: values['propietarioId'] as String,
      );
    } else {
      // Update
      await ref.read(updateMascotaProvider).call(
        id: mascotaId!,
        nombre: values['nombre'] as String,
        especie: values['especie'] as String,
        raza: values['raza'] as String?,
        sexo: values['sexo'] as String,
        fechaNacimiento: values['fechaNacimiento'] as DateTime?,
        peso: values['peso'] as double?,
      );
    }
    
    // Invalidate cache to refresh list
    ref.invalidate(mascotasListProvider);
  }
  
  Map<String, Object?> _dateNotInFuture(AbstractControl<dynamic> control) {
    final value = control.value as DateTime?;
    if (value != null && value.isAfter(DateTime.now())) {
      return {'dateNotInFuture': true};
    }
    return {};
  }
}
```

**State flow:**
1. **Widget** calls `ref.watch(mascotasListProvider)` → triggers use case
2. **Use case** executes business logic → calls repository
3. **Repository** calls data source → Drift queries SQLite
4. **Data** flows back up: DataSource → Repository → Use Case → Provider → Widget
5. **Updates:** When form submits, provider invalidates cache, triggering re-fetch

**Error handling:**
- Providers return `AsyncValue<T>` (loading/data/error states)
- Widgets use `.when()` to render loading/error/success UI
- Business exceptions (ValidationException, NotFoundException) are caught and displayed

---

### UI Flow

**1. Main List → Detail → Edit/Delete**
```
MascotasListPage
├── Shows list of active mascotas
├── Search bar at top (debounced, filters list)
├── Filter by especie dropdown
├── Each MascotaCard shows: foto, nombre, especie, raza, edad (calculated from fechaNacimiento)
├── Tap card → navigate to MascotaDetailPage(mascotaId)
└── FloatingActionButton "+" → navigate to MascotaFormPage(mode: create)

MascotaDetailPage(mascotaId)
├── Shows full mascota details (read-only)
├── Displays foto (placeholder if null)
├── Shows propietario info (fetched via propietarioId)
├── AppBar actions:
│   ├── "Editar" → navigate to MascotaFormPage(mascotaId)
│   └── "Eliminar" → confirm dialog → DeleteMascota use case → pop to list
└── Back button → pop to list

MascotaFormPage({mascotaId?, propietarioId?})
├── If mascotaId != null: Edit mode (load existing mascota)
├── If mascotaId == null: Create mode (new mascota)
├── If propietarioId provided: Pre-fill propietarioId field
├── Reactive form with fields: nombre, especie, raza, sexo, fechaNacimiento, peso, propietarioId
├── Propietario field: Dropdown or search (loads from Propietarios table)
├── Especie field: Dropdown with predefined values
├── Sexo field: Radio buttons (Macho/Hembra)
├── FechaNacimiento field: DatePicker
├── Real-time validation errors under each field
├── "Guardar" button: Disabled if form invalid, triggers CreateMascota or UpdateMascota
└── On success: Pop to detail page or list
```

**2. Create from Propietario Module (future integration)**
```
PropietarioDetailPage(propietarioId)
└── "Agregar Mascota" button → MascotaFormPage(propietarioId: propietarioId)
```

**3. Search Flow**
```
MascotasListPage
├── User types in search bar
├── Debounced query (300ms delay)
├── mascotasSearchProvider(query) triggers SearchMascotas use case
├── List updates with filtered results
└── Clear search → show all active mascotas again
```

---

## Dependencies

**Add to `pubspec.yaml`:**

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5
  
  # Database
  drift: ^2.16.0
  sqlite3_flutter_libs: ^0.5.20
  path_provider: ^2.1.2
  path: ^1.9.0
  
  # Utilities
  uuid: ^4.3.3
  intl: ^0.19.0
  
  # Forms
  reactive_forms: ^17.0.0
  
  # Navigation
  go_router: ^13.2.0
  
  # UI (optional, for better UX)
  flutter_svg: ^2.0.10  # For icons and illustrations

dev_dependencies:
  flutter_test:
    sdk: flutter
  
  # Code Generation
  riverpod_generator: ^2.4.0
  build_runner: ^2.4.8
  drift_dev: ^2.16.0
  
  # Testing
  mockito: ^5.4.4
  faker: ^2.1.0
  
  # Linting
  flutter_lints: ^3.0.0
```

**Installation commands:**
```bash
# Add dependencies
flutter pub add flutter_riverpod riverpod_annotation drift sqlite3_flutter_libs path_provider path uuid intl reactive_forms go_router

# Add dev dependencies
flutter pub add --dev riverpod_generator build_runner drift_dev mockito faker

# Run code generation
flutter pub run build_runner build --delete-conflicting-outputs
```

**Note:** Drift and Riverpod require code generation. Run `build_runner watch` during development for auto-generation.

---

## Implementation Phases

### Phase 1: Foundation & Infrastructure (2-3 days)
**Goal:** Set up project structure, database, and core entities

**Tasks:**
1. Create folder structure (core/, features/mascotas/, shared/)
2. Add all dependencies to pubspec.yaml
3. Define Drift tables (Mascotas, Propietarios stub)
4. Create AppDatabase class with migration strategy
5. Set up global providers (database, repositories)
6. Define domain entities (Mascota, Propietario stub)
7. Define repository interfaces (abstract classes)
8. Create custom exceptions (ValidationException, NotFoundException)
9. Run build_runner to generate Drift code
10. Write unit tests for entity creation and validation

**Deliverables:**
- ✅ Database schema compiles and generates code
- ✅ Can create Mascota entity instances in tests
- ✅ AppDatabase initializes successfully (tested with integration test)

---

### Phase 2: Data Layer (2-3 days)
**Goal:** Implement data persistence with Drift

**Tasks:**
1. Create MascotaLocalDataSource (Drift DAO)
2. Implement CRUD queries:
   - `insertMascota(mascota)`
   - `updateMascota(mascota)`
   - `getMascotaById(id)`
   - `getAllMascotas()`
   - `getMascotasByPropietario(propietarioId)`
   - `searchMascotasByNombre(query)`
   - `softDeleteMascota(id)` (set estado = false)
3. Create MascotaModel mapper (Drift data class ↔ Domain entity)
4. Implement MascotaRepositoryImpl
5. Write integration tests for data layer (with in-memory database)
6. Test all CRUD operations with real SQLite

**Deliverables:**
- ✅ Can create, read, update, soft delete mascotas in SQLite
- ✅ Queries return correct results (tested with real DB)
- ✅ Foreign key constraints work (cannot create mascota with invalid propietarioId)

---

### Phase 3: Domain Layer (2 days)
**Goal:** Implement business logic in use cases

**Tasks:**
1. Implement CreateMascota use case with all validations
2. Implement UpdateMascota use case
3. Implement DeleteMascota use case (soft delete)
4. Implement GetMascotaById use case
5. Implement GetMascotasByPropietario use case
6. Implement SearchMascotas use case
7. Implement GetAllMascotas use case
8. Write unit tests for each use case (mock repository)
9. Test business rules (peso > 0, fecha no futura, propietario exists, etc.)

**Deliverables:**
- ✅ All use cases pass unit tests
- ✅ Business validations throw correct exceptions
- ✅ Use cases are framework-independent (no Flutter imports)

---

### Phase 4: Presentation Layer - Providers (1-2 days)
**Goal:** Wire domain layer to UI with Riverpod

**Tasks:**
1. Create provider for AppDatabase
2. Create provider for MascotaRepository
3. Create providers for each use case
4. Create data providers (mascotasList, mascotaDetail, mascotasByPropietario)
5. Create search provider with debouncing
6. Create MascotaFormController provider
7. Run riverpod_generator to generate code
8. Test providers in isolation (ProviderContainer)

**Deliverables:**
- ✅ Providers compile and generate code
- ✅ Can watch providers in tests and get data
- ✅ Form controller initializes correctly

---

### Phase 5: Presentation Layer - UI (3-4 days)
**Goal:** Build screens and widgets

**Tasks:**
1. Set up GoRouter with mascota routes
2. Build MascotasListPage:
   - AsyncValue handling (loading/error/data)
   - MascotaCard widget for list items
   - Search bar with debouncing
   - Filter by especie
   - Empty state view
   - FloatingActionButton to create
3. Build MascotaDetailPage:
   - Load mascota by ID
   - Display all fields (read-only)
   - Show propietario info
   - Edit and Delete actions in AppBar
4. Build MascotaFormPage:
   - Reactive form with all fields
   - Especie dropdown
   - Sexo radio buttons
   - Date picker for fechaNacimiento
   - Propietario selector (dropdown for now, search later)
   - Real-time validation errors
   - Submit button with loading state
5. Build shared widgets (loading indicator, error view, confirmation dialog)
6. Write widget tests for each page
7. Write integration tests for full flows (create → list → detail → edit → delete)

**Deliverables:**
- ✅ Can navigate between all screens
- ✅ Can create new mascota with valid data
- ✅ Can edit existing mascota
- ✅ Can soft delete mascota (disappears from list)
- ✅ Can search mascotas by nombre
- ✅ All validations work in UI
- ✅ Widget tests pass

---

### Phase 6: Integration & Polish (1-2 days)
**Goal:** Connect everything, test end-to-end, fix bugs

**Tasks:**
1. Test full CRUD flow on real device
2. Add sample data for testing (seed database)
3. Test edge cases:
   - Create mascota without propietario (should fail)
   - Delete mascota twice (should fail second time)
   - Search with empty query (should return empty)
   - Form with invalid data (should show errors)
4. Improve error messages (user-friendly text)
5. Add loading indicators where needed
6. Test on iOS and Android
7. Fix any bugs found during testing
8. Document code (add comments for complex logic)
9. Update README with setup instructions

**Deliverables:**
- ✅ App works smoothly on iOS and Android
- ✅ No crashes or major bugs
- ✅ User experience is polished (loading states, error messages)
- ✅ Code is documented

---

### Phase 7: Testing & Documentation (1 day)
**Goal:** Ensure code quality and maintainability

**Tasks:**
1. Run all tests (unit + widget + integration)
2. Ensure test coverage > 80% for domain layer
3. Write README.md with:
   - Project setup instructions
   - How to run the app
   - How to run tests
   - Architecture overview
   - How to add new features
4. Create ARCHITECTURE.md documenting Clean Architecture decisions
5. Add inline code comments for complex logic
6. Run `flutter analyze` and fix all warnings
7. Run `dart format` on all files

**Deliverables:**
- ✅ All tests pass
- ✅ Test coverage > 80% for business logic
- ✅ No linter warnings
- ✅ Documentation is complete and clear

---

## Propietario Interface Contract

Since the Propietario module doesn't exist yet, we'll define the contract that the Mascota module depends on.

### Propietario Entity (Minimal Interface)
```dart
/// Propietario entity - minimal interface for Mascota module
/// Full implementation will be in the Propietarios feature module
class Propietario {
  final String id;
  final String nombre;
  final String apellido;
  final String dni;
  final String telefono;
  final String? email;
  final String? direccion;
  final bool estado;
  final DateTime fechaAlta;
  
  const Propietario({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.dni,
    required this.telefono,
    this.email,
    this.direccion,
    required this.estado,
    required this.fechaAlta,
  });
  
  /// Display name for UI (nombre + apellido)
  String get nombreCompleto => '$nombre $apellido';
}
```

### Propietario Repository Interface (Minimal)
```dart
/// Abstract repository for Propietarios
/// Mascota module depends on this interface, not the implementation
abstract class PropietarioRepository {
  /// Check if a propietario exists by ID
  Future<bool> exists(String id);
  
  /// Get propietario by ID (for displaying in Mascota detail)
  Future<Propietario?> getById(String id);
  
  /// Get all active propietarios (for dropdown in Mascota form)
  Future<List<Propietario>> getAllActive();
  
  /// Search propietarios by nombre, apellido, or DNI
  Future<List<Propietario>> search(String query);
}
```

### Mock Implementation for Development
Until the Propietario module is built, we'll use a mock repository:

```dart
/// Mock implementation for development
/// TODO: Replace with real implementation when Propietarios module is built
class MockPropietarioRepository implements PropietarioRepository {
  // Hardcoded test data
  static final _mockPropietarios = [
    Propietario(
      id: 'prop-001',
      nombre: 'Juan',
      apellido: 'Pérez',
      dni: '12345678',
      telefono: '1234567890',
      email: 'juan@example.com',
      estado: true,
      fechaAlta: DateTime(2024, 1, 1),
    ),
    Propietario(
      id: 'prop-002',
      nombre: 'María',
      apellido: 'García',
      dni: '87654321',
      telefono: '0987654321',
      email: 'maria@example.com',
      estado: true,
      fechaAlta: DateTime(2024, 2, 1),
    ),
  ];
  
  @override
  Future<bool> exists(String id) async {
    return _mockPropietarios.any((p) => p.id == id);
  }
  
  @override
  Future<Propietario?> getById(String id) async {
    try {
      return _mockPropietarios.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }
  
  @override
  Future<List<Propietario>> getAllActive() async {
    return _mockPropietarios.where((p) => p.estado).toList();
  }
  
  @override
  Future<List<Propietario>> search(String query) async {
    final lowerQuery = query.toLowerCase();
    return _mockPropietarios.where((p) {
      return p.nombre.toLowerCase().contains(lowerQuery) ||
          p.apellido.toLowerCase().contains(lowerQuery) ||
          p.dni.contains(query);
    }).toList();
  }
}
```

### Propietario Provider (Mock for now)
```dart
@Riverpod(keepAlive: true)
PropietarioRepository propietarioRepository(PropietarioRepositoryRef ref) {
  // TODO: Replace with real implementation when Propietarios module is built
  return MockPropietarioRepository();
}

@riverpod
Future<List<Propietario>> propietariosList(PropietariosListRef ref) async {
  return ref.watch(propietarioRepositoryProvider).getAllActive();
}

@riverpod
Future<Propietario?> propietarioDetail(
  PropietarioDetailRef ref,
  String propietarioId,
) async {
  return ref.watch(propietarioRepositoryProvider).getById(propietarioId);
}
```

### Migration Strategy
When the Propietario module is implemented:
1. Create `features/propietarios/` with same structure as `mascotas/`
2. Implement real `PropietarioRepositoryImpl`
3. Replace `MockPropietarioRepository` with real implementation in provider
4. No changes needed to Mascota module code (it depends on the interface, not the implementation)

---

## Testing Strategy

### 1. Unit Tests (Domain Layer)
**Target:** 80%+ coverage for business logic

**Test each use case:**
- ✅ CreateMascota: Valid input → mascota created
- ✅ CreateMascota: Empty nombre → throws ValidationException
- ✅ CreateMascota: Peso negativo → throws ValidationException
- ✅ CreateMascota: Fecha nacimiento futura → throws ValidationException
- ✅ CreateMascota: PropietarioId inexistente → throws ValidationException
- ✅ UpdateMascota: Valid update → mascota updated
- ✅ UpdateMascota: Mascota inexistente → throws NotFoundException
- ✅ DeleteMascota: Valid delete → mascota soft deleted (estado = false)
- ✅ DeleteMascota: Delete twice → throws ValidationException
- ✅ GetMascotaById: Existing ID → returns mascota
- ✅ GetMascotaById: Non-existing ID → returns null
- ✅ GetMascotasByPropietario: Valid propietarioId → returns list
- ✅ SearchMascotas: Valid query → returns filtered list
- ✅ SearchMascotas: Empty query → returns empty list

**Mock repository with Mockito:**
```dart
class MockMascotaRepository extends Mock implements MascotaRepository {}

void main() {
  late CreateMascota useCase;
  late MockMascotaRepository mockRepo;
  
  setUp(() {
    mockRepo = MockMascotaRepository();
    useCase = CreateMascota(mockRepo);
  });
  
  test('should create mascota with valid data', () async {
    // Arrange
    when(mockRepo.propietarioExists('prop-001')).thenAnswer((_) async => true);
    when(mockRepo.create(any)).thenAnswer((_) async => testMascota);
    
    // Act
    final result = await useCase(
      nombre: 'Firulais',
      especie: 'perro',
      sexo: 'macho',
      propietarioId: 'prop-001',
    );
    
    // Assert
    expect(result.nombre, 'Firulais');
    verify(mockRepo.create(any)).called(1);
  });
}
```

---

### 2. Widget Tests (Presentation Layer)
**Target:** Test user interactions and UI state changes

**Test each page:**
- ✅ MascotasListPage: Shows loading indicator initially
- ✅ MascotasListPage: Shows list of mascotas when loaded
- ✅ MascotasListPage: Shows error message when load fails
- ✅ MascotasListPage: Tap mascota card → navigates to detail
- ✅ MascotasListPage: Tap FAB → navigates to form
- ✅ MascotasListPage: Search bar filters list
- ✅ MascotaDetailPage: Shows mascota details
- ✅ MascotaDetailPage: Tap edit → navigates to form
- ✅ MascotaDetailPage: Tap delete → shows confirmation dialog
- ✅ MascotaFormPage: Shows validation errors for invalid input
- ✅ MascotaFormPage: Submit button disabled when form invalid
- ✅ MascotaFormPage: Submit button triggers use case when valid

**Example widget test:**
```dart
void main() {
  testWidgets('MascotasListPage shows list of mascotas', (tester) async {
    // Arrange
    final container = ProviderContainer(
      overrides: [
        mascotasListProvider.overrideWith((ref) async => [testMascota1, testMascota2]),
      ],
    );
    
    // Act
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MascotasListPage()),
      ),
    );
    await tester.pumpAndSettle();
    
    // Assert
    expect(find.text('Firulais'), findsOneWidget);
    expect(find.text('Michi'), findsOneWidget);
  });
}
```

---

### 3. Integration Tests (Data Layer)
**Target:** Test database operations with real SQLite

**Test repository with in-memory database:**
```dart
void main() {
  late AppDatabase db;
  late MascotaRepositoryImpl repository;
  
  setUp(() async {
    db = AppDatabase.inMemory(); // Test database
    final dataSource = MascotaLocalDataSource(db);
    repository = MascotaRepositoryImpl(dataSource);
    
    // Seed test data
    await _seedPropietarios(db);
  });
  
  tearDown(() async {
    await db.close();
  });
  
  test('should create and retrieve mascota', () async {
    // Arrange
    final mascota = Mascota(...);
    
    // Act
    await repository.create(mascota);
    final retrieved = await repository.getById(mascota.id);
    
    // Assert
    expect(retrieved, isNotNull);
    expect(retrieved!.nombre, mascota.nombre);
  });
  
  test('should enforce foreign key constraint', () async {
    // Arrange
    final mascota = Mascota(propietarioId: 'invalid-id', ...);
    
    // Act & Assert
    expect(
      () => repository.create(mascota),
      throwsA(isA<SqliteException>()),
    );
  });
}
```

---

### 4. End-to-End Tests (Full Flows)
**Target:** Test critical user journeys

**Test flows:**
- ✅ Create mascota → appears in list → tap to view detail
- ✅ Edit mascota → changes persist → reflected in list and detail
- ✅ Search mascota → results update → tap result to view detail
- ✅ Delete mascota → disappears from list → soft deleted in DB

**Example E2E test:**
```dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  testWidgets('Create mascota flow', (tester) async {
    await tester.pumpWidget(const MyApp());
    
    // Navigate to form
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    
    // Fill form
    await tester.enterText(find.byKey(const Key('nombre')), 'Firulais');
    await tester.tap(find.text('Perro')); // Especie dropdown
    await tester.tap(find.text('Macho')); // Sexo
    
    // Select propietario
    await tester.tap(find.byKey(const Key('propietario')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juan Pérez'));
    await tester.pumpAndSettle();
    
    // Submit
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    
    // Verify mascota appears in list
    expect(find.text('Firulais'), findsOneWidget);
  });
}
```

---

## Risks and Mitigation

### Risk 1: Photo Storage Not Implemented
**Impact:** Users cannot add photos to mascotas  
**Mitigation:**
- Define photo interface now (fotoPath field in entity)
- Store file path as String in database
- Show placeholder image in UI
- Implement photo upload in Phase 2 (separate change):
  - Use image_picker for camera/gallery
  - Store in app documents directory
  - Show actual photo once uploaded

**Decision:** Photo upload is NOT critical for MVP. Can be added later without breaking changes.

---

### Risk 2: Propietario Module Doesn't Exist
**Impact:** Cannot test creating mascotas with real propietarios  
**Mitigation:**
- Use MockPropietarioRepository for development
- Hardcode 2-3 test propietarios
- Define clear interface contract (PropietarioRepository)
- When Propietario module is built, replace mock with real implementation
- No code changes needed in Mascota module (depends on interface, not implementation)

**Decision:** Mock is acceptable for initial development. Real implementation is a separate change.

---

### Risk 3: Drift Learning Curve
**Impact:** Developers unfamiliar with Drift might struggle  
**Mitigation:**
- Provide clear examples in code comments
- Document common queries in ARCHITECTURE.md
- Create seed data script for testing
- Link to Drift documentation in README
- First developer to implement acts as "Drift champion" and helps others

**Decision:** One-time learning investment. Drift pays off with type-safety and prevents runtime SQL errors.

---

### Risk 4: Riverpod Learning Curve
**Impact:** Developers unfamiliar with Riverpod might struggle  
**Mitigation:**
- Use code generation (riverpod_generator) to reduce boilerplate
- Provide clear examples in code comments
- Document provider patterns in ARCHITECTURE.md
- Link to Riverpod documentation in README
- Start with simple providers, add complexity gradually

**Decision:** Riverpod is industry-standard for Flutter. Learning it benefits developers long-term.

---

### Risk 5: Over-Engineering for Simple CRUD
**Impact:** Too much code for basic create/read/update/delete operations  
**Mitigation:**
- Accept initial overhead as investment in scalability
- Simplify Clean Architecture (no separate entities vs models when identical)
- Use code generation to reduce boilerplate
- Future modules reuse patterns (faster development)

**Decision:** Medical system requires robustness. Shortcuts in architecture create technical debt.

---

### Risk 6: Database Migrations in Production
**Impact:** Schema changes might break existing data  
**Mitigation:**
- Drift has built-in migration system (schemaVersion)
- Test migrations with real data before releasing
- Always write "up" migration (add fields with defaults, never delete)
- Keep migration history in code comments
- Document breaking changes in CHANGELOG

**Decision:** Start with schemaVersion = 1. Plan migrations carefully when schema changes.

---

### Risk 7: Offline-First Sync (Future)
**Impact:** Eventually need to sync local DB with backend  
**Mitigation:**
- Design schema with sync in mind (add `syncedAt` field later)
- Use UUIDs (not auto-increment IDs) for conflict resolution
- Plan for eventual consistency (local changes override server)
- Drift supports transactions for atomic updates

**Decision:** Sync is out of scope for this change. Architecture supports adding it later.

---

## Success Criteria

This change is considered **DONE** when:

### Functional Requirements ✅
- ✅ Can create new mascota with all required fields (nombre, especie, sexo, propietarioId)
- ✅ Can edit existing mascota (all fields except ID and propietarioId)
- ✅ Can soft delete mascota (sets estado = false, fechaBaja = now)
- ✅ Can view list of active mascotas (sorted by nombre)
- ✅ Can search mascotas by nombre (partial match, case-insensitive)
- ✅ Can filter mascotas by propietario
- ✅ Can view full mascota details (including propietario info)
- ✅ Cannot create mascota without valid propietario (validation error)
- ✅ Cannot create mascota with invalid data (validation errors shown in form)

### Technical Requirements ✅
- ✅ Database schema created and migrated (Drift)
- ✅ All use cases implemented with business logic
- ✅ Repository pattern implemented (interface + implementation)
- ✅ Riverpod providers wired correctly
- ✅ GoRouter navigation working
- ✅ Reactive forms validation working
- ✅ Data persists across app restarts
- ✅ Foreign key constraints enforced (propietarioId references Propietarios)

### Quality Requirements ✅
- ✅ Unit tests pass (80%+ coverage for domain layer)
- ✅ Widget tests pass (critical UI paths tested)
- ✅ Integration tests pass (database operations tested)
- ✅ No Flutter analyzer warnings
- ✅ Code formatted with `dart format`
- ✅ Documentation complete (README, ARCHITECTURE.md, inline comments)

### User Experience ✅
- ✅ Loading states shown during async operations
- ✅ Error messages are user-friendly (not technical exceptions)
- ✅ Form validation errors clear and actionable
- ✅ Empty states handled gracefully (no mascotas yet)
- ✅ Confirmation dialog for destructive actions (delete)
- ✅ App doesn't crash under normal usage

### Performance ✅
- ✅ List loads in < 1 second (with 100 mascotas)
- ✅ Search results appear in < 500ms
- ✅ Form submission completes in < 500ms
- ✅ No janky UI (60 fps maintained)

---

## Next Steps

### After Proposal Approval:

1. **Spec Phase** (sdd-spec):
   - Write detailed functional specifications
   - Define user scenarios (Given-When-Then format)
   - Specify all validation rules explicitly
   - Define error messages and edge cases
   - Create wireframes for each screen (optional but recommended)

2. **Design Phase** (sdd-design):
   - Detailed technical design (class diagrams, sequence diagrams)
   - Database schema with indexes and constraints
   - API contracts (if backend integration planned)
   - State management flow diagrams
   - Performance optimization strategies

3. **Tasks Phase** (sdd-tasks):
   - Break down implementation into small tasks (1-4 hours each)
   - Assign tasks to implementation phases
   - Define task dependencies
   - Create task checklists

4. **Apply Phase** (sdd-apply):
   - Implement tasks in batches
   - Run tests after each batch
   - Fix bugs incrementally
   - Document as you go

5. **Verify Phase** (sdd-verify):
   - Validate implementation against specs
   - Run full test suite
   - Check code quality (linting, formatting)
   - Test on real devices (iOS + Android)

6. **Archive Phase** (sdd-archive):
   - Close the change
   - Document learnings
   - Update project documentation
   - Plan next module (Propietarios or Historia Clínica)

---

## Approval Required

**User must review and approve this proposal before proceeding to the spec phase.**

**Key decisions to confirm:**
1. ✅ Clean Architecture (3 layers) - accept initial complexity for long-term maintainability?
2. ✅ Riverpod 2.x - accept learning curve for type-safety and testability?
3. ✅ SQLite + Drift - accept setup complexity for robustness and type-safe queries?
4. ✅ Reactive Forms - accept additional dependency for better form management?
5. ✅ GoRouter - accept setup for scalable navigation?
6. ✅ Photo upload deferred - accept placeholder images for MVP?
7. ✅ Mock Propietario repository - accept hardcoded test data until Propietarios module built?

**Alternative paths if decisions need revision:**
- If Clean Architecture too complex: simplify to feature-based folders (lose testability)
- If Drift too complex: use sqflite (lose type-safety)
- If Riverpod too complex: use Provider (lose DI and type-safety)
- If Reactive Forms overkill: use Flutter Form (harder to test)

**Next action:** User reviews proposal and either:
- **Approves** → proceed to `/sdd-ff gestion-pacientes-mascotas` (fast-forward to specs/design/tasks)
- **Requests changes** → revise proposal based on feedback
- **Rejects** → explore alternative architectural approach

---

**End of Proposal**
