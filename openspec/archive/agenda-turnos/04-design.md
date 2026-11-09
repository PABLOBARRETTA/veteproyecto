# 04-design.md — Diseño: Agenda y Gestión de Turnos

**Change:** agenda-turnos
**Fase:** Design
**Fecha:** 2026-09-03
**Autor:** sdd-design agent
**Fase previa:** [01-explore.md](./01-explore.md) · [02-proposal.md](./02-proposal.md) (aprobada)
**Estado:** CONFIRMADO (typeIds y número de cajas validados por el usuario)

---

## 1. Resumen Ejecutivo

Este documento define las firmas concretas del módulo `lib/features/turnos/` replicando el patrón real de `consultas` (Clean Architecture: `domain/application/infrastructure/data/presentation`), con tres decisiones ya cerradas por el usuario (solapamiento estricto con `bufferMinutes` extensible, promoción manual de lista de espera vía `PromoteListaEsperaEntryUseCase`, y `typeId: 4`/`typeId: 5` para `VeterinarioCollection`/`TurnoCollection`), más las decisiones de diseño derivadas que estaban abiertas en la propuesta: convención de manejo de errores (excepciones tipadas, NO `Either` — ver ADR-4), wiring real de adaptadores Hive (hoy inexistente en `consultas`, ver ADR-3), y persistencia de `ListaEsperaEntry` en una tercera caja con `typeId: 6` (deviación explícita de "2 cajas" de la propuesta, ver ADR-5).

---

## 2. Estructura de Carpetas Final

```
lib/features/turnos/
├── domain/
│   ├── entities/
│   │   ├── turno.dart
│   │   ├── turno_estado.dart
│   │   ├── veterinario.dart
│   │   ├── lista_espera_entry.dart
│   │   └── lista_espera_estado.dart
│   ├── exceptions/
│   │   └── turno_exceptions.dart
│   ├── repositories/
│   │   ├── i_turnos_repository.dart
│   │   ├── i_veterinarios_repository.dart
│   │   └── i_lista_espera_repository.dart
│   └── usecases/
│       ├── create_turno_usecase.dart
│       ├── reschedule_turno_usecase.dart
│       ├── cancel_turno_usecase.dart
│       ├── validate_turno_overlap_usecase.dart
│       └── promote_lista_espera_entry_usecase.dart
├── application/
│   ├── models/
│   │   └── promocion_propuesta.dart      # objeto de aplicación, no persistido
│   └── providers/
│       └── turnos_provider.dart           # Riverpod: repos, casos de uso, propuesta de promoción activa
├── infrastructure/
│   ├── persistence/
│   │   ├── turnos_dao.dart
│   │   ├── veterinarios_dao.dart
│   │   └── lista_espera_dao.dart
│   └── repositories/
│       ├── turnos_repository_impl.dart
│       ├── veterinarios_repository_impl.dart
│       └── lista_espera_repository_impl.dart
├── data/
│   └── models/
│       ├── turno_collection.dart (+ .g.dart)
│       ├── veterinario_collection.dart (+ .g.dart)
│       └── lista_espera_entry_collection.dart (+ .g.dart)
└── presentation/
    ├── pages/     # fuera de alcance detallado (propuesta §3.2)
    └── widgets/
```

Diferencia vs. la propuesta (§4.6): se agrega `domain/exceptions/`, `domain/entities/lista_espera_estado.dart`, `domain/repositories/i_lista_espera_repository.dart`, `infrastructure/{persistence,repositories}/lista_espera_*`, `data/models/lista_espera_entry_collection.dart` y `application/models/promocion_propuesta.dart`. Ninguno de estos archivos estaba explícito en la propuesta porque `ListaEsperaEntry` no tenía resuelta su persistencia (ver ADR-5).

---

## 3. Decisiones de Diseño (ADR)

### ADR-1: Solapamiento estricto `[inicio, fin)` con `bufferMinutes` extensible

**Decisión (oficial, no reabrir):** dos turnos solapan si `a.inicio < b.fin && b.inicio < a.fin`. Turnos contiguos (`fin_A == inicio_B`) NO solapan. `bufferMinutes` (parámetro nombrado, default `0`) extiende simétricamente cada turno *existente* antes de comparar: `[inicio - buffer, fin + buffer)`. Con `buffer = 0` el comportamiento es exactamente la intersección estricta. Ver §5.

**Por qué extensible sin romper la firma**: agregar un parámetro nombrado con default no rompe call-sites existentes ni el contrato del método; una futura extensión (ej. buffer distinto antes/después) se resolvería agregando *otro* parámetro nombrado con default, nunca un overload nuevo.

### ADR-2: Promoción de lista de espera es 100% manual

**Decisión (oficial, no reabrir):** `CancelTurnoUseCase` **no** promueve automáticamente a nadie. Al cancelar un turno, si existen candidatos en lista de espera compatibles, se construye un objeto `PromocionPropuesta` (capa de aplicación, no persistido) que la UI muestra con una acción de un clic. Esa acción invoca explícitamente `PromoteListaEsperaEntryUseCase`. No existe ningún listener, stream o efecto automático que confirme la promoción sin esa invocación explícita del operador.

### ADR-3: `typeId` 4/5, adapters registrados, cajas tipadas (nuevo wiring, no toca `consultas`)

**Hallazgo verificado (dado, no rescanear):** el único `@HiveType` real en `lib/` es `ConsultaCollection` (`typeId: 3`). No existe **ningún** `Hive.registerAdapter()` en código de producción — `lib/core/database/isar_database.dart::openHiveDatabase()` abre `mascotas`/`propietarios` sin tipar y `consultas` como `Box<Map>`, serializando a mano vía `toMap()`/`fromMap()`. El adaptador generado `ConsultaCollectionAdapter` existe (`consulta_collection.g.dart`) pero está desconectado — no se usa en runtime.

**Decisión:**
- `VeterinarioCollection` → `typeId: 4`. `TurnoCollection` → `typeId: 5`. `ListaEsperaEntryCollection` → `typeId: 6` (ver ADR-5). Orden confirmado explícitamente por el usuario (veterinariosBox/turnosBox/listaEsperaBox = 4/5/6).
- Los tres se registran con `Hive.registerAdapter(...)` dentro de `openHiveDatabase()`, **antes** de abrir cualquier caja nueva:
  ```dart
  Future<void> openHiveDatabase() async {
    await Hive.initFlutter();

    // Cajas existentes (sin cambios)
    await Hive.openBox('mascotas');
    await Hive.openBox('propietarios');
    await Hive.openBox<Map>('consultas');

    // --- Módulo turnos (nuevo) ---
    Hive.registerAdapter(VeterinarioCollectionAdapter());
    Hive.registerAdapter(TurnoCollectionAdapter());
    Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());

    await Hive.openBox<VeterinarioCollection>('veterinarios');
    await Hive.openBox<TurnoCollection>('turnos');
    await Hive.openBox<ListaEsperaEntryCollection>('lista_espera');

    if (isDevelopment) {
      print('[HiveDatabase] Cajas abiertas correctamente');
    }
  }
  ```
- Las cajas nuevas se abren **tipadas** (`Box<TurnoCollection>`, no `Box<Map>`), a diferencia de `consultas`.

**Justificación (tipado vs. `Box<Map>` como `consultas`):** el patrón de `consultas` con `Box<Map>` + `toMap()`/`fromMap()` manual es, en los hechos, un wiring incompleto — el adaptador generado existe pero nunca se conectó (probable resto de una migración Isar→Hive apurada, consistente con el nombre engañoso `isar_database.dart`). Replicar ese gap en un módulo nuevo perpetuaría la misma deuda. Usar cajas tipadas con adaptador registrado es:
1. Menos código (no hace falta `toMap()`/`fromMap()` para I/O de Hive, solo para exportación futura si se necesitara).
2. Type-safe en compilación.
3. Estrictamente aditivo: no toca `mascotas`, `propietarios` ni `consultas`, que siguen funcionando exactamente igual.

Retrofittear `consultas` a cajas tipadas queda **fuera de alcance** de este cambio (riesgo/oportunidad futura, ver §10).

### ADR-4: Manejo de errores — excepciones tipadas, NO `Either`

**Verificado en código real (no asumido):** `pubspec.yaml` declara `dartz: ^0.10.1` con el comentario `# Functional programming (Either for error handling)`, pero **ningún archivo bajo `lib/features/consultas/` lo usa**. `IConsultasRepository`, `ConsultasRepositoryImpl` y la entidad `Consulta` manejan fallas exclusivamente con `throw Exception(...)` (repositorio) y `throw ArgumentError(...)` (invariantes de entidad en el constructor).

**Decisión:** los casos de uso de `turnos` siguen la misma convención real (no la aspiracional de `dartz`): validación de invariantes en el constructor de la entidad vía `ArgumentError`, y fallas de reglas de negocio/orquestación vía excepciones tipadas propias en `domain/exceptions/turno_exceptions.dart` (`TurnoOverlapException`, `TurnoNotFoundException`, `VeterinarioNotFoundException`, `VeterinarioInactivoException`, `InvalidTurnoTransitionException`, `ListaEsperaEntryNotFoundException`). Esto es una mejora incremental sobre `Exception` genérica (permite `catch on TurnoOverlapException` específico en la UI/tests) sin introducir un paradigma (`Either`) que el resto del código no usa. `turnos` es el primer módulo con capa `domain/usecases/` explícita en el proyecto — se documenta como precedente, no como parche aislado.

### ADR-5: `ListaEsperaEntry` necesita persistencia propia → 3ª caja, `typeId: 6` (deviación de la propuesta)

La propuesta (02-proposal.md §4.5) y la exploración (01-explore.md, "Impacto en Base de Datos") afirman "2 cajas nuevas: `turnosBox`, `veterinariosBox`". Pero la misma propuesta (§3.1.4) exige `ListaEsperaEntry` como **entidad independiente** de `Turno` — no puede vivir dentro de `turnosBox` sin mezclar dos esquemas distintos en una caja tipada (`Box<TurnoCollection>` no admite instancias de otro tipo), y meterla en `Box<Map>` aparte del resto rompería la consistencia de tipado decidida en ADR-3.

**Decisión:** se agrega una tercera caja `lista_espera` con `ListaEsperaEntryCollection` (`typeId: 6`), registrada igual que las otras dos. Esto es una consecuencia directa y necesaria de una decisión que la propia propuesta ya había tomado (lista de espera como entidad separada), no una ampliación de alcance funcional. **Decisión confirmada por el usuario**: 3 cajas nuevas (`veterinariosBox`=4, `turnosBox`=5, `listaEsperaBox`=6), reemplazando el conteo de 2 cajas de la propuesta original.

---

## 4. Entidades de Dominio

### 4.1 `TurnoEstado`

```dart
enum TurnoEstado { pendiente, confirmado, cancelado, atendido, ausente }

extension TurnoEstadoExtension on TurnoEstado {
  /// Transiciones válidas (state machine mínima, ver 02-proposal.md §4.2).
  bool canTransitionTo(TurnoEstado nuevo) {
    switch (this) {
      case TurnoEstado.pendiente:
        return nuevo == TurnoEstado.confirmado || nuevo == TurnoEstado.cancelado;
      case TurnoEstado.confirmado:
        return nuevo == TurnoEstado.cancelado ||
            nuevo == TurnoEstado.atendido ||
            nuevo == TurnoEstado.ausente;
      case TurnoEstado.cancelado:
      case TurnoEstado.atendido:
      case TurnoEstado.ausente:
        return false; // estados terminales
    }
  }

  String get label { /* análogo a ConsultaEstadoExtension.label */ }
  String toJson() => name;
  static TurnoEstado fromJson(String json) => TurnoEstado.values.byName(json);
}
```

### 4.2 `Turno`

```dart
class Turno {
  final String id;
  final String mascotaId;
  final String veterinarioId;
  final DateTime fechaHoraInicio;
  final DateTime fechaHoraFin;
  final TurnoEstado estado;
  final String motivo;
  final String? observaciones;
  final DateTime fechaAlta;
  final DateTime? fechaUltimaModificacion;

  Turno({
    required this.id,
    required this.mascotaId,
    required this.veterinarioId,
    required this.fechaHoraInicio,
    required this.fechaHoraFin,
    required this.estado,
    required this.motivo,
    this.observaciones,
    required this.fechaAlta,
    this.fechaUltimaModificacion,
  }) {
    if (motivo.trim().length < 3) {
      throw ArgumentError('Motivo debe tener al menos 3 caracteres');
    }
    if (!fechaHoraFin.isAfter(fechaHoraInicio)) {
      throw ArgumentError('fechaHoraFin debe ser posterior a fechaHoraInicio');
    }
    if (mascotaId.trim().isEmpty) throw ArgumentError('mascotaId requerido');
    if (veterinarioId.trim().isEmpty) throw ArgumentError('veterinarioId requerido');
  }

  factory Turno.create({
    required String mascotaId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    required String motivo,
    String? observaciones,
    TurnoEstado estado = TurnoEstado.pendiente,
  }) {
    const uuid = Uuid();
    return Turno(
      id: uuid.v4(),
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      estado: estado,
      motivo: motivo,
      observaciones: observaciones,
      fechaAlta: DateTime.now(),
    );
  }

  Turno copyWith({ /* todos los campos, análogo a Consulta.copyWith */ });

  @override
  bool operator ==(Object other) => identical(this, other) || (other is Turno && other.id == id);
  @override
  int get hashCode => id.hashCode;
}
```

**Nota de diseño**: no hay flag `activo`/`fechaBaja` como en `Consulta` — el ciclo de vida de `Turno` se gobierna 100% por `TurnoEstado` (cancelar = `estado = cancelado`, no soft-delete aparte). Un turno cancelado sigue siendo un registro histórico consultable vía `getTurnosByRangoFecha`.

### 4.3 `Veterinario`

```dart
class Veterinario {
  final String id;
  final String nombre;
  final String? especialidad;
  final bool activo;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  Veterinario({
    required this.id,
    required this.nombre,
    this.especialidad,
    required this.activo,
    required this.fechaAlta,
    this.fechaBaja,
  }) {
    if (nombre.trim().length < 2) {
      throw ArgumentError('Nombre debe tener al menos 2 caracteres');
    }
  }

  factory Veterinario.create({required String nombre, String? especialidad}) {
    const uuid = Uuid();
    return Veterinario(
      id: uuid.v4(),
      nombre: nombre,
      especialidad: especialidad,
      activo: true,
      fechaAlta: DateTime.now(),
    );
  }

  Veterinario copyWith({ /* ... */ });
}
```

**Nota de diseño**: la propuesta (§3.1.1) solo pedía `(id, nombre, especialidad opcional)`. Se agregan `activo`/`fechaAlta`/`fechaBaja` para ser consistente con el patrón de soft-delete usado en `Mascota`/`Propietario`/`Consulta` — desactivar un veterinario no debe borrar el historial de turnos que referencian su `veterinarioId`.

### 4.4 `ListaEsperaEntry` y `ListaEsperaEstado`

```dart
enum ListaEsperaEstado { esperando, promovida, cancelada }

class ListaEsperaEntry {
  final String id;
  final String mascotaId;
  final String? veterinarioId; // null = sin preferencia (cualquier veterinario)
  final String motivo;
  final DateTime fechaSolicitud; // usado para orden FIFO
  final ListaEsperaEstado estado;
  final String? observaciones;

  ListaEsperaEntry({
    required this.id,
    required this.mascotaId,
    this.veterinarioId,
    required this.motivo,
    required this.fechaSolicitud,
    required this.estado,
    this.observaciones,
  }) {
    if (motivo.trim().length < 3) {
      throw ArgumentError('Motivo debe tener al menos 3 caracteres');
    }
    if (mascotaId.trim().isEmpty) throw ArgumentError('mascotaId requerido');
  }

  factory ListaEsperaEntry.create({
    required String mascotaId,
    String? veterinarioId,
    required String motivo,
    String? observaciones,
  }) {
    const uuid = Uuid();
    return ListaEsperaEntry(
      id: uuid.v4(),
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      fechaSolicitud: DateTime.now(),
      estado: ListaEsperaEstado.esperando,
      observaciones: observaciones,
    );
  }

  ListaEsperaEntry copyWith({ /* ... */ });
}
```

### 4.5 Excepciones de dominio (`domain/exceptions/turno_exceptions.dart`)

```dart
class TurnoOverlapException implements Exception {
  final String message;
  TurnoOverlapException(this.message);
}

class TurnoNotFoundException implements Exception {
  final String turnoId;
  TurnoNotFoundException(this.turnoId);
}

class VeterinarioNotFoundException implements Exception {
  final String veterinarioId;
  VeterinarioNotFoundException(this.veterinarioId);
}

class VeterinarioInactivoException implements Exception {
  final String veterinarioId;
  VeterinarioInactivoException(this.veterinarioId);
}

class InvalidTurnoTransitionException implements Exception {
  final TurnoEstado desde;
  final TurnoEstado hasta;
  InvalidTurnoTransitionException(this.desde, this.hasta);
}

class ListaEsperaEntryNotFoundException implements Exception {
  final String entryId;
  ListaEsperaEntryNotFoundException(this.entryId);
}
```

---

## 5. Validador de Solapamiento

`domain/usecases/validate_turno_overlap_usecase.dart` — función pura, sin dependencias de Hive/Flutter, 100% testeable de forma aislada (Strict TDD).

```dart
class ValidateTurnoOverlapUseCase {
  /// Devuelve `true` si [propuesto] solapa con algún turno activo de [existentes].
  ///
  /// - Solapamiento estricto de intervalos `[inicio, fin)`: turnos contiguos
  ///   (`fin_A == inicio_B`) NO se consideran solapados.
  /// - [existentes] debe venir pre-filtrado por el caller (mismo veterinarioId,
  ///   estado != cancelado, excluyendo el propio turno si es un reschedule).
  /// - [bufferMinutes] (default 0) extiende simétricamente cada turno de
  ///   [existentes] antes de comparar: `[inicio - buffer, fin + buffer)`.
  ///   Parámetro nombrado con default: extensible sin romper la firma pública.
  bool call(
    Turno propuesto,
    List<Turno> existentes, {
    int bufferMinutes = 0,
  }) {
    final buffer = Duration(minutes: bufferMinutes);
    for (final existente in existentes) {
      final inicioExt = existente.fechaHoraInicio.subtract(buffer);
      final finExt = existente.fechaHoraFin.add(buffer);
      final solapa = propuesto.fechaHoraInicio.isBefore(finExt) &&
          inicioExt.isBefore(propuesto.fechaHoraFin);
      if (solapa) return true;
    }
    return false;
  }
}
```

La capa de repositorio (`TurnosRepositoryImpl.create()`/`update()`) invoca este mismo caso de uso como **verificación defensiva** antes de escribir en Hive (proposal §4.3), cubriendo llamadas que evadan `CreateTurnoUseCase`/`RescheduleTurnoUseCase`.

---

## 6. Casos de Uso

### 6.1 `CreateTurnoUseCase`

> **Enmienda (ver 06-apply-progress.md §18.8)**: se agrega `IMascotasRepository`
> como 4ª dependencia requerida, para cerrar el gap de REQ-001 Esc.1.5
> documentado en §18.3 (el diseño original no lo inyectaba). La implementación
> real (`lib/features/turnos/domain/usecases/create_turno_usecase.dart`) valida
> existencia de veterinario y luego de mascota (sin el chequeo de
> `vet.activo`/`bufferMinutes` de este pseudocódigo — ver nota de alcance en
> §18.1/§18.2 de 06-apply-progress.md); el firmado abajo refleja el ajuste de
> dependencias, no una reescritura completa del pseudocódigo original.

```dart
class CreateTurnoUseCase {
  final ITurnosRepository turnosRepository;
  final IVeterinariosRepository veterinariosRepository;
  final IMascotasRepository mascotasRepository; // Enmienda §18.8
  final ValidateTurnoOverlapUseCase validateOverlap;

  CreateTurnoUseCase(
    this.turnosRepository,
    this.veterinariosRepository,
    this.mascotasRepository,
    this.validateOverlap,
  );

  /// Lanza [VeterinarioNotFoundException] / [VeterinarioInactivoException] /
  /// [MascotaNotFoundException] / [TurnoOverlapException] / [ArgumentError]
  /// (invariantes de [Turno]).
  Future<Turno> call({
    required String mascotaId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    required String motivo,
    String? observaciones,
    int bufferMinutes = 0,
  }) async {
    final vet = await veterinariosRepository.getById(veterinarioId);
    if (vet == null) throw VeterinarioNotFoundException(veterinarioId);
    if (!vet.activo) throw VeterinarioInactivoException(veterinarioId);

    // Enmienda §18.8: valida existencia de mascota ANTES de comprobar solapamientos.
    final mascota = await mascotasRepository.getById(mascotaId);
    if (mascota == null) throw MascotaNotFoundException(mascotaId);

    final propuesto = Turno.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      motivo: motivo,
      observaciones: observaciones,
    );

    final existentes = (await turnosRepository.getTurnosByVeterinario(veterinarioId))
        .where((t) => t.estado != TurnoEstado.cancelado)
        .toList();

    if (validateOverlap(propuesto, existentes, bufferMinutes: bufferMinutes)) {
      throw TurnoOverlapException(
        'El turno se solapa con otro turno activo del veterinario $veterinarioId',
      );
    }

    await turnosRepository.create(propuesto);
    return propuesto;
  }
}
```

### 6.2 `RescheduleTurnoUseCase`

```dart
class RescheduleTurnoUseCase {
  final ITurnosRepository turnosRepository;
  final ValidateTurnoOverlapUseCase validateOverlap;

  RescheduleTurnoUseCase(this.turnosRepository, this.validateOverlap);

  /// Lanza [TurnoNotFoundException] / [InvalidTurnoTransitionException]
  /// (si el turno está en estado terminal) / [TurnoOverlapException].
  Future<Turno> call({
    required String turnoId,
    required DateTime nuevaFechaHoraInicio,
    required DateTime nuevaFechaHoraFin,
    int bufferMinutes = 0,
  }) async {
    final turno = await turnosRepository.getById(turnoId);
    if (turno == null) throw TurnoNotFoundException(turnoId);
    if (turno.estado == TurnoEstado.cancelado ||
        turno.estado == TurnoEstado.atendido ||
        turno.estado == TurnoEstado.ausente) {
      throw InvalidTurnoTransitionException(turno.estado, turno.estado);
    }

    final propuesto = turno.copyWith(
      fechaHoraInicio: nuevaFechaHoraInicio,
      fechaHoraFin: nuevaFechaHoraFin,
    );

    final existentes = (await turnosRepository.getTurnosByVeterinario(turno.veterinarioId))
        .where((t) => t.id != turno.id && t.estado != TurnoEstado.cancelado)
        .toList();

    if (validateOverlap(propuesto, existentes, bufferMinutes: bufferMinutes)) {
      throw TurnoOverlapException(
        'La reprogramación se solapa con otro turno activo del veterinario ${turno.veterinarioId}',
      );
    }

    final actualizado = propuesto.copyWith(fechaUltimaModificacion: DateTime.now());
    await turnosRepository.update(actualizado);
    return actualizado;
  }
}
```

### 6.3 `CancelTurnoUseCase`

```dart
class CancelTurnoResult {
  final Turno turnoCancelado;
  final PromocionPropuesta? promocionPropuesta; // null si no hay candidatos
  CancelTurnoResult({required this.turnoCancelado, this.promocionPropuesta});
}

class CancelTurnoUseCase {
  final ITurnosRepository turnosRepository;
  final IListaEsperaRepository listaEsperaRepository;

  CancelTurnoUseCase(this.turnosRepository, this.listaEsperaRepository);

  /// Lanza [TurnoNotFoundException] / [InvalidTurnoTransitionException].
  Future<CancelTurnoResult> call(String turnoId) async {
    final turno = await turnosRepository.getById(turnoId);
    if (turno == null) throw TurnoNotFoundException(turnoId);
    if (!turno.estado.canTransitionTo(TurnoEstado.cancelado)) {
      throw InvalidTurnoTransitionException(turno.estado, TurnoEstado.cancelado);
    }

    final cancelado = turno.copyWith(
      estado: TurnoEstado.cancelado,
      fechaUltimaModificacion: DateTime.now(),
    );
    await turnosRepository.update(cancelado);

    // Genera la PROPUESTA (no promueve nada) — ver ADR-2.
    final candidatos = await listaEsperaRepository.getCandidatos(
      veterinarioId: cancelado.veterinarioId,
    );

    return CancelTurnoResult(
      turnoCancelado: cancelado,
      promocionPropuesta: candidatos.isEmpty
          ? null
          : PromocionPropuesta(
              turnoLiberado: cancelado,
              candidatos: candidatos,
              generadaEn: DateTime.now(),
            ),
    );
  }
}
```

### 6.4 `PromoteListaEsperaEntryUseCase`

Disparado únicamente por la acción de un clic del operador en la UI, nunca automáticamente (ADR-2).

```dart
class PromoteListaEsperaEntryUseCase {
  final IListaEsperaRepository listaEsperaRepository;
  final ITurnosRepository turnosRepository;
  final ValidateTurnoOverlapUseCase validateOverlap;

  PromoteListaEsperaEntryUseCase(
    this.listaEsperaRepository,
    this.turnosRepository,
    this.validateOverlap,
  );

  /// Lanza [ListaEsperaEntryNotFoundException] / [TurnoOverlapException]
  /// (re-chequeo defensivo por si el slot liberado fue ocupado entretanto).
  Future<Turno> call({
    required String listaEsperaEntryId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    int bufferMinutes = 0,
  }) async {
    final entry = await listaEsperaRepository.getById(listaEsperaEntryId);
    if (entry == null) throw ListaEsperaEntryNotFoundException(listaEsperaEntryId);

    final propuesto = Turno.create(
      mascotaId: entry.mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      motivo: entry.motivo,
    );

    final existentes = (await turnosRepository.getTurnosByVeterinario(veterinarioId))
        .where((t) => t.estado != TurnoEstado.cancelado)
        .toList();
    if (validateOverlap(propuesto, existentes, bufferMinutes: bufferMinutes)) {
      throw TurnoOverlapException('El slot liberado ya no está disponible');
    }

    await turnosRepository.create(propuesto);
    await listaEsperaRepository.marcarPromovida(entry.id);
    return propuesto;
  }
}
```

### 6.5 `PromocionPropuesta` (objeto de aplicación, NO persistido)

`application/models/promocion_propuesta.dart` — vive únicamente en memoria/estado de Riverpod, expuesto a la UI para que el operador decida:

```dart
class PromocionPropuesta {
  final Turno turnoLiberado;               // el turno recién cancelado (slot libre)
  final List<ListaEsperaEntry> candidatos; // orden FIFO por fechaSolicitud, filtrados por veterinarioId (match o null=sin preferencia)
  final DateTime generadaEn;

  PromocionPropuesta({
    required this.turnoLiberado,
    required this.candidatos,
    required this.generadaEn,
  });
}
```

**Cómo llega a la UI**: `CancelTurnoUseCase.call()` devuelve `CancelTurnoResult.promocionPropuesta`. La capa `application/providers/turnos_provider.dart` expone un `StateProvider<PromocionPropuesta?>` (o equivalente `StateNotifier`) que la página de agenda setea al recibir ese resultado, y limpia (`= null`) al cerrarse la tarjeta/banner o tras invocar `PromoteListaEsperaEntryUseCase` exitosamente. No hay streams ni listeners de Hive: es un flujo síncrono request→response dentro del mismo caso de uso de cancelación.

---

## 7. Contratos de Repositorio

### 7.1 `ITurnosRepository`

```dart
abstract class ITurnosRepository {
  Future<void> create(Turno turno);
  Future<Turno?> getById(String id);

  /// Consulta central para vistas de calendario (diario/semanal/mensual).
  /// La agrupación por día/semana/mes queda del lado de la UI.
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin);

  /// Usado por el validador de solapamiento (todos los turnos del veterinario,
  /// sin filtrar por rango — el filtrado por estado/exclusión lo hace el caller).
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId);

  Future<List<Turno>> getTurnosByMascotaId(String mascotaId);

  /// Reprogramar/cancelar/confirmar pasan por acá (no hay métodos separados
  /// por transición — el estado destino ya viene resuelto por el use case).
  /// Aplica verificación defensiva de solapamiento antes de escribir (ADR §5).
  Future<void> update(Turno turno);
}
```

### 7.2 `IVeterinariosRepository`

```dart
abstract class IVeterinariosRepository {
  Future<void> create(Veterinario veterinario);
  Future<Veterinario?> getById(String id);
  Future<List<Veterinario>> getAll({bool soloActivos = true});
  Future<void> update(Veterinario veterinario);

  /// Soft delete: activo=false, fechaBaja=now. No borra turnos históricos.
  Future<void> deactivate(String id);
}
```

### 7.3 `IListaEsperaRepository`

```dart
abstract class IListaEsperaRepository {
  Future<void> create(ListaEsperaEntry entry);
  Future<ListaEsperaEntry?> getById(String id);

  /// Candidatos en estado `esperando`, orden FIFO por fechaSolicitud ASC.
  /// Si [veterinarioId] se pasa, prioriza entries con ese veterinarioId o
  /// veterinarioId == null (sin preferencia); si es null, devuelve todos los
  /// que esperan sin filtrar por veterinario.
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId});

  Future<void> marcarPromovida(String id);
  Future<void> cancelar(String id);
}
```

---

## 8. Persistencia Hive

### 8.1 `TurnoCollection` (`typeId: 5`)

```dart
@HiveType(typeId: 5, adapterName: 'TurnoCollectionAdapter')
class TurnoCollection extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) final String mascotaId;
  @HiveField(2) final String veterinarioId;
  @HiveField(3) final DateTime fechaHoraInicio;
  @HiveField(4) final DateTime fechaHoraFin;
  @HiveField(5) final String estado; // TurnoEstado.name
  @HiveField(6) final String motivo;
  @HiveField(7) final String? observaciones;
  @HiveField(8) final DateTime fechaAlta;
  @HiveField(9) final DateTime? fechaUltimaModificacion;

  TurnoCollection({ /* ...todos required salvo observaciones/fechaUltimaModificacion... */ });

  factory TurnoCollection.fromEntity(Turno t) => TurnoCollection(
    id: t.id, mascotaId: t.mascotaId, veterinarioId: t.veterinarioId,
    fechaHoraInicio: t.fechaHoraInicio, fechaHoraFin: t.fechaHoraFin,
    estado: t.estado.toJson(), motivo: t.motivo, observaciones: t.observaciones,
    fechaAlta: t.fechaAlta, fechaUltimaModificacion: t.fechaUltimaModificacion,
  );

  Turno toEntity() => Turno(
    id: id, mascotaId: mascotaId, veterinarioId: veterinarioId,
    fechaHoraInicio: fechaHoraInicio, fechaHoraFin: fechaHoraFin,
    estado: TurnoEstadoExtension.fromJson(estado), motivo: motivo,
    observaciones: observaciones, fechaAlta: fechaAlta,
    fechaUltimaModificacion: fechaUltimaModificacion,
  );
}
```

### 8.2 `VeterinarioCollection` (`typeId: 4`)

```dart
@HiveType(typeId: 4, adapterName: 'VeterinarioCollectionAdapter')
class VeterinarioCollection extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) final String nombre;
  @HiveField(2) final String? especialidad;
  @HiveField(3) final bool activo;
  @HiveField(4) final DateTime fechaAlta;
  @HiveField(5) final DateTime? fechaBaja;

  VeterinarioCollection({ /* ... */ });

  factory VeterinarioCollection.fromEntity(Veterinario v) => VeterinarioCollection(
    id: v.id, nombre: v.nombre, especialidad: v.especialidad,
    activo: v.activo, fechaAlta: v.fechaAlta, fechaBaja: v.fechaBaja,
  );

  Veterinario toEntity() => Veterinario(
    id: id, nombre: nombre, especialidad: especialidad,
    activo: activo, fechaAlta: fechaAlta, fechaBaja: fechaBaja,
  );
}
```

### 8.3 `ListaEsperaEntryCollection` (`typeId: 6`, ver ADR-5)

```dart
@HiveType(typeId: 6, adapterName: 'ListaEsperaEntryCollectionAdapter')
class ListaEsperaEntryCollection extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) final String mascotaId;
  @HiveField(2) final String? veterinarioId;
  @HiveField(3) final String motivo;
  @HiveField(4) final DateTime fechaSolicitud;
  @HiveField(5) final String estado; // ListaEsperaEstado.name
  @HiveField(6) final String? observaciones;

  ListaEsperaEntryCollection({ /* ... */ });

  factory ListaEsperaEntryCollection.fromEntity(ListaEsperaEntry e) => ListaEsperaEntryCollection(
    id: e.id, mascotaId: e.mascotaId, veterinarioId: e.veterinarioId,
    motivo: e.motivo, fechaSolicitud: e.fechaSolicitud,
    estado: e.estado.name, observaciones: e.observaciones,
  );

  ListaEsperaEntry toEntity() => ListaEsperaEntry(
    id: id, mascotaId: mascotaId, veterinarioId: veterinarioId,
    motivo: motivo, fechaSolicitud: fechaSolicitud,
    estado: ListaEsperaEstado.values.byName(estado), observaciones: observaciones,
  );
}
```

### 8.4 Wiring en `openHiveDatabase()`

Ver bloque completo en ADR-3 (§3). Resumen: `registerAdapter` de los 3 adaptadores nuevos, luego `openBox<T>` tipado para `turnos`, `veterinarios`, `lista_espera`, **después** de las cajas existentes sin tocarlas.

### 8.5 DAOs

Mismo shape que `ConsultasDao`, pero operando sobre `Box<T>` tipado (sin `toMap`/`fromMap` para I/O — se guarda/lee el `HiveObject` directamente):

```dart
class TurnosDao {
  final Box<TurnoCollection> _box;
  TurnosDao(this._box);

  Future<void> create(TurnoCollection turno) => _box.put(turno.id, turno);
  TurnoCollection? getById(String id) => _box.get(id);

  List<TurnoCollection> getByRangoFecha(DateTime inicio, DateTime fin) => _box.values
      .where((t) => t.fechaHoraInicio.isBefore(fin) && t.fechaHoraFin.isAfter(inicio))
      .toList()
    ..sort((a, b) => a.fechaHoraInicio.compareTo(b.fechaHoraInicio));

  List<TurnoCollection> getByVeterinario(String veterinarioId) =>
      _box.values.where((t) => t.veterinarioId == veterinarioId).toList();

  List<TurnoCollection> getByMascotaId(String mascotaId) =>
      _box.values.where((t) => t.mascotaId == mascotaId).toList();

  Future<void> update(TurnoCollection turno) => _box.put(turno.id, turno);
}
```

`VeterinariosDao` y `ListaEsperaDao` siguen el mismo shape sobre sus respectivas cajas tipadas.

`TurnosRepositoryImpl` inyecta `TurnosDao` + `ValidateTurnoOverlapUseCase` y aplica la verificación defensiva antes de `create`/`update` (proposal §4.3), lanzando `TurnoOverlapException` si detecta colisión que el caso de uso no debería haber dejado pasar.

---

## 9. Riverpod Providers (resumen)

`application/providers/turnos_provider.dart` sigue el shape de `consultas_provider.dart`: providers de DAO → provider de repositorio (inyectando dependencias) → `FutureProvider.family` para queries (`turnosByRangoFechaProvider`, `veterinariosActivosProvider`) → `StateProvider<PromocionPropuesta?>` para la propuesta de promoción activa (§6.5), limpiado por la UI tras aceptar/descartar.

---

## 10. Riesgos y Decisiones Abiertas

1. **[RESUELTO] 3ª caja Hive (`lista_espera`, ADR-5)**: la propuesta hablaba de 2 cajas nuevas; el usuario confirmó explícitamente 3 cajas nuevas (`veterinariosBox`=4, `turnosBox`=5, `listaEsperaBox`=6), tratando `ListaEsperaEntry` como entidad independiente. No requiere más confirmación — pasa directo a `sdd-tasks`.
2. **Deuda pre-existente no resuelta por este cambio**: `consultas` sigue con adaptador Hive generado pero desconectado (`Box<Map>` + serialización manual). Este diseño no lo toca (fuera de alcance), pero deja evidencia de que sería una limpieza de bajo riesgo a futuro, ahora que `turnos` demuestra el patrón correcto funcionando.
3. **Filtro de candidatos en `getCandidatos(veterinarioId: ...)`**: la propuesta no especificó si la prioridad de match debe ser estricta (solo ese veterinario) o inclusiva (ese veterinario + sin preferencia). Este diseño asume inclusiva; a confirmar en `sdd-tasks`/tests de aceptación.
4. **Relación futura `Consulta.veterinario` ↔ `Veterinario`**: heredado de la propuesta (§5), sin cambios — sigue fuera de alcance.

---

## 11. Próximos Pasos

- `sdd-tasks`: desglosar en tareas atómicas (entidades → excepciones → validador+tests → repos+DAOs+wiring Hive → casos de uso+tests → providers), siguiendo Strict TDD y la estructura espejo en `test/features/turnos/`.
- Punto #1 (3ª caja y typeIds 4/5/6) ya confirmado por el usuario — sin bloqueos para iniciar `sdd-tasks`.
