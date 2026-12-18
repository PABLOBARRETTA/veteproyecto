import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

import '../entities/movimiento_caja.dart';
import '../exceptions/caja_exceptions.dart';
import '../repositories/i_movimientos_caja_repository.dart';
import '../repositories/i_sesiones_caja_repository.dart';

class RegistrarMovimientoCajaUseCase {
  const RegistrarMovimientoCajaUseCase(this._movimientos, this._sesiones);

  final IMovimientosCajaRepository _movimientos;
  final ISesionesCajaRepository _sesiones;

  Future<MovimientoCaja> call({
    required String usuarioId,
    required TipoMovimientoCaja tipo,
    required double monto,
    MedioPago medioPago = MedioPago.efectivo,
    String? concepto,
    String? ventaId,
  }) async {
    final usuarioNormalizado = usuarioId.trim();
    if (usuarioNormalizado.isEmpty) {
      throw const CajaValidationException(
        'El usuario que registra el movimiento es obligatorio',
        field: 'usuarioId',
      );
    }
    if (monto <= 0) {
      throw const CajaValidationException(
        'El monto del movimiento debe ser mayor a cero',
        field: 'monto',
      );
    }

    final sesion = await _sesiones.getActiva();
    if (sesion == null || sesion.id == null) {
      throw const SesionCajaNoAbiertaException();
    }

    return _movimientos.registrar(
      MovimientoCaja(
        sesionCajaId: sesion.id!,
        usuarioId: usuarioNormalizado,
        tipo: tipo,
        medioPago: medioPago,
        monto: monto,
        concepto: concepto?.trim(),
        ventaId: ventaId,
        fecha: DateTime.now(),
      ),
    );
  }
}
