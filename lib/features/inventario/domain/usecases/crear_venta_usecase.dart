import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';
import 'package:veteproyecto/features/inventario/domain/exceptions/inventario_exceptions.dart';
import 'package:veteproyecto/features/inventario/domain/repositories/i_ventas_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';

class CrearVentaUseCase {
  const CrearVentaUseCase(
    this._ventasRepository,
    this._usuariosRepository,
  );

  final IVentasRepository _ventasRepository;
  final IUsuariosRepository _usuariosRepository;

  Future<String> call({
    required String usuarioId,
    required List<VentaItem> items,
    String? propietarioId,
    MedioPago medioPago = MedioPago.efectivo,
    String? observaciones,
  }) async {
    final usuarioIdNormalizado = usuarioId.trim();
    if (usuarioIdNormalizado.isEmpty) {
      throw const InventarioValidationException(
        'El usuario que registra la venta es obligatorio',
        field: 'usuarioId',
      );
    }
    if (items.isEmpty) {
      throw const InventarioValidationException(
        'La venta debe incluir al menos un medicamento',
        field: 'items',
      );
    }
    for (final item in items) {
      if (item.medicamentoId.trim().isEmpty) {
        throw const InventarioValidationException(
          'El medicamento es obligatorio',
          field: 'items',
        );
      }
      if (item.cantidad <= 0) {
        throw const InventarioValidationException(
          'La cantidad debe ser mayor a cero',
          field: 'items',
        );
      }
    }

    final usuario = await _usuariosRepository.getById(usuarioIdNormalizado);
    if (usuario == null) {
      throw const UsuarioVentaInvalidoException(
        'El usuario que registra la venta no existe',
      );
    }
    if (!usuario.activo) {
      throw const UsuarioVentaInvalidoException(
        'El usuario que registra la venta está inactivo',
      );
    }

    final propietarioNormalizado = propietarioId?.trim();
    final venta = Venta.crear(
      propietarioId: (propietarioNormalizado == null ||
              propietarioNormalizado.isEmpty)
          ? null
          : propietarioNormalizado,
      usuarioId: usuario.id,
      items: items,
      medioPago: medioPago,
      observaciones: observaciones?.trim(),
    );

    return _ventasRepository.registrar(venta);
  }
}
