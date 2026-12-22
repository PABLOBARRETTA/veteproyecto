import '../exceptions/inventario_exceptions.dart';
import '../repositories/i_medicamentos_repository.dart';
import '../services/ajuste_masivo_precios.dart';

class AjustarPreciosPorLaboratorioUseCase {
  const AjustarPreciosPorLaboratorioUseCase(this._repository);

  final IMedicamentosRepository _repository;

  Future<List<AjustePrecioPreview>> call({
    required String laboratorio,
    required AjustePrecio ajuste,
  }) async {
    final laboratorioNormalizado = laboratorio.trim();
    if (laboratorioNormalizado.isEmpty) {
      throw const InventarioValidationException(
        'El laboratorio es obligatorio',
        field: 'laboratorio',
      );
    }
    if (ajuste.valor == 0) {
      throw const InventarioValidationException(
        'El valor del ajuste debe ser distinto de cero',
        field: 'ajuste',
      );
    }
    if (ajuste.tipo == TipoAjustePrecio.porcentaje && ajuste.valor <= -100) {
      throw const InventarioValidationException(
        'El descuento porcentual no puede ser igual o mayor al 100%',
        field: 'ajuste',
      );
    }

    final medicamentos = await _repository.getAll();
    final preview = AjusteMasivoPrecios.calcularPreview(
      medicamentos,
      laboratorio: laboratorioNormalizado,
      ajuste: ajuste,
    );
    if (preview.isEmpty) {
      throw const InventarioValidationException(
        'No hay medicamentos activos para el laboratorio seleccionado',
        field: 'laboratorio',
      );
    }

    await _repository.actualizarPrecios({
      for (final item in preview) item.medicamento.id: item.precioNuevo,
    });
    return preview;
  }
}
