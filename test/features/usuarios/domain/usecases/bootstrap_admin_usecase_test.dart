import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/datasources/auth_supabase_datasource.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

class FakeAuthDataSource extends AuthSupabaseDataSource {
  FakeAuthDataSource() : super(supabase: _dummyClient());

  static SupabaseClient _dummyClient() =>
      SupabaseClient('https://fake.supabase.co', 'fake-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false));

  String? lastEmail;
  String? lastPassword;
  int calls = 0;
  String idToReturn = 'auth-admin-1';
  Object? error;

  @override
  Future<String> registrarBootstrap({required String email, required String password}) async {
    calls++;
    lastEmail = email;
    lastPassword = password;
    if (error != null) throw error!;
    return idToReturn;
  }

  @override
  SupabaseClient get client => _FakeInsertClient();
}

class _FakeInsertClient extends Fake implements SupabaseClient {
  @override
  SupabaseQueryBuilder from(String table) => _FakeQueryBuilder();
}

class _FakeQueryBuilder extends Fake implements SupabaseQueryBuilder {
  @override
  PostgrestFilterBuilder<dynamic> insert(Object values, {bool defaultToNull = true}) {
    return _FakeFilterBuilder();
  }
}

class _FakeFilterBuilder extends Fake implements PostgrestFilterBuilder<dynamic> {
  @override
  Future<U> then<U>(FutureOr<U> Function(dynamic value) onValue, {Function? onError}) async {
    return onValue(<Map<String, dynamic>>[]);
  }
}

void main() {
  group('BootstrapAdminUseCase - REQ-063', () {
    test('con la base vacía crea un Administrador activo', () async {
      final repository = FakeUsuariosRepository();
      final auth = FakeAuthDataSource();
      final useCase = BootstrapAdminUseCase(repository, auth);

      final admin = await useCase(
        nombre: 'Ana Admin',
        email: '  ADMIN@VET.COM ',
        password: testPassword,
      );

      expect(admin.rol, RolUsuario.administrador);
      expect(admin.activo, isTrue);
      expect(admin.nombre, 'Ana Admin');
      expect(admin.email, 'admin@vet.com');
      expect(admin.id, 'auth-admin-1');
      expect(auth.calls, 1);
      expect(auth.lastEmail, 'admin@vet.com');
    });

    test('rechaza el bootstrap si ya existe al menos un usuario', () async {
      final repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'existente@vet.com')],
      );
      final useCase = BootstrapAdminUseCase(repository, FakeAuthDataSource());

      await expectLater(
        useCase(nombre: 'Otro', email: 'otro@vet.com', password: testPassword),
        throwsA(isA<UsuarioValidationException>().having(
          (e) => e.message,
          'message',
          'La configuración inicial ya fue completada',
        )),
      );
    });

    test('exige contraseña de al menos 8 caracteres', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, FakeAuthDataSource());

      await expectLater(
        useCase(nombre: 'Ana', email: 'ana@vet.com', password: '12345'),
        throwsA(isA<UsuarioValidationException>().having(
          (e) => e.message,
          'message',
          'La contraseña debe tener al menos 8 caracteres',
        )),
      );
    });

    test('exige nombre obligatorio', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, FakeAuthDataSource());

      await expectLater(
        useCase(nombre: '   ', email: 'ana@vet.com', password: testPassword),
        throwsA(isA<UsuarioValidationException>().having(
          (e) => e.message,
          'message',
          'El nombre es obligatorio',
        )),
      );
    });

    test('exige email obligatorio y con formato válido', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, FakeAuthDataSource());

      await expectLater(
        useCase(nombre: 'Ana', email: '  ', password: testPassword),
        throwsA(isA<UsuarioValidationException>()),
      );
      await expectLater(
        useCase(nombre: 'Ana', email: 'sin-arroba', password: testPassword),
        throwsA(isA<UsuarioValidationException>().having(
          (e) => e.message,
          'message',
          'El email no es válido',
        )),
      );
    });
  });
}

