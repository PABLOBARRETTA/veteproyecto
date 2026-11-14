import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/construir_carnet_vacunacion_usecase.dart';

Consulta _vacuna({
  String? nombre,
  required DateTime fecha,
  DateTime? vence,
  bool activa = true,
  TipoEvento tipo = TipoEvento.vacunacion,
  String motivo = 'Vacunación anual',
}) {
  final consulta = Consulta.create(
    mascotaId: 'm1',
    fechaConsulta: fecha,
    motivo: motivo,
    veterinario: 'Dr. García',
    tipoEvento: tipo,
    nombreVacuna: nombre,
    fechaVencimientoVacuna: vence,
  );
  return activa ? consulta : consulta.copyWith(activa: false);
}

void main() {
  const useCase = ConstruirCarnetVacunacionUseCase();
  final now = DateTime(2026, 6, 1, 12);
  const ventana = 30;

  group('ConstruirCarnetVacunacionUseCase', () {
    test('debe agrupar por nombre sin distinguir casing y usar la última '
        'aplicación', () {
      final carnet = useCase(
        consultas: [
          _vacuna(
            nombre: 'Rabia',
            fecha: DateTime(2025, 1, 1),
            vence: DateTime(2026, 6, 15),
          ),
          _vacuna(
            nombre: 'rabia',
            fecha: DateTime(2025, 6, 1),
            vence: DateTime(2027, 1, 1),
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.aplicadas.length, 1);
      expect(carnet.proximas, isEmpty);
      expect(carnet.aplicadas.single.nombre, 'rabia');
      expect(
        carnet.aplicadas.single.fechaAplicacion,
        DateTime(2025, 6, 1),
      );
      expect(carnet.aplicadas.single.estado, EstadoDosis.alDia);
    });

    test('debe usar motivo cuando falta nombreVacuna', () {
      final carnet = useCase(
        consultas: [
          _vacuna(
            fecha: DateTime(2025, 6, 1),
            vence: DateTime(2027, 1, 1),
            motivo: '  Antirrábica  ',
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.aplicadas.single.nombre, 'Antirrábica');
    });

    test('debe normalizar espacios extremos al agrupar', () {
      final carnet = useCase(
        consultas: [
          _vacuna(
            nombre: '  Rabia  ',
            fecha: DateTime(2025, 1, 1),
            vence: DateTime(2027, 1, 1),
          ),
          _vacuna(
            nombre: 'Rabia',
            fecha: DateTime(2025, 6, 1),
            vence: DateTime(2027, 1, 1),
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.aplicadas.length, 1);
    });

    test('debe clasificar las dosis según su estado', () {
      final carnet = useCase(
        consultas: [
          _vacuna(
            nombre: 'Al día',
            fecha: DateTime(2025, 1, 1),
            vence: DateTime(2027, 1, 1),
          ),
          _vacuna(
            nombre: 'Próxima',
            fecha: DateTime(2025, 2, 1),
            vence: DateTime(2026, 6, 20),
          ),
          _vacuna(
            nombre: 'Vencida',
            fecha: DateTime(2025, 3, 1),
            vence: DateTime(2026, 5, 1),
          ),
          _vacuna(
            nombre: 'Sin fecha',
            fecha: DateTime(2025, 4, 1),
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.aplicadas.single.estado, EstadoDosis.alDia);
      expect(carnet.proximas.single.estado, EstadoDosis.proxima);
      expect(carnet.vencidas.single.estado, EstadoDosis.vencida);
      expect(carnet.sinFecha.single.estado, EstadoDosis.sinFecha);
    });

    test('debe ignorar consultas inactivas y de otros tipos de evento', () {
      final carnet = useCase(
        consultas: [
          _vacuna(
            nombre: 'Rabia',
            fecha: DateTime(2025, 1, 1),
            vence: DateTime(2027, 1, 1),
            activa: false,
          ),
          _vacuna(
            nombre: 'Cirugía',
            fecha: DateTime(2025, 1, 1),
            tipo: TipoEvento.cirugia,
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.isEmpty, isTrue);
    });

    test('debe ordenar cada grupo por fecha de aplicación descendente', () {
      final carnet = useCase(
        consultas: [
          _vacuna(
            nombre: 'Vieja',
            fecha: DateTime(2025, 1, 1),
            vence: DateTime(2027, 1, 1),
          ),
          _vacuna(
            nombre: 'Nueva',
            fecha: DateTime(2025, 6, 1),
            vence: DateTime(2027, 1, 1),
          ),
        ],
        now: now,
        diasAnticipacion: ventana,
      );

      expect(carnet.aplicadas.first.fechaAplicacion, DateTime(2025, 6, 1));
      expect(carnet.aplicadas.last.fechaAplicacion, DateTime(2025, 1, 1));
    });

    test('carnet vacío debe exponer isEmpty e isNotEmpty', () {
      const carnet = CarnetVacunacion();

      expect(carnet.isEmpty, isTrue);
      expect(carnet.isNotEmpty, isFalse);
    });
  });
}
