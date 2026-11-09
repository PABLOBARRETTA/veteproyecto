import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

void main() {
  group('ValidateTurnoOverlapUseCase', () {
    final useCase = ValidateTurnoOverlapUseCase();
    final dia = DateTime(2026, 9, 10);

    Turno turnoEn(int horaInicio, int horaFin, {String id = 'existente'}) {
      return Turno.create(
        mascotaId: 'mascota-1',
        veterinarioId: 'vet-1',
        fechaHoraInicio: DateTime(dia.year, dia.month, dia.day, horaInicio),
        fechaHoraFin: DateTime(dia.year, dia.month, dia.day, horaFin),
        motivo: 'Consulta de control',
      ).copyWith(id: id);
    }

    test('sin solapamiento (existentes en otro rango) devuelve false', () {
      final propuesto = turnoEn(14, 15, id: 'propuesto');
      final existentes = [turnoEn(10, 11)];

      expect(useCase.call(propuesto, existentes), isFalse);
    });

    test('intersección real devuelve true (REQ-001 Esc.1.2)', () {
      final propuesto = turnoEn(10, 11, id: 'propuesto').copyWith(
        fechaHoraInicio: DateTime(dia.year, dia.month, dia.day, 10, 30),
        fechaHoraFin: DateTime(dia.year, dia.month, dia.day, 11, 30),
      );
      final existentes = [turnoEn(10, 11)];

      expect(useCase.call(propuesto, existentes), isTrue);
    });

    test('contiguos (fin_A == inicio_B) con bufferMinutes=0 devuelve false (REQ-001 Esc.1.3 / REQ-009 Esc.9.1)', () {
      final propuesto = turnoEn(11, 12, id: 'propuesto');
      final existentes = [turnoEn(10, 11)];

      expect(useCase.call(propuesto, existentes, bufferMinutes: 0), isFalse);
    });

    test('contiguos con bufferMinutes=15 devuelve true (REQ-009 Esc.9.2)', () {
      final propuesto = turnoEn(11, 12, id: 'propuesto');
      final existentes = [turnoEn(10, 11)];

      expect(useCase.call(propuesto, existentes, bufferMinutes: 15), isTrue);
    });

    test('lista de existentes vacía devuelve false', () {
      final propuesto = turnoEn(10, 11, id: 'propuesto');

      expect(useCase.call(propuesto, []), isFalse);
    });

    test('no reintroduce auto-exclusión: si el caller no excluye el propio turno, se detecta como solapamiento consigo mismo', () {
      // El caller es responsable de excluir el propio turno de `existentes`
      // antes de invocar (REQ-002 Esc.2.3). El caso de uso NO debe filtrar
      // por id internamente: si el propio turno viene incluido en `existentes`,
      // se compara igual que cualquier otro turno.
      final propio = turnoEn(10, 11, id: 'propio');

      expect(useCase.call(propio, [propio]), isTrue);
    });
  });
}
