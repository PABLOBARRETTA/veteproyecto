import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/configuracion/application/providers/clinica_config_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/datos_clinica.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/abrir_whatsapp_usecase.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase.dart';
import 'package:veteproyecto/features/recordatorios/presentation/pages/recordatorios_page.dart';
import 'package:veteproyecto/features/recordatorios/presentation/widgets/alerta_card.dart';

import '../../../../helpers/sesion_test_helpers.dart';

class _FakeAbrirWhatsApp implements AbrirWhatsAppUseCase {
  final bool resultado;
  final List<Alerta> invocadas = [];
  final List<List<Alerta>> grupos = [];

  _FakeAbrirWhatsApp(this.resultado);

  @override
  Future<bool> call(Alerta alerta) async {
    invocadas.add(alerta);
    return resultado;
  }

  @override
  Future<bool> callGrupo(List<Alerta> alertas) async {
    grupos.add(List<Alerta>.unmodifiable(alertas));
    return resultado;
  }

  @override
  Uri? construirUri(Alerta alerta) => null;

  @override
  Uri? construirUriGrupal(List<Alerta> alertas) => null;
}

class _FakeMarcarGestionada implements MarcarAlertaGestionadaUseCase {
  final List<Alerta> gestionadas = [];

  @override
  Future<void> call(Alerta alerta, {DateTime? enviadoEn}) async {
    gestionadas.add(alerta);
  }
}

Alerta _alerta({
  required String clave,
  TipoAlerta tipo = TipoAlerta.turno,
  String telefono = '+54 9 11 1234-5678',
  DateTime? fecha,
}) {
  return Alerta(
    clave: clave,
    tipo: tipo,
    mascotaId: 'm1',
    mascotaNombre: 'Luna',
    propietarioId: 'p1',
    propietarioNombre: 'Ana PÃ©rez',
    fechaEvento: fecha ?? DateTime(2026, 11, 12, 10, 30),
    motivo: 'Control anual',
    telefonoRaw: telefono,
  );
}

final List<String> _portapapeles = [];

void main() {
  Future<_FakeAbrirWhatsApp> pumpPage(
    WidgetTester tester, {
    required List<Alerta> alertas,
    bool abierto = true,
    _FakeMarcarGestionada? marcar,
  }) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    _portapapeles.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<Object?, Object?>;
          _portapapeles.add(args['text']! as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final abrir = _FakeAbrirWhatsApp(abierto);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...sesionOverridesAdmin(),
          alertasProvider.overrideWith((ref) async => alertas),
          datosClinicaProvider.overrideWithValue(DatosClinica.porDefecto),
          abrirWhatsAppUseCaseProvider.overrideWithValue(abrir),
          marcarAlertaGestionadaUseCaseProvider.overrideWithValue(
            marcar ?? _FakeMarcarGestionada(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const RecordatoriosPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return abrir;
  }

  testWidgets('sin alertas muestra el estado vacÃ­o (REQ-003)', (tester) async {
    await pumpPage(tester, alertas: const []);

    expect(find.byKey(const Key('recordatorios_vacio')), findsOneWidget);
    expect(find.text('No hay recordatorios pendientes'), findsOneWidget);
  });

  testWidgets('filtra por turnos y sanitarias (REQ-003)', (tester) async {
    final alertas = [
      _alerta(clave: 'turno:1:fecha1'),
      _alerta(clave: 'turno:2:fecha2'),
      _alerta(
        clave: 'vacunacion:m1:fecha3',
        tipo: TipoAlerta.vacunacion,
        fecha: DateTime(2026, 11, 20),
      ),
    ];

    await pumpPage(tester, alertas: alertas);
    expect(find.byType(AlertaCard), findsNWidgets(3));

    await tester.tap(find.text('Turnos'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertaCard), findsNWidgets(2));

    await tester.tap(find.text('Sanitarias'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertaCard), findsOneWidget);
  });

  testWidgets('deshabilita la acciÃ³n con telÃ©fono invÃ¡lido (REQ-005)',
      (tester) async {
    const clave = 'turno:3:fecha';
    await pumpPage(
      tester,
      alertas: [_alerta(clave: clave, telefono: 'abc')],
    );

    final boton = tester.widget<FilledButton>(
      find.byKey(const Key('btn_whatsapp_$clave')),
    );
    expect(boton.onPressed, isNull);
    expect(
      find.byKey(const Key('motivo_telefono_invalido_$clave')),
      findsOneWidget,
    );
  });

  testWidgets(
      'si falla la apertura muestra error y no marca gestionada (REQ-004)',
      (tester) async {
    final marcar = _FakeMarcarGestionada();
    const clave = 'turno:4:fecha';

    await pumpPage(
      tester,
      alertas: [_alerta(clave: clave)],
      abierto: false,
      marcar: marcar,
    );

    await tester.tap(find.byKey(const Key('btn_whatsapp_$clave')));
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo abrir WhatsApp. La alerta sigue pendiente.'),
      findsOneWidget,
    );
    expect(marcar.gestionadas, isEmpty);
  });

  testWidgets(
      'si la apertura es exitosa pide confirmación antes de marcar '
      '(REQ-004/REQ-012)', (tester) async {
    final marcar = _FakeMarcarGestionada();
    const clave = 'turno:5:fecha';

    await pumpPage(
      tester,
      alertas: [_alerta(clave: clave)],
      marcar: marcar,
    );

    await tester.tap(find.byKey(const Key('btn_whatsapp_$clave')));
    await tester.pumpAndSettle();

    expect(find.text('¿Enviaste el mensaje?'), findsOneWidget);
    expect(marcar.gestionadas, isEmpty);
    expect(_portapapeles.single, contains('Luna'));

    await tester.tap(find.byKey(const Key('btn_si_enviado')));
    await tester.pumpAndSettle();

    expect(marcar.gestionadas, hasLength(1));
    expect(marcar.gestionadas.single.clave, clave);
    expect(
      find.text('WhatsApp abierto. Alerta marcada como gestionada.'),
      findsOneWidget,
    );
  });

  testWidgets('si no se confirma el envío la alerta sigue pendiente',
      (tester) async {
    final marcar = _FakeMarcarGestionada();
    const clave = 'turno:6:fecha';

    await pumpPage(
      tester,
      alertas: [_alerta(clave: clave)],
      marcar: marcar,
    );

    await tester.tap(find.byKey(const Key('btn_whatsapp_$clave')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_no_enviado')));
    await tester.pumpAndSettle();

    expect(marcar.gestionadas, isEmpty);
    expect(
      find.text('Mensaje copiado. La alerta sigue pendiente.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'consolida en un mensaje las alertas del mismo propietario y día',
      (tester) async {
    final marcar = _FakeMarcarGestionada();
    final alertas = [
      _alerta(
        clave: 'turno:g1:fecha',
        fecha: DateTime(2026, 11, 12, 9),
      ),
      _alerta(
        clave: 'turno:g2:fecha',
        fecha: DateTime(2026, 11, 12, 15),
      ),
    ];

    final abrir = await pumpPage(tester, alertas: alertas, marcar: marcar);

    await tester.tap(find.byKey(const Key('btn_whatsapp_turno:g1:fecha')));
    await tester.pumpAndSettle();

    expect(abrir.grupos, hasLength(1));
    expect(
      abrir.grupos.single.map((a) => a.clave).toSet(),
      {'turno:g1:fecha', 'turno:g2:fecha'},
    );
    expect(_portapapeles.single, contains('te recordamos'));

    await tester.tap(find.byKey(const Key('btn_si_enviado')));
    await tester.pumpAndSettle();

    expect(
      marcar.gestionadas.map((a) => a.clave).toSet(),
      {'turno:g1:fecha', 'turno:g2:fecha'},
    );
    expect(
      find.text('WhatsApp abierto. 2 alertas marcadas como gestionadas.'),
      findsOneWidget,
    );
  });

  group('RecordatoriosPage - REQ-094 permisos por rol', () {
    testWidgets('Veterinario: no ve acceso a configuración de recordatorios',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesVeterinario(),
            alertasProvider.overrideWith((ref) async => const []),
            abrirWhatsAppUseCaseProvider
                .overrideWithValue(_FakeAbrirWhatsApp(true)),
            marcarAlertaGestionadaUseCaseProvider
                .overrideWithValue(_FakeMarcarGestionada()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const RecordatoriosPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_configuracion_recordatorios')),
          findsNothing);
    });

    testWidgets('Recepcionista: no ve acceso a configuración de recordatorios',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesRecepcionista(),
            alertasProvider.overrideWith((ref) async => const []),
            abrirWhatsAppUseCaseProvider
                .overrideWithValue(_FakeAbrirWhatsApp(true)),
            marcarAlertaGestionadaUseCaseProvider
                .overrideWithValue(_FakeMarcarGestionada()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const RecordatoriosPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_configuracion_recordatorios')),
          findsNothing);
    });

    testWidgets(
        'Administrador: ve acceso a configuración de recordatorios (regresión)',
        (tester) async {
      await pumpPage(tester, alertas: const []);
      expect(find.byKey(const Key('btn_configuracion_recordatorios')),
          findsOneWidget);
    });
  });
}
