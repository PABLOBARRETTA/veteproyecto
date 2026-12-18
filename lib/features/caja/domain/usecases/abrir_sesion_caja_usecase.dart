import '../entities/sesion_caja.dart';
import '../exceptions/caja_exceptions.dart';
import '../repositories/i_sesiones_caja_repository.dart';

class AbrirSesionCajaUseCase {
  const AbrirSesionCajaUseCase(this._sesiones);

  final ISesionesCajaRepository _sesiones;

  Future<SesionCaja> call({
    required String usuarioId,
    required double saldoInicial,
    String? observaciones,
  }) async {
    final usuarioNormalizado = usuarioId.trim();
    if (usuarioNormalizado.isEmpty) {
      throw const CajaValidationException(
        'El usuario que abre la caja es obligatorio',
        field: 'usuarioId',
      );
    }
    if (saldoInicial < 0) {
      throw const CajaValidationException(
        'El saldo inicial no puede ser negativo',
        field: 'saldoInicial',
      );
    }

    final activa = await _sesiones.getActiva();
    if (activa != null) {
      throw const SesionCajaYaAbiertaException();
    }

    return _sesiones.abrir(
      SesionCaja.abrir(
        usuarioAperturaId: usuarioNormalizado,
        saldoInicial: saldoInicial,
        observaciones: observaciones?.trim(),
      ),
    );
  }
}
