import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

void main() {
  group('Turno Entity', () {
    final validInicio = DateTime(2026, 9, 10, 10, 0);
    final validFin = DateTime(2026, 9, 10, 11, 0);

    test('should create turno with required fields only', () {
      final turno = Turno(
        id: 'turno-id-123',
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        estado: TurnoEstado.pendiente,
        motivo: 'Consulta de control',
        fechaAlta: DateTime.now(),
      );

      expect(turno.id, 'turno-id-123');
      expect(turno.mascotaId, 'mascota-456');
      expect(turno.veterinarioId, 'vet-789');
      expect(turno.fechaHoraInicio, validInicio);
      expect(turno.fechaHoraFin, validFin);
      expect(turno.estado, TurnoEstado.pendiente);
      expect(turno.motivo, 'Consulta de control');
      expect(turno.observaciones, isNull);
      expect(turno.fechaUltimaModificacion, isNull);
    });

    test('should create turno with optional fields', () {
      final fechaMod = DateTime(2026, 9, 11);
      final turno = Turno(
        id: 'turno-id-123',
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        estado: TurnoEstado.confirmado,
        motivo: 'Consulta de control',
        observaciones: 'Paciente nervioso',
        fechaAlta: DateTime.now(),
        fechaUltimaModificacion: fechaMod,
      );

      expect(turno.observaciones, 'Paciente nervioso');
      expect(turno.fechaUltimaModificacion, fechaMod);
      expect(turno.estado, TurnoEstado.confirmado);
    });

    test('Turno.create() genera UUID v4 y estado default Pendiente', () {
      final turno = Turno.create(
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        motivo: 'Consulta de control',
      );

      expect(turno.id, isNotEmpty);
      expect(turno.id.length, 36);
      expect(turno.id.contains('-'), isTrue);
      expect(turno.estado, TurnoEstado.pendiente);
      expect(turno.fechaAlta, isNotNull);
    });

    test('Turno.create() permite especificar estado explícito', () {
      final turno = Turno.create(
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        motivo: 'Consulta de control',
        estado: TurnoEstado.confirmado,
      );

      expect(turno.estado, TurnoEstado.confirmado);
    });

    test('should throw ArgumentError when motivo.length < 3', () {
      expect(
        () => Turno(
          id: 'turno-id',
          mascotaId: 'mascota-456',
          veterinarioId: 'vet-789',
          fechaHoraInicio: validInicio,
          fechaHoraFin: validFin,
          estado: TurnoEstado.pendiente,
          motivo: 'ab',
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('Motivo debe tener al menos 3 caracteres'),
        )),
      );
    });

    test('should throw ArgumentError when fechaHoraFin no es posterior a fechaHoraInicio', () {
      expect(
        () => Turno(
          id: 'turno-id',
          mascotaId: 'mascota-456',
          veterinarioId: 'vet-789',
          fechaHoraInicio: validInicio,
          fechaHoraFin: validInicio,
          estado: TurnoEstado.pendiente,
          motivo: 'Consulta de control',
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('fechaHoraFin debe ser posterior a fechaHoraInicio'),
        )),
      );
    });

    test('should throw ArgumentError when fechaHoraFin es anterior a fechaHoraInicio', () {
      expect(
        () => Turno(
          id: 'turno-id',
          mascotaId: 'mascota-456',
          veterinarioId: 'vet-789',
          fechaHoraInicio: validInicio,
          fechaHoraFin: validInicio.subtract(const Duration(hours: 1)),
          estado: TurnoEstado.pendiente,
          motivo: 'Consulta de control',
          fechaAlta: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });

    test('should throw ArgumentError when mascotaId is empty', () {
      expect(
        () => Turno(
          id: 'turno-id',
          mascotaId: '   ',
          veterinarioId: 'vet-789',
          fechaHoraInicio: validInicio,
          fechaHoraFin: validFin,
          estado: TurnoEstado.pendiente,
          motivo: 'Consulta de control',
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('mascotaId requerido'),
        )),
      );
    });

    test('should throw ArgumentError when veterinarioId is empty', () {
      expect(
        () => Turno(
          id: 'turno-id',
          mascotaId: 'mascota-456',
          veterinarioId: '',
          fechaHoraInicio: validInicio,
          fechaHoraFin: validFin,
          estado: TurnoEstado.pendiente,
          motivo: 'Consulta de control',
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('veterinarioId requerido'),
        )),
      );
    });

    test('copyWith reemplaza únicamente los campos indicados', () {
      final original = Turno.create(
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        motivo: 'Consulta de control',
      );
      final copia = original.copyWith(estado: TurnoEstado.confirmado);

      expect(copia.id, original.id);
      expect(copia.estado, TurnoEstado.confirmado);
      expect(copia.mascotaId, original.mascotaId);
      expect(copia.fechaHoraInicio, original.fechaHoraInicio);
    });

    test('operator == compara por id', () {
      final t1 = Turno(
        id: 'same-id',
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        estado: TurnoEstado.pendiente,
        motivo: 'Consulta de control',
        fechaAlta: DateTime.now(),
      );
      final t2 = Turno(
        id: 'same-id',
        mascotaId: 'otra-mascota',
        veterinarioId: 'otro-vet',
        fechaHoraInicio: validInicio.add(const Duration(days: 1)),
        fechaHoraFin: validFin.add(const Duration(days: 1)),
        estado: TurnoEstado.confirmado,
        motivo: 'Otro motivo',
        fechaAlta: DateTime.now(),
      );
      final t3 = Turno(
        id: 'other-id',
        mascotaId: 'mascota-456',
        veterinarioId: 'vet-789',
        fechaHoraInicio: validInicio,
        fechaHoraFin: validFin,
        estado: TurnoEstado.pendiente,
        motivo: 'Consulta de control',
        fechaAlta: DateTime.now(),
      );

      expect(t1, equals(t2));
      expect(t1, isNot(equals(t3)));
      expect(t1.hashCode, t2.hashCode);
    });
  });
}
