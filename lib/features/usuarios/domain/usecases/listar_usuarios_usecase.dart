import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';

class ListarUsuariosUseCase {
  final IUsuariosRepository _repository;

  const ListarUsuariosUseCase(this._repository);

  Future<List<Usuario>> call({String? query}) async {
    final usuarios = await _repository.getAll();
    if (query == null || query.trim().isEmpty) return usuarios;

    final termino = query.trim().toLowerCase();
    return usuarios.where((usuario) {
      final nombre = usuario.nombre.toLowerCase();
      final email = usuario.email.toLowerCase();
      return nombre.contains(termino) || email.contains(termino);
    }).toList();
  }
}
