import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide ErrorFormatter;
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';

import '../../../helpers/sesion_test_helpers.dart';
import '../../../helpers/supabase_test_helpers.dart';

ThemeData _testTheme() {
  final colors = VeteColors.dark();
  return ThemeData(
    useMaterial3: true,
    extensions: [colors],
    colorScheme: ColorScheme.dark(
      surface: colors.background,
      primary: colors.primary,
      secondary: colors.accent,
      error: colors.error,
      onPrimary: colors.onPrimary,
      onSurface: colors.textPrimary,
    ),
    appBarTheme: AppBarTheme(backgroundColor: colors.background),
  );
}

const _mascotaId = 'mascota-e2e';
const _mascotaEsperaId = 'mascota-espera-e2e';
const _entryId = 'espera-e2e';
const _motivo = 'Control anual E2E';
const _veterinarioId = 'vet-e2e';
const _veterinarioNombre = 'Dra. Ana García';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  });
  await tester.pumpAndSettle();
}

Future<void> _confirmarFechaHoy(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('date_picker_field')));
  await _tap(tester, find.text('OK'));
}

Future<void> _setearHora(
  WidgetTester tester,
  Key fieldKey,
  String hour,
  String minute,
) async {
  await _tap(tester, find.byKey(fieldKey));
  final opcion = find.byKey(Key(
    'time_slot_option_${hour.padLeft(2, '0')}_${minute.padLeft(2, '0')}',
  ));
  await _tap(tester, opcion);
}

Future<void> _completarFormulario(
  WidgetTester tester, {
  required String veterinarioNombre,
}) async {
  await _confirmarFechaHoy(tester);
  await _setearHora(tester, const Key('time_slot_picker_inicio'), '10', '00');
  await _setearHora(tester, const Key('time_slot_picker_fin'), '11', '00');

  await _tap(tester, find.byKey(const Key('veterinario_dropdown')));
  await _tap(tester, find.text(veterinarioNombre).last);

  await _tap(tester, find.byKey(const Key('mascota_selector_tile')));
  await _tap(tester, find.byKey(const Key('mascota_option_$_mascotaId')));

  await tester.enterText(
    find.byKey(const Key('motivo_consulta_input')),
    _motivo,
  );
  await tester.pump();
}

Future<void> _abrirFormulario(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('fab_nuevo_turno')));
}

Future<void> _guardar(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('btn_guardar_turno')));
}

void main() {
  late FakePostgrestBackend backend;

  setUp(() async {
    backend = FakePostgrestBackend('turnos');
    backend.rowsFor('veterinarios').add({
      'id': _veterinarioId,
      'nombre': _veterinarioNombre,
      'especialidad': 'Medicina general',
      'activo': true,
      'fecha_alta': DateTime(2026, 1, 1).toIso8601String(),
    });
    backend.rowsFor('mascotas').add({
      'id': _mascotaId,
      'nombre': 'Firulais',
      'especie': 'perro',
      'sexo': 'macho',
      'propietario_id': 'prop-1',
      'estado': true,
      'fecha_alta': DateTime(2026, 1, 1).toIso8601String(),
    });

    backend.rowsFor('lista_espera').add({
      'id': _entryId,
      'mascota_id': _mascotaEsperaId,
      'veterinario_id': _veterinarioId,
      'motivo': 'Vacuna anual pendiente',
      'fecha_solicitud': DateTime(2026, 1, 1).toIso8601String(),
      'estado': ListaEsperaEstado.esperando.name,
      'observaciones': null,
    });
  });

  Widget wrapAgenda() => ProviderScope(
        overrides: [
          ...sesionOverridesAdmin(),
          supabaseClientProvider.overrideWithValue(backend.client),
          // Fuente del dropdown: en Variante A sale de usuarios (rol
          // veterinario) mapeados a su perfil. El foco de este E2E es el flujo
          // de turnos, así que fijamos el veterinario directamente.
          veterinariosActivosDesdeUsuariosProvider.overrideWith(
            (ref) async => [
              Veterinario(
                id: _veterinarioId,
                nombre: _veterinarioNombre,
                activo: true,
                fechaAlta: DateTime(2026, 1, 1),
              ),
            ],
          ),
          promocionesPollingIntervalProvider.overrideWithValue(
            const Duration(milliseconds: 200),
          ),
          // Fija "ahora" a la medianoche de hoy: el turno de este flujo se
          // crea siempre para hoy 10:00-11:00 (hora fija), y si el test
          // corre en la vida real después de las 11:00, la regla de "no
          // proponer huecos ya pasados" lo excluiría por timing, no por
          // lógica de negocio real.
          relojProvider.overrideWithValue(() {
            final ahora = DateTime.now();
            return DateTime(ahora.year, ahora.month, ahora.day);
          }),
        ],
        child: MaterialApp(
          theme: _testTheme(),
          home: const AgendaPage(),
        ),
      );

  testWidgets(
      'flujo E2E: agendar → rechazar duplicado → cancelar → proponer → promover',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapAgenda());
    await _settle(tester);
    await _abrirFormulario(tester);
    await _completarFormulario(tester, veterinarioNombre: _veterinarioNombre);
    await _guardar(tester);

    expect(backend.rows, hasLength(1));
    final original = backend.rows.single;
    final originalId = original['id'] as String;
    expect(original['estado'], TurnoEstado.pendiente.name);
    expect(original['veterinario_id'], _veterinarioId);
    expect(original['mascota_id'], _mascotaId);
    expect(DateTime.parse(original['fecha_hora_inicio'] as String).hour, 10);
    expect(DateTime.parse(original['fecha_hora_fin'] as String).hour, 11);

    await _abrirFormulario(tester);
    await _completarFormulario(tester, veterinarioNombre: _veterinarioNombre);
    await _guardar(tester);

    expect(find.byKey(const Key('turno_form_error')), findsOneWidget);
    final mensajeEsperado = ErrorFormatter.toUserMessage(
      TurnoOverlapException(
        'El turno propuesto solapa con un turno activo del veterinario '
        '"$_veterinarioId"',
      ),
    );
    expect(find.text(mensajeEsperado), findsOneWidget);
    expect(find.textContaining('TurnoOverlapException'), findsNothing,
        reason: 'no debe mostrarse el nombre técnico de la excepción');
    expect(backend.rows, hasLength(1));
    await tester.pageBack();
    await _settle(tester);

    final cancelarOriginal =
        find.byKey(Key('btn_cancelar_turno_$originalId'));
    await tester.scrollUntilVisible(
      cancelarOriginal,
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('lista_vista_diaria')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _tap(tester, cancelarOriginal);

    final cancelado =
        backend.rows.firstWhere((row) => row['id'] == originalId);
    expect(cancelado['estado'], TurnoEstado.cancelado.name);

    expect(find.byKey(const Key('lista_espera_panel')), findsOneWidget);
    final promoverCandidato = find.byKey(const Key('btn_promover_$_entryId'));
    expect(promoverCandidato, findsOneWidget);
    expect(find.text('Vacuna anual pendiente'), findsOneWidget);

    await _tap(tester, promoverCandidato);
    expect(find.byKey(const Key('dialogo_confirmar_promocion')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('btn_confirmar_promocion')));

    expect(find.byKey(const Key('lista_espera_panel')), findsNothing);
    expect(backend.rows, hasLength(2));

    final promovido = backend.rows
        .firstWhere((row) => row['mascota_id'] == _mascotaEsperaId);
    expect(promovido['veterinario_id'], _veterinarioId);
    expect(promovido['estado'], TurnoEstado.pendiente.name);
    expect(promovido['motivo'], 'Vacuna anual pendiente');
    expect(DateTime.parse(promovido['fecha_hora_inicio'] as String).hour, 10);
    expect(DateTime.parse(promovido['fecha_hora_fin'] as String).hour, 11);

    final entryPromovida = backend.rowsFor('lista_espera')
        .firstWhere((row) => row['id'] == _entryId);
    expect(entryPromovida['estado'], ListaEsperaEstado.promovida.name);
  });
}
