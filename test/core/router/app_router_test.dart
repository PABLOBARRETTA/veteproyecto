import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/router/app_router.dart';

void main() {
  group('appRouter — ruta de edición de propietario (REQ-002)', () {
    test('resuelve /propietarios/:id/editar con el id como path parameter', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/propietarios/abc-123/editar'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/propietarios/:id/editar');
      expect(match.pathParameters['id'], 'abc-123');
    });

    test('mantiene la ruta de detalle /propietarios/:id', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/propietarios/abc-123'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/propietarios/:id');
      expect(match.pathParameters['id'], 'abc-123');
    });
  });

  group('appRouter — agenda (REQ-001)', () {
    test('resuelve /agenda sin error', () {
      final match = appRouter.configuration.findMatch(Uri.parse('/agenda'));

      expect(match.error, isNull);
      expect(match.fullPath, '/agenda');
    });
  });

  group('appRouter — detalle de turno (REQ-002)', () {
    test('resuelve /agenda/:id con el id como path parameter', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/agenda/abc-123'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/agenda/:id');
      expect(match.pathParameters['id'], 'abc-123');
    });
  });
}
