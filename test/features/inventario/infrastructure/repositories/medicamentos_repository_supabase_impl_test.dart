import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/infrastructure/repositories/medicamentos_repository_supabase_impl.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;
  late MedicamentosRepositorySupabaseImpl repository;

  setUp(() {
    backend = FakePostgrestBackend('medicamentos');
    repository = MedicamentosRepositorySupabaseImpl(supabase: backend.client);
  });

  test('persiste y lee columnas snake_case', () async {
    final medicamento = Medicamento(
      id: 'm-1',
      nombre: 'Ibuprofeno',
      codigoBarras: '7790001',
      precio: 12.5,
      stock: 4,
      stockMinimo: 2,
      fechaVencimiento: DateTime(2027, 5, 1),
      fechaAlta: DateTime(2026, 1, 1),
    );

    await repository.create(medicamento);

    expect(backend.rows.single['codigo_barras'], '7790001');
    expect(backend.rows.single['stock_minimo'], 2);
    expect(backend.rows.single['fecha_vencimiento'], '2027-05-01');

    final guardado = await repository.getById('m-1');
    expect(guardado, isNotNull);
    expect(guardado!.precio, 12.5);
    expect(guardado.stock, 4);
    expect(guardado.fechaVencimiento, DateTime(2027, 5, 1));
  });

  test('busca por código de barras', () async {
    await repository.create(
      Medicamento(
        id: 'm-1',
        nombre: 'Paracetamol',
        codigoBarras: '7790002',
        fechaAlta: DateTime(2026, 1, 1),
      ),
    );

    expect(
      (await repository.getByCodigoBarras(' 7790002 '))?.id,
      'm-1',
    );
    expect(await repository.getByCodigoBarras('otro'), isNull);
  });

  test('baja lógica y reactivación mantienen coherencia', () async {
    await repository.create(
      Medicamento(
        id: 'm-1',
        nombre: 'Aspirina',
        fechaAlta: DateTime(2026, 1, 1),
      ),
    );

    expect(await repository.darDeBaja('m-1'), isTrue);
    final baja = (await repository.getById('m-1'))!;
    expect(baja.activo, isFalse);
    expect(baja.fechaBaja, isNotNull);
    expect(await repository.getAllActivos(), isEmpty);
    expect((await repository.getAll()).single.activo, isFalse);

    expect(await repository.reactivar('m-1'), isTrue);
    final activa = (await repository.getById('m-1'))!;
    expect(activa.activo, isTrue);
    expect(activa.fechaBaja, isNull);

    expect(await repository.darDeBaja('no-existe'), isFalse);
    expect(await repository.reactivar('no-existe'), isFalse);
  });

  test('actualizarPrecios persiste solo la columna precio', () async {
    await repository.create(
      Medicamento(
        id: 'm-1',
        nombre: 'Penicilina',
        costoNeto: 100,
        porcentajeGanancia: 20,
        precio: 100,
        fechaAlta: DateTime(2026, 1, 1),
      ),
    );
    await repository.create(
      Medicamento(
        id: 'm-2',
        nombre: 'Amoxicilina',
        costoNeto: 50,
        porcentajeGanancia: 20,
        precio: 50,
        fechaAlta: DateTime(2026, 1, 1),
      ),
    );

    await repository.actualizarPrecios({'m-1': 110.5, 'm-2': 55.25});

    expect((await repository.getById('m-1'))!.precio, 110.5);
    expect((await repository.getById('m-2'))!.precio, 55.25);
    expect(
      backend.rows.firstWhere((r) => r['id'] == 'm-1')['porcentaje_ganancia'],
      20,
    );
  });
}
