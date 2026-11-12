import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/repositories/i_recordatorios_repository.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase.dart';

class _FakeRecordatoriosRepository implements IRecordatoriosRepository {
  ConfiguracionRecordatorios configuracion =
      ConfiguracionRecordatorios.porDefecto;
  final Set<String> claves = {};
  String? ultimaClave;
  DateTime? ultimoEnviadoEn;

  @override
  Future<ConfiguracionRecordatorios> getConfiguracion() async => configuracion;

  @override
  Future<void> guardarConfiguracion(
    ConfiguracionRecordatorios configuracion,
  ) async {
    this.configuracion = configuracion;
  }

  @override
  Future<Set<String>> getClavesEnviadas() async => Set.of(claves);

  @override
  Future<void> marcarEnviada(String clave, {DateTime? enviadoEn}) async {
    claves.add(clave);
    ultimaClave = clave;
    ultimoEnviadoEn = enviadoEn;
  }
}

void main() {
  late _FakeRecordatoriosRepository repository;
  late MarcarAlertaGestionadaUseCase useCase;

  final alerta = Alerta(
    clave: 'turno:t1:2026-06-01T10:00:00.000',
    tipo: TipoAlerta.turno,
    mascotaId: 'm1',
    mascotaNombre: 'Luna',
    propietarioId: 'p1',
    propietarioNombre: 'Ana',
    fechaEvento: DateTime(2026, 6, 1, 10),
    motivo: 'Control',
    telefonoRaw: '+54 9 11 1234-5678',
  );

  setUp(() {
    repository = _FakeRecordatoriosRepository();
    useCase = MarcarAlertaGestionadaUseCase(repository);
  });

  group('MarcarAlertaGestionadaUseCase — REQ-006', () {
    test('persiste la clave de la alerta', () async {
      await useCase(alerta);

      expect(repository.claves, contains(alerta.clave));
      expect(repository.ultimaClave, alerta.clave);
    });

    test('reenviar la misma alerta no duplica el registro', () async {
      await useCase(alerta);
      await useCase(alerta);

      expect(repository.claves, hasLength(1));
    });

    test('propaga la fecha de envío cuando se informa', () async {
      final enviadoEn = DateTime(2026, 6, 1, 11);

      await useCase(alerta, enviadoEn: enviadoEn);

      expect(repository.ultimoEnviadoEn, enviadoEn);
    });
  });
}
