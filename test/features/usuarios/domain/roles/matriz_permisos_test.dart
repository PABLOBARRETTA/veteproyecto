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
  Permiso.mascotasEditar: [true, true, true],
  Permiso.mascotasDarDeBaja: [true, true, false],
  Permiso.mascotasReactivar: [true, true, false],
  Permiso.historiaClinicaVer: [true, true, true],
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
  Permiso.reportesVer: [true, true, false],
  Permiso.usuariosVer: [true, false, false],
  Permiso.usuariosCrear: [true, false, false],
  Permiso.usuariosEditar: [true, false, false],
  Permiso.usuariosResetPassword: [true, false, false],
  Permiso.usuariosDarDeBaja: [true, false, false],
  Permiso.veterinariosVer: [true, true, true],
  Permiso.veterinariosCrear: [true, false, false],
  Permiso.veterinariosEditar: [true, false, false],
  Permiso.veterinariosDarDeBaja: [true, false, false],
  Permiso.inventarioVer: [true, true, true],
  Permiso.inventarioCrear: [true, false, false],
  Permiso.inventarioEditar: [true, false, false],
  Permiso.inventarioDarDeBaja: [true, false, false],
  Permiso.inventarioVerCostos: [true, false, false],
  Permiso.ventasCrear: [true, true, true],
  Permiso.configuracionGestionar: [true, false, false],
};

const List<RolUsuario> _roles = [
  RolUsuario.administrador,
  RolUsuario.veterinario,
  RolUsuario.recepcionista,
];

void main() {
  group('MatrizPermisos - REQ-091', () {
    test('el catálogo tiene exactamente 39 permisos y la tabla los cubre', () {
      expect(Permiso.values, hasLength(39));
      expect(_esperado.keys.toSet(), Permiso.values.toSet());
    });

    for (var index = 0; index < _roles.length; index++) {
      final rol = _roles[index];

      test('${rol.name}: matriz exhaustiva 39x1 contra REQ-091', () {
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

    test(
        'Recepcionista accede a historia cl�nica solo en lectura y no gestiona usuarios',
        () {
      final permisos = MatrizPermisos.de(RolUsuario.recepcionista);

      expect(permisos, contains(Permiso.historiaClinicaVer));
      expect(permisos, isNot(contains(Permiso.historiaClinicaCrear)));
      expect(permisos, isNot(contains(Permiso.historiaClinicaEditar)));
      expect(permisos, isNot(contains(Permiso.historiaClinicaExportar)));
      expect(permisos, isNot(contains(Permiso.reportesVer)));
      expect(permisos, isNot(contains(Permiso.usuariosVer)));
      expect(permisos, contains(Permiso.mascotasEditar));
      expect(permisos, contains(Permiso.mascotasCrear));
    });

    test('sólo el Administrador ve costos y gestiona el inventario', () {
      for (final rol in [RolUsuario.veterinario, RolUsuario.recepcionista]) {
        expect(
          MatrizPermisos.puede(rol, Permiso.inventarioVerCostos),
          isFalse,
          reason: rol.name,
        );
        for (final permiso in [
          Permiso.inventarioCrear,
          Permiso.inventarioEditar,
          Permiso.inventarioDarDeBaja,
        ]) {
          expect(
            MatrizPermisos.puede(rol, permiso),
            isFalse,
            reason: '${rol.name} / ${permiso.name}',
          );
        }
      }
      expect(
        MatrizPermisos.puede(
            RolUsuario.administrador, Permiso.inventarioVerCostos),
        isTrue,
      );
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
