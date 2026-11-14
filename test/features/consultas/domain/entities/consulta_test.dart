import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

void main() {
  group('Consulta Entity', () {
    final validFechaConsulta = DateTime(2026, 8, 5, 10, 30);
    final validProximaCita = DateTime(2026, 8, 12, 15, 0);

    test('should create consulta with required fields only', () {
      // Arrange & Act
      final consulta = Consulta(
        id: 'test-id-123',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        veterinario: 'Dr. García',
        estado: ConsultaEstado.pendiente,
        adjuntos: [],
        activa: true,
        fechaAlta: DateTime.now(),
      );

      // Assert
      expect(consulta.id, 'test-id-123');
      expect(consulta.mascotaId, 'mascota-456');
      expect(consulta.fechaConsulta, validFechaConsulta);
      expect(consulta.motivo, 'Consulta de control');
      expect(consulta.veterinario, 'Dr. García');
      expect(consulta.estado, ConsultaEstado.pendiente);
      expect(consulta.adjuntos, isEmpty);
      expect(consulta.activa, isTrue);
      expect(consulta.sintomas, isNull);
      expect(consulta.diagnostico, isNull);
      expect(consulta.tratamiento, isNull);
      expect(consulta.observaciones, isNull);
      expect(consulta.proximaCita, isNull);
      expect(consulta.fechaBaja, isNull);
    });

    test('should create consulta with all fields including optionals', () {
      // Arrange & Act
      final consulta = Consulta(
        id: 'test-id-123',
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        sintomas: 'Tos y estornudos',
        diagnostico: 'Resfriado común',
        tratamiento: 'Antibióticos 5 días',
        observaciones: 'Seguir evolución',
        veterinario: 'Dr. García',
        proximaCita: validProximaCita,
        adjuntos: ['base64-image-1', 'base64-image-2'],
        estado: ConsultaEstado.enCurso,
        activa: true,
        fechaAlta: DateTime.now(),
        fechaBaja: null,
      );

      // Assert
      expect(consulta.sintomas, 'Tos y estornudos');
      expect(consulta.diagnostico, 'Resfriado común');
      expect(consulta.tratamiento, 'Antibióticos 5 días');
      expect(consulta.observaciones, 'Seguir evolución');
      expect(consulta.proximaCita, validProximaCita);
      expect(consulta.adjuntos, hasLength(2));
      expect(consulta.estado, ConsultaEstado.enCurso);
    });

    test('should generate UUID v4 for id when using factory constructor', () {
      // Arrange & Act
      final consulta = Consulta.create(
        mascotaId: 'mascota-456',
        fechaConsulta: validFechaConsulta,
        motivo: 'Consulta de control',
        veterinario: 'Dr. García',
      );

      // Assert
      expect(consulta.id, isNotEmpty);
      expect(consulta.id.length,
          36); // UUID v4 format: xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
      expect(consulta.id.contains('-'), isTrue);
      expect(consulta.activa, isTrue);
      expect(consulta.estado, ConsultaEstado.pendiente);
      expect(consulta.adjuntos, isEmpty);
      expect(consulta.fechaAlta, isNotNull);
    });

    test('should throw ArgumentError when motivo is less than 3 characters',
        () {
      // Arrange & Act & Assert
      expect(
        () => Consulta(
          id: 'test-id',
          mascotaId: 'mascota-456',
          fechaConsulta: validFechaConsulta,
          motivo: 'ab', // Only 2 chars
          veterinario: 'Dr. García',
          estado: ConsultaEstado.pendiente,
          adjuntos: [],
          activa: true,
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('Motivo debe tener al menos 3 caracteres'),
        )),
      );
    });

    test(
        'should throw ArgumentError when veterinario is less than 2 characters',
        () {
      // Arrange & Act & Assert
      expect(
        () => Consulta(
          id: 'test-id',
          mascotaId: 'mascota-456',
          fechaConsulta: validFechaConsulta,
          motivo: 'Consulta de control',
          veterinario: 'D', // Only 1 char
          estado: ConsultaEstado.pendiente,
          adjuntos: [],
          activa: true,
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('Veterinario debe tener al menos 2 caracteres'),
        )),
      );
    });

    test('should throw ArgumentError when fechaConsulta is in the future', () {
      // Arrange
      final futureDate = DateTime.now().add(const Duration(days: 5));

      // Act & Assert
      expect(
        () => Consulta(
          id: 'test-id',
          mascotaId: 'mascota-456',
          fechaConsulta: futureDate,
          motivo: 'Consulta de control',
          veterinario: 'Dr. García',
          estado: ConsultaEstado.pendiente,
          adjuntos: [],
          activa: true,
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('La fecha de consulta no puede ser futura'),
        )),
      );
    });
  });

  group('Consulta fechaVencimientoDesparasitacion (REQ-011)', () {
    final base = Consulta(
      id: 'desparasitacion-id',
      mascotaId: 'mascota-456',
      fechaConsulta: DateTime(2026, 8, 5),
      motivo: 'Desparasitación',
      veterinario: 'Dr. García',
      adjuntos: const [],
      estado: ConsultaEstado.pendiente,
      activa: true,
      fechaAlta: DateTime(2026, 8, 5),
      fechaVencimientoDesparasitacion: DateTime(2027, 2, 10),
    );

    test('should preserve fecha when copyWith does not mention it', () {
      final copy = base.copyWith(motivo: 'Control');

      expect(copy.fechaVencimientoDesparasitacion, DateTime(2027, 2, 10));
    });

    test('should replace fecha with copyWith', () {
      final copy = base.copyWith(
        fechaVencimientoDesparasitacion: DateTime(2027, 3, 1),
      );

      expect(copy.fechaVencimientoDesparasitacion, DateTime(2027, 3, 1));
    });

    test('should clear fecha with clear flag', () {
      final copy = base.copyWith(clearFechaVencimientoDesparasitacion: true);

      expect(copy.fechaVencimientoDesparasitacion, isNull);
    });
  });

  group('Consulta nombreVacuna (REQ-001)', () {
    final base = Consulta(
      id: 'vacunacion-id',
      mascotaId: 'mascota-456',
      fechaConsulta: DateTime(2026, 8, 5),
      motivo: 'Vacunación anual',
      veterinario: 'Dr. García',
      adjuntos: const [],
      estado: ConsultaEstado.pendiente,
      activa: true,
      fechaAlta: DateTime(2026, 8, 5),
      tipoEvento: TipoEvento.vacunacion,
      nombreVacuna: 'Rabia',
    );

    test('should keep nombreVacuna via create()', () {
      final consulta = Consulta.create(
        mascotaId: 'mascota-456',
        fechaConsulta: DateTime(2026, 8, 5),
        motivo: 'Vacunación anual',
        veterinario: 'Dr. García',
        tipoEvento: TipoEvento.vacunacion,
        nombreVacuna: 'Rabia',
      );

      expect(consulta.nombreVacuna, 'Rabia');
    });

    test('should preserve nombreVacuna when copyWith does not mention it', () {
      final copy = base.copyWith(motivo: 'Control');

      expect(copy.nombreVacuna, 'Rabia');
    });

    test('should replace nombreVacuna with copyWith', () {
      final copy = base.copyWith(nombreVacuna: 'Moquillo');

      expect(copy.nombreVacuna, 'Moquillo');
    });
  });
}
