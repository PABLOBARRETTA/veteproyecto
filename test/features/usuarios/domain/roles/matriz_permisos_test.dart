import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/roles/matriz_permisos.dart';

/// Matriz esperada de REQ-091 en el orden:
/// [Administrador, Veterinario, Recepcionista].
const Map<Permiso, List<bool>> _esperado = {
  Permiso.clientesVer: [true, true, true],
  Permiso.clientesCrear: [true, true, true],
  Permiso.clientesEditar: [true, true, true],
  Permiso.clientesDarDeBaja: [true, false, false],
  Permiso.mascotasVer: [true, true, true],
  Permiso.mascotasCrear: [true, true, true],
  Permiso.mascotasEditar: [true, true, false],
  Permiso.mascotasDarDeBaja: [true, true, false],
  Permiso.mascotasReactivar: [true, true, false],
  Permiso.historiaClinicaVer: [true, true, false],
  Permiso.historiaClinicaCrear: [true, true, false],
  Permiso.historiaClinicaEditar: [true, true, false],
  Permiso.historiaClinicaExportar: [true, true, false],
  Permiso.turnosVer: [true, true, true],
  Permiso.turnosCrear: [true, true, true],
  Permiso.turnosReprogramar: [true, true, true],
  Permiso.turnosCancelar: [true, true, true],
  Permiso.turnosCambiarEstado: [true, true, true],
  Permiso.turnosGestionarListaEspera: [true, true, true],
  Permiso.recordatoriosVer: [true, true, true],
  Permiso.recordatoriosEnviar: [true, true, true],
  Permiso.recordatoriosConfigurar: [true, false, false],
  Permiso.usuariosVer: [true, false, false],
  Permiso.usuariosCrear: [true, false, false],
  Permiso.usuariosEditar: [true, false, false],
  Permiso.usuariosResetPassword: [true, false, false],
  Permiso.usuariosDarDeBaja: [true, false, false],
};

const List<RolUsuario> _roles = [
  RolUsuario.administrador,
  RolUsuario.veterinario,
  RolUsuario.recepcionista,
];

void main() {
  group('MatrizPermisos - REQ-091', () {
    test('el catálogo tiene exactamente 27 permisos y la tabla los cubre', () {
      expect(Permiso.values, hasLength(27));
      expect(_esperado.keys.toSet(), Permiso.values.toSet());
    });

    for (var index = 0; index < _roles.length; index++) {
      final rol = _roles[index];

      test('${rol.name}: matriz exhaustiva 27x1 contra REQ-091', () {
        for (final permiso in Permiso.values) {
          expect(
            MatrizPermisos.puede(rol, permiso),
            _esperado[permiso]![index],
            reason: '${rol.name} / ${permiso.name}',
          );
        }
      });
    }

    test('el Administrador tiene todos los permisos del catálogo', () {
      expect(
        MatrizPermisos.de(RolUsuario.administrador),
        equals(Permiso.values.toSet()),
      );
    });

    test('Veterinario no gestiona usuarios ni configura recordatorios', () {
      final permisos = MatrizPermisos.de(RolUsuario.veterinario);

      for (final permiso in Permiso.values) {
        final esDeUsuarios = permiso.name.startsWith('usuarios');
        if (esDeUsuarios || permiso == Permiso.recordatoriosConfigurar) {
          expect(permisos, isNot(contains(permiso)));
        }
      }
    });

    test('Recepcionista no accede a historia clínica ni gestiona usuarios', () {
      final permisos = MatrizPermisos.de(RolUsuario.recepcionista);

      expect(permisos, isNot(contains(Permiso.historiaClinicaVer)));
      expect(permisos, isNot(contains(Permiso.usuariosVer)));
      expect(permisos, isNot(contains(Permiso.mascotasEditar)));
      expect(permisos, contains(Permiso.mascotasCrear));
    });

    test('de() devuelve un conjunto inmutable', () {
      final permisos = MatrizPermisos.de(RolUsuario.recepcionista);

      expect(
        () => permisos.add(Permiso.usuariosVer),
        throwsUnsupportedError,
      );
    });

    test('puede() coincide con de() para cada rol y permiso', () {
      for (final rol in RolUsuario.values) {
        final permisos = MatrizPermisos.de(rol);

        for (final permiso in Permiso.values) {
          expect(
            MatrizPermisos.puede(rol, permiso),
            permisos.contains(permiso),
            reason: '${rol.name} / ${permiso.name}',
          );
        }
      }
    });
  });
}
