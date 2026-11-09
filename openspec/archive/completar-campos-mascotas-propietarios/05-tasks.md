# Tareas: Completar Campos Mascotas y Propietarios

**Fecha**: 2026-08-04  
**Proyecto**: veteproyecto  
**Estado**: Tasks Breakdown  
**Basado en**: 03-spec.md (53 ACs), 04-design.md (APROBADO)

---

## 1. Resumen Ejecutivo

**Total tareas**: 22  
**Estimado total**: 11.5 horas  
**Fases**: 6 (Domain, Services, Widgets, Forms, Display, Providers)  
**Críticas**: Entity/model tests (backwards compatibility), VeteImagePicker (quality 85%), PropietarioDetailPage (Kanagawa)

**Modo TDD**: Strict (Tests FIRST, luego implementación)

**Alcance**:
- **Mascotas**: Agregar fechaNacimiento (DatePicker), cambiar fotoPath → foto (base64)
- **Propietarios**: Agregar dni y direccion
- **Nuevos Componentes**: VeteImagePicker widget, ImagePickerService, PropietarioDetailPage
- **Providers**: getMascotasByPropietarioIdProvider

**Riesgos Identificados**:
- Backwards compatibility (registros viejos sin nuevos campos) → MITIGADO con tests AC-002.1, AC-004.1
- Compresión quality 85% crítica para balance size/quality → VALIDADO en TASK-06.2
- PropietarioDetailPage depende de provider nuevo → DAG asegura orden correcto

---

## 2. DAG de Dependencias

```mermaid
graph TD
    subgraph "Fase 1: Domain (Strict TDD)"
        T01_1[TASK-01.1: Test Mascota entity] --> T01_2[TASK-01.2: Impl Mascota]
        T02_1[TASK-02.1: Test Mascota model] --> T02_2[TASK-02.2: Impl Mascota model]
        T01_2 --> T02_1
        
        T03_1[TASK-03.1: Test Propietario entity] --> T03_2[TASK-03.2: Impl Propietario]
        T04_1[TASK-04.1: Test Propietario model] --> T04_2[TASK-04.2: Impl Propietario model]
        T03_2 --> T04_1
    end
    
    subgraph "Fase 2: Core Services"
        T15[TASK-15: Dependencies pubspec.yaml]
        T05_1[TASK-05.1: Test ImagePickerService] --> T05_2[TASK-05.2: Impl ImagePickerService]
        T15 -.-> T05_2
    end
    
    subgraph "Fase 3: Widgets"
        T06_1[TASK-06.1: Test VeteImagePicker] --> T06_2[TASK-06.2: Impl VeteImagePicker]
        T05_2 --> T06_1
        T15 -.-> T06_2
    end
    
    subgraph "Fase 4: Forms"
        T07[TASK-07: DatePicker in mascota_form]
        T08[TASK-08: VeteImagePicker in mascota_form]
        T09[TASK-09: DNI field in propietario_form]
        T10[TASK-10: Dirección field in propietario_form]
        
        T01_2 --> T07
        T06_2 --> T08
        T03_2 --> T09
        T03_2 --> T10
    end
    
    subgraph "Fase 5: Display"
        T11[TASK-11: Complete TODO foto in mascota_detail_header]
        T12_1[TASK-12.1: Test PropietarioDetailPage] --> T12_2[TASK-12.2: Impl PropietarioDetailPage]
        
        T02_2 --> T11
        T04_2 --> T12_1
    end
    
    subgraph "Fase 6: Providers"
        T13_1[TASK-13.1: Test getMascotasByPropietarioId DAO] --> T13_2[TASK-13.2: Impl DAO method]
        T14[TASK-14: Impl Riverpod provider]
        
        T02_2 --> T13_1
        T13_2 --> T14
        T14 --> T12_1
    end
    
    style T02_1 fill:#ff6b6b
    style T04_1 fill:#ff6b6b
    style T06_2 fill:#4ecdc4
    style T12_2 fill:#4ecdc4
```

**Leyenda**:
- 🔴 Rojo: Critical tasks (backwards compatibility tests)
- 🟢 Verde: High-impact tasks (VeteImagePicker, PropietarioDetailPage)
- Líneas sólidas: Dependencias bloqueantes
- Líneas punteadas: Dependencias soft (configuración)

---

## 3. Tareas Detalladas

### Fase 1: Domain Layer (Strict TDD)

#### TASK-01.1: Test Mascota Entity con campo foto
**Tipo**: Test Unitario  
**Prioridad**: CRÍTICA  
**Estimado**: 20 min  
**Dependencies**: Ninguna  
**REQ Traceability**: REQ-002 (foto base64)

**Descripción**: Escribir tests para Mascota entity con campo `foto: String?` (cambio de `fotoPath` a `foto`). Este test debe FALLAR hasta que TASK-01.2 se implemente.

**Archivo**: `test/features/mascotas/domain/entities/mascota_test.dart`

**Tests a escribir**:
1. Constructor acepta foto null
2. Constructor acepta foto con base64 válido (string no vacío)
3. copyWith actualiza solo foto sin afectar otros campos
4. Equality incluye foto (dos mascotas idénticas excepto foto son distintas)

**Acceptance Criteria**:
- ✅ 4 tests escritos
- ✅ Tests FALLAN (porque campo foto aún no existe en entity)
- ✅ Tests usan expect() de package test
- ✅ Tests verifican que props incluye foto

**Código esperado**:
```dart
test('Constructor accepts null foto', () {
  final mascota = Mascota(
    id: '1',
    nombre: 'Firulais',
    // ... otros campos requeridos
    foto: null,
  );
  expect(mascota.foto, isNull);
});

test('Constructor accepts valid base64 foto', () {
  final mascota = Mascota(
    id: '1',
    nombre: 'Firulais',
    foto: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
  expect(mascota.foto, isNotNull);
  expect(mascota.foto, isA<String>());
});

test('copyWith updates only foto', () {
  final original = Mascota(id: '1', nombre: 'Rex', foto: null);
  final updated = original.copyWith(foto: 'base64string');
  expect(updated.foto, 'base64string');
  expect(updated.nombre, 'Rex');
  expect(updated.id, '1');
});

test('Equality includes foto', () {
  final mascota1 = Mascota(id: '1', nombre: 'Rex', foto: 'foto1');
  final mascota2 = Mascota(id: '1', nombre: 'Rex', foto: 'foto2');
  expect(mascota1, isNot(equals(mascota2)));
});
```

---

#### TASK-01.2: Implementar Mascota Entity con foto
**Tipo**: Implementación  
**Prioridad**: CRÍTICA  
**Estimado**: 15 min  
**Dependencies**: TASK-01.1  
**REQ Traceability**: REQ-002

**Descripción**: Cambiar `fotoPath` → `foto` en Mascota entity. Todos los tests de TASK-01.1 deben pasar después de esta implementación.

**Archivo**: `lib/features/mascotas/domain/entities/mascota.dart`

**Cambios**:
```dart
class Mascota extends Equatable {
  final String id;
  final String nombre;
  final String especie;
  final String raza;
  final String? fechaNacimiento; // Ya existe
  final String? foto;  // CAMBIO: antes era fotoPath
  final String sexo;
  final String color;
  final String propietarioId;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;
  
  const Mascota({
    required this.id,
    required this.nombre,
    required this.especie,
    required this.raza,
    this.fechaNacimiento,
    this.foto,  // CAMBIO: renombrado
    required this.sexo,
    required this.color,
    required this.propietarioId,
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });
  
  Mascota copyWith({
    String? id,
    String? nombre,
    String? especie,
    String? raza,
    String? fechaNacimiento,
    String? foto,  // CAMBIO: renombrado
    String? sexo,
    String? color,
    String? propietarioId,
    bool? estado,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) {
    return Mascota(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      especie: especie ?? this.especie,
      raza: raza ?? this.raza,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      foto: foto ?? this.foto,  // CAMBIO: renombrado
      sexo: sexo ?? this.sexo,
      color: color ?? this.color,
      propietarioId: propietarioId ?? this.propietarioId,
      estado: estado ?? this.estado,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }
  
  @override
  List<Object?> get props => [
    id,
    nombre,
    especie,
    raza,
    fechaNacimiento,
    foto,  // CAMBIO: renombrado
    sexo,
    color,
    propietarioId,
    estado,
    fechaAlta,
    fechaBaja,
  ];
}
```

**Acceptance Criteria**:
- ✅ Campo renombrado a `foto` (antes `fotoPath`)
- ✅ Todos los tests de TASK-01.1 pasan (4/4)
- ✅ flutter analyze: 0 warnings
- ✅ No hay referencias a `fotoPath` en el archivo

---

#### TASK-02.1: Test Mascota Model Serialización (Backwards Compatibility)
**Tipo**: Test Unitario  
**Prioridad**: CRÍTICA  
**Estimado**: 30 min  
**Dependencies**: TASK-01.2  
**REQ Traceability**: REQ-002, NFR-003 (backwards compatibility)

**Descripción**: Tests para serialización Hive con backward compatibility. Registros viejos sin 'foto' NO deben causar crash. Este es el AC más crítico para evitar pérdida de datos en producción.

**Archivo**: `test/features/mascotas/data/models/mascota_collection_test.dart`

**Tests a escribir**:
1. `fromMap` con map SIN key 'foto' → retorna foto = null (NO crash) - **CRÍTICO**
2. `fromMap` con 'foto' = null → retorna foto = null
3. `fromMap` con 'foto' base64 válido → retorna foto correctamente
4. `toMap` con foto = null → incluye key 'foto' con valor null
5. `toMap` con foto base64 → incluye key 'foto' con valor correcto
6. Round-trip: toMap → fromMap preserva todos los campos incluyendo foto

**Acceptance Criteria**:
- ✅ 6 tests escritos (incluyendo backwards compatibility)
- ✅ Tests FALLAN (código aún no implementado)
- ✅ Test de backwards compatibility (caso 1) es CRÍTICO - verifica que registros viejos siguen funcionando

**Código esperado**:
```dart
group('MascotaCollection serialization', () {
  test('fromMap with missing foto key returns null foto (backwards compatibility)', () {
    final map = {
      'id': '1',
      'nombre': 'Firulais',
      'especie': 'Perro',
      // ... otros campos requeridos
      // NOTE: 'foto' key is MISSING (old record)
    };
    
    final mascota = MascotaCollection.fromMap(map);
    
    expect(mascota.foto, isNull);
    expect(mascota.nombre, 'Firulais'); // Otros campos siguen funcionando
  });
  
  test('fromMap with null foto returns null', () {
    final map = {
      'id': '1',
      'nombre': 'Firulais',
      'foto': null,
    };
    
    final mascota = MascotaCollection.fromMap(map);
    expect(mascota.foto, isNull);
  });
  
  test('fromMap with base64 foto returns correctly', () {
    final map = {
      'id': '1',
      'nombre': 'Firulais',
      'foto': 'base64encodedstring',
    };
    
    final mascota = MascotaCollection.fromMap(map);
    expect(mascota.foto, 'base64encodedstring');
  });
  
  test('toMap includes foto key with null value', () {
    final mascota = MascotaCollection(id: '1', nombre: 'Firulais', foto: null);
    final map = mascota.toMap();
    
    expect(map.containsKey('foto'), isTrue);
    expect(map['foto'], isNull);
  });
  
  test('toMap includes foto key with base64 value', () {
    final mascota = MascotaCollection(id: '1', nombre: 'Firulais', foto: 'base64string');
    final map = mascota.toMap();
    
    expect(map['foto'], 'base64string');
  });
  
  test('Round-trip preserves all fields including foto', () {
    final original = MascotaCollection(id: '1', nombre: 'Firulais', foto: 'abc123');
    final map = original.toMap();
    final deserialized = MascotaCollection.fromMap(map);
    
    expect(deserialized.foto, original.foto);
    expect(deserialized.nombre, original.nombre);
  });
});
```

---

#### TASK-02.2: Implementar Mascota Model Serialización
**Tipo**: Implementación  
**Prioridad**: CRÍTICA  
**Estimado**: 20 min  
**Dependencies**: TASK-02.1  
**REQ Traceability**: REQ-002, NFR-003

**Descripción**: Actualizar toMap/fromMap en MascotaCollection con campo `foto`. Usar null-safe casting para backwards compatibility.

**Archivo**: `lib/features/mascotas/data/models/mascotas_table.dart`

**Cambios**:
```dart
class MascotaCollection {
  final String id;
  final String nombre;
  final String especie;
  final String raza;
  final String? fechaNacimiento;
  final String? foto;  // CAMBIO: antes fotoPath
  final String sexo;
  final String color;
  final String propietarioId;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;
  
  MascotaCollection({
    required this.id,
    required this.nombre,
    required this.especie,
    required this.raza,
    this.fechaNacimiento,
    this.foto,  // CAMBIO
    required this.sexo,
    required this.color,
    required this.propietarioId,
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });
  
  Map<String, dynamic> toMap() => {
    'id': id,
    'nombre': nombre,
    'especie': especie,
    'raza': raza,
    'fechaNacimiento': fechaNacimiento,
    'foto': foto,  // CAMBIO: incluye key 'foto' (null o string)
    'sexo': sexo,
    'color': color,
    'propietarioId': propietarioId,
    'estado': estado,
    'fechaAlta': fechaAlta.toIso8601String(),
    'fechaBaja': fechaBaja?.toIso8601String(),
  };
  
  factory MascotaCollection.fromMap(Map<dynamic, dynamic> map) =>
    MascotaCollection(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      especie: map['especie'] as String,
      raza: map['raza'] as String,
      fechaNacimiento: map['fechaNacimiento'] as String?,
      foto: map['foto'] as String?,  // CAMBIO: null-safe, si key falta = null
      sexo: map['sexo'] as String,
      color: map['color'] as String,
      propietarioId: map['propietarioId'] as String,
      estado: map['estado'] as bool? ?? true,
      fechaAlta: DateTime.parse(map['fechaAlta'] as String),
      fechaBaja: map['fechaBaja'] != null ? DateTime.parse(map['fechaBaja'] as String) : null,
    );
  
  Mascota toEntity() => Mascota(
    id: id,
    nombre: nombre,
    especie: especie,
    raza: raza,
    fechaNacimiento: fechaNacimiento,
    foto: foto,  // CAMBIO
    sexo: sexo,
    color: color,
    propietarioId: propietarioId,
    estado: estado,
    fechaAlta: fechaAlta,
    fechaBaja: fechaBaja,
  );
}
```

**Acceptance Criteria**:
- ✅ toMap incluye 'foto' key (null o string)
- ✅ fromMap maneja ausencia de 'foto' key (retorna null, NO crash)
- ✅ Todos los tests de TASK-02.1 pasan (6/6)
- ✅ flutter analyze: 0 warnings
- ✅ No hay referencias a 'fotoPath' en el archivo

---

#### TASK-03.1: Test Propietario Entity con dni y direccion
**Tipo**: Test Unitario  
**Prioridad**: CRÍTICA  
**Estimado**: 20 min  
**Dependencies**: Ninguna  
**REQ Traceability**: REQ-003 (dni), REQ-004 (direccion)

**Descripción**: Tests para Propietario entity con nuevos campos `dni: String?` y `direccion: String?`.

**Archivo**: `test/features/mascotas/domain/entities/propietario_test.dart`

**Tests a escribir**:
1. Constructor acepta dni null y direccion null
2. Constructor acepta dni y direccion con valores válidos
3. copyWith actualiza solo dni sin afectar otros campos
4. copyWith actualiza solo direccion sin afectar otros campos
5. Equality incluye dni y direccion

**Acceptance Criteria**:
- ✅ 5 tests escritos
- ✅ Tests FALLAN (campos aún no existen en entity)
- ✅ Tests verifican props incluye dni y direccion

**Código esperado**:
```dart
test('Constructor accepts null dni and direccion', () {
  final propietario = Propietario(
    id: '1',
    nombre: 'Juan',
    apellido: 'Pérez',
    dni: null,
    telefono: '1234567890',
    direccion: null,
    // ... otros campos
  );
  expect(propietario.dni, isNull);
  expect(propietario.direccion, isNull);
});

test('Constructor accepts valid dni and direccion', () {
  final propietario = Propietario(
    id: '1',
    nombre: 'Juan',
    apellido: 'Pérez',
    dni: '12345678',
    direccion: 'Calle Falsa 123',
    // ...
  );
  expect(propietario.dni, '12345678');
  expect(propietario.direccion, 'Calle Falsa 123');
});

test('copyWith updates only dni', () {
  final original = Propietario(id: '1', nombre: 'Juan', apellido: 'Pérez', dni: null);
  final updated = original.copyWith(dni: '12345678');
  expect(updated.dni, '12345678');
  expect(updated.nombre, 'Juan');
});

test('copyWith updates only direccion', () {
  final original = Propietario(id: '1', nombre: 'Juan', apellido: 'Pérez', direccion: null);
  final updated = original.copyWith(direccion: 'Nueva dirección');
  expect(updated.direccion, 'Nueva dirección');
});

test('Equality includes dni and direccion', () {
  final prop1 = Propietario(id: '1', nombre: 'Juan', apellido: 'Pérez', dni: '111');
  final prop2 = Propietario(id: '1', nombre: 'Juan', apellido: 'Pérez', dni: '222');
  expect(prop1, isNot(equals(prop2)));
});
```

---

#### TASK-03.2: Implementar Propietario Entity con dni y direccion
**Tipo**: Implementación  
**Prioridad**: CRÍTICA  
**Estimado**: 15 min  
**Dependencies**: TASK-03.1  
**REQ Traceability**: REQ-003, REQ-004

**Descripción**: Agregar campos `dni: String?` y `direccion: String?` en Propietario entity.

**Archivo**: `lib/features/mascotas/domain/entities/propietario.dart`

**Cambios**:
```dart
class Propietario extends Equatable {
  final String id;
  final String nombre;
  final String apellido;
  final String? dni;  // NUEVO
  final String telefono;
  final String? email;
  final String? direccion;  // NUEVO
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;
  
  const Propietario({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.dni,  // NUEVO
    required this.telefono,
    this.email,
    this.direccion,  // NUEVO
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });
  
  Propietario copyWith({
    String? id,
    String? nombre,
    String? apellido,
    String? dni,  // NUEVO
    String? telefono,
    String? email,
    String? direccion,  // NUEVO
    bool? estado,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) {
    return Propietario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      dni: dni ?? this.dni,  // NUEVO
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      direccion: direccion ?? this.direccion,  // NUEVO
      estado: estado ?? this.estado,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }
  
  @override
  List<Object?> get props => [
    id,
    nombre,
    apellido,
    dni,  // NUEVO
    telefono,
    email,
    direccion,  // NUEVO
    estado,
    fechaAlta,
    fechaBaja,
  ];
}
```

**Acceptance Criteria**:
- ✅ Campos dni y direccion agregados
- ✅ Ambos campos son nullable (String?)
- ✅ Todos los tests de TASK-03.1 pasan (5/5)
- ✅ flutter analyze: 0 warnings

---

#### TASK-04.1: Test Propietario Model Serialización (Backwards Compatibility)
**Tipo**: Test Unitario  
**Prioridad**: CRÍTICA  
**Estimado**: 30 min  
**Dependencies**: TASK-03.2  
**REQ Traceability**: REQ-003, REQ-004, NFR-003

**Descripción**: Tests para serialización con backward compatibility (registros viejos sin dni/direccion).

**Archivo**: `test/features/mascotas/data/models/propietario_collection_test.dart`

**Tests a escribir**:
1. `fromMap` con map SIN 'dni' ni 'direccion' → ambos = null (NO crash) - **CRÍTICO**
2. `fromMap` con 'dni' y 'direccion' válidos → retorna correctamente
3. `toMap` con dni = null, direccion = null → incluye keys con null
4. `toMap` con valores → incluye correctamente
5. Round-trip completo preserva dni y direccion

**Acceptance Criteria**:
- ✅ 5 tests escritos (incluyendo backwards compatibility)
- ✅ Tests FALLAN (código aún no implementado)
- ✅ Test de backwards compatibility verifica registros viejos

**Código esperado**:
```dart
test('fromMap with missing dni and direccion keys returns null (backwards compatibility)', () {
  final map = {
    'id': '1',
    'nombre': 'Juan',
    'apellido': 'Pérez',
    'telefono': '1234567890',
    // NOTE: 'dni' and 'direccion' keys are MISSING
  };
  
  final propietario = PropietarioCollection.fromMap(map);
  
  expect(propietario.dni, isNull);
  expect(propietario.direccion, isNull);
  expect(propietario.nombre, 'Juan'); // Otros campos siguen funcionando
});

test('fromMap with valid dni and direccion', () {
  final map = {
    'id': '1',
    'nombre': 'Juan',
    'apellido': 'Pérez',
    'dni': '12345678',
    'telefono': '1234567890',
    'direccion': 'Calle Falsa 123',
  };
  
  final propietario = PropietarioCollection.fromMap(map);
  expect(propietario.dni, '12345678');
  expect(propietario.direccion, 'Calle Falsa 123');
});

test('toMap includes dni and direccion keys with null', () {
  final prop = PropietarioCollection(
    id: '1',
    nombre: 'Juan',
    apellido: 'Pérez',
    dni: null,
    telefono: '123',
    direccion: null,
  );
  final map = prop.toMap();
  
  expect(map.containsKey('dni'), isTrue);
  expect(map.containsKey('direccion'), isTrue);
  expect(map['dni'], isNull);
  expect(map['direccion'], isNull);
});

test('toMap includes dni and direccion values', () {
  final prop = PropietarioCollection(
    id: '1',
    nombre: 'Juan',
    dni: '12345678',
    direccion: 'Calle 123',
  );
  final map = prop.toMap();
  
  expect(map['dni'], '12345678');
  expect(map['direccion'], 'Calle 123');
});

test('Round-trip preserves dni and direccion', () {
  final original = PropietarioCollection(
    id: '1',
    nombre: 'Juan',
    dni: '12345678',
    direccion: 'Calle 123',
  );
  final map = original.toMap();
  final deserialized = PropietarioCollection.fromMap(map);
  
  expect(deserialized.dni, original.dni);
  expect(deserialized.direccion, original.direccion);
});
```

---

#### TASK-04.2: Implementar Propietario Model Serialización
**Tipo**: Implementación  
**Prioridad**: CRÍTICA  
**Estimado**: 20 min  
**Dependencies**: TASK-04.1  
**REQ Traceability**: REQ-003, REQ-004, NFR-003

**Descripción**: Actualizar toMap/fromMap con dni y direccion usando null-safe casting.

**Archivo**: `lib/features/mascotas/data/models/propietarios_table.dart`

**Cambios**:
```dart
class PropietarioCollection {
  final String id;
  final String nombre;
  final String apellido;
  final String? dni;  // NUEVO
  final String telefono;
  final String? email;
  final String? direccion;  // NUEVO
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;
  
  PropietarioCollection({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.dni,  // NUEVO
    required this.telefono,
    this.email,
    this.direccion,  // NUEVO
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });
  
  Map<String, dynamic> toMap() => {
    'id': id,
    'nombre': nombre,
    'apellido': apellido,
    'dni': dni,  // NUEVO: incluye key (null o string)
    'telefono': telefono,
    'email': email,
    'direccion': direccion,  // NUEVO: incluye key (null o string)
    'estado': estado,
    'fechaAlta': fechaAlta.toIso8601String(),
    'fechaBaja': fechaBaja?.toIso8601String(),
  };
  
  factory PropietarioCollection.fromMap(Map<dynamic, dynamic> map) =>
    PropietarioCollection(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      apellido: map['apellido'] as String,
      dni: map['dni'] as String?,  // NUEVO: null-safe, si key falta = null
      telefono: map['telefono'] as String,
      email: map['email'] as String?,
      direccion: map['direccion'] as String?,  // NUEVO: null-safe
      estado: map['estado'] as bool? ?? true,
      fechaAlta: DateTime.parse(map['fechaAlta'] as String),
      fechaBaja: map['fechaBaja'] != null ? DateTime.parse(map['fechaBaja'] as String) : null,
    );
  
  Propietario toEntity() => Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    dni: dni,  // NUEVO
    telefono: telefono,
    email: email,
    direccion: direccion,  // NUEVO
    estado: estado,
    fechaAlta: fechaAlta,
    fechaBaja: fechaBaja,
  );
}
```

**Acceptance Criteria**:
- ✅ toMap incluye 'dni' y 'direccion' keys
- ✅ fromMap maneja ausencia de campos (null-safe)
- ✅ Todos los tests de TASK-04.1 pasan (5/5)
- ✅ flutter analyze: 0 warnings

---

### Fase 2: Core Services

#### TASK-15: Agregar Dependencies en pubspec.yaml
**Tipo**: Configuración  
**Prioridad**: CRÍTICA (bloquea TASK-05.2, TASK-06.2)  
**Estimado**: 5 min  
**Dependencies**: Ninguna  
**REQ Traceability**: REQ-002 (VeteImagePicker)

**Descripción**: Agregar packages para image picker y compression. Esto debe hacerse ANTES de implementar ImagePickerService y VeteImagePicker.

**Archivo**: `pubspec.yaml`

**Cambios**:
```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # ... existing dependencies
  
  # Image handling (NUEVOS)
  image_picker: ^1.0.0
  image: ^4.1.0
```

**Comandos a ejecutar**:
```bash
flutter pub get
```

**Acceptance Criteria**:
- ✅ Dependencies agregadas en pubspec.yaml
- ✅ flutter pub get ejecutado sin errores
- ✅ Packages disponibles para import:
  - `import 'package:image_picker/image_picker.dart';`
  - `import 'package:image/image.dart' as img;`
- ✅ pubspec.lock actualizado

---

#### TASK-05.1: Test ImagePickerService Interface
**Tipo**: Test Unitario  
**Prioridad**: MEDIA  
**Estimado**: 15 min  
**Dependencies**: Ninguna  
**REQ Traceability**: NFR-001 (testability)

**Descripción**: Tests para ImagePickerService abstraction. Usar mocktail para crear mock y verificar que la interface es testeable.

**Archivo**: `test/core/services/image_picker_service_test.dart`

**Tests a escribir**:
1. MockImagePickerService implementa interface correctamente
2. pickImage puede retornar XFile válido (mock)
3. pickImage puede retornar null (user cancelled)

**Acceptance Criteria**:
- ✅ 3 tests escritos
- ✅ Mock funcional con package mocktail
- ✅ Tests verifican que interface es mockeable

**Código esperado**:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

abstract class ImagePickerService {
  Future<XFile?> pickImage({required ImageSource source});
}

class MockImagePickerService extends Mock implements ImagePickerService {}

void main() {
  late MockImagePickerService mockService;
  
  setUp(() {
    mockService = MockImagePickerService();
  });
  
  test('MockImagePickerService implements interface', () {
    expect(mockService, isA<ImagePickerService>());
  });
  
  test('pickImage can return valid XFile', () async {
    final xFile = XFile('/path/to/image.jpg');
    when(() => mockService.pickImage(source: ImageSource.gallery))
        .thenAnswer((_) async => xFile);
    
    final result = await mockService.pickImage(source: ImageSource.gallery);
    
    expect(result, isNotNull);
    expect(result, xFile);
  });
  
  test('pickImage can return null (user cancelled)', () async {
    when(() => mockService.pickImage(source: ImageSource.gallery))
        .thenAnswer((_) async => null);
    
    final result = await mockService.pickImage(source: ImageSource.gallery);
    
    expect(result, isNull);
  });
}
```

---

#### TASK-05.2: Implementar ImagePickerService
**Tipo**: Implementación  
**Prioridad**: MEDIA  
**Estimado**: 20 min  
**Dependencies**: TASK-05.1, TASK-15  
**REQ Traceability**: NFR-001

**Descripción**: Crear abstraction para ImagePicker (testeable). Separar interface de implementación para permitir mocking en tests.

**Archivos a crear**:
1. `lib/core/services/image_picker_service.dart` (interface + impl)
2. `lib/core/providers/image_picker_provider.dart` (Riverpod)

**Código**:

**image_picker_service.dart**:
```dart
import 'package:image_picker/image_picker.dart';

/// Abstraction for ImagePicker to enable testing
abstract class ImagePickerService {
  Future<XFile?> pickImage({required ImageSource source});
}

/// Production implementation using real ImagePicker
class ImagePickerServiceImpl implements ImagePickerService {
  final ImagePicker _picker = ImagePicker();
  
  @override
  Future<XFile?> pickImage({required ImageSource source}) async {
    return await _picker.pickImage(
      source: source,
      maxWidth: 4000,  // Pre-limit before compression
      maxHeight: 4000,
    );
  }
}
```

**image_picker_provider.dart**:
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/image_picker_service.dart';

final imagePickerServiceProvider = Provider<ImagePickerService>((ref) {
  return ImagePickerServiceImpl();
});
```

**Acceptance Criteria**:
- ✅ Interface definida (abstract class)
- ✅ Implementación funcional (ImagePickerServiceImpl)
- ✅ Riverpod provider creado
- ✅ Todos los tests de TASK-05.1 pasan
- ✅ flutter analyze: 0 warnings
- ✅ Archivos creados en estructura correcta

---

### Fase 3: Widgets

#### TASK-06.1: Test VeteImagePicker Widget
**Tipo**: Test Widget  
**Prioridad**: ALTA  
**Estimado**: 45 min  
**Dependencies**: TASK-05.2  
**REQ Traceability**: REQ-002, AC-002.1 a AC-002.10

**Descripción**: Tests completos para VeteImagePicker (con mock ImagePickerService). Tests deben verificar estados, validación, compresión, y callbacks.

**Archivo**: `test/core/ui/widgets/vete_image_picker_test.dart`

**Tests a escribir**:
1. Muestra botón "Agregar foto" cuando initialImage = null
2. Muestra preview cuando initialImage != null
3. Tap "Agregar foto" llama pickImage
4. Selección imagen válida (< 2MB) → muestra preview
5. Selección imagen grande (> 2MB) → muestra SnackBar error
6. Botón X remueve foto → callback con null
7. Compresión funciona (mock compression, verificar salida)

**Acceptance Criteria**:
- ✅ 7 tests escritos
- ✅ Usa MockImagePickerService
- ✅ ProviderScope.overrides funcional
- ✅ Tests FALLAN (widget no existe aún)
- ✅ Tests verifican callbacks onImageSelected

**Código esperado** (estructura):
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class MockImagePickerService extends Mock implements ImagePickerService {}

void main() {
  late MockImagePickerService mockService;
  
  setUp(() {
    mockService = MockImagePickerService();
  });
  
  testWidgets('Shows "Agregar foto" button when no image', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imagePickerServiceProvider.overrideWithValue(mockService),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) {},
            ),
          ),
        ),
      ),
    );
    
    expect(find.text('Agregar foto'), findsOneWidget);
    expect(find.byIcon(Icons.add_photo_alternate), findsOneWidget);
  });
  
  testWidgets('Shows preview when initialImage is provided', (tester) async {
    const base64Image = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imagePickerServiceProvider.overrideWithValue(mockService),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) {},
              initialImage: base64Image,
            ),
          ),
        ),
      ),
    );
    
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget); // X button
  });
  
  testWidgets('Tapping "Agregar foto" calls pickImage', (tester) async {
    when(() => mockService.pickImage(source: ImageSource.gallery))
        .thenAnswer((_) async => null);
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imagePickerServiceProvider.overrideWithValue(mockService),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) {},
            ),
          ),
        ),
      ),
    );
    
    await tester.tap(find.text('Agregar foto'));
    await tester.pump();
    
    verify(() => mockService.pickImage(source: ImageSource.gallery)).called(1);
  });
  
  // ... más tests para size validation, compression, etc.
}
```

---

#### TASK-06.2: Implementar VeteImagePicker Widget
**Tipo**: Implementación  
**Prioridad**: ALTA  
**Estimado**: 90 min  
**Dependencies**: TASK-06.1, TASK-15  
**REQ Traceability**: REQ-002 (todos los ACs)

**Descripción**: Widget completo con compression pipeline. Este es uno de los componentes más críticos del cambio.

**Archivo**: `lib/core/ui/widgets/vete_image_picker.dart`

**Componentes del widget**:
1. State management (_VeteImagePickerState)
2. _pickImage() con ImagePickerService
3. _validateSize() → < 2MB
4. _compressImage() con package `image`:
   - img.decodeImage(bytes)
   - img.copyResize(800x800, aspect ratio)
   - img.encodeJpg(quality: 85)  ← **CRÍTICO: Quality 85%**
5. base64Encode()
6. _buildPreview() o _buildButton()
7. SnackBar errors

**Código** (ver diseño 04-design.md para código completo, aquí resumen):
```dart
class VeteImagePicker extends ConsumerStatefulWidget {
  final void Function(String? base64Image) onImageSelected;
  final String? initialImage;

  const VeteImagePicker({
    super.key,
    required this.onImageSelected,
    this.initialImage,
  });

  @override
  ConsumerState<VeteImagePicker> createState() => _VeteImagePickerState();
}

class _VeteImagePickerState extends ConsumerState<VeteImagePicker> {
  String? _imageBase64;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _imageBase64 = widget.initialImage;
  }

  Future<void> _pickImage() async {
    // 1. Pick via service
    final picker = ref.read(imagePickerServiceProvider);
    final xFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (xFile == null) return; // Cancelled
    
    // 2. Read bytes
    final bytes = await xFile.readAsBytes();
    
    // 3. Validate size
    const maxSizeBytes = 2 * 1024 * 1024; // 2MB
    if (bytes.length > maxSizeBytes) {
      _showError('La imagen debe ser menor a 2MB');
      return;
    }
    
    // 4. Compress
    final compressedBytes = await _compressImage(bytes);
    
    // 5. Encode base64
    final base64String = base64Encode(compressedBytes);
    
    // 6. Update state
    setState(() => _imageBase64 = base64String);
    widget.onImageSelected(base64String);
  }

  Future<Uint8List> _compressImage(Uint8List originalBytes) async {
    // Decode
    final img.Image? image = img.decodeImage(originalBytes);
    if (image == null) throw FormatException('Invalid image');
    
    // Calculate dimensions (maintain aspect ratio)
    const targetSize = 800;
    int width, height;
    
    if (image.width > image.height) {
      width = targetSize;
      height = (image.height * targetSize / image.width).round();
    } else {
      height = targetSize;
      width = (image.width * targetSize / image.height).round();
    }
    
    // Resize
    final resized = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
    
    // Encode JPEG with quality 85% ← CRITICAL
    final compressed = img.encodeJpg(resized, quality: 85);
    
    return Uint8List.fromList(compressed);
  }

  void _removeImage() {
    setState(() => _imageBase64 = null);
    widget.onImageSelected(null);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: VeteColors.accent));
    }
    
    if (_imageBase64 != null) {
      return _buildPreview();
    }
    
    return _buildButton();
  }
  
  Widget _buildPreview() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(VeteRadii.md),
          child: Image.memory(
            base64Decode(_imageBase64!),
            width: 150,
            height: 150,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: IconButton(
            icon: Icon(Icons.close, color: VeteColors.error),
            onPressed: _removeImage,
            style: IconButton.styleFrom(
              backgroundColor: VeteColors.surface,
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildButton() {
    return OutlinedButton.icon(
      onPressed: _pickImage,
      icon: Icon(Icons.add_photo_alternate, color: VeteColors.accent),
      label: Text('Agregar foto'),
      style: OutlinedButton.styleFrom(
        foregroundColor: VeteColors.accent,
        side: BorderSide(color: VeteColors.accent),
        padding: EdgeInsets.symmetric(
          horizontal: VeteSpacing.lg,
          vertical: VeteSpacing.md,
        ),
      ),
    );
  }
}
```

**Acceptance Criteria**:
- ✅ Compression: 800x800px, **quality 85% JPEG**, aspect ratio preserved
- ✅ Validation: original < 2MB → SnackBar si excede
- ✅ Preview: Image.memory 150x150px, borderRadius VeteRadii.md
- ✅ Remove button: IconButton X funcional
- ✅ Base64 encoding post-compresión
- ✅ Performance: ~290ms (verificar en device real)
- ✅ Output estimado: ~160KB (desde 1.8MB original)
- ✅ Todos los tests de TASK-06.1 pasan (7/7)
- ✅ Kanagawa colors: accent (#7FB4CA), error (#C34043), surface (#1F1F28)
- ✅ Error handling con try/catch y SnackBar
- ✅ flutter analyze: 0 warnings

---

### Fase 4: Forms (UI Integration)

#### TASK-07: Agregar DatePicker en mascota_form_page
**Tipo**: Implementación  
**Prioridad**: MEDIA  
**Estimado**: 30 min  
**Dependencies**: TASK-01.2  
**REQ Traceability**: REQ-001 (todos los ACs)

**Descripción**: Campo fecha nacimiento con showDatePicker nativo de Flutter. Usar locale español y formato DD/MM/AAAA.

**Archivo**: `lib/features/mascotas/presentation/pages/mascota_form_page.dart`

**Cambios a realizar**:
1. Agregar state `DateTime? _fechaNacimiento`
2. Crear campo GestureDetector o TextFormField readonly con onTap
3. Implementar _showDatePicker():
   - locale: Locale('es')
   - firstDate: DateTime(1900)
   - lastDate: DateTime.now()
   - initialDate: DateTime.now()
4. Display formato: DateFormat('dd/MM/yyyy').format(_fechaNacimiento!)
5. Guardar en entity al submit

**Código esperado** (fragmento):
```dart
class _MascotaFormPageState extends State<MascotaFormPage> {
  // ... existing state
  DateTime? _fechaNacimiento;
  
  Future<void> _selectFechaNacimiento() async {
    final selected = await showDatePicker(
      context: context,
      locale: const Locale('es'),
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: VeteColors.accent,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (selected != null) {
      setState(() => _fechaNacimiento = selected);
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        children: [
          // ... existing fields
          
          // Fecha Nacimiento
          GestureDetector(
            onTap: _selectFechaNacimiento,
            child: AbsorbPointer(
              child: TextFormField(
                decoration: InputDecoration(
                  labelText: 'Fecha de Nacimiento',
                  hintText: 'Seleccionar fecha',
                  suffixIcon: Icon(Icons.calendar_today, color: VeteColors.accent),
                ),
                controller: TextEditingController(
                  text: _fechaNacimiento != null
                      ? DateFormat('dd/MM/yyyy').format(_fechaNacimiento!)
                      : '',
                ),
              ),
            ),
          ),
          
          // ... save button
        ],
      ),
    );
  }
  
  void _saveMascota() {
    // ... validation
    
    final mascota = Mascota(
      // ... existing fields
      fechaNacimiento: _fechaNacimiento,
    );
    
    // ... save to repository
  }
}
```

**Acceptance Criteria**:
- ✅ Campo visible en form con ícono calendario
- ✅ Tap → abre DatePicker en español
- ✅ Fecha seleccionada se muestra formateada DD/MM/AAAA
- ✅ Campo opcional (puede ser null)
- ✅ Restricción firstDate: 1900, lastDate: hoy
- ✅ Guarda correctamente en Hive (verificar con Hive Inspector)
- ✅ Kanagawa colors para DatePicker theme

---

#### TASK-08: Agregar VeteImagePicker en mascota_form_page
**Tipo**: Implementación  
**Prioridad**: MEDIA  
**Estimado**: 20 min  
**Dependencies**: TASK-06.2  
**REQ Traceability**: REQ-002 (integration)

**Descripción**: Integrar VeteImagePicker en formulario mascota. Widget ya está completo, solo falta integrarlo.

**Archivo**: `lib/features/mascotas/presentation/pages/mascota_form_page.dart`

**Cambios**:
```dart
class _MascotaFormPageState extends State<MascotaFormPage> {
  // ... existing state
  String? _fotoBase64;
  
  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        children: [
          // ... existing fields
          
          // Foto
          VeteImagePicker(
            onImageSelected: (base64) {
              setState(() => _fotoBase64 = base64);
            },
            initialImage: _fotoBase64,
          ),
          
          // ... save button
        ],
      ),
    );
  }
  
  void _saveMascota() {
    // ... validation
    
    final mascota = Mascota(
      // ... existing fields
      foto: _fotoBase64,
    );
    
    // ... save to repository
  }
}
```

**Acceptance Criteria**:
- ✅ VeteImagePicker visible en form
- ✅ Selección foto → state actualiza (_fotoBase64)
- ✅ Preview funcional
- ✅ Remove funcional (callback con null)
- ✅ Guarda base64 en Hive correctamente
- ✅ Edit mode: muestra preview si mascota tiene foto existente

---

#### TASK-09: Agregar campo DNI en propietario_form_page
**Tipo**: Implementación  
**Prioridad**: MEDIA  
**Estimado**: 30 min  
**Dependencies**: TASK-03.2  
**REQ Traceability**: REQ-003 (todos los ACs)

**Descripción**: TextFormField con validación DNI (7-8 dígitos). Usar regex para validar formato.

**Archivo**: `lib/features/mascotas/presentation/pages/propietario_form_page.dart`

**Cambios**:
```dart
class _PropietarioFormPageState extends State<PropietarioFormPage> {
  // ... existing controllers
  final TextEditingController _dniController = TextEditingController();
  
  @override
  void dispose() {
    _dniController.dispose();
    // ... otros dispose
    super.dispose();
  }
  
  String? _validateDni(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Campo opcional
    }
    
    final regex = RegExp(r'^\d{7,8}$');
    if (!regex.hasMatch(value)) {
      return 'DNI debe contener solo números (7 u 8 dígitos)';
    }
    
    return null;
  }
  
  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        children: [
          // ... existing fields
          
          // DNI
          TextFormField(
            controller: _dniController,
            decoration: InputDecoration(
              labelText: 'DNI',
              hintText: 'Opcional',
              prefixIcon: Icon(Icons.badge, color: VeteColors.accent),
            ),
            keyboardType: TextInputType.number,
            maxLength: 8,
            validator: _validateDni,
          ),
          
          // ... save button
        ],
      ),
    );
  }
  
  void _savePropietario() {
    if (!_formKey.currentState!.validate()) return;
    
    final propietario = Propietario(
      // ... existing fields
      dni: _dniController.text.isNotEmpty ? _dniController.text : null,
    );
    
    // ... save to repository
  }
}
```

**Acceptance Criteria**:
- ✅ Campo visible con ícono badge
- ✅ Validación 7-8 dígitos funcional (regex `^\d{7,8}$`)
- ✅ Error mostrado correctamente si formato inválido
- ✅ Campo opcional (puede estar vacío)
- ✅ Guarda en Hive (null si vacío)
- ✅ maxLength: 8 (evita ingresar más dígitos)
- ✅ keyboardType: number

---

#### TASK-10: Agregar campo Dirección en propietario_form_page
**Tipo**: Implementación  
**Prioridad**: BAJA  
**Estimado**: 15 min  
**Dependencies**: TASK-03.2  
**REQ Traceability**: REQ-004 (todos los ACs)

**Descripción**: TextFormField multiline para dirección. Sin validación (texto libre).

**Archivo**: `lib/features/mascotas/presentation/pages/propietario_form_page.dart`

**Cambios**:
```dart
class _PropietarioFormPageState extends State<PropietarioFormPage> {
  // ... existing controllers
  final TextEditingController _direccionController = TextEditingController();
  
  @override
  void dispose() {
    _direccionController.dispose();
    // ... otros dispose
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        children: [
          // ... existing fields
          
          // Dirección
          TextFormField(
            controller: _direccionController,
            decoration: InputDecoration(
              labelText: 'Dirección',
              hintText: 'Opcional',
              prefixIcon: Icon(Icons.location_on, color: VeteColors.accent),
            ),
            keyboardType: TextInputType.multiline,
            minLines: 3,
            maxLines: 5,
            // NO validator (texto libre)
          ),
          
          // ... save button
        ],
      ),
    );
  }
  
  void _savePropietario() {
    // ... validation
    
    final propietario = Propietario(
      // ... existing fields
      direccion: _direccionController.text.isNotEmpty
          ? _direccionController.text
          : null,
    );
    
    // ... save to repository
  }
}
```

**Acceptance Criteria**:
- ✅ Campo multiline visible (minLines: 3, maxLines: 5)
- ✅ Saltos de línea preservados
- ✅ Campo opcional (sin validator)
- ✅ Guarda en Hive (null si vacío)
- ✅ Ícono location_on

---

### Fase 5: Display Pages

#### TASK-11: Completar TODO foto en mascota_detail_header
**Tipo**: Implementación  
**Prioridad**: MEDIA  
**Estimado**: 20 min  
**Dependencies**: TASK-02.2  
**REQ Traceability**: REQ-002 (display)

**Descripción**: Reemplazar TODO con display condicional de foto usando Image.memory y base64Decode.

**Archivo**: `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart`

**Cambios**:
```dart
Widget _buildAvatar(Mascota mascota, VeteColors colors) {
  return CircleAvatar(
    radius: 50,
    backgroundColor: mascota.foto != null
        ? Colors.transparent
        : colors.surface,
    backgroundImage: mascota.foto != null
        ? MemoryImage(base64Decode(mascota.foto!))
        : null,
    child: mascota.foto == null
        ? Icon(Icons.pets, size: 40, color: colors.textSecondary)
        : null,
  );
}
```

**Acceptance Criteria**:
- ✅ Con foto: muestra Image.memory decodificando base64
- ✅ Sin foto: muestra Icons.pets
- ✅ CircleAvatar radius: 50
- ✅ No crash si foto = null o base64 inválido
- ✅ Handle FormatException con try/catch si base64 es inválido

---

#### TASK-12.1: Test PropietarioDetailPage Widget
**Tipo**: Test Widget  
**Prioridad**: ALTA  
**Estimado**: 45 min  
**Dependencies**: TASK-04.2, TASK-14  
**REQ Traceability**: REQ-005 (todos los ACs)

**Descripción**: Tests para PropietarioDetailPage (estados + mascotas list).

**Archivo**: `test/features/mascotas/presentation/pages/propietario_detail_page_test.dart`

**Tests a escribir**:
1. Estado loading → muestra CircularProgressIndicator
2. Estado error → muestra mensaje + botón reintentar
3. Estado data → muestra datos personales con DNI, dirección
4. DNI null → muestra "Sin datos"
5. Mascotas lista vacía → muestra "Sin mascotas asociadas"
6. Mascotas lista con 2 items → muestra 2 ListTiles
7. VeteChip activo → ChipType.success
8. VeteChip dado de baja → ChipType.error
9. Tap mascota → navega a MascotaDetailPage

**Acceptance Criteria**:
- ✅ 9 tests escritos
- ✅ Mock providers (getPropietarioById, getMascotasByPropietarioId)
- ✅ Tests FALLAN (página no existe aún)
- ✅ Tests verifican component tree del diseño

**Código esperado** (estructura):
```dart
void main() {
  testWidgets('Shows loading indicator when loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getPropietarioByIdProvider('1').overrideWith(
            (ref) => Future.value(AsyncValue.loading()),
          ),
        ],
        child: MaterialApp(
          home: PropietarioDetailPage(id: '1'),
        ),
      ),
    );
    
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
  
  testWidgets('Shows error message when error', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getPropietarioByIdProvider('1').overrideWith(
            (ref) => Future.value(
              AsyncValue.error('Error', StackTrace.empty),
            ),
          ),
        ],
        child: MaterialApp(
          home: PropietarioDetailPage(id: '1'),
        ),
      ),
    );
    
    await tester.pumpAndSettle();
    expect(find.text('Error al cargar propietario'), findsOneWidget);
  });
  
  testWidgets('Shows personal data with DNI and direccion', (tester) async {
    final propietario = Propietario(
      id: '1',
      nombre: 'Juan',
      apellido: 'Pérez',
      dni: '12345678',
      direccion: 'Calle Falsa 123',
      telefono: '123456',
    );
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getPropietarioByIdProvider('1').overrideWith(
            (ref) => Future.value(AsyncValue.data(propietario)),
          ),
          getMascotasByPropietarioIdProvider('1').overrideWith(
            (ref) => Future.value(AsyncValue.data([])),
          ),
        ],
        child: MaterialApp(
          home: PropietarioDetailPage(id: '1'),
        ),
      ),
    );
    
    await tester.pumpAndSettle();
    expect(find.text('12345678'), findsOneWidget);
    expect(find.text('Calle Falsa 123'), findsOneWidget);
  });
  
  testWidgets('Shows "Sin datos" when DNI is null', (tester) async {
    final propietario = Propietario(
      id: '1',
      nombre: 'Juan',
      dni: null, // NULL
      telefono: '123',
    );
    
    // ... setup
    
    expect(find.text('Sin datos'), findsWidgets); // Aparece en DNI row
  });
  
  testWidgets('Shows empty state when no mascotas', (tester) async {
    // ... setup with empty mascotas list
    
    expect(find.text('Sin mascotas asociadas'), findsOneWidget);
    expect(find.byIcon(Icons.pets_outlined), findsOneWidget);
  });
  
  testWidgets('Shows 2 ListTiles when 2 mascotas', (tester) async {
    final mascotas = [
      Mascota(id: '1', nombre: 'Firulais', especie: 'Perro'),
      Mascota(id: '2', nombre: 'Michi', especie: 'Gato'),
    ];
    
    // ... setup
    
    expect(find.byType(ListTile), findsNWidgets(2));
  });
  
  testWidgets('VeteChip shows success when estado true', (tester) async {
    final mascota = Mascota(id: '1', nombre: 'Firulais', estado: true);
    
    // ... setup
    
    final chip = tester.widget<VeteChip>(find.byType(VeteChip));
    expect(chip.type, ChipType.success);
  });
  
  testWidgets('Tapping mascota navigates to detail', (tester) async {
    // ... setup with GoRouter mock
    
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    
    // Verify navigation
  });
}
```

---

#### TASK-12.2: Implementar PropietarioDetailPage
**Tipo**: Implementación  
**Prioridad**: ALTA  
**Estimado**: 90 min  
**Dependencies**: TASK-12.1  
**REQ Traceability**: REQ-005 (todos los ACs)

**Descripción**: Página completa siguiendo component tree del diseño. Consumir dos AsyncValues (propietario + mascotas) y mostrar datos con estética Kanagawa.

**Archivo**: `lib/features/mascotas/presentation/pages/propietario_detail_page.dart`

**Estructura completa** (ver 04-design.md para component tree):
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';

class PropietarioDetailPage extends ConsumerWidget {
  final String id;

  const PropietarioDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietarioAsync = ref.watch(getPropietarioByIdProvider(id));
    final mascotasAsync = ref.watch(getMascotasByPropietarioIdProvider(id));

    return Scaffold(
      appBar: VeteAppBar(
        title: 'Detalle Propietario',
        showLogo: true,
      ),
      body: propietarioAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: VeteColors.accent),
        ),
        error: (error, stack) => _ErrorView(
          message: 'Error al cargar propietario',
          onRetry: () => ref.invalidate(getPropietarioByIdProvider(id)),
        ),
        data: (propietario) {
          if (propietario == null) {
            return const Center(child: Text('Propietario no encontrado'));
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(VeteSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DatosPersonalesCard(propietario: propietario),
                SizedBox(height: VeteSpacing.lg),
                _MascotasAsociadasCard(
                  mascotasAsync: mascotasAsync,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DatosPersonalesCard extends StatelessWidget {
  final Propietario propietario;

  const _DatosPersonalesCard({required this.propietario});

  @override
  Widget build(BuildContext context) {
    return MascotaInfoCard(
      title: 'Datos Personales',
      children: [
        InfoRow(
          label: 'Nombre Completo',
          value: '${propietario.nombre} ${propietario.apellido}',
        ),
        InfoRow(
          label: 'DNI',
          value: propietario.dni ?? 'Sin datos',
        ),
        InfoRow(
          label: 'Teléfono',
          value: propietario.telefono,
        ),
        InfoRow(
          label: 'Email',
          value: propietario.email ?? 'Sin datos',
        ),
        InfoRow(
          label: 'Dirección',
          value: propietario.direccion ?? 'Sin datos',
        ),
      ],
    );
  }
}

class _MascotasAsociadasCard extends StatelessWidget {
  final AsyncValue<List<Mascota>> mascotasAsync;

  const _MascotasAsociadasCard({required this.mascotasAsync});

  @override
  Widget build(BuildContext context) {
    return MascotaInfoCard(
      title: 'Mascotas Asociadas',
      children: [
        mascotasAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(color: VeteColors.accent),
            ),
          ),
          error: (error, stack) => Center(
            child: Text('Error al cargar mascotas'),
          ),
          data: (mascotas) {
            if (mascotas.isEmpty) {
              return _EmptyState();
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: mascotas.length,
              separatorBuilder: (context, index) => Divider(
                color: VeteColors.divider,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final mascota = mascotas[index];
                return ListTile(
                  onTap: () => context.push('/mascotas/${mascota.id}'),
                  leading: CircleAvatar(
                    backgroundColor: VeteColors.surface,
                    backgroundImage: mascota.foto != null
                        ? MemoryImage(base64Decode(mascota.foto!))
                        : null,
                    child: mascota.foto == null
                        ? Icon(Icons.pets, color: VeteColors.textSecondary)
                        : null,
                  ),
                  title: Text(
                    mascota.nombre,
                    style: TextStyle(
                      color: VeteColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    mascota.especie,
                    style: TextStyle(color: VeteColors.textSecondary),
                  ),
                  trailing: VeteChip(
                    label: mascota.estado ? 'Activo' : 'Dado de baja',
                    type: mascota.estado
                        ? ChipType.success
                        : ChipType.error,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(VeteSpacing.xl),
      child: Column(
        children: [
          Icon(
            Icons.pets_outlined,
            size: 64,
            color: VeteColors.textSecondary,
          ),
          SizedBox(height: VeteSpacing.md),
          Text(
            'Sin mascotas asociadas',
            style: TextStyle(
              color: VeteColors.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: VeteColors.error),
          SizedBox(height: VeteSpacing.md),
          Text(message, style: TextStyle(color: VeteColors.textPrimary)),
          SizedBox(height: VeteSpacing.md),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
```

**Acceptance Criteria**:
- ✅ VeteAppBar con logo y título
- ✅ AsyncValue estados (loading, error, data) manejados correctamente
- ✅ _DatosPersonalesCard muestra DNI, dirección con placeholders "Sin datos"
- ✅ _MascotasAsociadasCard con ListView.separated
- ✅ ListTile con CircleAvatar (foto o Icons.pets), nombre, especie, VeteChip estado
- ✅ Empty state "Sin mascotas asociadas" funcional
- ✅ Navegación a MascotaDetailPage con context.push
- ✅ **Kanagawa aesthetics full compliance**: VeteColors, VeteSpacing, VeteRadii
- ✅ Todos los tests de TASK-12.1 pasan (9/9)
- ✅ flutter analyze: 0 warnings

---

### Fase 6: Providers & Data Access

#### TASK-13.1: Test getMascotasByPropietarioId DAO
**Tipo**: Test Unitario  
**Prioridad**: ALTA  
**Estimado**: 30 min  
**Dependencies**: TASK-02.2  
**REQ Traceability**: REQ-005 (data access)

**Descripción**: Tests para query Hive de mascotas por propietario. Mock Hive box para tests.

**Archivo**: `test/features/mascotas/data/datasources/mascotas_dao_test.dart`

**Tests a escribir**:
1. getMascotasByPropietarioId con propietario que tiene 2 mascotas → retorna 2
2. getMascotasByPropietarioId con propietario sin mascotas → retorna lista vacía
3. getMascotasByPropietarioId filtra correctamente por propietarioId

**Acceptance Criteria**:
- ✅ 3 tests escritos
- ✅ Mock Hive box con package hive_test
- ✅ Tests FALLAN (método no existe aún)

**Código esperado**:
```dart
void main() {
  late MascotasDao dao;
  late Box mockBox;
  
  setUp(() {
    mockBox = MockBox();
    dao = MascotasDao(); // Inject mock en producción
  });
  
  test('Returns 2 mascotas for propietario with 2 pets', () async {
    final mascotas = [
      {'id': '1', 'nombre': 'Firulais', 'propietarioId': 'prop1'},
      {'id': '2', 'nombre': 'Michi', 'propietarioId': 'prop1'},
      {'id': '3', 'nombre': 'Rex', 'propietarioId': 'prop2'},
    ];
    
    when(() => mockBox.values).thenReturn(mascotas);
    
    final result = await dao.getMascotasByPropietarioId('prop1');
    
    expect(result, hasLength(2));
    expect(result[0].nombre, 'Firulais');
    expect(result[1].nombre, 'Michi');
  });
  
  test('Returns empty list for propietario without pets', () async {
    final mascotas = [
      {'id': '1', 'nombre': 'Firulais', 'propietarioId': 'prop1'},
    ];
    
    when(() => mockBox.values).thenReturn(mascotas);
    
    final result = await dao.getMascotasByPropietarioId('prop2');
    
    expect(result, isEmpty);
  });
  
  test('Filters correctly by propietarioId', () async {
    final mascotas = [
      {'id': '1', 'propietarioId': 'prop1'},
      {'id': '2', 'propietarioId': 'prop2'},
      {'id': '3', 'propietarioId': 'prop1'},
    ];
    
    when(() => mockBox.values).thenReturn(mascotas);
    
    final result = await dao.getMascotasByPropietarioId('prop1');
    
    expect(result, hasLength(2));
    expect(result.every((m) => m.propietarioId == 'prop1'), isTrue);
  });
}
```

---

#### TASK-13.2: Implementar getMascotasByPropietarioId DAO
**Tipo**: Implementación  
**Prioridad**: ALTA  
**Estimado**: 20 min  
**Dependencies**: TASK-13.1  
**REQ Traceability**: REQ-005

**Descripción**: Query Hive filtrando por propietarioId. Método en MascotasDao.

**Archivo**: `lib/features/mascotas/data/datasources/mascotas_dao.dart`

**Código**:
```dart
class MascotasDao {
  // ... existing methods
  
  /// Get all mascotas for a specific propietario
  Future<List<MascotaCollection>> getMascotasByPropietarioId(
    String propietarioId,
  ) async {
    final box = await Hive.openBox<dynamic>('mascotas');
    final allMascotas = box.values.cast<Map<dynamic, dynamic>>();
    
    return allMascotas
        .map((map) => MascotaCollection.fromMap(map))
        .where((mascota) => mascota.propietarioId == propietarioId)
        .toList();
  }
}
```

**Acceptance Criteria**:
- ✅ Método implementado en MascotasDao
- ✅ Filtra correctamente por propietarioId
- ✅ Retorna lista vacía si no hay matches
- ✅ Todos los tests de TASK-13.1 pasan (3/3)
- ✅ flutter analyze: 0 warnings

---

#### TASK-14: Implementar Riverpod Provider getMascotasByPropietarioId
**Tipo**: Implementación  
**Prioridad**: ALTA  
**Estimado**: 30 min  
**Dependencies**: TASK-13.2  
**REQ Traceability**: REQ-005

**Descripción**: Riverpod provider + repository method. Usar pattern @riverpod con family parameter.

**Archivos a modificar**:
1. `lib/features/mascotas/domain/repositories/i_mascotas_repository.dart` (interface)
2. `lib/features/mascotas/data/repositories/mascotas_repository_impl.dart` (impl)
3. `lib/features/mascotas/presentation/providers/propietarios_provider.dart` (provider)

**Código**:

**i_mascotas_repository.dart**:
```dart
abstract class IMascotasRepository {
  // ... existing methods
  
  Future<Either<Failure, List<Mascota>>> getMascotasByPropietarioId(
    String propietarioId,
  );
}
```

**mascotas_repository_impl.dart**:
```dart
class MascotasRepositoryImpl implements IMascotasRepository {
  final MascotasDao _mascotasDao;
  
  // ... existing methods
  
  @override
  Future<Either<Failure, List<Mascota>>> getMascotasByPropietarioId(
    String propietarioId,
  ) async {
    try {
      final mascotas = await _mascotasDao.getMascotasByPropietarioId(
        propietarioId,
      );
      return Right(mascotas.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(CacheFailure());
    }
  }
}
```

**propietarios_provider.dart**:
```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'propietarios_provider.g.dart';

// ... existing providers

@riverpod
Future<List<Mascota>> getMascotasByPropietarioId(
  GetMascotasByPropietarioIdRef ref,
  String propietarioId,
) async {
  final repository = ref.watch(mascotasRepositoryProvider);
  final result = await repository.getMascotasByPropietarioId(propietarioId);
  
  return result.fold(
    (failure) => throw failure,
    (mascotas) => mascotas,
  );
}
```

**Comandos a ejecutar**:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

**Acceptance Criteria**:
- ✅ Interface actualizada con nuevo método
- ✅ Repository impl funcional
- ✅ Riverpod provider generado (build_runner)
- ✅ PropietarioDetailPage puede usar provider
- ✅ Provider retorna lista de mascotas correctamente
- ✅ Error handling funcional (fold pattern)
- ✅ flutter analyze: 0 warnings

---

## 4. Tracking Table

| ID | Tarea | Tipo | Estimado | Dependencies | REQ | Status |
|----|-------|------|----------|--------------|-----|--------|
| TASK-01.1 | Test Mascota entity foto | Test | 20m | - | REQ-002 | ⏳ TODO |
| TASK-01.2 | Impl Mascota entity foto | Impl | 15m | 01.1 | REQ-002 | ⏳ TODO |
| TASK-02.1 | Test Mascota model serialization | Test | 30m | 01.2 | REQ-002, NFR-003 | ⏳ TODO |
| TASK-02.2 | Impl Mascota model serialization | Impl | 20m | 02.1 | REQ-002, NFR-003 | ⏳ TODO |
| TASK-03.1 | Test Propietario entity dni/direccion | Test | 20m | - | REQ-003, REQ-004 | ⏳ TODO |
| TASK-03.2 | Impl Propietario entity dni/direccion | Impl | 15m | 03.1 | REQ-003, REQ-004 | ⏳ TODO |
| TASK-04.1 | Test Propietario model serialization | Test | 30m | 03.2 | REQ-003, REQ-004, NFR-003 | ⏳ TODO |
| TASK-04.2 | Impl Propietario model serialization | Impl | 20m | 04.1 | REQ-003, REQ-004, NFR-003 | ⏳ TODO |
| TASK-15 | Dependencies pubspec.yaml | Config | 5m | - | REQ-002 | ⏳ TODO |
| TASK-05.1 | Test ImagePickerService | Test | 15m | - | NFR-001 | ⏳ TODO |
| TASK-05.2 | Impl ImagePickerService | Impl | 20m | 05.1, 15 | NFR-001 | ⏳ TODO |
| TASK-06.1 | Test VeteImagePicker | Test | 45m | 05.2 | REQ-002 | ⏳ TODO |
| TASK-06.2 | Impl VeteImagePicker | Impl | 90m | 06.1, 15 | REQ-002 | ⏳ TODO |
| TASK-07 | DatePicker en mascota_form | Impl | 30m | 01.2 | REQ-001 | ⏳ TODO |
| TASK-08 | VeteImagePicker en mascota_form | Impl | 20m | 06.2 | REQ-002 | ⏳ TODO |
| TASK-09 | Campo DNI en propietario_form | Impl | 30m | 03.2 | REQ-003 | ⏳ TODO |
| TASK-10 | Campo Dirección en propietario_form | Impl | 15m | 03.2 | REQ-004 | ⏳ TODO |
| TASK-11 | Complete TODO foto en detail header | Impl | 20m | 02.2 | REQ-002 | ⏳ TODO |
| TASK-12.1 | Test PropietarioDetailPage | Test | 45m | 04.2, 14 | REQ-005 | ⏳ TODO |
| TASK-12.2 | Impl PropietarioDetailPage | Impl | 90m | 12.1 | REQ-005 | ⏳ TODO |
| TASK-13.1 | Test getMascotasByPropietarioId DAO | Test | 30m | 02.2 | REQ-005 | ⏳ TODO |
| TASK-13.2 | Impl getMascotasByPropietarioId DAO | Impl | 20m | 13.1 | REQ-005 | ⏳ TODO |
| TASK-14 | Impl Provider getMascotasByPropietarioId | Impl | 30m | 13.2 | REQ-005 | ⏳ TODO |

**Total**: 22 tareas, ~11.5 horas estimadas

**Breakdown**:
- Test tasks: 11 (50%)
- Implementation tasks: 10 (45%)
- Config tasks: 1 (5%)

---

## 5. Batches para Apply Phase

### Batch 1: Domain Foundation (Strict TDD)
**Tasks**: TASK-01.1, TASK-01.2, TASK-02.1, TASK-02.2, TASK-03.1, TASK-03.2, TASK-04.1, TASK-04.2  
**Estimado**: 3 horas  
**Prioridad**: CRÍTICA  
**Focus**: Backwards compatibility tests (TASK-02.1, TASK-04.1)

**Rationale**: Domain layer es la base. Todos los cambios de datos deben ser backward-compatible para no romper datos existentes en producción. Tests FIRST aseguran que fromMap maneja campos faltantes correctamente.

---

### Batch 2: Core Services
**Tasks**: TASK-15, TASK-05.1, TASK-05.2  
**Estimado**: 40 min  
**Prioridad**: ALTA  

**Rationale**: Dependencies y abstraction de ImagePicker son bloqueantes para VeteImagePicker. Batch rápido que desbloquea Batch 3.

---

### Batch 3: VeteImagePicker Widget
**Tasks**: TASK-06.1, TASK-06.2  
**Estimado**: 2.25 horas  
**Prioridad**: CRÍTICA  
**Focus**: Compression quality 85% (sweet spot size/quality)

**Rationale**: VeteImagePicker es el componente más complejo del cambio. Implementar en batch dedicado permite testing exhaustivo de compression pipeline. Quality 85% es crítico para balance ~160KB output desde 1.8MB original.

---

### Batch 4: Forms Integration
**Tasks**: TASK-07, TASK-08, TASK-09, TASK-10  
**Estimado**: 1.5 horas  
**Prioridad**: MEDIA  

**Rationale**: Forms son capas de UI puras. No hay lógica compleja. Batch puede ejecutarse en paralelo con Batch 5 si hay recursos.

---

### Batch 5: Data Access Layer
**Tasks**: TASK-13.1, TASK-13.2, TASK-14  
**Estimado**: 1.5 horas  
**Prioridad**: ALTA  

**Rationale**: Provider y DAO query son bloqueantes para PropietarioDetailPage. Ejecutar antes de Batch 6.

---

### Batch 6: Display Pages
**Tasks**: TASK-11, TASK-12.1, TASK-12.2  
**Estimado**: 2.5 horas  
**Prioridad**: ALTA  
**Focus**: Kanagawa aesthetics compliance (TASK-12.2)

**Rationale**: PropietarioDetailPage es la página más compleja. Requiere provider (Batch 5) y model serialization (Batch 1) completos. Component tree debe seguir diseño 04-design.md exactamente. Kanagawa aesthetics es requisito no negociable.

---

## 6. Testing Strategy

### Unit Tests (11 tasks)
- **Domain**: TASK-01.1, TASK-02.1 (Mascota), TASK-03.1, TASK-04.1 (Propietario)
- **Services**: TASK-05.1 (ImagePickerService)
- **Data Access**: TASK-13.1 (DAO query)

**Focus**: Backwards compatibility tests (TASK-02.1, TASK-04.1) son CRÍTICOS. Verifican que registros viejos sin nuevos campos no causan crash.

### Widget Tests (3 tasks)
- **Widgets**: TASK-06.1 (VeteImagePicker)
- **Pages**: TASK-12.1 (PropietarioDetailPage)

**Focus**: VeteImagePicker tests deben verificar compression pipeline completo (mock compression, verificar quality 85%). PropietarioDetailPage tests deben verificar component tree (ListView.separated, ListTile, VeteChip, empty state).

### Integration Tests
- **Manual QA después de Batch 4**: Verificar formularios completos (DatePicker, VeteImagePicker, DNI validation, dirección multiline)
- **Manual QA después de Batch 6**: Verificar navegación PropietarioDetailPage → MascotaDetailPage, foto display en ambas páginas

### Coverage Goals
- **Domain layer**: 100% (Strict TDD)
- **Widgets**: > 80%
- **Overall**: > 70%

### Smoke Tests (Post-Implementation)
1. Crear propietario con DNI y dirección → verificar en Hive Inspector
2. Crear mascota con foto (1.5MB) → verificar compresión a ~160KB
3. Crear mascota con fecha nacimiento → verificar DatePicker en español
4. Navegar a PropietarioDetailPage → verificar mascotas list
5. Abrir app con datos viejos (sin foto/dni/direccion) → verificar NO crash

---

## 7. Critical Acceptance Criteria

### VeteImagePicker (TASK-06.2)
- ✅ **Compression: Quality 85% JPEG** (balance size/quality) - NON-NEGOTIABLE
- ✅ Resize: 800x800px, aspect ratio preserved
- ✅ Validation: original < 2MB → SnackBar error si excede
- ✅ Output estimado: ~160KB (desde 1.8MB original)
- ✅ Performance: ~290ms compression time (verificar en device real)
- ✅ Base64 encoding post-compression
- ✅ Kanagawa colors: accent (#7FB4CA), error (#C34043), surface (#1F1F28)
- ✅ Error handling completo con try/catch y SnackBar

### PropietarioDetailPage (TASK-12.2)
- ✅ Component tree del diseño (ver 04-design.md): VeteAppBar → _DatosPersonalesCard → _MascotasAsociadasCard
- ✅ ListView.separated con ListTile (CircleAvatar + nombre + especie + VeteChip)
- ✅ Empty state "Sin mascotas asociadas" con Icons.pets_outlined
- ✅ Navegación a MascotaDetailPage con context.push('/mascotas/${id}')
- ✅ Placeholders "Sin datos" para DNI/dirección null
- ✅ **Kanagawa aesthetics full compliance**: VeteColors, VeteSpacing, VeteRadii
- ✅ AsyncValue estados (loading, error, data) manejados correctamente

### Backwards Compatibility (TASK-02.1, TASK-04.1)
- ✅ `fromMap` con campos faltantes (foto, dni, direccion) → retorna null (NO crash) - CRÍTICO
- ✅ `toMap` incluye nuevos campos (incluso si null) para futuro
- ✅ UI maneja null con placeholders ("Sin datos")
- ✅ Tests verifican registros viejos siguen funcionando

### DatePicker (TASK-07)
- ✅ Locale español: `Locale('es')`
- ✅ Restricción fechas: `firstDate: DateTime(1900)`, `lastDate: DateTime.now()`
- ✅ Formato display: DD/MM/AAAA
- ✅ Campo opcional (null permitido)

### DNI Validation (TASK-09)
- ✅ Regex: `^\d{7,8}$` (solo números, 7-8 dígitos)
- ✅ Error message: "DNI debe contener solo números (7 u 8 dígitos)"
- ✅ Campo opcional (validación solo si no vacío)
- ✅ maxLength: 8

---

## 8. Risk Mitigation

### Risk 1: Backwards Compatibility Failure
**Impact**: CRÍTICO - Datos en producción se corrompen o app crashea  
**Probability**: MEDIA  
**Mitigation**:
- TASK-02.1, TASK-04.1: Tests específicos para registros viejos sin nuevos campos
- fromMap usa null-safe casting (`map['foto'] as String?`)
- Smoke test manual: abrir app con datos viejos, verificar NO crash

### Risk 2: VeteImagePicker Compression Quality Inadecuada
**Impact**: ALTO - Imágenes muy grandes (> 500KB) o muy pixeladas  
**Probability**: MEDIA  
**Mitigation**:
- TASK-06.2: Quality 85% JPEG (sweet spot documentado en diseño)
- Tests de tamaño output (verificar ~160KB desde 1.8MB)
- Manual QA con fotos reales de diferentes tamaños

### Risk 3: PropietarioDetailPage No Sigue Diseño
**Impact**: MEDIO - Inconsistencia visual, UX pobre  
**Probability**: BAJA  
**Mitigation**:
- TASK-12.1: Tests verifican component tree (ListView.separated, ListTile)
- TASK-12.2: Kanagawa aesthetics compliance es AC explícito
- Manual QA: comparar con diseño 04-design.md

### Risk 4: Performance de Compression (> 1 segundo)
**Impact**: MEDIO - UX pobre, usuarios frustrados  
**Probability**: BAJA  
**Mitigation**:
- TASK-06.2: Target ~290ms (documentado en diseño)
- Usar img.Interpolation.linear (balance quality/speed)
- Manual QA en device real (no solo emulador)

---

## 9. Next Steps

**After tasks approved**:
1. **sdd-apply**: Implement in batches (Strict TDD)
   - Batch 1 → Batch 2 → Batch 3 → Batch 4 + Batch 5 (parallel) → Batch 6
   - After each batch: run tests, verify flutter analyze = 0 warnings
2. **sdd-verify**: Validate against spec (53 ACs)
   - Critical ACs: AC-002.6 (compression quality 85%), AC-002.1 (backwards compatibility)
3. **Manual QA**: Smoke tests, visual verification, performance testing
4. **sdd-archive**: Close cycle, capture learnings

**Review Checkpoints**:
- After Batch 1: Verify backwards compatibility with Hive Inspector
- After Batch 3: Verify VeteImagePicker compression output size
- After Batch 6: Full integration test (create propietario → create mascota → view detail pages)

---

**Tareas generadas**: 2026-08-04  
**Total**: 22 tareas, ~11.5 horas  
**REQ Traceability**: 53 ACs cubiertos  
**Ready for**: sdd-apply (implementation phase)
