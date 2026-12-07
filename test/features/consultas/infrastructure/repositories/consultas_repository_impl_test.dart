import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/infrastructure/repositories/consultas_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

import '../../../../helpers/supabase_test_helpers.dart';

class _RejectingStorageMonitor extends StorageMonitor {
  _RejectingStorageMonitor() : super(readCurrentSize: () async => 0);

  @override
  Future<StorageCheckResult> canAddFiles(List<AttachmentFile> newFiles) async =>
      const StorageCheckResult(
        level: StorageWarningLevel.error,
        currentSizeBytes: 0,
        projectedSizeBytes: StorageMonitor.maxTotalSize,
        availableBytes: 0,
        message: 'Almacenamiento lleno',
      );
}

class MockMascotasRepository extends Mock implements IMascotasRepository {}

Mascota _mascota(String id) => Mascota(
      id: id,
      nombre: 'Firulais',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'prop-1',
      fechaAlta: DateTime(2026, 8, 6),
    );

void main() {
  late ConsultasRepositoryImpl repository;
  late MockMascotasRepository mascotasRepository;
  late StorageMonitor storageMonitor;
  late FakePostgrestBackend backend;

  setUp(() {
    backend = FakePostgrestBackend('historias_clinicas');

    mascotasRepository = MockMascotasRepository();
    when(() => mascotasRepository.getById(any())).thenAnswer((_) async => null);
    storageMonitor = StorageMonitor(readCurrentSize: () async => 0);

    repository = ConsultasRepositoryImpl(
      storageMonitor,
      mascotasRepository: mascotasRepository,
      supabase: backend.client,
    );
  });

  group('ConsultasRepositoryImpl', () {
    test(
        'should throw exception when creating consulta with invalid mascotaId',
        () async {
      // Arrange: la validación de existencia se resuelve contra Hive a través
      // de IMascotasRepository; el mock devuelve null para este ID.
      final consulta = Consulta(
        id: 'test-1',
        mascotaId: 'invalid-id', // DOES NOT EXIST
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      // Act & Assert
      await expectLater(
        () => repository.create(consulta),
        throwsA(isA<Exception>()),
      );
      verify(() => mascotasRepository.getById('invalid-id')).called(1);
      expect(backend.rows, isEmpty);
    });

    test('should reject create when storage monitor rejects adjuntos', () async {
      final rejectingRepository = ConsultasRepositoryImpl(
        _RejectingStorageMonitor(),
        mascotasRepository: mascotasRepository,
        supabase: backend.client,
      );

      when(() => mascotasRepository.getById('mascota-1'))
          .thenAnswer((_) async => _mascota('mascota-1'));

      final consulta = Consulta(
        id: 'test-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: const ['https://example.com/lab.pdf'],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      await expectLater(
        () => rejectingRepository.create(consulta),
        throwsA(isA<Exception>()),
      );
      expect(backend.rows, isEmpty);
    });

    test(
        'should create consulta successfully when mascotaId valid and storage OK',
        () async {
      when(() => mascotasRepository.getById('mascota-1'))
          .thenAnswer((_) async => _mascota('mascota-1'));

      final consulta = Consulta(
        id: 'test-1',
        mascotaId: 'mascota-1', // VALID
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [], // NO storage issue
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      // Act
      await repository.create(consulta);

      // Assert
      final retrieved = await repository.getById('test-1');
      expect(retrieved, isNotNull);
      expect(retrieved!.mascotaId, 'mascota-1');
      expect(retrieved.motivo, 'Vacuna');
    });

    test('should getByRangoFecha map rows to entities in [inicio, fin)',
        () async {
      // Arrange: fila cruda tal como la devolvería Supabase (mismos nombres
      // de columna que usa el repositorio real).
      Map<String, dynamic> fila({
        required String id,
        required DateTime fecha,
        required bool activa,
      }) {
        return {
          'id': id,
          'mascota_id': 'mascota-1',
          'motivo_consulta': 'Chequeo',
          'veterinario_id': 'Dr. A',
          'estado': 'finalizada',
          'activa': activa,
          'fecha_alta': fecha.toIso8601String(),
          'adjuntos': <String>[],
          'fecha_atencion': fecha.toIso8601String(),
          'tipo_evento': 'vacunacion',
        };
      }

      backend.rows.addAll([
        fila(id: 'dentro-1', fecha: DateTime(2026, 10, 5), activa: true),
        fila(id: 'dentro-2', fecha: DateTime(2026, 10, 20), activa: true),
        fila(id: 'borde-superior', fecha: DateTime(2026, 11, 1), activa: true),
        fila(id: 'inactiva', fecha: DateTime(2026, 10, 10), activa: false),
      ]);

      // Act
      final result = await repository.getByRangoFecha(
        DateTime(2026, 10, 1),
        DateTime(2026, 11, 1),
      );

      // Assert
      expect(result.map((c) => c.id).toList(), ['dentro-1', 'dentro-2']);
      expect(result.first, isA<Consulta>());
      expect(result.first.motivo, 'Chequeo');
      expect(result.first.estado, ConsultaEstado.finalizada);
      expect(result.first.tipoEvento, TipoEvento.vacunacion);
    });
  });
}
