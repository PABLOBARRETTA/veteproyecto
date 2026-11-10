import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/create_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class _FakeUpdatePropietarioUseCase implements UpdatePropietarioUseCase {
  Propietario? updated;

  @override
  Future<Propietario> call(Propietario propietario) async {
    updated = propietario;
    return propietario;
  }
}

class _FakeCreatePropietarioUseCase implements CreatePropietarioUseCase {
  Propietario? created;

  @override
  Future<Propietario> call(Propietario propietario) async {
    created = propietario;
    return propietario;
  }
}

final _original = Propietario(
  id: 'prop-1',
  nombre: 'Juan',
  apellido: 'Pérez',
  dni: '12345678',
  telefono: '555-1234',
  email: 'juan@example.com',
  direccion: 'Calle Falsa 123',
  fechaAlta: DateTime(2024, 1, 1),
);

class _FormHostProbe extends ConsumerWidget {
  final PropietarioFormPage form;

  const _FormHostProbe({required this.form});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietarios = ref.watch(propietariosListProvider);
    return Scaffold(
      body: Column(
        children: [
          Text('lista:${propietarios.valueOrNull?.length ?? -1}'),
          Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => form),
              ),
              child: const Text('abrir formulario'),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildFormHost({
  required List<Override> overrides,
  required PropietarioFormPage form,
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: _FormHostProbe(form: form),
    ),
  );
}

List<Override> _editOverrides(_FakeUpdatePropietarioUseCase fake) => [
      getPropietarioByIdProvider('prop-1')
          .overrideWith((ref) async => _original),
      updatePropietarioUseCaseProvider.overrideWith((ref) => fake),
      propietariosListProvider.overrideWith((ref) async => <Propietario>[]),
    ];

void _setTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openEditForm(WidgetTester tester, _FakeUpdatePropietarioUseCase fake) async {
  await tester.pumpWidget(
    _buildFormHost(
      overrides: _editOverrides(fake),
      form: const PropietarioFormPage(propietarioId: 'prop-1'),
    ),
  );
  await tester.tap(find.text('abrir formulario'));
  await tester.pumpAndSettle();
}

void main() {
  group('PropietarioFormPage — modo edición (REQ-002)', () {
    testWidgets('precarga datos y actualiza con UpdatePropietarioUseCase',
        (tester) async {
      _setTallSurface(tester);
      final fake = _FakeUpdatePropietarioUseCase();

      await _openEditForm(tester, fake);

      expect(find.text('Editar Propietario'), findsOneWidget);
      expect(find.text('Juan'), findsOneWidget);
      expect(find.text('Pérez'), findsOneWidget);
      expect(find.text('12345678'), findsOneWidget);
      expect(find.text('555-1234'), findsOneWidget);
      expect(find.text('juan@example.com'), findsOneWidget);
      expect(find.text('Calle Falsa 123'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Juana');
      await tester.ensureVisible(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();

      expect(fake.updated, isNotNull);
      expect(fake.updated!.id, 'prop-1');
      expect(fake.updated!.nombre, 'Juana');
      expect(fake.updated!.apellido, 'Pérez');
      expect(fake.updated!.telefono, '555-1234');
      expect(fake.updated!.dni, '12345678');
      expect(fake.updated!.email, 'juan@example.com');
      expect(fake.updated!.direccion, 'Calle Falsa 123');
      expect(fake.updated!.fechaAlta, _original.fechaAlta);
      expect(fake.updated!.estado, _original.estado);
      expect(
        find.text('Propietario actualizado exitosamente'),
        findsOneWidget,
      );
    });

    testWidgets('nombre vacío muestra el error de campo y no persiste',
        (tester) async {
      _setTallSurface(tester);
      final fake = _FakeUpdatePropietarioUseCase();

      await _openEditForm(tester, fake);

      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.ensureVisible(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();

      expect(find.text('El nombre es obligatorio'), findsOneWidget);
      expect(fake.updated, isNull);
    });

    testWidgets('DNI inválido muestra el error de campo y no persiste',
        (tester) async {
      _setTallSurface(tester);
      final fake = _FakeUpdatePropietarioUseCase();

      await _openEditForm(tester, fake);

      await tester.enterText(find.byType(TextFormField).at(2), '123');
      await tester.ensureVisible(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();

      expect(
        find.text('DNI debe contener solo números (7 u 8 dígitos)'),
        findsOneWidget,
      );
      expect(fake.updated, isNull);
    });

    testWidgets('vaciar opcionales guarda los campos en null (REQ-002 Esc.3)',
        (tester) async {
      _setTallSurface(tester);
      final fake = _FakeUpdatePropietarioUseCase();

      await _openEditForm(tester, fake);

      await tester.enterText(find.byType(TextFormField).at(2), '');
      await tester.enterText(find.byType(TextFormField).at(4), '');
      await tester.enterText(find.byType(TextFormField).at(5), '');
      await tester.ensureVisible(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();

      expect(fake.updated, isNotNull);
      expect(fake.updated!.dni, isNull);
      expect(fake.updated!.email, isNull);
      expect(fake.updated!.direccion, isNull);
      expect(fake.updated!.nombre, 'Juan');
      expect(fake.updated!.apellido, 'Pérez');
      expect(fake.updated!.telefono, '555-1234');
    });
  });

  group('PropietarioFormPage — modo alta (regresión)', () {
    testWidgets('crea un propietario nuevo e invalida el listado (REQ-008)',
        (tester) async {
      _setTallSurface(tester);
      final fake = _FakeCreatePropietarioUseCase();
      var fetchCount = 0;

      await tester.pumpWidget(
        _buildFormHost(
          overrides: [
            createPropietarioUseCaseProvider.overrideWith((ref) => fake),
            propietariosListProvider.overrideWith((ref) async {
              fetchCount++;
              return <Propietario>[];
            }),
          ],
          form: const PropietarioFormPage(),
        ),
      );
      await tester.tap(find.text('abrir formulario'));
      await tester.pumpAndSettle();

      expect(find.text('Nuevo Propietario'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Ana');
      await tester.enterText(find.byType(TextFormField).at(1), 'Gómez');
      await tester.enterText(find.byType(TextFormField).at(3), '555');
      await tester.ensureVisible(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Propietario'));
      await tester.pumpAndSettle();

      expect(fake.created, isNotNull);
      expect(fake.created!.nombre, 'Ana');
      expect(fake.created!.apellido, 'Gómez');
      expect(fake.created!.telefono, '555');
      expect(fake.created!.estado, isTrue);
      expect(
        find.text('Propietario registrado exitosamente'),
        findsOneWidget,
      );
      expect(fetchCount, greaterThanOrEqualTo(2));
    });
  });
}
