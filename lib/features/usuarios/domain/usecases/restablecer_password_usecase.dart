import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';

/// Fija la nueva contraseña durante el flujo de recuperación.
///
/// Debe ejecutarse con la sesión de recuperación activa (el usuario abrió el
/// enlace del email). Valida la política de contraseña antes de llamar a Supabase.
class RestablecerPasswordUseCase {
  static const int passwordMinLength = 8;
  static final RegExp _mayusculaPattern = RegExp(r'[A-ZÁÉÍÓÚÑ]');
  static final RegExp _numeroPattern = RegExp(r'[0-9]');
  static final RegExp _especialPattern = RegExp(r'[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9\s]');

  final IAuthRepository _repository;

  const RestablecerPasswordUseCase(this._repository);

  static bool tieneMinLength(String password) =>
      password.length >= passwordMinLength;

  static bool tieneMayuscula(String password) =>
      _mayusculaPattern.hasMatch(password);

  static bool tieneNumero(String password) => _numeroPattern.hasMatch(password);

  static bool tieneEspecial(String password) =>
      _especialPattern.hasMatch(password);

  static bool esPasswordSegura(String password) {
    return tieneMinLength(password) &&
        tieneMayuscula(password) &&
        tieneNumero(password) &&
        tieneEspecial(password);
  }

  Future<void> call({required String password}) async {
    if (!esPasswordSegura(password)) {
      throw const UsuarioValidationException(
        'La contraseña debe tener al menos 8 caracteres, una mayúscula, un número y un carácter especial',
        field: 'password',
      );
    }
    await _repository.restablecerPassword(password);
  }
}
