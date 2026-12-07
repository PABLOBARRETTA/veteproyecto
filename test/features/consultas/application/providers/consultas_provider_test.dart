import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;

  setUp(() {
    backend = FakePostgrestBackend('historias_clinicas');
  });

  group('ConsultasProviders', () {
    test('consultasRepositoryProvider should provide IConsultasRepository instance', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(backend.client)],
      );
      addTearDown(container.dispose);

      final repository = container.read(consultasRepositoryProvider);

      expect(repository, isA<IConsultasRepository>());
    });

    test('consultasByMascotaProvider should return empty list for unknown mascotaId', () async {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(backend.client)],
      );
      addTearDown(container.dispose);

      final result = await container.read(consultasByMascotaProvider('unknown-id').future);

      expect(result, isEmpty);
    });

    test('consultasByMascotaProvider should return list sorted DESC by fechaConsulta', () async {
      backend.rows.addAll([
        {
          'id': 'consulta-vieja',
          'mascota_id': 'mascota-1',
          'motivo_consulta': 'Chequeo viejo',
          'veterinario_id': 'Dr. A',
          'estado': 'finalizada',
          'activa': true,
          'fecha_alta': DateTime(2026, 1, 1).toIso8601String(),
          'adjuntos': <String>[],
          'fecha_atencion': DateTime(2026, 1, 1).toIso8601String(),
        },
        {
          'id': 'consulta-nueva',
          'mascota_id': 'mascota-1',
          'motivo_consulta': 'Chequeo reciente',
          'veterinario_id': 'Dr. B',
          'estado': 'pendiente',
          'activa': true,
          'fecha_alta': DateTime(2026, 6, 1).toIso8601String(),
          'adjuntos': <String>[],
          'fecha_atencion': DateTime(2026, 6, 1).toIso8601String(),
        },
      ]);

      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(backend.client)],
      );
      addTearDown(container.dispose);

      final result = await container.read(consultasByMascotaProvider('mascota-1').future);

      expect(result, isA<List>());
      expect(result.map((c) => c.id).toList(), ['consulta-nueva', 'consulta-vieja']);
    });

    test('consultaDetailProvider should return null for unknown id', () async {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(backend.client)],
      );
      addTearDown(container.dispose);

      final result = await container.read(consultaDetailProvider('unknown-id').future);

      expect(result, isNull);
    });
  });
}
