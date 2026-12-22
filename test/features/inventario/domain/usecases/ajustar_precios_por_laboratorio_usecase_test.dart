import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/domain/exceptions/inventario_exceptions.dart';
import 'package:veteproyecto/features/inventario/domain/repositories/i_medicamentos_repository.dart';
import 'package:veteproyecto/features/inventario/domain/services/ajuste_masivo_precios.dart';
import 'package:veteproyecto/features/inventario/domain/usecases/ajustar_precios_por_laboratorio_usecase.dart';

class _FakeMedicamentosRepository implements IMedicamentosRepository {
  _FakeMedicamentosRepository(this.medicamentos);

  final List<Medicamento> medicamentos;
  Map<String, double>? preciosActualizados;

  @override
  Future<List<Medicamento>> getAll() async => List.of(medicamentos);

  @override
  Future<List<Medicamento>> getAllActivos() async =>
      medicamentos.where((m) => m.activo).toList();

  @override
  Future<Medicamento?> getById(String id) async => medicamentos
      .where((m) => m.id == id)
      .cast<Medicamento?>()
      .firstOrNull;

  @override
  Future<Medicamento?> getByCodigoBarras(String codigoBarras) async => null;

  @override
  Future<Medicamento> create(Medicamento medicamento) async => medicamento;

  @override
  Future<Medicamento> update(Medicamento medicamento) async => medicamento;

  @override
  Future<bool> darDeBaja(String id) async => true;

  @override
  Future<bool> reactivar(String id) async => true;

  @override
  Future<void> actualizarPrecios(Map<String, double> precios) async {
    preciosActualizados = Map.of(precios);
  }
}

Medicamento _medicamento({
  required String id,
  required String nombre,
  required String laboratorio,
  required double precio,
  bool activo = true,
}) =>
    Medicamento(
      id: id,
      nombre: nombre,
      laboratorio: laboratorio,
      precio: precio,
      activo: activo,
      fechaAlta: DateTime(2026, 1, 1),
    );

void main() {
  late _FakeMedicamentosRepository repository;
  late AjustarPreciosPorLaboratorioUseCase useCase;

  setUp(() {
    repository = _FakeMedicamentosRepository([
      _medicamento(
        id: 'm-1',
        nombre: 'Amoxicilina',
        laboratorio: 'Lab Vet',
        precio: 100,
      ),
      _medicamento(
        id: 'm-2',
        nombre: 'Penicilina',
        laboratorio: 'lab vet',
        precio: 50,
      ),
      _medicamento(
        id: 'm-3',
        nombre: 'Otro',
        laboratorio: 'Lab Humano',
        precio: 200,
      ),
      _medicamento(
        id: 'm-4',
        nombre: 'Inactivo',
        laboratorio: 'Lab Vet',
        precio: 300,
        activo: false,
      ),
    ]);
    useCase = AjustarPreciosPorLaboratorioUseCase(repository);
  });

  test('aplica aumento porcentual solo a activos del laboratorio', () async {
    final preview = await useCase.call(
      laboratorio: '  Lab Vet  ',
      ajuste: AjustePrecio.porcentaje(10),
    );

    expect(preview, hasLength(2));
    expect(preview.map((item) => item.medicamento.id), ['m-1', 'm-2']);
    expect(preview.map((item) => item.precioNuevo), [110.0, 55.0]);
    expect(repository.preciosActualizados, {'m-1': 110.0, 'm-2': 55.0});
  });

  test('aplica descuento por monto fijo sin precios negativos', () async {
    final preview = await useCase.call(
      laboratorio: 'Lab Vet',
      ajuste: AjustePrecio.montoFijo(-60),
    );

    expect(repository.preciosActualizados, {'m-1': 40.0, 'm-2': 0.0});
    expect(preview.last.precioNuevo, 0.0);
  });

  test('rechaza laboratorio vacío', () async {
    await expectLater(
      useCase.call(
        laboratorio: '   ',
        ajuste: AjustePrecio.porcentaje(10),
      ),
      throwsA(
        isA<InventarioValidationException>()
            .having((e) => e.field, 'field', 'laboratorio'),
      ),
    );
    expect(repository.preciosActualizados, isNull);
  });

  test('rechaza ajuste nulo', () async {
    await expectLater(
      useCase.call(
        laboratorio: 'Lab Vet',
        ajuste: AjustePrecio.porcentaje(0),
      ),
      throwsA(
        isA<InventarioValidationException>()
            .having((e) => e.field, 'field', 'ajuste'),
      ),
    );
    expect(repository.preciosActualizados, isNull);
  });

  test('rechaza descuento porcentual del 100% o mayor', () async {
    await expectLater(
      useCase.call(
        laboratorio: 'Lab Vet',
        ajuste: AjustePrecio.porcentaje(-100),
      ),
      throwsA(
        isA<InventarioValidationException>()
            .having((e) => e.field, 'field', 'ajuste'),
      ),
    );
    expect(repository.preciosActualizados, isNull);
  });

  test('rechaza laboratorio sin medicamentos activos', () async {
    await expectLater(
      useCase.call(
        laboratorio: 'Inexistente',
        ajuste: AjustePrecio.porcentaje(10),
      ),
      throwsA(
        isA<InventarioValidationException>()
            .having((e) => e.field, 'field', 'laboratorio'),
      ),
    );
    expect(repository.preciosActualizados, isNull);
  });
}
