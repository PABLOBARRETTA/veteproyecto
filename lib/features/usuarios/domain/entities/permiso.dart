/// Permisos atómicos del sistema (REQ-091).
///
/// La matriz de `MatrizPermisos` es la única fuente de verdad que relaciona
/// cada rol con estos permisos.
enum Permiso {
  clientesVer,
  clientesCrear,
  clientesEditar,
  clientesDarDeBaja,
  mascotasVer,
  mascotasCrear,
  mascotasEditar,
  mascotasDarDeBaja,
  mascotasReactivar,
  historiaClinicaVer,
  historiaClinicaCrear,
  historiaClinicaEditar,
  historiaClinicaExportar,
  turnosVer,
  turnosCrear,
  turnosReprogramar,
  turnosCancelar,
  turnosCambiarEstado,
  turnosGestionarListaEspera,
  recordatoriosVer,
  recordatoriosEnviar,
  recordatoriosConfigurar,
  usuariosVer,
  usuariosCrear,
  usuariosEditar,
  usuariosResetPassword,
  usuariosDarDeBaja,
}
