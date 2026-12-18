import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';

/// Solicita el email de recuperación de contraseña (REQ de recuperación).
///
/// Valida el formato del email antes de delegar en Supabase, que es quien envía
/// el enlace. No revela si la cuenta existe: el resultado siempre es "enviado".
class SolicitarRecuperacionPasswordUseCase {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final IAuthRepository _repository;

  const SolicitarRecuperacionPasswordUseCase(this._repository);

  Future<void> call({required String email}) async {
    final emailNormalizado = email.trim().toLowerCase();
    if (emailNormalizado.isEmpty) {
      throw const UsuarioValidationException('El email es obligatorio', field: 'email');
    }
    if (!_emailPattern.hasMatch(emailNormalizado)) {
      throw const UsuarioValidationException('El email no es válido', field: 'email');
    }
    await _repository.solicitarRecuperacionPassword(email: emailNormalizado);
  }
}
