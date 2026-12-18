import '../entities/arqueo_caja.dart';
import '../entities/estado_sesion_caja.dart';
import '../exceptions/caja_exceptions.dart';
import '../repositories/i_movimientos_caja_repository.dart';
import '../repositories/i_sesiones_caja_repository.dart';

class CerrarSesionCajaUseCase {
  const CerrarSesionCajaUseCase(this._sesiones, this._movimientos);

  final ISesionesCajaRepository _sesiones;
  final IMovimientosCajaRepository _movimientos;

  Future<ArqueoCaja> call({
    required String sesionId,
    required double saldoContado,
    String? usuarioCierreId,
    String? observaciones,
  }) async {
    if (saldoContado < 0) {
      throw const CajaValidationException(
        'El saldo contado no puede ser negativo',
        field: 'saldoContado',
      );
    }

    final sesion = await _sesiones.getById(sesionId);
    if (sesion == null) {
      throw const CajaValidationException(
        'La sesión de caja no existe',
        field: 'sesionId',
      );
    }
    if (sesion.cerrada) {
      throw const SesionCajaCerradaException();
    }

    final movimientos = await _movimientos.getBySesion(sesionId);
    final arqueo = ArqueoCaja.calcular(
      sesion: sesion,
      movimientos: movimientos,
      saldoContado: saldoContado,
    );

    final cierreNormalizado = usuarioCierreId?.trim();
    final sesionCerrada = sesion.copyWith(
      estado: EstadoSesionCaja.cerrada,
      usuarioCierreId: (cierreNormalizado == null || cierreNormalizado.isEmpty)
          ? sesion.usuarioAperturaId
          : cierreNormalizado,
      saldoFinalSistema: arqueo.saldoEsperado,
      saldoFinalDeclarado: saldoContado,
      diferencia: arqueo.diferencia,
      observaciones: _observacionesCombinadas(sesion.observaciones, observaciones),
      fechaCierre: DateTime.now(),
    );

    await _sesiones.cerrar(sesionCerrada);
    return arqueo;
  }

  String? _observacionesCombinadas(String? actuales, String? nuevas) {
    final cierre = nuevas?.trim();
    if (cierre == null || cierre.isEmpty) return actuales;
    if (actuales == null || actuales.trim().isEmpty) return cierre;
    return '$actuales | Cierre: $cierre';
  }
}
