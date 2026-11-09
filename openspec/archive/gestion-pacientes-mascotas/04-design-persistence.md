# Design: Gestión de Pacientes (Mascotas) - Persistence Layer

**Change:** gestion-pacientes-mascotas  
**Phase:** Design - Part 1 (Drift Persistence)  
**Date:** 2026-06-08  
**Status:** DRAFT  
**Author:** sdd-design agent  
**Previous Phase:** Proposal approved, Spec requirements completed

---

## Executive Summary

This document defines the technical design for the data persistence layer of the Mascota module using **Drift ORM** with **IndexedDB** as the backend for Flutter Web. The design focuses on type-safe database operations, referential integrity, and a scalable repository pattern that aligns with Clean Architecture principles.

**Key Design Decisions:**
- **Drift 2.19+** with code generation for compile-time query validation
- **IndexedDB** as the Web-compatible SQLite equivalent
- **DAO pattern** for database access abstraction
- **Type-safe queries** eliminating runtime SQL errors
- **Soft delete** strategy preserving historical data integrity
- **Migration-first** approach for schema evolution safety

**Scope:** This design covers ONLY the data layer persistence mechanics. Use cases (domain logic), UI components, and Riverpod providers are deferred to subsequent design documents.

---

## Architecture Overview

### Layer Responsibilities

```
┌─────────────────────────────────────────────────────────┐
│                   Presentation Layer                     │
│              (UI, Widgets, Riverpod Providers)          │
└─────────────────────────────────────────────────────────┘
                           │
                           │ Depends on
                           ▼
┌─────────────────────────────────────────────────────────┐
│                      Domain Layer                        │
│         (Entities, Use Cases, Repository Interfaces)    │
└─────────────────────────────────────────────────────────┘
                           │
                           │ Depends on
                           ▼
┌─────────────────────────────────────────────────────────┐
│                      Data Layer                          │
│    ┌─────────────────────────────────────────────┐     │
│    │        MascotaRepositoryImpl                 │     │
│    │   (converts Domain ↔ Data models)           │     │
│    └─────────────────────────────────────────────┘     │
│                        │                                 │
│                        ▼                                 │
│    ┌─────────────────────────────────────────────┐     │
│    │          MascotasDao                         │     │
│    │   (CRUD operations, type-safe queries)      │     │
│    └─────────────────────────────────────────────┘     │
│                        │                                 │
│                        ▼                                 │
│    ┌─────────────────────────────────────────────┐     │
│    │          AppDatabase (Drift)                 │     │
│    │   (schema, migrations, connection)          │     │
│    └─────────────────────────────────────────────┘     │
│                        │                                 │
│                        ▼                                 │
│              IndexedDB (Browser Storage)                │
└─────────────────────────────────────────────────────────┘
```

**Data Layer Responsibilities:**
- Implement repository interfaces defined in domain layer
- Translate domain entities to Drift data models and vice versa
- Execute type-safe SQL queries through Drift DAO
- Handle database errors and map to domain failures
- Manage transactions for complex multi-table operations
- Ensure referential integrity through foreign key constraints

**NOT in scope for this layer:**
- Business validation logic (belongs in domain use cases)
- State management (belongs in presentation layer)
- UI error handling (repositories return `Either<Failure, T>` or throw exceptions)

---

## Dependencies

### pubspec.yaml

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Drift ORM for type-safe database operations
  drift: ^2.19.0
  
  # Web backend for Drift (IndexedDB)
  drift_web: ^2.19.0
  
  # Functional programming (Either for error handling)
  dartz: ^0.10.1
  
  # UUID generation for primary keys
  uuid: ^4.4.0

dev_dependencies:
  # Code generation for Drift tables and DAOs
  drift_dev: ^2.19.0
  build_runner: ^2.4.9
  
  # Testing
  flutter_test:
    sdk: flutter
  mocktail: ^1.0.3
```

### Build Configuration

```yaml
# build.yaml (if custom configuration needed)
targets:
  $default:
    builders:
      drift_dev:
        options:
          # Generate data classes with custom names
          data_class_to_companions: true
          # Generate connect constructor for testing
          generate_connect_constructor: true
```

---

## Database Schema Design

### 1. Mascotas Table

The core table for patient (mascota) records with comprehensive audit and soft delete support.

```dart
import 'package:drift/drift.dart';

@DataClassName('MascotaData')
class Mascotas extends Table {
  // Primary Key
  TextColumn get id => text()
      .clientDefault(() => const Uuid().v4())();
  
  // Core Fields
  TextColumn get nombre => text()
      .withLength(min: 1, max: 50)();
  
  IntColumn get especie => intEnum<Especie>()();
  
  TextColumn get raza => text()
      .withLength(max: 50)
      .nullable()();
  
  IntColumn get sexo => intEnum<Sexo>()();
  
  DateTimeColumn get fechaNacimiento => dateTime()
      .nullable()();
  
  RealColumn get peso => real()
      .nullable()
      .check(peso.isBiggerOrEqualValue(0.01) & peso.isSmallerOrEqualValue(999.99))();
  
  TextColumn get fotoPath => text()
      .nullable()();
  
  // Foreign Key to Propietarios
  TextColumn get propietarioId => text()
      .customConstraint('NOT NULL REFERENCES propietarios(id) ON DELETE RESTRICT ON UPDATE CASCADE')();
  
  // Status and Audit Fields
  BoolColumn get estado => boolean()
      .withDefault(const Constant(true))();
  
  DateTimeColumn get fechaAlta => dateTime()
      .clientDefault(() => DateTime.now())();
  
  DateTimeColumn get fechaBaja => dateTime()
      .nullable()();
  
  @override
  Set<Column> get primaryKey => {id};
  
  @override
  List<String> get customConstraints => [
    // Unique constraint: same propietario cannot have two mascotas with identical nombre
    'UNIQUE(propietario_id, nombre)',
    // Check constraint: fechaBaja must be after fechaAlta
    'CHECK(fecha_baja IS NULL OR fecha_baja >= fecha_alta)',
  ];
}

// Enums for type-safe species and sex values
enum Especie {
  perro,
  gato,
  ave,
  reptil,
  roedor,
  otro,
}

enum Sexo {
  macho,
  hembra,
}
```

**Design Rationale:**

- **UUID Primary Key:** UUIDs enable offline-first architecture without ID collision risk when syncing across devices (future-proofing for mobile)
- **IntEnum for enums:** Drift stores enums as integers (0, 1, 2...) for efficiency while maintaining type safety in Dart code
- **Peso constraints:** `CHECK` ensures weight is between 0.01 kg (small rodent) and 999.99 kg (large animal like horse)
- **ON DELETE RESTRICT:** Prevents accidental deletion of a propietario who has active mascotas (referential integrity)
- **ON UPDATE CASCADE:** If propietarioId changes (rare), updates propagate to related mascotas
- **Soft delete fields:** `estado` boolean enables instant filtering, `fechaBaja` provides audit trail
- **clientDefault for timestamps:** Ensures dates are set in Dart code (client-side) for consistent timezone handling

---

### 2. Propietarios Table (Interface Contract)

Minimal table definition for foreign key relationship. Full design is out of scope but required for referential integrity.

```dart
@DataClassName('PropietarioData')
class Propietarios extends Table {
  // Primary Key
  TextColumn get id => text()
      .clientDefault(() => const Uuid().v4())();
  
  // Minimal fields for mascota relationship context
  TextColumn get nombre => text()
      .withLength(min: 1, max: 100)();
  
  TextColumn get apellido => text()
      .withLength(min: 1, max: 100)();
  
  TextColumn get telefono => text()
      .withLength(min: 8, max: 20)();
  
  TextColumn get email => text()
      .nullable()();
  
  BoolColumn get estado => boolean()
      .withDefault(const Constant(true))();
  
  DateTimeColumn get fechaAlta => dateTime()
      .clientDefault(() => DateTime.now())();
  
  DateTimeColumn get fechaBaja => dateTime()
      .nullable()();
  
  @override
  Set<Column> get primaryKey => {id};
}
```

**Design Notes:**
- This is an interface contract, not the complete Propietarios schema
- Ensures Mascotas table can reference propietario_id without circular dependencies
- Full Propietarios module will be designed in a separate change

---

### 3. Database Indexes

Strategic indexes for query performance optimization.

```dart
// Indexes are defined in the database class

@DriftDatabase(
  tables: [Mascotas, Propietarios],
  daos: [MascotasDao],
)
class AppDatabase extends _$AppDatabase {
  // ... connection and migration code ...
  
  @override
  int get schemaVersion => 1;
  
  // Define indexes for frequent query patterns
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      
      // Index for filtering by propietario (REQ-008, REQ-012)
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_mascotas_propietario 
        ON mascotas(propietario_id)
        WHERE estado = 1;
      ''');
      
      // Index for search by nombre (REQ-010)
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_mascotas_nombre 
        ON mascotas(nombre COLLATE NOCASE)
        WHERE estado = 1;
      ''');
      
      // Index for filtering active/inactive (REQ-009)
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_mascotas_estado 
        ON mascotas(estado, fecha_baja);
      ''');
      
      // Composite index for propietario + status queries
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_mascotas_propietario_estado 
        ON mascotas(propietario_id, estado);
      ''');
    },
  );
}
```

**Index Strategy:**

- **Partial indexes** (`WHERE estado = 1`): Reduces index size by excluding soft-deleted records from active search indexes
- **COLLATE NOCASE**: Case-insensitive sorting/searching for nombre field (supports REQ-010)
- **Composite indexes**: Optimizes queries that filter by multiple columns (propietario + estado)
- **Covering indexes**: Not used initially (premature optimization), can add later if query analysis shows benefit

**Performance Targets:**
- Search by nombre: < 50ms for 10,000 records
- Filter by propietario: < 30ms for 1,000 mascotas per propietario
- List all active: < 100ms for 50,000 records (pagination critical)

---

## Database Class and Connection

### AppDatabase Definition

```dart
import 'package:drift/drift.dart';
import 'package:drift/web.dart';
import 'package:veteproyecto/src/features/mascotas/data/models/enums.dart';
import 'package:veteproyecto/src/features/mascotas/data/models/tables.dart';
import 'package:veteproyecto/src/features/mascotas/data/daos/mascotas_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Mascotas, Propietarios],
  daos: [MascotasDao],
)
class AppDatabase extends _$AppDatabase {
  // Singleton pattern for global database instance
  AppDatabase._internal() : super(_openConnection());
  
  static final AppDatabase _instance = AppDatabase._internal();
  
  factory AppDatabase() => _instance;
  
  // Schema version - increment on any schema change
  @override
  int get schemaVersion => 1;
  
  // Migration strategy
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      // Create all tables
      await m.createAll();
      
      // Create indexes (see above)
      await _createIndexes();
      
      // Seed initial data if needed
      await _seedData();
    },
    
    onUpgrade: (Migrator m, int from, int to) async {
      // Handle migrations between schema versions
      await _runMigrations(m, from, to);
    },
    
    beforeOpen: (OpeningDetails details) async {
      // Enable foreign key constraints (critical for referential integrity)
      await customStatement('PRAGMA foreign_keys = ON;');
      
      // Logging for debugging (disable in production)
      if (details.wasCreated) {
        print('[AppDatabase] Database created at version ${details.versionNow}');
      }
      if (details.hadUpgrade) {
        print('[AppDatabase] Database upgraded from ${details.versionBefore} to ${details.versionNow}');
      }
    },
  );
  
  // Private helper: Create indexes
  Future<void> _createIndexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_mascotas_propietario 
      ON mascotas(propietario_id) WHERE estado = 1;
    ''');
    
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_mascotas_nombre 
      ON mascotas(nombre COLLATE NOCASE) WHERE estado = 1;
    ''');
    
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_mascotas_estado 
      ON mascotas(estado, fecha_baja);
    ''');
    
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_mascotas_propietario_estado 
      ON mascotas(propietario_id, estado);
    ''');
  }
  
  // Private helper: Seed initial data (optional)
  Future<void> _seedData() async {
    // Example: Create test propietario for development
    // Remove or guard with environment check in production
    final isDevelopment = const bool.fromEnvironment('DEVELOPMENT', defaultValue: false);
    
    if (isDevelopment) {
      await into(propietarios).insert(
        PropietariosCompanion.insert(
          nombre: 'Test',
          apellido: 'Owner',
          telefono: '1234567890',
        ),
      );
    }
  }
  
  // Private helper: Run migrations
  Future<void> _runMigrations(Migrator m, int from, int to) async {
    // Example migration pattern for future versions
    // if (from == 1 && to == 2) {
    //   await m.addColumn(mascotas, mascotas.microchipNumber);
    // }
    // if (from <= 2 && to == 3) {
    //   await m.createTable(vacunas);
    // }
  }
}

// Web-specific connection using IndexedDB
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    // Use WebDatabase for Flutter Web
    final db = WebDatabase('vete_db', logStatements: true);
    return db;
  });
}
```

**Design Decisions:**

- **Singleton pattern:** Ensures single database connection across app lifecycle (critical for transaction integrity)
- **LazyDatabase:** Defers connection until first query (faster app startup)
- **PRAGMA foreign_keys = ON:** IndexedDB does NOT enforce foreign keys by default; must be enabled explicitly
- **logStatements:** Enabled for development, disable in production to reduce overhead
- **beforeOpen hook:** Runs before any query executes, ensures constraints are active
- **Seed data:** Guarded by environment flag to prevent test data in production

---

### Web Connection Strategy

**IndexedDB Backend:**
```dart
import 'package:drift/web.dart';

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final db = WebDatabase(
      'vete_db',              // IndexedDB database name
      logStatements: true,    // Log queries in dev mode
    );
    
    return db;
  });
}
```

**Key Points:**
- **WebDatabase class:** Drift's web adapter, translates Drift queries to IndexedDB operations
- **Database name:** 'vete_db' — stored in browser's IndexedDB (persistent across sessions)
- **Storage limits:** IndexedDB quota varies by browser (~50MB to unlimited). Check quota status in production:
  ```dart
  // Check storage quota (optional monitoring)
  if (navigator.storage != null) {
    final estimate = await navigator.storage.estimate();
    print('Storage used: ${estimate.usage} / ${estimate.quota}');
  }
  ```

**Error Handling for Quota Exceeded:**
```dart
// Wrap database operations in try-catch
try {
  await database.mascotasDao.createMascota(mascota);
} on DriftWrappedException catch (e) {
  if (e.cause.toString().contains('QuotaExceededError')) {
    // Handle storage limit error
    throw StorageQuotaExceededException();
  }
  rethrow;
}
```

---

## DAO (Data Access Object) Design

### MascotasDao Implementation

Complete DAO with type-safe CRUD operations and complex queries.

```dart
import 'package:drift/drift.dart';
import 'package:veteproyecto/src/core/database/app_database.dart';
import 'package:veteproyecto/src/features/mascotas/data/models/tables.dart';

part 'mascotas_dao.g.dart';

@DriftAccessor(tables: [Mascotas, Propietarios])
class MascotasDao extends DatabaseAccessor<AppDatabase> with _$MascotasDaoMixin {
  MascotasDao(AppDatabase db) : super(db);
  
  // ==================== CREATE ====================
  
  /// Creates a new mascota record.
  /// Throws [SqliteException] if unique constraint violated (duplicate nombre + propietarioId).
  Future<MascotaData> createMascota(MascotasCompanion mascota) async {
    final id = await into(mascotas).insert(mascota);
    
    // Return the inserted record
    return (select(mascotas)..where((m) => m.id.equals(id))).getSingle();
  }
  
  // ==================== READ ====================
  
  /// Gets a single mascota by ID.
  /// Returns null if not found.
  Future<MascotaData?> getMascotaById(String id) {
    return (select(mascotas)..where((m) => m.id.equals(id))).getSingleOrNull();
  }
  
  /// Watches all active mascotas (estado = true), ordered by nombre.
  /// Returns a Stream that updates automatically when data changes.
  Stream<List<MascotaData>> watchAllActiveMascotas() {
    return (select(mascotas)
          ..where((m) => m.estado.equals(true))
          ..orderBy([
            (m) => OrderingTerm.asc(m.nombre),
          ]))
        .watch();
  }
  
  /// Gets paginated list of active mascotas.
  /// Use for infinite scroll or pagination.
  Future<List<MascotaData>> getActiveMascotasPaginated({
    required int limit,
    required int offset,
  }) {
    return (select(mascotas)
          ..where((m) => m.estado.equals(true))
          ..orderBy([
            (m) => OrderingTerm.asc(m.nombre),
          ])
          ..limit(limit, offset: offset))
        .get();
  }
  
  /// Watches mascotas for a specific propietario.
  /// Updates automatically when mascotas are added/removed for this propietario.
  Stream<List<MascotaData>> watchMascotasByPropietario(String propietarioId) {
    return (select(mascotas)
          ..where((m) => m.propietarioId.equals(propietarioId))
          ..where((m) => m.estado.equals(true))
          ..orderBy([
            (m) => OrderingTerm.asc(m.nombre),
          ]))
        .watch();
  }
  
  /// Gets all inactive mascotas (soft deleted).
  Future<List<MascotaData>> getInactiveMascotas() {
    return (select(mascotas)
          ..where((m) => m.estado.equals(false))
          ..orderBy([
            (m) => OrderingTerm.desc(m.fechaBaja),
          ]))
        .get();
  }
  
  /// Counts total active mascotas.
  Future<int> countActiveMascotas() {
    final query = selectOnly(mascotas)
      ..where(mascotas.estado.equals(true))
      ..addColumns([mascotas.id.count()]);
    
    return query.map((row) => row.read(mascotas.id.count())!).getSingle();
  }
  
  /// Counts mascotas for a specific propietario.
  Future<int> countMascotasByPropietario(String propietarioId) {
    final query = selectOnly(mascotas)
      ..where(mascotas.propietarioId.equals(propietarioId))
      ..where(mascotas.estado.equals(true))
      ..addColumns([mascotas.id.count()]);
    
    return query.map((row) => row.read(mascotas.id.count())!).getSingle();
  }
  
  // ==================== UPDATE ====================
  
  /// Updates an existing mascota.
  /// Returns true if updated, false if mascota not found.
  Future<bool> updateMascota(MascotasCompanion mascota) async {
    if (mascota.id.present) {
      final count = await (update(mascotas)
            ..where((m) => m.id.equals(mascota.id.value)))
          .write(mascota);
      
      return count > 0;
    }
    
    return false;
  }
  
  // ==================== SOFT DELETE ====================
  
  /// Performs soft delete: sets estado = false, fechaBaja = now.
  /// Returns true if deleted, false if mascota not found.
  Future<bool> softDeleteMascota(String id) async {
    final count = await (update(mascotas)..where((m) => m.id.equals(id)))
        .write(
      MascotasCompanion(
        estado: const Value(false),
        fechaBaja: Value(DateTime.now()),
      ),
    );
    
    return count > 0;
  }
  
  /// Reactivates a soft-deleted mascota: sets estado = true, fechaBaja = null.
  /// Returns true if reactivated, false if mascota not found.
  Future<bool> reactivateMascota(String id) async {
    final count = await (update(mascotas)..where((m) => m.id.equals(id)))
        .write(
      const MascotasCompanion(
        estado: Value(true),
        fechaBaja: Value(null),
      ),
    );
    
    return count > 0;
  }
  
  // ==================== SEARCH ====================
  
  /// Searches active mascotas by nombre (case-insensitive partial match).
  /// Example: query "max" matches "Max", "Maximus", "Maxi".
  Future<List<MascotaData>> searchMascotasByNombre(String query) {
    final pattern = '%${query.toLowerCase()}%';
    
    return (select(mascotas)
          ..where((m) => m.nombre.lower().like(pattern))
          ..where((m) => m.estado.equals(true))
          ..orderBy([
            (m) => OrderingTerm.asc(m.nombre),
          ]))
        .get();
  }
  
  /// Searches mascotas by ID (exact or prefix match).
  /// Used for direct lookup or autocomplete.
  Future<List<MascotaData>> searchMascotasById(String query) {
    return (select(mascotas)
          ..where((m) => m.id.like('$query%'))
          ..limit(10))
        .get();
  }
  
  /// Searches mascotas by propietario nombre or apellido (case-insensitive).
  /// Performs JOIN with propietarios table.
  Future<List<MascotaWithPropietario>> searchMascotasByPropietarioNombre(
      String query) {
    final pattern = '%${query.toLowerCase()}%';
    
    final joinQuery = select(mascotas).join([
      innerJoin(
        propietarios,
        propietarios.id.equalsExp(mascotas.propietarioId),
      ),
    ])
      ..where(
        (propietarios.nombre.lower().like(pattern)) |
            (propietarios.apellido.lower().like(pattern)),
      )
      ..where(mascotas.estado.equals(true))
      ..orderBy([
        OrderingTerm.asc(mascotas.nombre),
      ]);
    
    return joinQuery.map((row) {
      return MascotaWithPropietario(
        mascota: row.readTable(mascotas),
        propietario: row.readTable(propietarios),
      );
    }).get();
  }
  
  // ==================== COMPLEX QUERIES ====================
  
  /// Gets mascota with propietario data (JOIN).
  /// Used for detail views (REQ-006).
  Future<MascotaWithPropietario?> getMascotaWithPropietario(String id) {
    final query = select(mascotas).join([
      innerJoin(
        propietarios,
        propietarios.id.equalsExp(mascotas.propietarioId),
      ),
    ])
      ..where(mascotas.id.equals(id));
    
    return query
        .map((row) => MascotaWithPropietario(
              mascota: row.readTable(mascotas),
              propietario: row.readTable(propietarios),
            ))
        .getSingleOrNull();
  }
  
  /// Watches mascotas with propietario data for a list view.
  /// Returns Stream<List<MascotaWithPropietario>>.
  Stream<List<MascotaWithPropietario>> watchMascotasWithPropietarios() {
    final query = select(mascotas).join([
      innerJoin(
        propietarios,
        propietarios.id.equalsExp(mascotas.propietarioId),
      ),
    ])
      ..where(mascotas.estado.equals(true))
      ..orderBy([
        OrderingTerm.asc(mascotas.nombre),
      ]);
    
    return query
        .map((row) => MascotaWithPropietario(
              mascota: row.readTable(mascotas),
              propietario: row.readTable(propietarios),
            ))
        .watch();
  }
  
  // ==================== TRANSACTIONS ====================
  
  /// Example: Create mascota with propietario in a single transaction.
  /// Ensures atomicity: both succeed or both fail.
  Future<MascotaData> createMascotaWithPropietario({
    required PropietariosCompanion propietario,
    required MascotasCompanion mascota,
  }) async {
    return await transaction(() async {
      // 1. Create propietario
      final propietarioId = await into(propietarios).insert(propietario);
      
      // 2. Create mascota with the new propietarioId
      final mascotaWithPropietarioId = mascota.copyWith(
        propietarioId: Value(propietarioId),
      );
      
      final mascotaId = await into(mascotas).insert(mascotaWithPropietarioId);
      
      // 3. Return the created mascota
      return (select(mascotas)..where((m) => m.id.equals(mascotaId)))
          .getSingle();
    });
  }
}

// ==================== HELPER CLASSES ====================

/// Result class for JOIN queries that include mascota + propietario data.
class MascotaWithPropietario {
  final MascotaData mascota;
  final PropietarioData propietario;
  
  MascotaWithPropietario({
    required this.mascota,
    required this.propietario,
  });
  
  /// Convenience getter for propietario full name.
  String get propietarioNombreCompleto => 
      '${propietario.nombre} ${propietario.apellido}';
}
```

**Design Rationale:**

- **watch() vs get():** `watch()` returns a Stream that auto-updates when data changes (perfect for reactive UI). `get()` returns Future for one-time queries.
- **Pagination methods:** Separate paginated methods prevent loading 10,000+ records at once (performance)
- **Case-insensitive search:** `.lower().like()` ensures "Max" matches "max", "MAX", "Maximus"
- **JOIN queries:** Return custom result classes (`MascotaWithPropietario`) for complex queries
- **Transaction support:** `transaction()` ensures atomic multi-table operations
- **Count queries:** Use `selectOnly` + `count()` for efficient counting without loading full rows

---

## Repository Implementation Pattern

### Repository Interface (Domain Layer)

```dart
// lib/src/features/mascotas/domain/repositories/mascota_repository.dart

import 'package:dartz/dartz.dart';
import 'package:veteproyecto/src/core/error/failures.dart';
import 'package:veteproyecto/src/features/mascotas/domain/entities/mascota.dart';

abstract class MascotaRepository {
  /// Creates a new mascota.
  /// Returns Right(Mascota) on success, Left(Failure) on error.
  Future<Either<Failure, Mascota>> create(Mascota mascota);
  
  /// Updates an existing mascota.
  /// Returns Right(Mascota) on success, Left(Failure) on error.
  Future<Either<Failure, Mascota>> update(Mascota mascota);
  
  /// Soft deletes a mascota by ID.
  /// Returns Right(void) on success, Left(Failure) on error.
  Future<Either<Failure, void>> delete(String id);
  
  /// Reactivates a soft-deleted mascota.
  /// Returns Right(Mascota) on success, Left(Failure) on error.
  Future<Either<Failure, Mascota>> reactivate(String id);
  
  /// Gets a mascota by ID.
  /// Returns Right(Mascota) on success, Left(Failure) on error (not found or database error).
  Future<Either<Failure, Mascota>> getById(String id);
  
  /// Watches all active mascotas.
  /// Returns Stream<Either<Failure, List<Mascota>>>.
  Stream<Either<Failure, List<Mascota>>> watchAll();
  
  /// Watches mascotas for a specific propietario.
  Stream<Either<Failure, List<Mascota>>> watchByPropietario(String propietarioId);
  
  /// Searches mascotas by nombre.
  Future<Either<Failure, List<Mascota>>> searchByNombre(String query);
  
  /// Gets paginated mascotas.
  Future<Either<Failure, List<Mascota>>> getPaginated({
    required int limit,
    required int offset,
  });
}
```

### Repository Implementation (Data Layer)

```dart
// lib/src/features/mascotas/data/repositories/mascota_repository_impl.dart

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' as drift;
import 'package:veteproyecto/src/core/error/failures.dart';
import 'package:veteproyecto/src/features/mascotas/data/daos/mascotas_dao.dart';
import 'package:veteproyecto/src/features/mascotas/data/models/mascota_mapper.dart';
import 'package:veteproyecto/src/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/src/features/mascotas/domain/repositories/mascota_repository.dart';

class MascotaRepositoryImpl implements MascotaRepository {
  final MascotasDao _dao;
  final MascotaMapper _mapper;
  
  MascotaRepositoryImpl(this._dao, this._mapper);
  
  @override
  Future<Either<Failure, Mascota>> create(Mascota mascota) async {
    try {
      // Convert domain entity to Drift companion
      final companion = _mapper.toCompanion(mascota);
      
      // Insert into database
      final mascotaData = await _dao.createMascota(companion);
      
      // Convert Drift model back to domain entity
      final createdMascota = _mapper.toDomain(mascotaData);
      
      return Right(createdMascota);
    } on drift.SqliteException catch (e) {
      // Handle unique constraint violation (duplicate nombre + propietarioId)
      if (e.extendedResultCode == 2067) {
        return Left(UniqueConstraintFailure(
          'Ya existe una mascota con ese nombre para este propietario',
        ));
      }
      
      // Handle foreign key constraint violation (invalid propietarioId)
      if (e.extendedResultCode == 787) {
        return Left(ForeignKeyConstraintFailure(
          'El propietario especificado no existe',
        ));
      }
      
      return Left(DatabaseFailure(e.toString()));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
  
  @override
  Future<Either<Failure, Mascota>> update(Mascota mascota) async {
    try {
      final companion = _mapper.toCompanion(mascota);
      final success = await _dao.updateMascota(companion);
      
      if (!success) {
        return Left(NotFoundFailure('Mascota no encontrada'));
      }
      
      // Fetch updated record to ensure consistency
      final updatedData = await _dao.getMascotaById(mascota.id);
      
      if (updatedData == null) {
        return Left(DatabaseFailure('Error al recuperar mascota actualizada'));
      }
      
      return Right(_mapper.toDomain(updatedData));
    } on drift.SqliteException catch (e) {
      if (e.extendedResultCode == 2067) {
        return Left(UniqueConstraintFailure(
          'Ya existe otra mascota con ese nombre para este propietario',
        ));
      }
      
      return Left(DatabaseFailure(e.toString()));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
  
  @override
  Future<Either<Failure, void>> delete(String id) async {
    try {
      final success = await _dao.softDeleteMascota(id);
      
      if (!success) {
        return Left(NotFoundFailure('Mascota no encontrada'));
      }
      
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
  
  @override
  Future<Either<Failure, Mascota>> reactivate(String id) async {
    try {
      final success = await _dao.reactivateMascota(id);
      
      if (!success) {
        return Left(NotFoundFailure('Mascota no encontrada'));
      }
      
      final mascotaData = await _dao.getMascotaById(id);
      
      if (mascotaData == null) {
        return Left(DatabaseFailure('Error al recuperar mascota reactivada'));
      }
      
      return Right(_mapper.toDomain(mascotaData));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
  
  @override
  Future<Either<Failure, Mascota>> getById(String id) async {
    try {
      final mascotaData = await _dao.getMascotaById(id);
      
      if (mascotaData == null) {
        return Left(NotFoundFailure('Mascota no encontrada'));
      }
      
      return Right(_mapper.toDomain(mascotaData));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
  
  @override
  Stream<Either<Failure, List<Mascota>>> watchAll() {
    try {
      return _dao.watchAllActiveMascotas().map((mascotasData) {
        final mascotas = mascotasData.map(_mapper.toDomain).toList();
        return Right<Failure, List<Mascota>>(mascotas);
      }).handleError((error) {
        return Left<Failure, List<Mascota>>(DatabaseFailure(error.toString()));
      });
    } catch (e) {
      return Stream.value(Left(DatabaseFailure(e.toString())));
    }
  }
  
  @override
  Stream<Either<Failure, List<Mascota>>> watchByPropietario(
      String propietarioId) {
    try {
      return _dao.watchMascotasByPropietario(propietarioId).map((mascotasData) {
        final mascotas = mascotasData.map(_mapper.toDomain).toList();
        return Right<Failure, List<Mascota>>(mascotas);
      }).handleError((error) {
        return Left<Failure, List<Mascota>>(DatabaseFailure(error.toString()));
      });
    } catch (e) {
      return Stream.value(Left(DatabaseFailure(e.toString())));
    }
  }
  
  @override
  Future<Either<Failure, List<Mascota>>> searchByNombre(String query) async {
    try {
      // Validate query length (prevent full table scan)
      if (query.trim().isEmpty || query.trim().length < 2) {
        return Left(ValidationFailure(
          'La búsqueda debe tener al menos 2 caracteres',
        ));
      }
      
      final mascotasData = await _dao.searchMascotasByNombre(query);
      final mascotas = mascotasData.map(_mapper.toDomain).toList();
      
      return Right(mascotas);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
  
  @override
  Future<Either<Failure, List<Mascota>>> getPaginated({
    required int limit,
    required int offset,
  }) async {
    try {
      // Validate pagination parameters
      if (limit <= 0 || offset < 0) {
        return Left(ValidationFailure('Parámetros de paginación inválidos'));
      }
      
      final mascotasData = await _dao.getActiveMascotasPaginated(
        limit: limit,
        offset: offset,
      );
      final mascotas = mascotasData.map(_mapper.toDomain).toList();
      
      return Right(mascotas);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }
}
```

**Design Rationale:**

- **Either<Failure, T> pattern:** Explicit error handling without exceptions bubbling up to UI
- **Mapper separation:** Keeps domain entities clean, decouples Drift models from business logic
- **Error code mapping:** Translates SQLite error codes to domain-specific failures
- **Validation at repository level:** Basic validation (query length, pagination params) before database access
- **Stream error handling:** `.handleError()` converts stream errors to `Left(Failure)`

---

### Entity Mapper

```dart
// lib/src/features/mascotas/data/models/mascota_mapper.dart

import 'package:drift/drift.dart';
import 'package:veteproyecto/src/features/mascotas/data/models/tables.dart';
import 'package:veteproyecto/src/features/mascotas/domain/entities/mascota.dart';

class MascotaMapper {
  /// Converts Drift data model to domain entity.
  Mascota toDomain(MascotaData data) {
    return Mascota(
      id: data.id,
      nombre: data.nombre,
      especie: _mapEspecie(data.especie),
      raza: data.raza,
      sexo: _mapSexo(data.sexo),
      fechaNacimiento: data.fechaNacimiento,
      peso: data.peso,
      fotoPath: data.fotoPath,
      propietarioId: data.propietarioId,
      estado: data.estado,
      fechaAlta: data.fechaAlta,
      fechaBaja: data.fechaBaja,
    );
  }
  
  /// Converts domain entity to Drift companion (for insert/update).
  MascotasCompanion toCompanion(Mascota mascota) {
    return MascotasCompanion(
      id: Value(mascota.id),
      nombre: Value(mascota.nombre),
      especie: Value(_mapEspecieToInt(mascota.especie)),
      raza: Value(mascota.raza),
      sexo: Value(_mapSexoToInt(mascota.sexo)),
      fechaNacimiento: Value(mascota.fechaNacimiento),
      peso: Value(mascota.peso),
      fotoPath: Value(mascota.fotoPath),
      propietarioId: Value(mascota.propietarioId),
      estado: Value(mascota.estado),
      fechaAlta: Value(mascota.fechaAlta),
      fechaBaja: Value(mascota.fechaBaja),
    );
  }
  
  // Enum mappings (Drift IntEnum <-> Domain String Enum)
  
  String _mapEspecie(Especie especie) {
    switch (especie) {
      case Especie.perro:
        return 'Perro';
      case Especie.gato:
        return 'Gato';
      case Especie.ave:
        return 'Ave';
      case Especie.reptil:
        return 'Reptil';
      case Especie.roedor:
        return 'Roedor';
      case Especie.otro:
        return 'Otro';
    }
  }
  
  Especie _mapEspecieToInt(String especie) {
    switch (especie.toLowerCase()) {
      case 'perro':
        return Especie.perro;
      case 'gato':
        return Especie.gato;
      case 'ave':
        return Especie.ave;
      case 'reptil':
        return Especie.reptil;
      case 'roedor':
        return Especie.roedor;
      default:
        return Especie.otro;
    }
  }
  
  String _mapSexo(Sexo sexo) {
    switch (sexo) {
      case Sexo.macho:
        return 'Macho';
      case Sexo.hembra:
        return 'Hembra';
    }
  }
  
  Sexo _mapSexoToInt(String sexo) {
    switch (sexo.toLowerCase()) {
      case 'macho':
        return Sexo.macho;
      case 'hembra':
        return Sexo.hembra;
      default:
        throw ArgumentError('Sexo inválido: $sexo');
    }
  }
}
```

---

## Migration Strategy

### Version History

| Version | Description | Changes |
|---------|-------------|---------|
| 1 | Initial schema | `mascotas` and `propietarios` tables, indexes, constraints |
| 2 (future) | Add microchip field | `ALTER TABLE mascotas ADD COLUMN microchip TEXT` |
| 3 (future) | Add vacunas module | New `vacunas` table with FK to mascotas |

### Migration Execution

```dart
@override
MigrationStrategy get migration => MigrationStrategy(
  onCreate: (Migrator m) async {
    // Initial schema creation
    await m.createAll();
    await _createIndexes();
  },
  
  onUpgrade: (Migrator m, int from, int to) async {
    // Version 1 → 2: Add microchip field
    if (from == 1 && to == 2) {
      await m.addColumn(mascotas, mascotas.microchipNumber);
    }
    
    // Version 2 → 3: Add vacunas table
    if (from == 2 && to == 3) {
      await m.createTable(vacunas);
      
      // Add index for mascota_id FK
      await customStatement('''
        CREATE INDEX idx_vacunas_mascota 
        ON vacunas(mascota_id);
      ''');
    }
    
    // Multi-version jump: 1 → 3
    if (from == 1 && to == 3) {
      // Apply all intermediate migrations in sequence
      await m.addColumn(mascotas, mascotas.microchipNumber);
      await m.createTable(vacunas);
      await customStatement('''
        CREATE INDEX idx_vacunas_mascota 
        ON vacunas(mascota_id);
      ''');
    }
  },
);
```

### Migration Best Practices

1. **Never remove migrations:** Keep all historical migrations for users upgrading from old versions
2. **Test multi-version jumps:** Users may skip versions (v1 → v3), test all paths
3. **Backup before migration:** Implement export/import for critical data
4. **Default values for new columns:** Use `.withDefault()` or `.nullable()` to prevent breaking existing rows
5. **Verify foreign keys:** After schema changes, run `PRAGMA foreign_key_check;`

---

## Testing Strategy

### 1. Unit Tests (In-Memory Database)

```dart
// test/features/mascotas/data/daos/mascotas_dao_test.dart

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/src/core/database/app_database.dart';

void main() {
  late AppDatabase database;
  late MascotasDao dao;
  
  setUp(() {
    // Create in-memory database for testing
    database = AppDatabase.forTesting(NativeDatabase.memory());
    dao = database.mascotasDao;
  });
  
  tearDown(() async {
    await database.close();
  });
  
  group('MascotasDao', () {
    test('createMascota inserts record and returns data', () async {
      // Arrange
      final propietario = PropietariosCompanion.insert(
        nombre: 'John',
        apellido: 'Doe',
        telefono: '1234567890',
      );
      final propietarioId = await database.into(database.propietarios).insert(propietario);
      
      final mascota = MascotasCompanion.insert(
        nombre: 'Max',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: propietarioId,
      );
      
      // Act
      final result = await dao.createMascota(mascota);
      
      // Assert
      expect(result.nombre, 'Max');
      expect(result.especie, Especie.perro);
      expect(result.estado, true);
      expect(result.fechaAlta, isNotNull);
    });
    
    test('createMascota throws on duplicate nombre + propietarioId', () async {
      // Arrange: Create propietario and first mascota
      final propietario = PropietariosCompanion.insert(
        nombre: 'John',
        apellido: 'Doe',
        telefono: '1234567890',
      );
      final propietarioId = await database.into(database.propietarios).insert(propietario);
      
      final mascota = MascotasCompanion.insert(
        nombre: 'Max',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: propietarioId,
      );
      await dao.createMascota(mascota);
      
      // Act & Assert: Attempt to create duplicate
      expect(
        () => dao.createMascota(mascota),
        throwsA(isA<SqliteException>()),
      );
    });
    
    test('softDeleteMascota sets estado to false and fechaBaja', () async {
      // Arrange
      final propietario = PropietariosCompanion.insert(
        nombre: 'John',
        apellido: 'Doe',
        telefono: '1234567890',
      );
      final propietarioId = await database.into(database.propietarios).insert(propietario);
      
      final mascota = MascotasCompanion.insert(
        nombre: 'Max',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: propietarioId,
      );
      final mascotaData = await dao.createMascota(mascota);
      
      // Act
      final result = await dao.softDeleteMascota(mascotaData.id);
      
      // Assert
      expect(result, true);
      
      final deleted = await dao.getMascotaById(mascotaData.id);
      expect(deleted!.estado, false);
      expect(deleted.fechaBaja, isNotNull);
    });
    
    test('searchMascotasByNombre returns case-insensitive partial matches', () async {
      // Arrange: Create propietario and multiple mascotas
      final propietario = PropietariosCompanion.insert(
        nombre: 'John',
        apellido: 'Doe',
        telefono: '1234567890',
      );
      final propietarioId = await database.into(database.propietarios).insert(propietario);
      
      await dao.createMascota(MascotasCompanion.insert(
        nombre: 'Max',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: propietarioId,
      ));
      
      await dao.createMascota(MascotasCompanion.insert(
        nombre: 'Maximus',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: propietarioId,
      ));
      
      await dao.createMascota(MascotasCompanion.insert(
        nombre: 'Buddy',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: propietarioId,
      ));
      
      // Act
      final results = await dao.searchMascotasByNombre('max');
      
      // Assert
      expect(results.length, 2);
      expect(results.map((m) => m.nombre), containsAll(['Max', 'Maximus']));
    });
  });
}

// Extension for testing database
extension AppDatabaseTesting on AppDatabase {
  static AppDatabase forTesting(QueryExecutor executor) {
    return AppDatabase._internal()..executor = executor;
  }
}
```

### 2. Integration Tests (Real IndexedDB in Browser)

```dart
// integration_test/mascotas_crud_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:veteproyecto/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  group('Mascotas CRUD Integration Tests', () {
    testWidgets('Create mascota persists to IndexedDB', (tester) async {
      // Launch app
      app.main();
      await tester.pumpAndSettle();
      
      // Navigate to create mascota form
      await tester.tap(find.text('Nueva Mascota'));
      await tester.pumpAndSettle();
      
      // Fill form
      await tester.enterText(find.byKey(Key('nombre_field')), 'Max');
      await tester.tap(find.byKey(Key('especie_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perro'));
      await tester.pumpAndSettle();
      
      // Submit
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      
      // Verify mascota appears in list
      expect(find.text('Max'), findsOneWidget);
      
      // Restart app to verify persistence
      await tester.restartAndRestore();
      await tester.pumpAndSettle();
      
      // Verify mascota still exists
      expect(find.text('Max'), findsOneWidget);
    });
  });
}
```

### 3. Repository Tests (Mock DAO)

```dart
// test/features/mascotas/data/repositories/mascota_repository_impl_test.dart

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/src/core/error/failures.dart';
import 'package:veteproyecto/src/features/mascotas/data/daos/mascotas_dao.dart';
import 'package:veteproyecto/src/features/mascotas/data/models/mascota_mapper.dart';
import 'package:veteproyecto/src/features/mascotas/data/repositories/mascota_repository_impl.dart';
import 'package:veteproyecto/src/features/mascotas/domain/entities/mascota.dart';

class MockMascotasDao extends Mock implements MascotasDao {}

void main() {
  late MascotaRepositoryImpl repository;
  late MockMascotasDao mockDao;
  late MascotaMapper mapper;
  
  setUp(() {
    mockDao = MockMascotasDao();
    mapper = MascotaMapper();
    repository = MascotaRepositoryImpl(mockDao, mapper);
  });
  
  group('MascotaRepositoryImpl', () {
    test('create returns Right(Mascota) on success', () async {
      // Arrange
      final mascota = Mascota(
        id: '1',
        nombre: 'Max',
        especie: 'Perro',
        sexo: 'Macho',
        propietarioId: 'prop-1',
        estado: true,
        fechaAlta: DateTime.now(),
      );
      
      final mascotaData = MascotaData(
        id: '1',
        nombre: 'Max',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-1',
        estado: true,
        fechaAlta: DateTime.now(),
      );
      
      when(() => mockDao.createMascota(any())).thenAnswer((_) async => mascotaData);
      
      // Act
      final result = await repository.create(mascota);
      
      // Assert
      expect(result, isA<Right>());
      result.fold(
        (failure) => fail('Should return Right'),
        (createdMascota) => expect(createdMascota.nombre, 'Max'),
      );
      
      verify(() => mockDao.createMascota(any())).called(1);
    });
    
    test('create returns Left(UniqueConstraintFailure) on duplicate', () async {
      // Arrange
      final mascota = Mascota(
        id: '1',
        nombre: 'Max',
        especie: 'Perro',
        sexo: 'Macho',
        propietarioId: 'prop-1',
        estado: true,
        fechaAlta: DateTime.now(),
      );
      
      when(() => mockDao.createMascota(any())).thenThrow(
        SqliteException(2067, 'UNIQUE constraint failed'),
      );
      
      // Act
      final result = await repository.create(mascota);
      
      // Assert
      expect(result, isA<Left>());
      result.fold(
        (failure) => expect(failure, isA<UniqueConstraintFailure>()),
        (_) => fail('Should return Left'),
      );
    });
  });
}
```

---

## Error Handling Strategy

### Failure Hierarchy

```dart
// lib/src/core/error/failures.dart

abstract class Failure {
  final String message;
  
  Failure(this.message);
}

class DatabaseFailure extends Failure {
  DatabaseFailure(String message) : super(message);
}

class UniqueConstraintFailure extends Failure {
  UniqueConstraintFailure(String message) : super(message);
}

class ForeignKeyConstraintFailure extends Failure {
  ForeignKeyConstraintFailure(String message) : super(message);
}

class NotFoundFailure extends Failure {
  NotFoundFailure(String message) : super(message);
}

class ValidationFailure extends Failure {
  ValidationFailure(String message) : super(message);
}

class StorageQuotaExceededException extends Failure {
  StorageQuotaExceededException() 
      : super('Espacio de almacenamiento insuficiente. Libere espacio en el navegador.');
}
```

---

## Performance Considerations

### Query Optimization

1. **Use indexes:** All frequent query patterns have dedicated indexes
2. **Pagination:** Always paginate large result sets (REQ-007)
3. **Streaming:** Use `watch()` for reactive UI, `get()` for one-time queries
4. **Batching:** Use transactions for multiple inserts/updates

### Monitoring

```dart
// Log slow queries in development
@override
int get schemaVersion => 1;

@override
QueryExecutor get executor {
  final base = super.executor;
  
  // Wrap executor to log slow queries
  return base.doWhenOpened((e) async {
    await e.runCustom('PRAGMA query_only = OFF;');
  });
}
```

---

## Next Steps

This design document completes the **persistence layer** specification. Remaining design work:

1. **Use Cases Design (Domain Layer):** Business logic for CRUD operations with validation rules (REQ-013 to REQ-016)
2. **UI Design (Presentation Layer):** Screens, forms, responsive layouts (deferred to separate document)
3. **Riverpod Providers Design:** State management and dependency injection wiring
4. **Photo Upload Design:** Storage strategy for `fotoPath` field (REQ-019, REQ-020)

---

## ADRs (Architectural Decision Records)

### ADR-001: Drift over sqflite

**Context:** Need type-safe database operations with migration support.

**Decision:** Use Drift instead of raw sqflite.

**Rationale:**
- Compile-time query validation eliminates runtime SQL errors
- Auto-generated type-safe Dart code reduces boilerplate
- Built-in migration system prevents data loss on schema changes
- Excellent developer experience with reactive streams

**Tradeoffs:**
- ✅ Eliminates entire class of SQL bugs
- ❌ Steeper learning curve
- ❌ Code generation adds build step

**Status:** Accepted

---

### ADR-002: IndexedDB for Web

**Context:** Flutter Web does not support SQLite directly.

**Decision:** Use Drift's WebDatabase backend (IndexedDB).

**Rationale:**
- IndexedDB is the only persistent storage API in browsers with transaction support
- Drift abstracts the differences between SQLite (mobile) and IndexedDB (web)
- Same Dart code works across platforms

**Tradeoffs:**
- ✅ Cross-platform compatibility
- ❌ IndexedDB has weaker foreign key enforcement (must enable via PRAGMA)
- ❌ Storage quota limits (mitigated by monitoring)

**Status:** Accepted

---

### ADR-003: Soft Delete Strategy

**Context:** Need to preserve historical data while hiding inactive records.

**Decision:** Use soft delete (estado + fechaBaja) instead of physical deletion.

**Rationale:**
- Medical records require audit trails
- Soft delete preserves referential integrity (mascotas referenced by citas/historia)
- Enables "undo" functionality

**Tradeoffs:**
- ✅ Data preservation
- ❌ Indexes grow larger (mitigated by partial indexes)
- ❌ Must filter `estado = true` in all queries (enforced by DAO)

**Status:** Accepted

---

## Glossary

- **DAO:** Data Access Object - encapsulates database CRUD operations
- **Companion:** Drift's insert/update object with `Value<T>` wrappers
- **IndexedDB:** Browser-based NoSQL database, used by Drift on web
- **Soft Delete:** Marking records as inactive instead of physically deleting
- **Type-safe:** Compile-time validation of types (vs. runtime checks)

---

**Document Status:** DRAFT  
**Next Review:** After Use Cases Design completion  
**Approval Required From:** Tech Lead, Backend Team Lead

---

**Change Log:**
- 2026-06-08: Initial draft (sdd-design agent)
