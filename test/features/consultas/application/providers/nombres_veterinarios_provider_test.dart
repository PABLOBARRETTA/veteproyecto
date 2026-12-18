import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

Usuario _usuario(String id, String nombre) {
  return Usuario(
    id: id,
    nombre: nombre,
    email: '$id@veteproyecto.test',
    rol: RolUsuario.veterinario,
    fechaAlta: DateTime(2026, 1, 1),
  );
}

void main() {
  group('nombresVeterinariosProvider', () {
    test('devuelve mapa vacío mientras los usuarios cargan', () {
      final completer = Completer<List<Usuario>>();
      final container = ProviderContainer(
        overrides: [
          usuariosListProvider(null).overrideWith((ref) => completer.future),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(nombresVeterinariosProvider), isEmpty);
    });

    test('construye el índice id → nombre de los usuarios cargados', () async {
      final container = ProviderContainer(
        overrides: [
          usuariosListProvider(null).overrideWith(
            (ref) async => [
              _usuario('u1', 'Dra. Ana'),
              _usuario('u2', 'Dr. Bruno'),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(usuariosListProvider(null), (_, __) {});
      addTearDown(sub.close);
      await container.read(usuariosListProvider(null).future);

      expect(
        container.read(nombresVeterinariosProvider),
        {'u1': 'Dra. Ana', 'u2': 'Dr. Bruno'},
      );
    });

    test('recorta espacios y descarta nombres vacíos', () async {
      final container = ProviderContainer(
        overrides: [
          usuariosListProvider(null).overrideWith(
            (ref) async => [
              _usuario('u1', '  Dra. Ana  '),
              _usuario('u2', '   '),
              _usuario('u3', ''),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(usuariosListProvider(null), (_, __) {});
      addTearDown(sub.close);
      await container.read(usuariosListProvider(null).future);

      expect(container.read(nombresVeterinariosProvider), {'u1': 'Dra. Ana'});
    });
  });
}
