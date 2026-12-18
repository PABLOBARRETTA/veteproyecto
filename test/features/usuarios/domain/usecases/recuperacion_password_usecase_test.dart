import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/restablecer_password_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/solicitar_recuperacion_password_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  group('SolicitarRecuperacionPasswordUseCase', () {
    test('normaliza el email y lo envía al repositorio', () async {
      final repository = FakeAuthRepository();
      final useCase = SolicitarRecuperacionPasswordUseCase(repository);

      await useCase(email: '  ANA@VET.COM  ');

      expect(repository.recuperacionCount, 1);
      expect(repository.lastRecuperacionEmail, 'ana@vet.com');
    });

    test('email vacío lanza UsuarioValidationException', () async {
      final repository = FakeAuthRepository();
      final useCase = SolicitarRecuperacionPasswordUseCase(repository);

      await expectLater(
        useCase(email: '   '),
        throwsA(isA<UsuarioValidationException>()),
      );
      expect(repository.recuperacionCount, 0);
    });

    test('email inválido lanza UsuarioValidationException', () async {
      final repository = FakeAuthRepository();
      final useCase = SolicitarRecuperacionPasswordUseCase(repository);

      await expectLater(
        useCase(email: 'no-es-email'),
        throwsA(isA<UsuarioValidationException>()),
      );
      expect(repository.recuperacionCount, 0);
    });
  });

  group('RestablecerPasswordUseCase', () {
    test('contraseña válida se delega al repositorio', () async {
      final repository = FakeAuthRepository();
      final useCase = RestablecerPasswordUseCase(repository);

      await useCase(password: 'NuevaClave123!');

      expect(repository.lastNuevaPassword, 'NuevaClave123!');
    });

    test('contraseña corta lanza UsuarioValidationException sin tocar el repo',
        () async {
      final repository = FakeAuthRepository();
      final useCase = RestablecerPasswordUseCase(repository);

      await expectLater(
        useCase(password: 'corta'),
        throwsA(isA<UsuarioValidationException>()),
      );
      expect(repository.lastNuevaPassword, isNull);
    });

    test('contraseña sin mayúscula/número/especial falla', () async {
      final repository = FakeAuthRepository();
      final useCase = RestablecerPasswordUseCase(repository);

      await expectLater(
        useCase(password: 'solominusculas'),
        throwsA(isA<UsuarioValidationException>()),
      );
      await expectLater(
        useCase(password: 'SinNumero!'),
        throwsA(isA<UsuarioValidationException>()),
      );
      await expectLater(
        useCase(password: 'SinEspecial1'),
        throwsA(isA<UsuarioValidationException>()),
      );
      expect(repository.lastNuevaPassword, isNull);
    });
  });
}
