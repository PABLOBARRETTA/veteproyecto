import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';

class IniciarSesionUseCase {
  final IAuthRepository _repository;

  const IniciarSesionUseCase(this._repository);

  Future<Usuario> call({
    required String email,
    required String password,
  }) {
    return _repository.iniciarSesion(
      email: email.trim(),
      password: password,
    );
  }
}
