import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/router/app_router.dart';

void main() {
  group('resolverRedireccion - recuperación de contraseña', () {
    test('con recuperación pendiente fuerza /restablecer-password', () {
      expect(
        resolverRedireccion(
          location: '/mascotas',
          hayUsuarios: true,
          usuario: null,
          recuperacionPassword: true,
        ),
        '/restablecer-password',
      );
    });

    test('en /restablecer-password con recuperación pendiente no redirige', () {
      expect(
        resolverRedireccion(
          location: '/restablecer-password',
          hayUsuarios: true,
          usuario: null,
          recuperacionPassword: true,
        ),
        isNull,
      );
    });

    test('rutas de recuperación son públicas sin sesión', () {
      expect(
        resolverRedireccion(
          location: '/recuperar-password',
          hayUsuarios: true,
          usuario: null,
        ),
        isNull,
      );
      expect(
        resolverRedireccion(
          location: '/restablecer-password',
          hayUsuarios: true,
          usuario: null,
        ),
        isNull,
      );
    });
  });
}
