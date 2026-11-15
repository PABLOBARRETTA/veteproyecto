import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/models/visita_cliente.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_historial_visitas_cliente_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

class MockTurnosRepository extends Mock implements ITurnosRepository {}

class MockConsultasRepository extends Mock implements IConsultasRepository {}

Mascota _mascota({
  required String id,
  String nombre = 'Rex',
  bool estado = true,
}) {
  return Mascota(
    id: id,
    nombre: nombre,
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: 'p1',
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
    fechaBaja: estado ? null : DateTime(2025, 2, 1),
  );
}

Turno _turno({
  required String id,
  required String mascotaId,
  required DateTime fecha,
  String motivo = 'Control anual',
  TurnoEstado estado = TurnoEstado.pendiente,
}) {
  return Turno(
    id: id,
    mascotaId: mascotaId,
    veterinarioId: 'v1',
    fechaHoraInicio: fecha,
    fechaHoraFin: fecha.add(const Duration(minutes: 30)),
    estado: estado,
    motivo: motivo,
    fechaAlta: fecha,
  );
}

Consulta _consulta({
  required String id,
  required String mascotaId,
  required DateTime fecha,
  String motivo = 'Consulta general',
  bool activa = true,
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
  String? nombreVacuna,
  ConsultaEstado estado = ConsultaEstado.finalizada,
}) {
  return Consulta(
    id: id,
    mascotaId: mascotaId,
    fechaConsulta: fecha,
    motivo: motivo,
    veterinario: 'Dra. Gómez',
    adjuntos: const [],
    estado: estado,
    activa: activa,
    fechaAlta: fecha,
    tipoEvento: tipoEvento,
    nombreVacuna: nombreVacuna,
  );
}

void main() {
  late GetHistorialVisitasClienteUseCase useCase;
  late MockMascotasRepository mascotasRepository;
  late MockTurnosRepository turnosRepository;
  late MockConsultasRepository consultasRepository;

  setUp(() {
    mascotasRepository = MockMascotasRepository();
    turnosRepository = MockTurnosRepository();
    consultasRepository = MockConsultasRepository();
    useCase = GetHistorialVisitasClienteUseCase(
      mascotasRepository,
      turnosRepository,
      consultasRepository,
    );
  });

  void stubMascotas(List<Mascota> mascotas) {
    when(() => mascotasRepository.getByPropietarioId('p1'))
        .thenAnswer((_) async => mascotas);
  }

  void stubTurnos(String mascotaId, List<Turno> turnos) {
    when(() => turnosRepository.getTurnosByMascotaId(mascotaId))
        .thenAnswer((_) async => turnos);
  }

  void stubConsultas(String mascotaId, List<Consulta> consultas) {
    when(() => consultasRepository.getByMascotaId(mascotaId))
        .thenAnswer((_) async => consultas);
  }

  group('GetHistorialVisitasClienteUseCase', () {
    test('combina turnos y consultas de todas las mascotas (REQ-050)',
        () async {
      final rex = _mascota(id: 'm1', nombre: 'Rex');
      final milo = _mascota(id: 'm2', nombre: 'Milo');
      stubMascotas([rex, milo]);
      stubTurnos('m1', [
        _turno(id: 't1', mascotaId: 'm1', fecha: DateTime(2025, 3, 10)),
      ]);
      stubConsultas('m1', []);
      stubTurnos('m2', []);
      stubConsultas('m2', [
        _consulta(id: 'c1', mascotaId: 'm2', fecha: DateTime(2025, 3, 12)),
      ]);

      final historial = await useCase.call('p1');

      expect(historial, hasLength(2));
      expect(historial.map((v) => v.tipo), [
        TipoVisitaCliente.consulta,
        TipoVisitaCliente.turno,
      ]);
      expect(historial.map((v) => v.mascotaNombre), ['Milo', 'Rex']);
      verify(() => mascotasRepository.getByPropietarioId('p1')).called(1);
      verify(() => turnosRepository.getTurnosByMascotaId('m1')).called(1);
      verify(() => consultasRepository.getByMascotaId('m2')).called(1);
    });

    test('incluye visitas de mascotas inactivas (REQ-050)', () async {
      final baja = _mascota(id: 'm1', nombre: 'Toby', estado: false);
      stubMascotas([baja]);
      stubTurnos('m1', []);
      stubConsultas('m1', [
        _consulta(id: 'c1', mascotaId: 'm1', fecha: DateTime(2025, 3, 10)),
      ]);

      final historial = await useCase.call('p1');

      expect(historial, hasLength(1));
      expect(historial.single.mascotaId, 'm1');
      expect(historial.single.mascotaNombre, 'Toby');
    });

    test('excluye consultas con activa=false (REQ-050)', () async {
      stubMascotas([_mascota(id: 'm1')]);
      stubTurnos('m1', []);
      stubConsultas('m1', [
        _consulta(
          id: 'c1',
          mascotaId: 'm1',
          fecha: DateTime(2025, 3, 10),
          activa: false,
        ),
      ]);

      final historial = await useCase.call('p1');

      expect(historial, isEmpty);
    });

    test('incluye turnos cancelados con su estado visible (REQ-051)',
        () async {
      stubMascotas([_mascota(id: 'm1')]);
      stubTurnos('m1', [
        _turno(
          id: 't1',
          mascotaId: 'm1',
          fecha: DateTime(2025, 3, 10),
          estado: TurnoEstado.cancelado,
        ),
      ]);
      stubConsultas('m1', []);

      final historial = await useCase.call('p1');

      expect(historial.single.estado, 'Cancelado');
    });

    test('ordena por fecha descendente (REQ-051)', () async {
      stubMascotas([_mascota(id: 'm1')]);
      stubTurnos('m1', [
        _turno(id: 't1', mascotaId: 'm1', fecha: DateTime(2025, 1, 5)),
        _turno(id: 't2', mascotaId: 'm1', fecha: DateTime(2025, 3, 5)),
      ]);
      stubConsultas('m1', [
        _consulta(id: 'c1', mascotaId: 'm1', fecha: DateTime(2025, 2, 5)),
      ]);

      final historial = await useCase.call('p1');

      expect(historial.map((v) => v.id), ['t2', 'c1', 't1']);
    });

    test('desempata por tipo y luego por id ante fechas iguales (REQ-051)',
        () async {
      final fecha = DateTime(2025, 3, 10);
      stubMascotas([_mascota(id: 'm1')]);
      stubTurnos('m1', [
        _turno(id: 'b', mascotaId: 'm1', fecha: fecha),
        _turno(id: 'a', mascotaId: 'm1', fecha: fecha),
      ]);
      stubConsultas('m1', [
        _consulta(id: 'z', mascotaId: 'm1', fecha: fecha),
      ]);

      final historial = await useCase.call('p1');

      expect(historial.map((v) => '${v.tipo.name}:${v.id}'), [
        'consulta:z',
        'turno:a',
        'turno:b',
      ]);
    });

    test('deduplica una misma fuente por (tipo, id) (REQ-052)', () async {
      final turno = _turno(
        id: 't1',
        mascotaId: 'm1',
        fecha: DateTime(2025, 3, 10),
      );
      stubMascotas([_mascota(id: 'm1')]);
      stubTurnos('m1', [turno, turno]);
      stubConsultas('m1', []);

      final historial = await useCase.call('p1');

      expect(historial, hasLength(1));
      expect(historial.single.id, 't1');
    });

    test('usa nombreVacuna en vacunación y cae al motivo si falta',
        () async {
      stubMascotas([_mascota(id: 'm1')]);
      stubTurnos('m1', []);
      stubConsultas('m1', [
        _consulta(
          id: 'c1',
          mascotaId: 'm1',
          fecha: DateTime(2025, 3, 10),
          motivo: 'Aplicación anual',
          tipoEvento: TipoEvento.vacunacion,
          nombreVacuna: 'Rabia',
        ),
        _consulta(
          id: 'c2',
          mascotaId: 'm1',
          fecha: DateTime(2025, 3, 9),
          motivo: 'Refuerzo',
          tipoEvento: TipoEvento.vacunacion,
          nombreVacuna: '   ',
        ),
      ]);

      final historial = await useCase.call('p1');

      expect(historial.map((v) => v.titulo), ['Rabia', 'Refuerzo']);
    });

    test('propaga el error si falla una fuente', () async {
      stubMascotas([_mascota(id: 'm1')]);
      when(() => turnosRepository.getTurnosByMascotaId('m1'))
          .thenAnswer((_) async => throw StateError('hive caído'));

      expect(useCase.call('p1'), throwsA(isA<StateError>()));
    });
  });
}
