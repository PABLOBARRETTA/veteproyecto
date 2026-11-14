import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/data/models/consulta_collection.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

void main() {
  final validFechaConsulta = DateTime(2026, 8, 5, 10, 30);
  final validFechaAlta = DateTime(2026, 8, 5, 9, 0);

  group('ConsultaCollection Hive Model', () {
    test('should serialize to Map correctly', () {
      // Arrange
      final collection = ConsultaCollection(
        id: 'test-id-123',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        veterinario: 'Dr. García',
        estado: 'pendiente',
        adjuntos: [],
        activa: true,
        fechaAlta: validFechaAlta,
      );

      // Act
      final map = collection.toMap();

      // Assert
      expect(map['id'], 'test-id-123');
      expect(map['mascotaId'], 'mascota-456');
      expect(map['fechaConsulta'], validFechaConsulta.toIso8601String());
      expect(map['motivo'], 'Consulta de control');
      expect(map['veterinario'], 'Dr. García');
      expect(map['estado'], 'pendiente');
      expect(map['adjuntos'], isEmpty);
      expect(map['activa'], isTrue);
      expect(map['fechaAlta'], validFechaAlta.toIso8601String());
    });

    test('should deserialize from Map correctly', () {
      // Arrange
      final map = {
        'id': 'test-id-123',
        'mascotaId': 'mascota-456',
        'fechaConsulta': validFechaConsulta.toIso8601String(),
        'motivo': 'Consulta de control',
        'sintomas': 'Tos y estornudos',
        'diagnostico': 'Resfriado común',
        'tratamiento': 'Antibióticos',
        'observaciones': 'Seguir evolución',
        'veterinario': 'Dr. García',
        'proximaCita': null,
        'adjuntos': ['base64-1', 'base64-2'],
        'estado': 'enCurso',
        'activa': true,
        'fechaAlta': validFechaAlta.toIso8601String(),
        'fechaBaja': null,
      };

      // Act
      final collection = ConsultaCollection.fromMap(map);

      // Assert
      expect(collection.id, 'test-id-123');
      expect(collection.mascotaId, 'mascota-456');
      expect(collection.motivo, 'Consulta de control');
      expect(collection.sintomas, 'Tos y estornudos');
      expect(collection.diagnostico, 'Resfriado común');
      expect(collection.estado, 'enCurso');
      expect(collection.adjuntos, hasLength(2));
    });

    test('should roundtrip Map -> Collection -> Map without data loss', () {
      // Arrange
      final originalMap = {
        'id': 'test-id-123',
        'mascotaId': 'mascota-456',
        'fechaConsulta': validFechaConsulta.toIso8601String(),
        'motivo': 'Consulta de control',
        'sintomas': 'Tos y estornudos',
        'diagnostico': null,
        'tratamiento': null,
        'observaciones': null,
        'veterinario': 'Dr. García',
        'proximaCita': null,
        'adjuntos': ['base64-1'],
        'estado': 'pendiente',
        'activa': true,
        'fechaAlta': validFechaAlta.toIso8601String(),
        'fechaBaja': null,
      };

      // Act
      final collection = ConsultaCollection.fromMap(originalMap);
      final roundtripMap = collection.toMap();

      // Assert
      expect(roundtripMap['id'], originalMap['id']);
      expect(roundtripMap['mascotaId'], originalMap['mascotaId']);
      expect(roundtripMap['motivo'], originalMap['motivo']);
      expect(roundtripMap['sintomas'], originalMap['sintomas']);
      expect(roundtripMap['estado'], originalMap['estado']);
      expect(roundtripMap['activa'], originalMap['activa']);
    });

    test(
        'should block editing diagnostico when estado is finalizada (soft-lock)',
        () {
      // Arrange
      final collection = ConsultaCollection(
        id: 'test-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        diagnostico: 'Resfriado común',
        veterinario: 'Dr. García',
        estado: 'finalizada',
        adjuntos: [],
        activa: true,
        fechaAlta: validFechaAlta,
      );

      // Act & Assert
      expect(
        collection.isFieldEditableInEstado(
            'diagnostico', ConsultaEstado.finalizada),
        isFalse,
        reason: 'Diagnostico NO debe ser editable cuando estado=finalizada',
      );

      expect(
        collection.isFieldEditableInEstado(
            'tratamiento', ConsultaEstado.finalizada),
        isFalse,
        reason: 'Tratamiento NO debe ser editable cuando estado=finalizada',
      );

      expect(
        collection.isFieldEditableInEstado(
            'sintomas', ConsultaEstado.finalizada),
        isFalse,
        reason: 'Sintomas NO debe ser editable cuando estado=finalizada',
      );
    });

    test(
        'should allow editing observaciones when estado is finalizada (soft-lock)',
        () {
      // Arrange
      final collection = ConsultaCollection(
        id: 'test-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        observaciones: 'Seguir evolución',
        veterinario: 'Dr. García',
        estado: 'finalizada',
        adjuntos: [],
        activa: true,
        fechaAlta: validFechaAlta,
      );

      // Act & Assert
      expect(
        collection.isFieldEditableInEstado(
            'observaciones', ConsultaEstado.finalizada),
        isTrue,
        reason: 'Observaciones SÍ debe ser editable cuando estado=finalizada',
      );
    });

    test(
        'should allow editing proximaCita when estado is finalizada (soft-lock)',
        () {
      // Arrange
      final collection = ConsultaCollection(
        id: 'test-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        veterinario: 'Dr. García',
        estado: 'finalizada',
        adjuntos: [],
        activa: true,
        fechaAlta: validFechaAlta,
      );

      // Act & Assert
      expect(
        collection.isFieldEditableInEstado(
            'proximaCita', ConsultaEstado.finalizada),
        isTrue,
        reason: 'ProximaCita SÍ debe ser editable cuando estado=finalizada',
      );

      expect(
        collection.isFieldEditableInEstado('motivo', ConsultaEstado.finalizada),
        isTrue,
        reason:
            'Motivo SÍ debe ser editable cuando estado=finalizada (para corregir typos)',
      );
    });
  });

  group('Retrocompatibilidad tipoEvento (REQ-022)', () {
    test('should deserialize legacy Map without tipoEvento as consultaGeneral',
        () {
      // Arrange — registro persistido antes de historia-clinica-v2
      final legacyMap = {
        'id': 'legacy-id',
        'mascotaId': 'mascota-456',
        'fechaConsulta': validFechaConsulta.toIso8601String(),
        'motivo': 'Consulta de control',
        'veterinario': 'Dr. García',
        'adjuntos': <String>[],
        'estado': 'finalizada',
        'activa': true,
        'fechaAlta': validFechaAlta.toIso8601String(),
        'fechaBaja': null,
      };

      // Act
      final collection = ConsultaCollection.fromMap(legacyMap);

      // Assert — sin pérdida de datos (REQ-022)
      expect(collection.tipoEvento, 'consultaGeneral');
      expect(collection.toEntity().tipoEvento, TipoEvento.consultaGeneral);
      expect(collection.motivo, 'Consulta de control');
      expect(collection.veterinario, 'Dr. García');
      expect(collection.estado, 'finalizada');
    });

    test('should deserialize unknown tipoEvento value as consultaGeneral', () {
      final map = {
        'id': 'legacy-id',
        'mascotaId': 'mascota-456',
        'fechaConsulta': validFechaConsulta.toIso8601String(),
        'motivo': 'Consulta de control',
        'veterinario': 'Dr. García',
        'adjuntos': <String>[],
        'estado': 'pendiente',
        'activa': true,
        'fechaAlta': validFechaAlta.toIso8601String(),
        'fechaBaja': null,
        'tipoEvento': 'valorDesconocido',
      };

      final collection = ConsultaCollection.fromMap(map);

      expect(collection.toEntity().tipoEvento, TipoEvento.consultaGeneral);
    });

    test('should roundtrip entity with tipoEvento and optional fields', () {
      // Arrange
      final entity = Consulta(
        id: 'roundtrip-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Vacuna anual',
        veterinario: 'Dr. García',
        adjuntos: const [],
        estado: ConsultaEstado.finalizada,
        activa: true,
        fechaAlta: validFechaAlta,
        tipoEvento: TipoEvento.vacunacion,
        loteVacuna: 'L-2026-42',
        fechaVencimientoVacuna: DateTime(2027, 8, 5),
      );

      // Act
      final collection = ConsultaCollection.fromEntity(entity);
      final restored = collection.toEntity();

      // Assert
      expect(restored.tipoEvento, TipoEvento.vacunacion);
      expect(restored.loteVacuna, 'L-2026-42');
      expect(restored.fechaVencimientoVacuna, DateTime(2027, 8, 5));
      expect(collection.toMap()['tipoEvento'], 'vacunacion');
    });
  });

  group('Desparasitación (REQ-011)', () {
    final fechaRefuerzo = DateTime(2027, 2, 10);

    test('should serialize and deserialize fechaVencimientoDesparasitacion',
        () {
      final collection = ConsultaCollection(
        id: 'desparasitacion-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Desparasitación',
        veterinario: 'Dr. García',
        tipoEvento: 'desparasitacion',
        productoDesparasitante: 'Antipulgas',
        fechaVencimientoDesparasitacion: fechaRefuerzo,
        adjuntos: const [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: validFechaAlta,
      );

      final map = collection.toMap();
      final restored = ConsultaCollection.fromMap(map);

      expect(map['fechaVencimientoDesparasitacion'],
          fechaRefuerzo.toIso8601String());
      expect(restored.fechaVencimientoDesparasitacion, fechaRefuerzo);
      expect(
          restored.toEntity().fechaVencimientoDesparasitacion, fechaRefuerzo);
    });

    test('should load legacy record without field as null (no data loss)', () {
      final legacyMap = {
        'id': 'legacy-desparasitacion',
        'mascotaId': 'mascota-456',
        'fechaConsulta': validFechaConsulta.toIso8601String(),
        'motivo': 'Desparasitación',
        'veterinario': 'Dr. García',
        'adjuntos': <String>[],
        'estado': 'pendiente',
        'activa': true,
        'fechaAlta': validFechaAlta.toIso8601String(),
        'fechaBaja': null,
        'tipoEvento': 'desparasitacion',
        'productoDesparasitante': 'Antipulgas',
      };

      final collection = ConsultaCollection.fromMap(legacyMap);

      expect(collection.fechaVencimientoDesparasitacion, isNull);
      expect(collection.productoDesparasitante, 'Antipulgas');
      expect(collection.toEntity().fechaVencimientoDesparasitacion, isNull);
    });

    test('should roundtrip entity with fechaVencimientoDesparasitacion', () {
      final entity = Consulta(
        id: 'roundtrip-desparasitacion',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Desparasitación',
        veterinario: 'Dr. García',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: validFechaAlta,
        tipoEvento: TipoEvento.desparasitacion,
        productoDesparasitante: 'Antipulgas',
        fechaVencimientoDesparasitacion: fechaRefuerzo,
      );

      final restored = ConsultaCollection.fromEntity(entity).toEntity();

      expect(restored.tipoEvento, TipoEvento.desparasitacion);
      expect(restored.fechaVencimientoDesparasitacion, fechaRefuerzo);
    });
  });

  group('nombreVacuna (REQ-001/REQ-031)', () {
    test('should roundtrip entity with nombreVacuna', () {
      final entity = Consulta(
        id: 'vacunacion-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Vacunación anual',
        veterinario: 'Dr. García',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: validFechaAlta,
        tipoEvento: TipoEvento.vacunacion,
        nombreVacuna: 'Rabia',
        loteVacuna: 'L-2026-42',
      );

      final collection = ConsultaCollection.fromEntity(entity);
      final map = collection.toMap();
      final restored = ConsultaCollection.fromMap(map).toEntity();

      expect(map['nombreVacuna'], 'Rabia');
      expect(restored.nombreVacuna, 'Rabia');
      expect(restored.loteVacuna, 'L-2026-42');
      expect(restored.tipoEvento, TipoEvento.vacunacion);
    });

    test('should load legacy record without nombreVacuna as null (no data loss)',
        () {
      final legacyMap = {
        'id': 'legacy-vacunacion',
        'mascotaId': 'mascota-456',
        'fechaConsulta': validFechaConsulta.toIso8601String(),
        'motivo': 'Vacunación anual',
        'veterinario': 'Dr. García',
        'adjuntos': <String>[],
        'estado': 'pendiente',
        'activa': true,
        'fechaAlta': validFechaAlta.toIso8601String(),
        'fechaBaja': null,
        'tipoEvento': 'vacunacion',
        'loteVacuna': 'L-2026-42',
      };

      final collection = ConsultaCollection.fromMap(legacyMap);

      expect(collection.nombreVacuna, isNull);
      expect(collection.toEntity().nombreVacuna, isNull);
      expect(collection.toEntity().motivo, 'Vacunación anual');
      expect(collection.loteVacuna, 'L-2026-42');
    });

    test('should block nombreVacuna when estado is finalizada (REQ-021)', () {
      final collection = ConsultaCollection(
        id: 'test-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Vacunación anual',
        veterinario: 'Dr. García',
        estado: 'finalizada',
        adjuntos: [],
        activa: true,
        fechaAlta: validFechaAlta,
        tipoEvento: 'vacunacion',
        nombreVacuna: 'Rabia',
      );

      expect(
        collection.isFieldEditableInEstado(
            'nombreVacuna', ConsultaEstado.finalizada),
        isFalse,
      );
      expect(
        collection.isFieldEditableInEstado(
            'nombreVacuna', ConsultaEstado.pendiente),
        isTrue,
      );
    });
  });

  group('Soft-lock tipoEvento (REQ-021/REQ-026)', () {
    test(
        'should block tipoEvento and conditional clinical fields when finalizada',
        () {
      // Arrange
      final collection = ConsultaCollection(
        id: 'test-id',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Vacuna anual',
        veterinario: 'Dr. García',
        estado: 'finalizada',
        adjuntos: [],
        activa: true,
        fechaAlta: validFechaAlta,
        tipoEvento: 'vacunacion',
      );

      // Act & Assert — tipo bloqueado como el soft-lock existente (REQ-021 Esc.3)
      expect(
        collection.isFieldEditableInEstado(
            'tipoEvento', ConsultaEstado.finalizada),
        isFalse,
        reason: 'TipoEvento NO debe ser editable cuando estado=finalizada',
      );

      // Campos clínicos condicionales también bloqueados
      expect(
        collection.isFieldEditableInEstado(
            'loteVacuna', ConsultaEstado.finalizada),
        isFalse,
      );
      expect(
        collection.isFieldEditableInEstado(
            'fechaVencimientoVacuna', ConsultaEstado.finalizada),
        isFalse,
      );
      expect(
        collection.isFieldEditableInEstado(
            'protocoloAnestesia', ConsultaEstado.finalizada),
        isFalse,
      );
      expect(
        collection.isFieldEditableInEstado(
            'productoDesparasitante', ConsultaEstado.finalizada),
        isFalse,
      );
      expect(
        collection.isFieldEditableInEstado(
            'fechaVencimientoDesparasitacion', ConsultaEstado.finalizada),
        isFalse,
      );

      // Comportamiento preservado en estados no finalizados (REQ-026)
      expect(
        collection.isFieldEditableInEstado(
            'tipoEvento', ConsultaEstado.pendiente),
        isTrue,
      );
    });
  });
}
