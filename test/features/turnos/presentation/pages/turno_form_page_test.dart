import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart' as app_errors;
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/reschedule_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_form_page.dart';

/// Fake en memoria de [ITurnosRepository] (mismo patrón que
/// `test/features/turnos/domain/usecases/create_turno_usecase_test.dart`).
class _FakeTurnosRepository implements ITurnosRepository {
  final Map<String, Turno> store = {};

  @override
  Future<void> create(Turno turno) async => store[turno.id] = turno;

  @override
  Future<Turno?> getById(String id) async => store[id];

  @override
  Future<List<Turno>> getTurnosByRangoFecha(
      DateTime inicio, DateTime fin) async {
    return store.values
        .where((t) =>
            t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin))
        .toList();
  }

  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async {
    return store.values.where((t) => t.veterinarioId == veterinarioId).toList();
  }

  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async {
    return store.values.where((t) => t.mascotaId == mascotaId).toList();
  }

  @override
  Future<void> update(Turno turno) async => store[turno.id] = turno;
}

/// Fake en memoria de [IVeterinariosRepository]. `ghostOnGetById` simula un
/// veterinario que figura en el dropdown (`getAll`) pero ya no existe al
/// momento de validar (`getById`) — usado para forzar `VeterinarioNotFoundException`
/// sin tener que romper el listado que puebla la UI.
class _FakeVeterinariosRepository implements IVeterinariosRepository {
  final List<Veterinario> veterinarios;
  final bool ghostOnGetById;
  _FakeVeterinariosRepository(this.veterinarios, {this.ghostOnGetById = false});

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async =>
      veterinarios;

  @override
  Future<Veterinario?> getById(String id) async {
    if (ghostOnGetById) return null;
    return veterinarios.where((v) => v.id == id).firstOrNull;
  }

  @override
  Future<void> create(Veterinario veterinario) async {}
  @override
  Future<void> deactivate(String id) async {}
  @override
  Future<void> update(Veterinario veterinario) async {}
}

/// Fake en memoria de [IMascotasRepository]: solo lo necesario para poblar
/// el selector (`getAll`) y validar existencia (`getById`).
class _FakeMascotasRepository implements IMascotasRepository {
  final List<Mascota> mascotas;
  _FakeMascotasRepository(this.mascotas);

  @override
  Future<List<Mascota>> getAll() async => mascotas;

  @override
  Future<List<Mascota>> getAllIncludingInactive() async => mascotas;

  @override
  Future<Mascota?> getById(String id) async =>
      mascotas.where((m) => m.id == id).firstOrNull;

  @override
  Future<Mascota> create(Mascota mascota) => throw UnimplementedError();
  @override
  Future<List<Mascota>> getByPropietario(String propietarioId) =>
      throw UnimplementedError();
  @override
  Future<List<Mascota>> getByPropietarioId(String propietarioId) =>
      throw UnimplementedError();
  @override
  Future<List<Mascota>> searchByNombre(String query) =>
      throw UnimplementedError();
  @override
  Future<List<Mascota>> filterByEspecie(Especie especie) =>
      throw UnimplementedError();
  @override
  Future<Mascota> update(Mascota mascota) => throw UnimplementedError();
  @override
  Future<bool> delete(String id) => throw UnimplementedError();
  @override
  Future<bool> reactivate(String id) => Future.value(true);
  @override
  Future<int> count() => throw UnimplementedError();
}

Veterinario _vet(String id, String nombre) => Veterinario(
      id: id,
      nombre: nombre,
      activo: true,
      fechaAlta: DateTime(2026, 1, 1),
    );

Mascota _mascota(String id, String nombre) => Mascota(
      id: id,
      nombre: nombre,
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'p-1',
      fechaAlta: DateTime(2026, 1, 1),
    );

Widget _buildHarness({
  required ITurnosRepository turnosRepository,
  required IVeterinariosRepository veterinariosRepository,
  required IMascotasRepository mascotasRepository,
  Turno? existingTurno,
}) {
  return ProviderScope(
    overrides: [
      veterinariosRepositoryProvider.overrideWithValue(veterinariosRepository),
      mascotasListProvider.overrideWith((ref) => mascotasRepository.getAll()),
      mascotaByIdProvider
          .overrideWith((ref, id) => mascotasRepository.getById(id)),
      createTurnoUseCaseProvider.overrideWithValue(
        CreateTurnoUseCase(
          turnosRepository,
          veterinariosRepository,
          mascotasRepository,
          ValidateTurnoOverlapUseCase(),
        ),
      ),
      rescheduleTurnoUseCaseProvider.overrideWithValue(
        RescheduleTurnoUseCase(turnosRepository, ValidateTurnoOverlapUseCase()),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              key: const Key('abrir_turno_form'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TurnoFormPage(existingTurno: existingTurno),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _abrirFormulario(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('abrir_turno_form')));
  await tester.pumpAndSettle();
}

/// Confirma la fecha por default (hoy) tocando OK en el `DatePickerField`.
Future<void> _confirmarFechaPorDefault(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('date_picker_field')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Setea una hora exacta vía el modo de entrada por teclado del
/// `TimePickerDialog` (evita depender de `TimeOfDay.now()`, que haría que
/// hora inicio == hora fin si ambas se confirman con el valor por default).
Future<void> _setearHora(
  WidgetTester tester,
  Key fieldKey,
  String hour,
  String minute,
) async {
  final field = find.byKey(fieldKey);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  final keyboardToggle = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byIcon(Icons.keyboard_outlined),
  );
  await tester.tap(keyboardToggle);
  await tester.pumpAndSettle();
  final textFields = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(textFields.at(0), hour);
  await tester.enterText(textFields.at(1), minute);
  // Fuerza AM explícitamente: el diálogo abre con TimeOfDay.now(), cuyo
  // período depende de la hora real del reloj al correr el test.
  final amButton = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.text('AM'),
  );
  if (amButton.evaluate().isNotEmpty) {
    await tester.tap(amButton.first);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _tapGuardar(WidgetTester tester) async {
  final btn = find.byKey(const Key('btn_guardar_turno'));
  await tester.ensureVisible(btn);
  await tester.pumpAndSettle();
  await tester.tap(btn);
  await tester.pumpAndSettle();
}

/// Completa el formulario de creación con datos válidos por default.
Future<void> _completarFormularioCreacion(
  WidgetTester tester, {
  String motivo = 'Control general',
  String? observaciones,
}) async {
  await _confirmarFechaPorDefault(tester);
  await _setearHora(tester, const Key('time_slot_picker_inicio'), '10', '00');
  await _setearHora(tester, const Key('time_slot_picker_fin'), '11', '00');

  await tester.tap(find.byKey(const Key('veterinario_dropdown')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dra. Ana').last);
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('mascota_selector_tile')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('mascota_option_m1')));
  await tester.pumpAndSettle();

  await tester.enterText(
      find.byKey(const Key('motivo_consulta_input')), motivo);
  if (observaciones != null) {
    await tester.enterText(
      find.byKey(const Key('observaciones_input')),
      observaciones,
    );
  }
}

void main() {
  group('TurnoFormPage — modo creación', () {
    testWidgets(
        'dropdown de veterinario se puebla desde veterinariosActivosProvider',
        (tester) async {
      await tester.pumpWidget(_buildHarness(
        turnosRepository: _FakeTurnosRepository(),
        veterinariosRepository: _FakeVeterinariosRepository(
            [_vet('v1', 'Dra. Ana'), _vet('v2', 'Dr. Luis')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      await tester.tap(find.byKey(const Key('veterinario_dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Dra. Ana'), findsOneWidget);
      expect(find.text('Dr. Luis'), findsOneWidget);
    });

    testWidgets(
        'selectores de fecha y hora actualizan el estado interno visible',
        (tester) async {
      await tester.pumpWidget(_buildHarness(
        turnosRepository: _FakeTurnosRepository(),
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      expect(find.text('Seleccionar fecha'), findsOneWidget);
      await _confirmarFechaPorDefault(tester);
      expect(find.text('Seleccionar fecha'), findsNothing);

      expect(find.text('—'), findsNWidgets(2));
      await _setearHora(
          tester, const Key('time_slot_picker_inicio'), '10', '00');
      await _setearHora(tester, const Key('time_slot_picker_fin'), '11', '00');
      expect(find.text('—'), findsNothing);
    });

    testWidgets(
        'submit con motivo vacío no invoca el caso de uso y muestra error de validación',
        (tester) async {
      final turnosRepo = _FakeTurnosRepository();
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      await _tapGuardar(tester);

      expect(find.text('Mínimo 3 caracteres'), findsOneWidget);
      expect(turnosRepo.store, isEmpty);
      expect(find.byType(TurnoFormPage), findsOneWidget);
    });

    testWidgets(
        'submit exitoso invoca CreateTurnoUseCase, persiste el turno y cierra la página',
        (tester) async {
      final turnosRepo = _FakeTurnosRepository();
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      await _completarFormularioCreacion(tester);

      await _tapGuardar(tester);

      expect(find.byType(TurnoFormPage), findsNothing);
      expect(turnosRepo.store, hasLength(1));
      final creado = turnosRepo.store.values.first;
      expect(creado.veterinarioId, 'v1');
      expect(creado.mascotaId, 'm1');
      expect(creado.motivo, 'Control general');
    });

    testWidgets(
        'error por solapamiento muestra mensaje visible y NO cierra la página',
        (tester) async {
      final hoy = DateTime.now();
      final dia = DateTime(hoy.year, hoy.month, hoy.day);
      final turnosRepo = _FakeTurnosRepository();
      await turnosRepo.create(Turno.create(
        mascotaId: 'otra-mascota',
        veterinarioId: 'v1',
        fechaHoraInicio: dia.add(const Duration(hours: 10, minutes: 30)),
        fechaHoraFin: dia.add(const Duration(hours: 11, minutes: 30)),
        motivo: 'Turno previo',
      ));

      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      await _completarFormularioCreacion(tester);

      await _tapGuardar(tester);

      expect(find.byKey(const Key('turno_form_error')), findsOneWidget);
      final mensajeEsperado = app_errors.ErrorFormatter.toUserMessage(
        TurnoOverlapException(
          'El turno propuesto solapa con un turno activo del veterinario "v1"',
        ),
      );
      expect(find.text(mensajeEsperado), findsOneWidget);
      expect(find.textContaining('TurnoOverlapException'), findsNothing,
          reason: 'no debe mostrarse el nombre técnico de la excepción');
      expect(find.byType(TurnoFormPage), findsOneWidget);
      expect(turnosRepo.store, hasLength(1),
          reason: 'no debe persistirse el turno rechazado');
    });

    testWidgets(
        'error por veterinario inexistente al validar muestra mensaje visible',
        (tester) async {
      final turnosRepo = _FakeTurnosRepository();
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        // El veterinario aparece en el dropdown (getAll) pero ya no existe
        // al momento de validar (getById) — simula una carrera real entre
        // la carga del formulario y el submit.
        veterinariosRepository: _FakeVeterinariosRepository(
            [_vet('v1', 'Dra. Ana')],
            ghostOnGetById: true),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      await _completarFormularioCreacion(tester);

      await _tapGuardar(tester);

      final mensajeEsperado = app_errors.ErrorFormatter.toUserMessage(
        VeterinarioNotFoundException('v1'),
      );
      expect(find.text(mensajeEsperado), findsOneWidget);
      expect(find.textContaining('VeterinarioNotFoundException'), findsNothing,
          reason: 'no debe mostrarse el nombre técnico de la excepción');
      expect(turnosRepo.store, isEmpty);
    });
  });

  group('TurnoFormPage — modo edición', () {
    late Turno existingTurno;
    late _FakeTurnosRepository turnosRepo;

    setUp(() {
      existingTurno = Turno(
        id: 'turno-1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 6, 1, 9, 0),
        fechaHoraFin: DateTime(2026, 6, 1, 9, 30),
        estado: TurnoEstado.pendiente,
        motivo: 'Control anual',
        fechaAlta: DateTime(2026, 5, 1),
      );
      turnosRepo = _FakeTurnosRepository();
      turnosRepo.store[existingTurno.id] = existingTurno;
    });

    testWidgets(
        'veterinario/mascota/motivo son editables en modo edición',
        (tester) async {
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository: _FakeVeterinariosRepository(
            [_vet('v1', 'Dra. Ana'), _vet('v2', 'Dr. Luis')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
        existingTurno: existingTurno,
      ));
      await _abrirFormulario(tester);

      expect(find.text('Firulais'), findsOneWidget);
      expect(find.text('Control anual'), findsOneWidget);

      // El dropdown de veterinario ahora abre el menú (sin IgnorePointer).
      await tester.tap(find.byKey(const Key('veterinario_dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Dr. Luis'), findsOneWidget);
      await tester.tap(find.text('Dr. Luis').last);
      await tester.pumpAndSettle();

      // El tile de mascota abre el selector con buscador.
      await tester.tap(find.byKey(const Key('mascota_selector_tile')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mascota_search_input')), findsOneWidget);
      await tester.tap(find.byKey(const Key('mascota_option_m1')));
      await tester.pumpAndSettle();

      // El motivo es editable.
      final motivoField = find.byKey(const Key('motivo_consulta_input'));
      await tester.ensureVisible(motivoField);
      await tester.tap(motivoField);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets(
        'submit en modo edición invoca RescheduleTurnoUseCase con la nueva fecha/hora',
        (tester) async {
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
        existingTurno: existingTurno,
      ));
      await _abrirFormulario(tester);

      // No se vuelve a tocar el `DatePickerField`: la fecha ya llega
      // precargada desde `existingTurno` en `initState`, no hace falta
      // reconfirmarla (la edición de fecha ya está cubierta por el test de
      // "selectores de fecha y hora" en modo creación). horaInicio queda en
      // su valor precargado (9:00, AM) y solo horaFin se reprograma a
      // 11:00 AM vía el modo de entrada por teclado del `TimePickerDialog`
      // (el entorno de test usa formato 12 horas por default — un valor
      // como '16' sería inválido para ese formato y dejaría el diálogo
      // abierto sin cerrar, bloqueando los taps siguientes).
      await _setearHora(tester, const Key('time_slot_picker_fin'), '11', '00');

      await _tapGuardar(tester);

      expect(find.byType(TurnoFormPage), findsNothing);
      final actualizado = turnosRepo.store[existingTurno.id]!;
      expect(actualizado.fechaHoraInicio.hour, 9);
      expect(actualizado.fechaHoraFin.hour, 11);
      // Los campos no editables en modo edición no cambiaron.
      expect(actualizado.veterinarioId, 'v1');
      expect(actualizado.mascotaId, 'm1');
      expect(actualizado.motivo, 'Control anual');
    });
  });

  group('TurnoFormPage — observaciones (REQ-007)', () {
    testWidgets('persiste las observaciones ingresadas al crear el turno',
        (tester) async {
      final turnosRepo = _FakeTurnosRepository();
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);

      final observacionesField = find.byKey(const Key('observaciones_input'));
      await tester.ensureVisible(observacionesField);
      await tester.pumpAndSettle();
      await tester.tap(observacionesField);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue,
          reason: 'en creación debe ser editable');

      await _completarFormularioCreacion(tester,
          observaciones: '  Paciente con alergia  ');
      await _tapGuardar(tester);

      expect(find.byType(TurnoFormPage), findsNothing);
      expect(turnosRepo.store, hasLength(1));
      expect(
          turnosRepo.store.values.first.observaciones, 'Paciente con alergia');
    });

    testWidgets('campo vacío persiste observaciones nulas', (tester) async {
      final turnosRepo = _FakeTurnosRepository();
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);
      expect(find.byKey(const Key('observaciones_input')), findsOneWidget);
      await _completarFormularioCreacion(tester);
      await _tapGuardar(tester);

      expect(turnosRepo.store, hasLength(1));
      expect(turnosRepo.store.values.first.observaciones, isNull);
    });

    testWidgets('solo espacios se normaliza a nulo', (tester) async {
      final turnosRepo = _FakeTurnosRepository();
      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
      ));
      await _abrirFormulario(tester);
      await _completarFormularioCreacion(tester, observaciones: '   ');
      await _tapGuardar(tester);

      expect(turnosRepo.store, hasLength(1));
      expect(turnosRepo.store.values.first.observaciones, isNull);
    });

    testWidgets('en modo edición se muestran pero no son editables',
        (tester) async {
      final turno = Turno(
        id: 'turno-obs',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 6, 1, 9, 0),
        fechaHoraFin: DateTime(2026, 6, 1, 9, 30),
        estado: TurnoEstado.pendiente,
        motivo: 'Control anual',
        observaciones: 'Revisión previa',
        fechaAlta: DateTime(2026, 5, 1),
      );
      final turnosRepo = _FakeTurnosRepository();
      turnosRepo.store[turno.id] = turno;

      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotasRepository:
            _FakeMascotasRepository([_mascota('m1', 'Firulais')]),
        existingTurno: turno,
      ));
      await _abrirFormulario(tester);

      expect(find.text('Revisión previa'), findsOneWidget);

      final observacionesField = find.byKey(const Key('observaciones_input'));
      await tester.ensureVisible(observacionesField);
      await tester.pumpAndSettle();
      await tester.tap(observacionesField, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isFalse,
          reason: 'en edición el campo debe estar bloqueado');
    });
  });
}
