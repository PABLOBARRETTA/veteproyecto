import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/construir_carnet_desparasitacion_usecase.dart';

Consulta _desparasitacion({
  String? producto,
  required DateTime fecha,
  DateTime? vence,
  bool activa = true,
  String motivo = 'Desparasitación',
}) {
  final consulta = Consulta.create(
    mascotaId: 'm1',
    fechaConsulta: fecha,
    motivo: motivo,
    veterinario: 'Dr. García',
    tipoEvento: TipoEvento.desparasitacion,
    productoDesparasitante: producto,
    fechaVencimientoDesparasitacion: vence,
  );
  return activa ? consulta : consulta.copyWith(activa: false);
}

void main() {
  const useCase = ConstruirCarnetDesparasitacionUseCase();
  final now = DateTime(2026, 6, 1, 12);
  const ventana = 30;

  group('ConstruirCarnetDesparasitacionUseCase', () {
    test('agrupa por producto y no silencia refuerzos distintos', () {
      final carnet = useCase(
        consultas: [
          _desparasitacion(
            producto: 'Bravecto',
            fecha: DateTime(2025, 1, 1),
            vence: now.add(const Duration(days: 10)),
          ),
          _desparasitacion(
            producto: 'Milbemax',
            fecha: DateTime(2025, 2, 1),
            vence: now.add(const Duration(days: 12)),
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.proximas, hasLength(2));
      expect(
        carnet.proximas.map((d) => d.nombre).toSet(),
        {'Bravecto', 'Milbemax'},
      );
    });

    test('usa motivo cuando falta producto y normaliza casing', () {
      final carnet = useCase(
        consultas: [
          _desparasitacion(
            producto: '  Bravecto  ',
            fecha: DateTime(2025, 1, 1),
            vence: now.add(const Duration(days: 5)),
          ),
          _desparasitacion(
            producto: 'bravecto',
            fecha: DateTime(2025, 6, 1),
            vence: now.add(const Duration(days: 20)),
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.proximas, hasLength(1));
      expect(carnet.proximas.single.clave, 'bravecto');
    });

    test('clasifica el refuerzo según la ventana y descarta inactivas', () {
      final carnet = useCase(
        consultas: [
          _desparasitacion(
            producto: 'Al día',
            fecha: DateTime(2025, 1, 1),
            vence: DateTime(2027, 1, 1),
          ),
          _desparasitacion(
            producto: 'Vencida',
            fecha: DateTime(2025, 2, 1),
            vence: now.subtract(const Duration(days: 5)),
          ),
          _desparasitacion(
            producto: 'Inactiva',
            fecha: DateTime(2025, 3, 1),
            vence: now.add(const Duration(days: 5)),
            activa: false,
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.aplicadas.single.estado, EstadoDosis.alDia);
      expect(carnet.vencidas.single.estado, EstadoDosis.vencida);
      expect(carnet.proximas, isEmpty);
    });
  });
}
