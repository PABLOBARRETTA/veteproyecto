import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/login_page.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/mascotas',
        builder: (context, state) =>
            const Scaffold(body: Text('mascotas')),
      ),
    ],
  );
}

Future<void> _pumpLogin(
  WidgetTester tester, {
  required SesionNotifier notifier,
}) async {
  tester.view.physicalSize = const Size(1000, 1600);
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
  await tester.ensureVisible(find.text('Ingresar'));
  await tester.tap(find.text('Ingresar'));
  await tester.pumpAndSettle();
}

void main() {
  group('LoginPage - REQ-060', () {
    testWidgets('credenciales válidas abren sesión y navegan a /mascotas',
        (tester) async {
      final fake = FakeIniciarSesionUseCase(usuario: buildUsuario());
      await _pumpLogin(
        tester,
        notifier: buildSesionNotifier(iniciarSesion: fake),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        '  ANA@VET.COM ',
      );
      await tester.enterText(find.byType(TextFormField).at(1), testPassword);

      await _submit(tester);

      expect(find.text('mascotas'), findsOneWidget);
      expect(fake.callCount, 1);
      expect(fake.lastEmail, '  ANA@VET.COM ');
    });

    testWidgets('contraseña incorrecta muestra "Credenciales inválidas"',
        (tester) async {
      final fake = FakeIniciarSesionUseCase(
        error: const CredencialesInvalidasException(),
      );
      await _pumpLogin(
        tester,
        notifier: buildSesionNotifier(iniciarSesion: fake),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'ana@vet.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Incorrecta1');

      await _submit(tester);

      expect(find.text('Credenciales inválidas'), findsOneWidget);
      expect(find.text('mascotas'), findsNothing);
    });

    testWidgets('usuario inactivo muestra el mensaje de contacto',
        (tester) async {
      final fake = FakeIniciarSesionUseCase(
        error: const UsuarioInactivoException(),
      );
      await _pumpLogin(
        tester,
        notifier: buildSesionNotifier(iniciarSesion: fake),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'ana@vet.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), testPassword);

      await _submit(tester);

      expect(
        find.text('Usuario inactivo. Contactá al administrador'),
        findsOneWidget,
      );
      expect(find.text('mascotas'), findsNothing);
    });

    testWidgets('el botón de ojo muestra y oculta la contraseña',
        (tester) async {
      final fake = FakeIniciarSesionUseCase(usuario: buildUsuario());
      await _pumpLogin(
        tester,
        notifier: buildSesionNotifier(iniciarSesion: fake),
      );

      TextField campoPassword() =>
          tester.widget<TextField>(find.byType(TextField).at(1));

      expect(campoPassword().obscureText, isTrue);

      await tester.ensureVisible(find.byTooltip('Mostrar'));
      await tester.tap(find.byTooltip('Mostrar'));
      await tester.pump();
      expect(campoPassword().obscureText, isFalse);

      await tester.ensureVisible(find.byTooltip('Ocultar'));
      await tester.tap(find.byTooltip('Ocultar'));
      await tester.pump();
      expect(campoPassword().obscureText, isTrue);
    });

    testWidgets('campos vacíos se validan y no llaman al caso de uso',
        (tester) async {
      final fake = FakeIniciarSesionUseCase(usuario: buildUsuario());
      await _pumpLogin(
        tester,
        notifier: buildSesionNotifier(iniciarSesion: fake),
      );

      await _submit(tester);

      expect(find.text('El email es obligatorio'), findsOneWidget);
      expect(find.text('La contraseña es obligatoria'), findsOneWidget);
      expect(fake.callCount, 0);
    });
  });
}
