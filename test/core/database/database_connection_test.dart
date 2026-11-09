import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/database/isar_database.dart';

void main() {
  group('IsarDatabase', () {
    test('databaseName should be veteproyecto_db', () {
      expect(databaseName, 'veteproyecto_db');
    });

    test('isDevelopment should be a boolean', () {
      expect(isDevelopment, isA<bool>());
    });
  });
}