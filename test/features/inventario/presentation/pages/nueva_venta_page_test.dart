import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/inventario/application/providers/inventario_provider.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';
import 'package:veteproyecto/features/inventario/domain/repositories/i_ventas_repository.dart';
import 'package:veteproyecto/features/inventario/domain/usecases/crear_venta_usecase.dart';
import 'package:veteproyecto/features/inventario/presentation/pages/nueva_venta_page.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

import '../../../../helpers/sesion_test_helpers.dart';
import '../../../../helpers/usuarios_test_helpers.dart';

class _FakeVentasRepository implements IVentasRepository {
  Venta? registrada;

  @override
  Future<String> registrar(Venta venta) async {
    registrada = venta;
    return 'v-99';
  }
}

Medicamento _medicamento(String id, String nombre, String codigo, double precio) =>
    Medicamento(
      id: id,
      nombre: nombre,
      codigoBarras: codigo,
      precio: precio,
      stock: 5,
      fechaAlta: DateTime(2026, 1, 1),
    );

Widget _pagina({
  required Usuario usuario,
  required List<Medicamento> medicamentos,
  required CrearVentaUseCase useCase,
  List<Propietario> propietarios = const [],
}) =>
    ProviderScope(
      overrides: [
        ...sesionOverrides(usuario: usuario),
        medicamentosActivosProvider.overrideWith((ref) async => medicamentos),
        crearVentaUseCaseProvider.overrideWithValue(useCase),
        propietariosListProvider.overrideWith((ref) async => propietarios),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const NuevaVentaPage(),
      ),
    );

void main() {
  group('NuevaVentaPage', () {
    testWidgets('busca por código, arma el carrito y registra con la RPC atómica',
        (tester) async {
      final usuario = buildUsuario(id: 'u-1', rol: RolUsuario.veterinario);
      final medicamentos = [
        _medicamento('m-1', 'Penicilina', '7790001', 12.5),
        _medicamento('m-2', 'Amoxicilina', '7790002', 20),
      ];
      final ventas = _FakeVentasRepository();
      final useCase = CrearVentaUseCase(
        ventas,
        FakeUsuariosRepository(usuarios: [usuario]),
      );

      await tester.pumpWidget(_pagina(
        usuario: usuario,
        medicamentos: medicamentos,
        useCase: useCase,
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('venta-buscar-field')),
        '7790002',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sugerencia-m-2')), findsOneWidget);
      expect(find.byKey(const Key('sugerencia-m-1')), findsNothing);

      await tester.tap(find.byKey(const Key('sugerencia-m-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('carrito-m-2')), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cantidad-mas-m-2')));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
      final total = tester.widget<Text>(find.byKey(const Key('venta-total')));
      expect(total.data, contains('40,00'));

      await tester.enterText(
        find.byKey(const Key('venta-propietario-id')),
        'p-1',
      );
      await tester.enterText(
        find.byKey(const Key('venta-observaciones')),
        '  Sin observaciones  ',
      );
      await tester.tap(find.byKey(const Key('venta-confirmar')));
      await tester.pumpAndSettle();

      expect(ventas.registrada, isNotNull);
      expect(ventas.registrada!.usuarioId, 'u-1');
      expect(ventas.registrada!.propietarioId, 'p-1');
      expect(ventas.registrada!.observaciones, 'Sin observaciones');
      expect(ventas.registrada!.items, [
        const VentaItem(medicamentoId: 'm-2', cantidad: 2),
      ]);
      expect(find.byKey(const Key('carrito-m-2')), findsNothing);
    });

    testWidgets('busca por nombre y limita la cantidad al stock disponible',
        (tester) async {
      final usuario = buildUsuario(id: 'u-1', rol: RolUsuario.recepcionista);
      final medicamento = Medicamento(
        id: 'm-1',
        nombre: 'Paracetamol',
        precio: 10,
        stock: 1,
        fechaAlta: DateTime(2026, 1, 1),
      );
      final ventas = _FakeVentasRepository();

      await tester.pumpWidget(_pagina(
        usuario: usuario,
        medicamentos: [medicamento],
        useCase: CrearVentaUseCase(
          ventas,
          FakeUsuariosRepository(usuarios: [usuario]),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('venta-buscar-field')),
        'paracet',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sugerencia-m-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('sugerencia-m-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cantidad-mas-m-1')));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(
        find.textContaining('No hay más stock disponible'),
        findsOneWidget,
      );
    });
  });
}
