import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/update_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/veterinario_form_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/veterinarios_page.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

import '../../../../helpers/sesion_test_helpers.dart';

final _usuariosOverride = usuariosListProvider.overrideWith(
  (ref, query) async => [
    Usuario(
      id: 'u-1',
      nombre: 'Dr. Usuario',
      email: 'usuario@vet.com',
      rol: RolUsuario.veterinario,
      fechaAlta: DateTime(2026, 1, 1),
    ),
    Usuario(
      id: 'u-admin',
      nombre: 'Admin',
      email: 'admin@vet.com',
      rol: RolUsuario.administrador,
      fechaAlta: DateTime(2026, 1, 1),
    ),
  ],
);

class _FakeVeterinariosRepository implements IVeterinariosRepository {
  final List<Veterinario> veterinarios;

  _FakeVeterinariosRepository(this.veterinarios);

  @override
  Future<void> create(Veterinario veterinario) async =>
      veterinarios.add(veterinario);

  @override
  Future<Veterinario?> getById(String id) async =>
      veterinarios.where((v) => v.id == id).firstOrNull;

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async =>
      veterinarios.where((v) => !soloActivos || v.activo).toList();

  @override
  Future<void> deactivate(String id) async {}

  @override
  Future<void> update(Veterinario veterinario) async {}
}

Veterinario _vet(String id, String nombre) => Veterinario(
      id: id,
      nombre: nombre,
      especialidad: 'Clínica general',
      matricula: 'MP-$id',
      email: '$id@vet.com',
      activo: true,
      fechaAlta: DateTime(2026, 1, 1),
    );

Widget _listado(List<Override> sesion) => ProviderScope(
      overrides: [
        ...sesion,
        veterinariosRepositoryProvider.overrideWithValue(
          _FakeVeterinariosRepository([_vet('1', 'Dra. Pérez')]),
        ),
      ],
      child: MaterialApp(theme: AppTheme.darkTheme, home: const VeterinariosPage()),
    );

void main() {
  group('VeterinariosPage', () {
    testWidgets('admin ve datos y acciones, sin alta directa (Variante A)',
        (tester) async {
      await tester.pumpWidget(_listado(sesionOverridesAdmin()));
      await tester.pumpAndSettle();

      expect(find.text('Dra. Pérez'), findsOneWidget);
      expect(find.textContaining('MP-1'), findsOneWidget);
      expect(find.byKey(const Key('editar-1')), findsOneWidget);
      expect(find.byKey(const Key('baja-1')), findsOneWidget);
      // El alta se gestiona desde Usuarios (rol Veterinario), no acá.
      expect(find.byKey(const Key('nuevo-veterinario-fab')), findsNothing);
    });

    testWidgets('recepcionista sólo puede consultar', (tester) async {
      await tester.pumpWidget(_listado(sesionOverridesRecepcionista()));
      await tester.pumpAndSettle();

      expect(find.text('Dra. Pérez'), findsOneWidget);
      expect(find.byKey(const Key('editar-1')), findsNothing);
      expect(find.byKey(const Key('baja-1')), findsNothing);
      expect(find.byKey(const Key('nuevo-veterinario-fab')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('veterinarios-search-field')),
        'inexistente',
      );
      await tester.pumpAndSettle();
      expect(find.text('No hay resultados para la búsqueda'), findsOneWidget);
    });
  });

  group('VeterinarioFormPage', () {
    testWidgets('valida email y crea con los campos del formulario', (tester) async {
      final repository = _FakeVeterinariosRepository([]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _usuariosOverride,
            veterinariosRepositoryProvider.overrideWithValue(repository),
            createVeterinarioUseCaseProvider.overrideWithValue(
              CreateVeterinarioUseCase(repository),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const VeterinarioFormPage(),
          ),
        ),
      );

      await tester.enterText(find.byKey(const Key('veterinario-nombre')), 'Dra. López');
      await tester.enterText(
        find.byKey(const Key('veterinario-matricula')),
        'MP-777',
      );
      await tester.enterText(
        find.byKey(const Key('veterinario-email')),
        'no-valido',
      );
      await tester.tap(find.byKey(const Key('veterinario-guardar')));
      await tester.pumpAndSettle();
      expect(find.text('El email no es válido'), findsOneWidget);
      expect(repository.veterinarios, isEmpty);

      await tester.enterText(
        find.byKey(const Key('veterinario-email')),
        'dra@vet.com',
      );
      await tester.tap(find.byKey(const Key('veterinario-usuario-id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dr. Usuario (usuario@vet.com)').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('veterinario-guardar')));
      await tester.pumpAndSettle();

      final capturado = {
        'matricula': repository.veterinarios.single.matricula,
        'email': repository.veterinarios.single.email,
        'usuarioId': repository.veterinarios.single.usuarioId,
      };
      expect(capturado, {
        'matricula': 'MP-777',
        'email': 'dra@vet.com',
        'usuarioId': 'u-1',
      });
    });

    testWidgets('carga un veterinario existente en modo edición', (tester) async {
      final repository = _FakeVeterinariosRepository([_vet('1', 'Dra. Pérez')]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _usuariosOverride,
            veterinariosRepositoryProvider.overrideWithValue(repository),
            updateVeterinarioUseCaseProvider.overrideWithValue(
              UpdateVeterinarioUseCase(repository),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const VeterinarioFormPage(veterinarioId: '1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('veterinario-nombre')),
          matching: find.text('Dra. Pérez'),
        ),
        findsOneWidget,
      );
    });
  });
}
