import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/roles/matriz_permisos.dart';

/// Matriz esperada en el orden: [Administrador, Veterinario, Recepcionista].
const Map<Permiso, List<bool>> _esperado = {
  Permiso.clientesVer: [true, true, true],
  Permiso.clientesCrear: [true, true, true],
  Permiso.clientesEditar: [true, true, true],
  Permiso.clientesDarDeBaja: [true, false, true],
  Permiso.mascotasVer: [true, true, true],
  Permiso.mascotasCrear: [true, true, true],
  Permiso.mascotasEditar: [true, true, true],
  Permiso.mascotasDarDeBaja: [true, true, true],
  Permiso.mascotasReactivar: [true, true, true],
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
  Permiso.inventarioCrear: [true, false, true],
  Permiso.inventarioEditar: [true, false, true],
  Permiso.inventarioDarDeBaja: [true, false, true],
  Permiso.inventarioVerCostos: [true, false, true],
  Permiso.inventarioAjusteMasivo: [true, false, true],
  Permiso.ventasCrear: [true, false, true],
  Permiso.ventasExportar: [true, false, true],
  Permiso.cobrosVer: [true, false, true],
  Permiso.cobrosCrear: [true, false, true],
  Permiso.cobrosExportar: [true, false, true],
  Permiso.cajaVer: [true, false, true],
  Permiso.cajaGestionar: [true, false, true],
  Permiso.cajaExportar: [true, false, true],
  Permiso.pedidosProveedorVer: [true, false, true],
  Permiso.pedidosProveedorCrear: [true, false, true],
  Permiso.pedidosProveedorEditar: [true, false, true],
  Permiso.configuracionGestionar: [true, false, false],
};

const List<RolUsuario> _roles = [
  RolUsuario.administrador,
  RolUsuario.veterinario,
  RolUsuario.recepcionista,
];

void main() {
  group('MatrizPermisos', () {
    test('el catálogo tiene exactamente 50 permisos y la tabla los cubre', () {
      expect(Permiso.values, hasLength(50));
      expect(_esperado.keys.toSet(), Permiso.values.toSet());
    });

    for (var index = 0; index < _roles.length; index++) {
      final rol = _roles[index];

      test('${rol.name}: matriz exhaustiva 50x1', () {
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

    test('Recepcionista accede a historia clínica solo en lectura', () {
      final permisos = MatrizPermisos.de(RolUsuario.recepcionista);

      expect(permisos, contains(Permiso.historiaClinicaVer));
      expect(permisos, isNot(contains(Permiso.historiaClinicaCrear)));
      expect(permisos, isNot(contains(Permiso.historiaClinicaEditar)));
      expect(permisos, isNot(contains(Permiso.historiaClinicaExportar)));
    });

    test('Recepcionista tiene acceso operativo completo y no gestiona usuarios',
        () {
      final permisos = MatrizPermisos.de(RolUsuario.recepcionista);

      expect(permisos, isNot(contains(Permiso.reportesVer)));
      expect(permisos, isNot(contains(Permiso.usuariosVer)));
      expect(permisos, isNot(contains(Permiso.configuracionGestionar)));
      for (final permiso in Permiso.values) {
        final areaOperativa = permiso.name.startsWith('clientes') ||
            permiso.name.startsWith('mascotas') ||
            permiso.name.startsWith('turnos') ||
            permiso.name.startsWith('inventario') ||
            permiso.name.startsWith('ventas') ||
            permiso.name.startsWith('cobros') ||
            permiso.name.startsWith('caja') ||
            permiso.name.startsWith('pedidosProveedor');
        if (areaOperativa) {
          expect(
            permisos,
            contains(permiso),
            reason: 'Recepcionista / ${permiso.name}',
          );
        }
      }
    });

    test(
        'Veterinario no gestiona inventario ni áreas administrativas; '
        'Recepcionista sí gestiona inventario', () {
      for (final permiso in [
        Permiso.inventarioCrear,
        Permiso.inventarioEditar,
        Permiso.inventarioDarDeBaja,
        Permiso.inventarioVerCostos,
        Permiso.inventarioAjusteMasivo,
      ]) {
        expect(
          MatrizPermisos.puede(RolUsuario.veterinario, permiso),
          isFalse,
          reason: 'veterinario / ${permiso.name}',
        );
        expect(
          MatrizPermisos.puede(RolUsuario.recepcionista, permiso),
          isTrue,
          reason: 'recepcionista / ${permiso.name}',
        );
      }
      expect(
        MatrizPermisos.puede(
            RolUsuario.administrador, Permiso.inventarioVerCostos),
        isTrue,
      );
    });

    test('Veterinario no factura ni carga ventas', () {
      final vet = MatrizPermisos.de(RolUsuario.veterinario);

      for (final permiso in [
        Permiso.ventasCrear,
        Permiso.ventasExportar,
        Permiso.cobrosVer,
        Permiso.cajaVer,
        Permiso.pedidosProveedorVer,
      ]) {
        expect(vet, isNot(contains(permiso)), reason: permiso.name);
      }
      expect(vet, contains(Permiso.historiaClinicaCrear));
      expect(vet, contains(Permiso.historiaClinicaEditar));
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
