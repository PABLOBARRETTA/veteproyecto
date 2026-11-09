import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/data/models/consulta_collection.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';

void main() {
  group('ConsultaCollection Hive Model', () {
    final validFechaConsulta = DateTime(2026, 8, 5, 10, 30);
    final validFechaAlta = DateTime(2026, 8, 5, 9, 0);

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

    test('should block editing diagnostico when estado is finalizada (soft-lock)', () {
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
        collection.isFieldEditableInEstado('diagnostico', ConsultaEstado.finalizada),
        isFalse,
        reason: 'Diagnostico NO debe ser editable cuando estado=finalizada',
      );

      expect(
        collection.isFieldEditableInEstado('tratamiento', ConsultaEstado.finalizada),
        isFalse,
        reason: 'Tratamiento NO debe ser editable cuando estado=finalizada',
      );

      expect(
        collection.isFieldEditableInEstado('sintomas', ConsultaEstado.finalizada),
        isFalse,
        reason: 'Sintomas NO debe ser editable cuando estado=finalizada',
      );
    });

    test('should allow editing observaciones when estado is finalizada (soft-lock)', () {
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
        collection.isFieldEditableInEstado('observaciones', ConsultaEstado.finalizada),
        isTrue,
        reason: 'Observaciones SÍ debe ser editable cuando estado=finalizada',
      );
    });

    test('should allow editing proximaCita when estado is finalizada (soft-lock)', () {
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
        collection.isFieldEditableInEstado('proximaCita', ConsultaEstado.finalizada),
        isTrue,
        reason: 'ProximaCita SÍ debe ser editable cuando estado=finalizada',
      );

      expect(
        collection.isFieldEditableInEstado('motivo', ConsultaEstado.finalizada),
        isTrue,
        reason: 'Motivo SÍ debe ser editable cuando estado=finalizada (para corregir typos)',
      );
    });
  });
}
