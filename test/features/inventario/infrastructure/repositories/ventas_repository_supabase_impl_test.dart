import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';
import 'package:veteproyecto/features/inventario/domain/exceptions/inventario_exceptions.dart';
import 'package:veteproyecto/features/inventario/infrastructure/repositories/ventas_repository_supabase_impl.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;
  late VentasRepositorySupabaseImpl repository;

  Venta venta() => Venta(
        usuarioId: 'u-1',
        fechaVenta: DateTime(2026, 1, 1),
        propietarioId: 'p-1',
        observaciones: 'Control',
        items: const [VentaItem(medicamentoId: 'm-1', cantidad: 3)],
      );

  setUp(() {
    backend = FakePostgrestBackend('ventas');
    repository = VentasRepositorySupabaseImpl(supabase: backend.client);
  });

  test('registra la venta con la RPC atómica y parámetros snake_case',
      () async {
    backend.rpcHandler = (funcion, params) async {
      expect(funcion, 'registrar_venta_atomica');
      expect(params['p_usuario_id'], 'u-1');
      expect(params['p_propietario_id'], 'p-1');
      expect(params['p_observaciones'], 'Control');
      expect(params['p_items'], [
        {'medicamento_id': 'm-1', 'cantidad': 3},
      ]);
      return 'v-1';
    };

    expect(await repository.registrar(venta()), 'v-1');
  });

  test('envía propietario_id null para ventas sin cliente', () async {
    backend.rpcHandler = (_, params) async {
      expect(params['p_propietario_id'], isNull);
      return 'v-2';
    };

    expect(
      await repository.registrar(
        Venta(
          usuarioId: 'u-1',
          fechaVenta: DateTime(2026, 1, 1),
          items: const [],
        ),
      ),
      'v-2',
    );
  });

  test('traduce error de stock insuficiente', () async {
    backend.rpcHandler = (_, __) async =>
        throw PostgrestException(message: 'Stock insuficiente para Ibuprofeno');

    await expectLater(
      repository.registrar(venta()),
      throwsA(isA<StockInsuficienteException>()),
    );
  });

  test('traduce error de medicamento no disponible', () async {
    backend.rpcHandler = (_, __) async =>
        throw PostgrestException(message: 'El medicamento X no está disponible');

    await expectLater(
      repository.registrar(venta()),
      throwsA(isA<MedicamentoNoDisponibleException>()),
    );
  });

  test('traduce otros errores de persistencia', () async {
    backend.rpcHandler = (_, __) async =>
        throw PostgrestException(message: 'Fallo inesperado');

    await expectLater(
      repository.registrar(venta()),
      throwsA(isA<InventarioPersistenceException>()),
    );
  });
}
