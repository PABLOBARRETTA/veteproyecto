import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_serie_mensual_usecase.dart';

Mascota _mascota({required String id, required DateTime fechaAlta}) {
  return Mascota(
    id: id,
    nombre: 'Rex',
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: 'p1',
    fechaAlta: fechaAlta,
  );
}

Consulta _consulta({
  required String id,
  required DateTime fecha,
  bool activa = true,
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
}) {
  return Consulta(
    id: id,
    mascotaId: 'm1',
    fechaConsulta: fecha,
    motivo: 'Consulta general',
    veterinario: 'Dra. Gómez',
    adjuntos: const [],
    estado: ConsultaEstado.finalizada,
    activa: activa,
    fechaAlta: fecha,
    tipoEvento: tipoEvento,
  );
}

void main() {
  final useCase = const ObtenerSerieMensualUseCase();
  final periodo3Meses = PeriodoReporte.personalizado(
    DateTime(2026, 7, 1),
    DateTime(2026, 9, 30),
  );

  group('ObtenerSerieMensualUseCase — REQ-104/REQ-106', () {
    test('genera un punto por mes con ceros en los meses sin consultas', () {
      final serie = useCase(
        periodo: periodo3Meses,
        consultas: [
          _consulta(id: 'c1', fecha: DateTime(2026, 8, 10)),
          _consulta(id: 'c2', fecha: DateTime(2026, 8, 20)),
        ],
        mascotas: const [],
      );

      expect(serie, [
        PuntoSerieMensual(
          mes: DateTime(2026, 7, 1),
          consultas: 0,
          pacientesNuevos: 0,
        ),
        PuntoSerieMensual(
          mes: DateTime(2026, 8, 1),
          consultas: 2,
          pacientesNuevos: 0,
        ),
        PuntoSerieMensual(
          mes: DateTime(2026, 9, 1),
          consultas: 0,
          pacientesNuevos: 0,
        ),
      ]);
    });

    test('ordena los puntos de forma ascendente', () {
      final serie = useCase(
        periodo: periodo3Meses,
        consultas: [
          _consulta(id: 'c1', fecha: DateTime(2026, 9, 5)),
          _consulta(id: 'c2', fecha: DateTime(2026, 7, 5)),
        ],
        mascotas: const [],
      );

      expect(serie.map((p) => p.mes), [
        DateTime(2026, 7, 1),
        DateTime(2026, 8, 1),
        DateTime(2026, 9, 1),
      ]);
    });

    test('cuenta pacientes nuevos por mes de fechaAlta', () {
      final periodo = PeriodoReporte.personalizado(
        DateTime(2026, 9, 1),
        DateTime(2026, 10, 31),
      );

      final serie = useCase(
        periodo: periodo,
        consultas: const [],
        mascotas: [
          _mascota(id: 'm1', fechaAlta: DateTime(2026, 9, 10)),
          _mascota(id: 'm2', fechaAlta: DateTime(2026, 9, 20)),
          _mascota(id: 'm3', fechaAlta: DateTime(2026, 10, 5)),
        ],
      );

      expect(serie, [
        PuntoSerieMensual(
          mes: DateTime(2026, 9, 1),
          consultas: 0,
          pacientesNuevos: 2,
        ),
        PuntoSerieMensual(
          mes: DateTime(2026, 10, 1),
          consultas: 0,
          pacientesNuevos: 1,
        ),
      ]);
    });

    test('excluye altas anteriores al período y altas en el borde fin', () {
      final serie = useCase(
        periodo: periodo3Meses,
        consultas: const [],
        mascotas: [
          _mascota(id: 'm1', fechaAlta: DateTime(2026, 6, 30)),
          _mascota(id: 'm2', fechaAlta: DateTime(2026, 7, 1)),
          _mascota(id: 'm3', fechaAlta: DateTime(2026, 10, 1)),
        ],
      );

      expect(serie.map((p) => p.pacientesNuevos), [1, 0, 0]);
    });

    test('excluye consultas inactivas y consultas en el borde fin', () {
      final serie = useCase(
        periodo: periodo3Meses,
        consultas: [
          _consulta(id: 'c1', fecha: DateTime(2026, 7, 1)),
          _consulta(id: 'c2', fecha: DateTime(2026, 8, 1), activa: false),
          _consulta(id: 'c3', fecha: DateTime(2026, 10, 1)),
        ],
        mascotas: const [],
      );

      expect(serie.map((p) => p.consultas), [1, 0, 0]);
    });

    test('un período de un solo mes genera un único punto', () {
      final periodo = PeriodoReporte.mesActual(ahora: DateTime(2026, 11, 16));

      final serie = useCase(
        periodo: periodo,
        consultas: [
          _consulta(id: 'c1', fecha: DateTime(2026, 11, 10)),
        ],
        mascotas: const [],
      );

      expect(serie, [
        PuntoSerieMensual(
          mes: DateTime(2026, 11, 1),
          consultas: 1,
          pacientesNuevos: 0,
        ),
      ]);
    });
  });
}
