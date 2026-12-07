import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart';

/// Fake en memoria de [IListaEsperaRepository], declarado en este archivo
/// (no se reutiliza el de `promote_lista_espera_entry_usecase_test.dart`).
class _FakeListaEsperaRepository implements IListaEsperaRepository {
  final Map<String, ListaEsperaEntry> _store = {};

  @override
  Future<void> create(ListaEsperaEntry entry) async {
    _store[entry.id] = entry;
  }

  @override
  Future<ListaEsperaEntry?> getById(String id) async => _store[id];

  @override
  Future<void> update(ListaEsperaEntry entry) async {
    _store[entry.id] = entry;
  }

  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async {
    final candidatas = _store.values
        .where((e) => e.estado == ListaEsperaEstado.esperando)
        .where((e) => veterinarioId == null || e.veterinarioId == veterinarioId || e.veterinarioId == null)
        .toList()
      ..sort((a, b) => a.fechaSolicitud.compareTo(b.fechaSolicitud));
    return candidatas;
  }

  @override
  Future<void> marcarPromovida(String id) {
    throw UnimplementedError('No usado en estos tests');
  }

  @override
  Future<void> cancelar(String id) {
    throw UnimplementedError('No usado en estos tests');
  }
}

void main() {
  late _FakeListaEsperaRepository listaEsperaRepository;
  late GetPromotableListaEsperaEntriesUseCase useCase;

  setUp(() {
    listaEsperaRepository = _FakeListaEsperaRepository();
    useCase = GetPromotableListaEsperaEntriesUseCase(listaEsperaRepository);
  });

  Future<ListaEsperaEntry> crearEntry({
    String? veterinarioId,
    DateTime? fechaSolicitud,
    String mascotaId = 'm1',
  }) async {
    final entry = ListaEsperaEntry.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: 'Control',
    ).copyWith(fechaSolicitud: fechaSolicitud);
    await listaEsperaRepository.create(entry);
    return entry;
  }

  group('GetPromotableListaEsperaEntriesUseCase — REQ-006', () {
    test(
      'matching inclusivo: con veterinarioId devuelve entries de ese veterinario '
      'y entries sin preferencia, excluyendo otros veterinarios',
      () async {
        await crearEntry(veterinarioId: 'V1', fechaSolicitud: DateTime(2026, 5, 1));
        await crearEntry(veterinarioId: null, fechaSolicitud: DateTime(2026, 5, 2));
        await crearEntry(veterinarioId: 'V2', fechaSolicitud: DateTime(2026, 5, 3));

        final resultado = await useCase(veterinarioId: 'V1');

        expect(resultado, hasLength(2));
        expect(resultado.every((e) => e.veterinarioId == 'V1' || e.veterinarioId == null), isTrue);
        expect(resultado.any((e) => e.veterinarioId == 'V2'), isFalse);
      },
    );

    test('sin veterinarioId (null) devuelve todas las candidatas sin filtrar', () async {
      await crearEntry(veterinarioId: 'V1', fechaSolicitud: DateTime(2026, 5, 1));
      await crearEntry(veterinarioId: 'V2', fechaSolicitud: DateTime(2026, 5, 2));
      await crearEntry(veterinarioId: null, fechaSolicitud: DateTime(2026, 5, 3));

      final resultado = await useCase();

      expect(resultado, hasLength(3));
    });

    test('lista vacía si no hay candidatos → [], no null', () async {
      final resultado = await useCase(veterinarioId: 'V1');

      expect(resultado, isEmpty);
    });
  });
}
