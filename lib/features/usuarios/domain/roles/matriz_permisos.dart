import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

/// Matriz estática de permisos por rol (REQ-091).
///
/// Es la única fuente de verdad: navegación, rutas y UI consultan esta clase
/// en lugar de comparar roles directamente.
abstract final class MatrizPermisos {
  static final Map<RolUsuario, Set<Permiso>> _matriz = {
    RolUsuario.administrador: Permiso.values.toSet(),
    RolUsuario.veterinario: {
      Permiso.clientesVer,
      Permiso.clientesCrear,
      Permiso.clientesEditar,
      Permiso.mascotasVer,
      Permiso.mascotasCrear,
      Permiso.mascotasEditar,
      Permiso.mascotasDarDeBaja,
      Permiso.mascotasReactivar,
      Permiso.historiaClinicaVer,
      Permiso.historiaClinicaCrear,
      Permiso.historiaClinicaEditar,
      Permiso.historiaClinicaExportar,
      Permiso.turnosVer,
      Permiso.turnosCrear,
      Permiso.turnosReprogramar,
      Permiso.turnosCancelar,
      Permiso.turnosCambiarEstado,
      Permiso.turnosGestionarListaEspera,
      Permiso.recordatoriosVer,
      Permiso.recordatoriosEnviar,
      Permiso.reportesVer,
      Permiso.veterinariosVer,
      Permiso.inventarioVer,
      Permiso.ventasCrear,
    },
    RolUsuario.recepcionista: {
      Permiso.clientesVer,
      Permiso.clientesCrear,
      Permiso.clientesEditar,
      Permiso.mascotasVer,
      Permiso.mascotasCrear,
      Permiso.mascotasEditar,
      Permiso.historiaClinicaVer,
      Permiso.turnosVer,
      Permiso.turnosCrear,
      Permiso.turnosReprogramar,
      Permiso.turnosCancelar,
      Permiso.turnosCambiarEstado,
      Permiso.turnosGestionarListaEspera,
      Permiso.recordatoriosVer,
      Permiso.recordatoriosEnviar,
      Permiso.veterinariosVer,
      Permiso.inventarioVer,
      Permiso.ventasCrear,
    },
  };

  /// Permisos habilitados para [rol], como conjunto inmutable.
  static Set<Permiso> de(RolUsuario rol) =>
      Set.unmodifiable(_matriz[rol] ?? const <Permiso>{});

  /// Indica si [rol] tiene habilitado [permiso].
  static bool puede(RolUsuario rol, Permiso permiso) =>
      de(rol).contains(permiso);
}
