import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/services/password_hasher.dart';

void main() {
  const hasher = PasswordHasher(iteraciones: 50);

  group('PasswordHasher - REQ-061', () {
    test('generarSalt produce 16 bytes aleatorios codificados en base64Url',
        () {
      final salt = hasher.generarSalt();

      expect(base64Url.decode(salt), hasLength(16));
    });

    test('generarSalt produce salts distintos entre llamadas', () {
      final saltA = hasher.generarSalt();
      final saltB = hasher.generarSalt();

      expect(saltA, isNot(equals(saltB)));
    });

    test('hashear es determinista para el mismo password y salt', () {
      final salt = hasher.generarSalt();

      expect(
        hasher.hashear('Secreta123', salt),
        equals(hasher.hashear('Secreta123', salt)),
      );
    });

    test('el mismo password con salts distintos produce hashes distintos', () {
      final saltA = hasher.generarSalt();
      final saltB = hasher.generarSalt();

      expect(
        hasher.hashear('Secreta123', saltA),
        isNot(equals(hasher.hashear('Secreta123', saltB))),
      );
    });

    test('passwords distintos con el mismo salt producen hashes distintos', () {
      final salt = hasher.generarSalt();

      expect(
        hasher.hashear('Secreta123', salt),
        isNot(equals(hasher.hashear('Secreta124', salt))),
      );
    });

    test('verificar acepta la contraseña correcta', () {
      const password = 'Secreta123';
      final salt = hasher.generarSalt();
      final hash = hasher.hashear(password, salt);

      expect(hasher.verificar(password, salt, hash), isTrue);
    });

    test('verificar rechaza una contraseña incorrecta', () {
      const password = 'Secreta123';
      final salt = hasher.generarSalt();
      final hash = hasher.hashear(password, salt);

      expect(hasher.verificar('OtraClave123', salt, hash), isFalse);
    });

    test('verificar rechaza un salt o hash manipulados', () {
      const password = 'Secreta123';
      final salt = hasher.generarSalt();
      final hash = hasher.hashear(password, salt);
      final otroSalt = hasher.generarSalt();

      expect(hasher.verificar(password, otroSalt, hash), isFalse);
      expect(hasher.verificar(password, salt, 'hash-invalido'), isFalse);
    });

    test('el hash nunca contiene la contraseña en claro', () {
      const password = 'Secreta123';
      final salt = hasher.generarSalt();
      final hash = hasher.hashear(password, salt);

      expect(hash, isNot(equals(password)));
      expect(hash, isNot(contains(password)));
      expect(salt, isNot(contains(password)));
    });

    test('la cantidad de iteraciones influye en el hash', () {
      final salt = hasher.generarSalt();
      const pocasIteraciones = PasswordHasher(iteraciones: 1);

      expect(
        pocasIteraciones.hashear('Secreta123', salt),
        isNot(equals(hasher.hashear('Secreta123', salt))),
      );
    });

    test('el hasher por defecto usa 20.000 iteraciones y verifica', () {
      const porDefecto = PasswordHasher();
      final salt = porDefecto.generarSalt();
      final hash = porDefecto.hashear('Secreta123', salt);

      expect(porDefecto.iteraciones, 20000);
      expect(porDefecto.verificar('Secreta123', salt, hash), isTrue);
    });
  });
}
