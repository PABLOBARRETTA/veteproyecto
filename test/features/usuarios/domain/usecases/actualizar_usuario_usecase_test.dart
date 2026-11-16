import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/actualizar_usuario_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  late FakeUsuariosRepository repository;
  late ActualizarUsuarioUseCase useCase;

  setUp(() {
    repository = FakeUsuariosRepository(
      usuarios: [
        buildUsuario(id: 'admin-1', email: 'admin@vet.com'),
        buildUsuario(id: 'vet-1', email: 'vet@vet.com', rol: RolUsuario.veterinario),
      ],
    );
    useCase = ActualizarUsuarioUseCase(repository, testHasher);
  });

  group('ActualizarUsuarioUseCase - REQ-081/082/083', () {
    test('actualiza datos y normaliza email ǧnico', () async {
      final actualizado = await useCase(
        id: 'vet-1',
        nombre: '  Bruno  ',
        email: '  BRUNO@VET.COM ',
        rol: RolUsuario.recepcionista,
      );

      expect(actualizado.nombre, 'Bruno');
      expect(actualizado.email, 'bruno@vet.com');
      expect(actualizado.rol, RolUsuario.recepcionista);
    });

    test('rechaza email duplicado de otro usuario', () async {
      await expectLater(
        useCase(id: 'vet-1', email: 'admin@vet.com'),
        throwsA(isA<EmailDuplicadoException>()),
      );
    });

    test('permite mantener el mismo email del usuario', () async {
      final actualizado = await useCase(id: 'vet-1', email: 'VET@VET.COM');
      expect(actualizado.email, 'vet@vet.com');
    });

    test('resetea contrase��a con nueva salt/hash', () async {
      final antes = await repository.getById('vet-1');
      final actualizado = await useCase(
        id: 'vet-1',
        nuevaPassword: 'NuevaClave123',
      );

      expect(actualizado.salt, isNot(antes!.salt));
      expect(actualizado.passwordHash, isNot(antes.passwordHash));
      expect(
        testHasher.verificar(
            'NuevaClave123', actualizado.salt, actualizado.passwordHash),
        isTrue,
      );
    });

    test('rechaza contrase��a corta en reset', () async {
      await expectLater(
        useCase(id: 'vet-1', nuevaPassword: '12345'),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'La contrase��a debe tener al menos 8 caracteres',
          ),
        ),
      );
    });

    test('no permite degradar o desactivar al ǧltimo administrador activo',
        () async {
      await expectLater(
        useCase(id: 'admin-1', rol: RolUsuario.veterinario),
        throwsA(isA<UltimoAdministradorException>()),
      );
      await expectLater(
        useCase(id: 'admin-1', activo: false),
        throwsA(isA<UltimoAdministradorException>()),
      );
    });
  });
}
