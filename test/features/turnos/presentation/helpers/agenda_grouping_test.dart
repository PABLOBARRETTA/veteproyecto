import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/presentation/helpers/agenda_grouping.dart';

Turno _turno(DateTime inicio, {Duration duracion = const Duration(minutes: 30)}) {
  return Turno.create(
    mascotaId: 'mascota-1',
    veterinarioId: 'vet-1',
    fechaHoraInicio: inicio,
    fechaHoraFin: inicio.add(duracion),
    motivo: 'Consulta',
  );
}

void main() {
  group('groupTurnosByHora', () {
    final fecha = DateTime(2026, 10, 3);

    test('agrupa turnos de la fecha pedida por hora del día', () {
      final t1 = _turno(DateTime(2026, 10, 3, 9, 0));
      final t2 = _turno(DateTime(2026, 10, 3, 9, 30));
      final t3 = _turno(DateTime(2026, 10, 3, 14, 0));

      final grupos = groupTurnosByHora(fecha, [t1, t2, t3]);

      expect(grupos[9], [t1, t2]);
      expect(grupos[14], [t3]);
      expect(grupos.length, 2);
    });

    test('excluye turnos de otra fecha', () {
      final deHoy = _turno(DateTime(2026, 10, 3, 9, 0));
      final deOtroDia = _turno(DateTime(2026, 10, 4, 9, 0));

      final grupos = groupTurnosByHora(fecha, [deHoy, deOtroDia]);

      expect(grupos[9], [deHoy]);
      expect(grupos.values.expand((l) => l), [deHoy]);
    });

    test('lista vacía retorna mapa vacío, no null ni excepción', () {
      final grupos = groupTurnosByHora(fecha, []);

      expect(grupos, isEmpty);
    });

    test('grupo interno ordenado por fechaHoraInicio ascendente', () {
      final tarde = _turno(DateTime(2026, 10, 3, 9, 45));
      final temprano = _turno(DateTime(2026, 10, 3, 9, 5));

      final grupos = groupTurnosByHora(fecha, [tarde, temprano]);

      expect(grupos[9], [temprano, tarde]);
    });
  });

  group('groupTurnosByDia', () {
    test('turnos de distintos días van a grupos distintos con key normalizada', () {
      final dia1 = _turno(DateTime(2026, 10, 3, 9, 0));
      final dia2 = _turno(DateTime(2026, 10, 4, 15, 30));

      final grupos = groupTurnosByDia([dia1, dia2]);

      expect(grupos[DateTime(2026, 10, 3)], [dia1]);
      expect(grupos[DateTime(2026, 10, 4)], [dia2]);
      expect(grupos.length, 2);
    });

    test('turnos del mismo día con distinta hora van al mismo grupo', () {
      final manana = _turno(DateTime(2026, 10, 3, 9, 0));
      final tarde = _turno(DateTime(2026, 10, 3, 18, 0));

      final grupos = groupTurnosByDia([manana, tarde]);

      expect(grupos[DateTime(2026, 10, 3)], [manana, tarde]);
      expect(grupos.length, 1);
    });

    test('lista vacía retorna mapa vacío, no null ni excepción', () {
      final grupos = groupTurnosByDia([]);

      expect(grupos, isEmpty);
    });

    test('grupo interno ordenado por fechaHoraInicio ascendente', () {
      final tarde = _turno(DateTime(2026, 10, 3, 18, 0));
      final manana = _turno(DateTime(2026, 10, 3, 9, 0));

      final grupos = groupTurnosByDia([tarde, manana]);

      expect(grupos[DateTime(2026, 10, 3)], [manana, tarde]);
    });
  });
}
