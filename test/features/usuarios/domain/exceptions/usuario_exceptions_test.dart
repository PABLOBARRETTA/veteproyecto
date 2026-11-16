import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';

void main() {
  group('UsuarioException', () {
    test('los mensajes por defecto coinciden con los escenarios de spec', () {
      expect(
        const CredencialesInvalidasException().message,
        'Credenciales inválidas',
      );
      expect(
        const UsuarioInactivoException().message,
        'Usuario inactivo. Contactá al administrador',
      );
      expect(
        const EmailDuplicadoException().message,
        'El email ya está registrado',
      );
      expect(
        const UltimoAdministradorException().message,
        'Debe existir al menos un administrador activo',
      );
      expect(
        const AutobajaException().message,
        'No puede darse de baja a sí mismo',
      );
    });

    test('UsuarioValidationException conserva mensaje y field', () {
      const exception = UsuarioValidationException(
        'La contraseña debe tener al menos 8 caracteres',
        field: 'password',
      );

      expect(exception.message, contains('al menos 8 caracteres'));
      expect(exception.field, 'password');
      expect(exception.toString(), contains('UsuarioValidationException'));
    });

    test('las excepciones son de tipo UsuarioException', () {
      expect(const AutobajaException(), isA<UsuarioException>());
      expect(const CredencialesInvalidasException(), isA<UsuarioException>());
    });
  });
}
