import '../entities/sesion_caja.dart';

abstract interface class ISesionesCajaRepository {
  /// Devuelve la sesión abierta actual (o `null` si no hay ninguna).
  Future<SesionCaja?> getActiva();

  Future<SesionCaja?> getById(String id);

  Future<List<SesionCaja>> getHistorial({int limite = 30});

  /// Abre una nueva sesión y devuelve la fila persistida.
  Future<SesionCaja> abrir(SesionCaja sesion);

  /// Persiste el cierre/arqueo de una sesión ya abierta.
  Future<SesionCaja> cerrar(SesionCaja sesion);
}
