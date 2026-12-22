import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

/// Permiso requerido por ruta (REQ-093).
///
/// Los patrones más específicos van primero para que `/.../editar` o
/// `/.../configuracion` no caigan en el `ver` genérico del módulo.
Permiso? permisoDeRuta(String location) {
  final uri = Uri.parse(location);
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty) return null;

  String s(int i) => i < segments.length ? segments[i] : '';

  // Público / especial
  if (s(0) == 'login' || s(0) == 'bootstrap' || s(0) == 'sin-permisos') {
    return null;
  }

  // Mascotas
  if (s(0) == 'mascotas') {
    if (s(1) == 'nueva') return Permiso.mascotasCrear;
    if (s(1).isNotEmpty && s(2) == 'editar') return Permiso.mascotasEditar;
    if (s(1).isNotEmpty) return Permiso.mascotasVer;
    return Permiso.mascotasVer;
  }

  // Clientes (propietarios)
  if (s(0) == 'propietarios') {
    if (s(1) == 'nuevo') return Permiso.clientesCrear;
    if (s(1).isNotEmpty && s(2) == 'editar') return Permiso.clientesEditar;
    if (s(1).isNotEmpty) return Permiso.clientesVer;
    return Permiso.clientesVer;
  }

  // Agenda / turnos
  if (s(0) == 'agenda') {
    if (s(1) == 'veterinarios') {
      if (s(2).isNotEmpty && s(3) == 'editar') {
        return Permiso.veterinariosEditar;
      }
      return Permiso.veterinariosVer;
    }
    return Permiso.turnosVer;
  }

  // Recordatorios
  if (s(0) == 'recordatorios') {
    if (s(1) == 'configuracion') return Permiso.recordatoriosConfigurar;
    return Permiso.recordatoriosVer;
  }

  // Reportes
  if (s(0) == 'reportes') {
    return Permiso.reportesVer;
  }

  // Consultas
  if (s(0) == 'consultas') {
    if (s(1) == 'nueva') return Permiso.historiaClinicaCrear;
    return Permiso.historiaClinicaVer;
  }

  // Inventario
  if (s(0) == 'inventario') {
    if (s(1) == 'nuevo') return Permiso.inventarioCrear;
    if (s(1).isNotEmpty && s(2) == 'editar') {
      return Permiso.inventarioEditar;
    }
    if (s(1).isNotEmpty && s(2) == 'baja') {
      return Permiso.inventarioDarDeBaja;
    }
    return Permiso.inventarioVer;
  }

  // Ventas
  if (s(0) == 'ventas') {
    return Permiso.ventasCrear;
  }

  // Cobros
  if (s(0) == 'cobros') {
    return Permiso.cobrosVer;
  }

  // Caja
  if (s(0) == 'caja') {
    return Permiso.cajaVer;
  }

  // Pedidos a proveedores
  if (s(0) == 'pedidos-proveedores') {
    if (s(1) == 'nuevo') return Permiso.pedidosProveedorCrear;
    if (s(1).isNotEmpty && s(2) == 'editar') {
      return Permiso.pedidosProveedorEditar;
    }
    return Permiso.pedidosProveedorVer;
  }

  // Usuarios
  if (s(0) == 'usuarios') {
    if (s(1) == 'nuevo') return Permiso.usuariosCrear;
    if (s(1).isNotEmpty && s(2) == 'editar') return Permiso.usuariosEditar;
    if (s(1).isNotEmpty) return Permiso.usuariosVer;
    return Permiso.usuariosVer;
  }

  // Configuración de la clínica
  if (s(0) == 'configuracion') {
    return Permiso.configuracionGestionar;
  }

  return null;
}
