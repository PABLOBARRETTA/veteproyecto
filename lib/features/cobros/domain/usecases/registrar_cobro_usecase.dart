import 'package:veteproyecto/features/caja/domain/entities/movimiento_caja.dart';
import 'package:veteproyecto/features/caja/domain/exceptions/caja_exceptions.dart';
import 'package:veteproyecto/features/caja/domain/repositories/i_movimientos_caja_repository.dart';
import 'package:veteproyecto/features/caja/domain/repositories/i_sesiones_caja_repository.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

import '../entities/estado_orden_cobro.dart';
import '../entities/orden_cobro_item.dart';
import '../entities/orden_de_cobro.dart';
import '../exceptions/cobro_exceptions.dart';
import '../repositories/i_ordenes_cobro_repository.dart';

/// Registra una orden de cobro y, al confirmar el pago, genera el ingreso
/// correspondiente en la sesión de caja abierta.
class RegistrarCobroUseCase {
  const RegistrarCobroUseCase(
    this._ordenes,
    this._movimientos,
    this._sesiones,
  );

  final IOrdenesCobroRepository _ordenes;
  final IMovimientosCajaRepository _movimientos;
  final ISesionesCajaRepository _sesiones;

  Future<OrdenDeCobro> call({
    required String usuarioId,
    required String propietarioId,
    required List<OrdenCobroItem> items,
    MedioPago medioPago = MedioPago.efectivo,
    String? turnoId,
    String? consultaId,
    String? mascotaId,
    String? observaciones,
    String? concepto,
  }) async {
    final usuarioNormalizado = usuarioId.trim();
    if (usuarioNormalizado.isEmpty) {
      throw const CobroValidationException(
        'El usuario que registra el cobro es obligatorio',
        field: 'usuarioId',
      );
    }

    final propietarioNormalizado = propietarioId.trim();
    if (propietarioNormalizado.isEmpty) {
      throw const CobroValidationException(
        'El propietario del cobro es obligatorio',
        field: 'propietarioId',
      );
    }

    if (items.isEmpty) {
      throw const CobroValidationException(
        'La orden debe tener al menos un concepto',
        field: 'items',
      );
    }

    final ordenPendiente = OrdenDeCobro(
      turnoId: turnoId,
      consultaId: consultaId,
      propietarioId: propietarioNormalizado,
      mascotaId: mascotaId,
      estado: EstadoOrdenCobro.pendiente,
      items: items,
      observaciones: _textoONulo(observaciones),
      usuarioId: usuarioNormalizado,
    );

    if (ordenPendiente.total <= 0) {
      throw const CobroValidationException(
        'El total del cobro debe ser mayor a cero',
        field: 'total',
      );
    }

    final sesion = await _sesiones.getActiva();
    if (sesion == null || sesion.id == null) {
      throw const SesionCajaNoAbiertaException();
    }

    final creada = await _ordenes.crear(ordenPendiente);

    try {
      await _movimientos.registrar(
        MovimientoCaja(
          sesionCajaId: sesion.id!,
          usuarioId: usuarioNormalizado,
          tipo: TipoMovimientoCaja.ingreso,
          medioPago: medioPago,
          monto: creada.total,
          concepto: _textoONulo(concepto) ??
              (consultaId != null
                  ? 'Cobro de consulta'
                  : turnoId != null
                      ? 'Cobro de turno'
                      : 'Cobro general'),
          ordenCobroId: creada.id,
          fecha: DateTime.now(),
        ),
      );

      final pagada = creada.copyWith(
        estado: EstadoOrdenCobro.pagada,
        medioPago: medioPago,
        fechaPago: DateTime.now(),
      );
      return await _ordenes.actualizar(pagada);
    } catch (_) {
      final ordenId = creada.id;
      if (ordenId != null) {
        try {
          await _ordenes.actualizar(
            creada.copyWith(estado: EstadoOrdenCobro.anulada),
          );
        } catch (_) {
          // La compensación es best-effort: se prioriza reportar el error
          // original al usuario.
        }
      }
      rethrow;
    }
  }

  String? _textoONulo(String? valor) {
    final normalizado = valor?.trim();
    return normalizado == null || normalizado.isEmpty ? null : normalizado;
  }
}
