import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/repositories/i_recordatorios_repository.dart';
import 'package:veteproyecto/features/recordatorios/presentation/pages/configuracion_recordatorios_page.dart';

class _FakeRecordatoriosRepository implements IRecordatoriosRepository {
  ConfiguracionRecordatorios actual;
  int guardarLlamadas = 0;
  final Set<String> enviadas = {};

  _FakeRecordatoriosRepository(this.actual);

  @override
  Future<ConfiguracionRecordatorios> getConfiguracion() async => actual;

  @override
  Future<void> guardarConfiguracion(ConfiguracionRecordatorios config) async {
    actual = config;
    guardarLlamadas++;
  }

  @override
  Future<Set<String>> getClavesEnviadas() async => enviadas;

  @override
  Future<void> marcarEnviada(String clave, {DateTime? enviadoEn}) async {
    enviadas.add(clave);
  }
}

void main() {
  Future<_FakeRecordatoriosRepository> pumpPage(
    WidgetTester tester, {
    ConfiguracionRecordatorios config = ConfiguracionRecordatorios.porDefecto,
  }) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _FakeRecordatoriosRepository(config);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          configuracionProvider.overrideWith((ref) async => config),
          recordatoriosRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ConfiguracionRecordatoriosPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('precarga los valores configurados (REQ-002)', (tester) async {
    await pumpPage(tester);

    expect(find.text('48'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('switch_turnos')))
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('switch_sanitarias')))
          .value,
      isTrue,
    );
  });

  testWidgets('rechaza un valor inválido y conserva el anterior (REQ-002)',
      (tester) async {
    final repo = await pumpPage(tester);

    await tester.enterText(
      find.byKey(const Key('campo_anticipacion_turnos')),
      '0',
    );
    await tester.tap(find.byKey(const Key('btn_guardar_configuracion')));
    await tester.pump();

    expect(
      find.text('Ingresá un valor entre 1 y 720 horas'),
      findsOneWidget,
    );
    expect(repo.guardarLlamadas, 0);
    expect(
      repo.actual,
      ConfiguracionRecordatorios.porDefecto,
    );
  });

  testWidgets('guarda la configuración válida y los switches (REQ-002)',
      (tester) async {
    final repo = await pumpPage(tester);

    await tester.enterText(
      find.byKey(const Key('campo_anticipacion_turnos')),
      '24',
    );
    await tester.enterText(
      find.byKey(const Key('campo_anticipacion_sanitarias')),
      '10',
    );
    await tester.tap(find.byKey(const Key('switch_turnos')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('btn_guardar_configuracion')));
    await tester.pumpAndSettle();

    expect(repo.guardarLlamadas, 1);
    expect(repo.actual.anticipacionTurnosHoras, 24);
    expect(repo.actual.anticipacionSanitariasDias, 10);
    expect(repo.actual.turnosActivos, isFalse);
    expect(repo.actual.sanitariasActivas, isTrue);
    expect(find.text('Configuración guardada'), findsOneWidget);
  });
}
