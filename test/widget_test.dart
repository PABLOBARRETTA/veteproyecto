// Smoke test de arranque de la app (REQ: la app debe montar sin crashear).
//
// El viejo test de plantilla de Flutter ("Counter increments smoke test")
// quedó obsoleto: MyApp no tiene contador, es la app de la veterinaria con
// routing/autenticación propios. Se reemplaza por un smoke test real que
// verifica que MyApp monta su MaterialApp.router sin excepciones, usando un
// router mínimo (desacoplado de Hive/usuarios/mascotas) para no depender de
// la configuración completa de la app.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/router/app_router.dart';
import 'package:veteproyecto/main.dart';

void main() {
  testWidgets('MyApp monta sin errores', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('smoke-test-ok')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appRouterProvider.overrideWithValue(router)],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('smoke-test-ok'), findsOneWidget);
  });
}
