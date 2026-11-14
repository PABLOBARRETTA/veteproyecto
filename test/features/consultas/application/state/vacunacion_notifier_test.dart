import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/application/state/vacunacion_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

Consulta _vacuna({
  required String nombre,
  required DateTime fechaAplicacion,
  DateTime? proximaDosis,
  bool activa = true,
  TipoEvento tipoEvento = TipoEvento.vacunacion,
}) {
  final consulta = Consulta.create(
    mascotaId: 'm1',
    fechaConsulta: fechaAplicacion,
    motivo: 'Vacunación $nombre',
    veterinario: 'Dr. García',
    tipoEvento: tipoEvento,
    nombreVacuna: nombre,
    fechaVencimientoVacuna: proximaDosis,
  );
  return activa ? consulta : consulta.copyWith(activa: false);
}

void main() {
  final now = DateTime.now();

  group('VacunacionNotifier — carnet por mascota (REQ-040)', () {
    test('construye el estado inicial a partir de las consultas', () {
      final notifier = VacunacionNotifier(
        initialConsultas: [
          _vacuna(
            nombre: 'Rabia',
            fechaAplicacion: now.subtract(const Duration(days: 300)),
            proximaDosis: now.subtract(const Duration(days: 2)),
          ),
        ],
        now: now,
      );
      addTearDown(notifier.dispose);

      expect(notifier.state.vencidas, hasLength(1));
      expect(notifier.state.vencidas.single.nombre, 'Rabia');
      expect(notifier.state.vencidas.single.estado, EstadoDosis.vencida);
    });

    test('updateConsultas agrupa aplicadas, próximas, vencidas y sin fecha',
        () {
      final notifier = VacunacionNotifier(now: now);
      addTearDown(notifier.dispose);

      notifier.updateConsultas([
        _vacuna(
          nombre: 'Rabia',
          fechaAplicacion: now.subtract(const Duration(days: 400)),
          proximaDosis: now.add(const Duration(days: 60)),
        ),
        _vacuna(
          nombre: 'Moquillo',
          fechaAplicacion: now.subtract(const Duration(days: 300)),
          proximaDosis: now.add(const Duration(days: 10)),
        ),
        _vacuna(
          nombre: 'Parvovirus',
          fechaAplicacion: now.subtract(const Duration(days: 200)),
          proximaDosis: now.subtract(const Duration(days: 1)),
        ),
        _vacuna(
          nombre: 'Leptospira',
          fechaAplicacion: now.subtract(const Duration(days: 100)),
        ),
      ]);

      expect(notifier.state.aplicadas.map((d) => d.nombre), ['Rabia']);
      expect(notifier.state.proximas.map((d) => d.nombre), ['Moquillo']);
      expect(notifier.state.vencidas.map((d) => d.nombre), ['Parvovirus']);
      expect(notifier.state.sinFecha.map((d) => d.nombre), ['Leptospira']);
      expect(notifier.state.isEmpty, isFalse);
    });

    test('ignora consultas que no son vacunación y vacunas inactivas', () {
      final notifier = VacunacionNotifier(now: now);
      addTearDown(notifier.dispose);

      notifier.updateConsultas([
        _vacuna(
          nombre: 'General',
          fechaAplicacion: now.subtract(const Duration(days: 10)),
          tipoEvento: TipoEvento.consultaGeneral,
        ),
        _vacuna(
          nombre: 'Inactiva',
          fechaAplicacion: now.subtract(const Duration(days: 10)),
          activa: false,
        ),
      ]);

      expect(notifier.state.isEmpty, isTrue);
    });

    test('updateConsultas reemplaza el carnet previo', () {
      final notifier = VacunacionNotifier(now: now);
      addTearDown(notifier.dispose);

      notifier.updateConsultas([
        _vacuna(
          nombre: 'Rabia',
          fechaAplicacion: now.subtract(const Duration(days: 10)),
        ),
      ]);
      expect(notifier.state.sinFecha, hasLength(1));

      notifier.updateConsultas([]);
      expect(notifier.state.isEmpty, isTrue);
    });
  });

  group('VacunacionNotifier — ventana de anticipación (REQ-041)', () {
    test('updateDiasAnticipacion reclasifica próximas como al día', () {
      final notifier = VacunacionNotifier(now: now);
      addTearDown(notifier.dispose);

      notifier.updateConsultas([
        _vacuna(
          nombre: 'Rabia',
          fechaAplicacion: now.subtract(const Duration(days: 300)),
          proximaDosis: now.add(const Duration(days: 10)),
        ),
      ]);

      expect(notifier.state.proximas, hasLength(1));
      expect(notifier.diasAnticipacion, 30);

      notifier.updateDiasAnticipacion(5);

      expect(notifier.diasAnticipacion, 5);
      expect(notifier.state.proximas, isEmpty);
      expect(notifier.state.aplicadas, hasLength(1));
    });

    test('updateNow recalcula con el instante de referencia provisto', () {
      final notifier = VacunacionNotifier(now: now);
      addTearDown(notifier.dispose);

      notifier.updateConsultas([
        _vacuna(
          nombre: 'Rabia',
          fechaAplicacion: now.subtract(const Duration(days: 300)),
          proximaDosis: now.add(const Duration(days: 10)),
        ),
      ]);
      expect(notifier.state.proximas, hasLength(1));

      notifier.updateNow(now.add(const Duration(days: 20)));

      expect(notifier.state.vencidas, hasLength(1));
      expect(notifier.state.proximas, isEmpty);
    });
  });
}
