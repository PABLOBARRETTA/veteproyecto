import '../entities/movimiento_caja.dart';

abstract interface class IMovimientosCajaRepository {
  Future<MovimientoCaja> registrar(MovimientoCaja movimiento);

  Future<List<MovimientoCaja>> getBySesion(String sesionCajaId);
}
