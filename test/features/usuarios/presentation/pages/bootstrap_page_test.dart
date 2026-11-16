import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/bootstrap_page.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/bootstrap',
    routes: [
      GoRoute(
        path: '/bootstrap',
        builder: (context, state) => const BootstrapPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const Scaffold(body: Text('login')),
      ),
      GoRoute(
        path: '/mascotas',
        builder: (context, state) =>
            const Scaffold(body: Text('mascotas')),
      ),
    ],
  );
}

Future<void> _pumpBootstrap(
  WidgetTester tester, {
  required SesionNotifier notifier,
}) async {
  tester.view.physicalSize = const Size(1000, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = _buildRouter();
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sesionProvider.overrideWith((ref) => notifier),
      ],
      child: MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Crear administrador'));
  await tester.tap(find.text('Crear administrador'));
  await tester.pumpAndSettle();
}

void main() {
  group('BootstrapPage - REQ-063', () {
    testWidgets('crea el primer Administrador y navega a /mascotas',
        (tester) async {
      final admin = buildUsuario(rol: RolUsuario.administrador);
      final fake = FakeBootstrapAdminUseCase(usuario: admin);
      await _pumpBootstrap(
        tester,
        notifier: buildSesionNotifier(
          bootstrapAdmin: fake,
          hayUsuarios: false,
        ),
      );

      expect(find.text('Crear el primer Administrador'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'Ana Admin');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'admin@vet.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), testPassword);

      await _submit(tester);

      expect(find.text('mascotas'), findsOneWidget);
      expect(fake.callCount, 1);
      expect(fake.lastNombre, 'Ana Admin');
      expect(fake.lastEmail, 'admin@vet.com');
    });

    testWidgets('contraseña corta se valida y no llama al caso de uso',
        (tester) async {
      final fake = FakeBootstrapAdminUseCase(usuario: buildUsuario());
      await _pumpBootstrap(
        tester,
        notifier: buildSesionNotifier(
          bootstrapAdmin: fake,
          hayUsuarios: false,
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'Ana');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'ana@vet.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '12345');

      await _submit(tester);

      expect(
        find.text('La contraseña debe tener al menos 8 caracteres'),
        findsOneWidget,
      );
      expect(fake.callCount, 0);
    });

    testWidgets('con usuarios existentes no muestra el formulario',
        (tester) async {
      await _pumpBootstrap(
        tester,
        notifier: buildSesionNotifier(hayUsuarios: true),
      );

      expect(
        find.text('La configuración inicial ya fue completada'),
        findsOneWidget,
      );
      expect(find.text('Crear administrador'), findsNothing);
    });

    testWidgets('bootstrap ya reclamado permite ir a /login', (tester) async {
      await _pumpBootstrap(
        tester,
        notifier: buildSesionNotifier(hayUsuarios: true),
      );

      await tester.tap(find.text('Ir al inicio de sesión'));
      await tester.pumpAndSettle();

      expect(find.text('login'), findsOneWidget);
    });
  });
}
