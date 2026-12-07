import '../entities/venta.dart';

abstract interface class IVentasRepository {
  Future<String> registrar(Venta venta);
}
