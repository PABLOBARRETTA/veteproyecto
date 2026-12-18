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
    useCase = ActualizarUsuarioUseCase(repository);
  });

  group('ActualizarUsuarioUseCase - REQ-081/082/083', () {
    test('actualiza datos y normaliza email único', () async {
      final actualizado = await useCase(
        id: 'vet-1',
        nombre: '  Bruno  ',
        email: '  BRUNO@VET.COM ',
        rol: RolUsuario.recepcionista,
      );

      expect(actualizado.nombre, 'Bruno');
      expect(actualizado.email, 'bruno@vet.com');
      expect(actualizado.rol, RolUsuario.recepcionista);
      expect(repository.updateCount, 1);
      expect(repository.aprovisionarCount, 0);
    });

    test('aprovisiona perfil veterinario al actualizar un usuario Veterinario',
        () async {
      final actualizado = await useCase(id: 'vet-1', nombre: 'Dra. Bruno');

      expect(actualizado.rol, RolUsuario.veterinario);
      expect(repository.aprovisionarCount, 1);
      expect(repository.lastAprovisionarUsuarioId, 'vet-1');
      expect(repository.lastAprovisionarNombre, 'Dra. Bruno');
      expect(repository.lastAprovisionarEmail, 'vet@vet.com');
      expect(repository.lastAprovisionarActivo, isTrue);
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

    test('rechaza contraseña corta en reset', () async {
      await expectLater(
        useCase(id: 'vet-1', nuevaPassword: '12345'),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'La contraseña debe tener al menos 8 caracteres',
          ),
        ),
      );
    });

    test('no permite degradar o desactivar al último administrador activo', () async {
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
