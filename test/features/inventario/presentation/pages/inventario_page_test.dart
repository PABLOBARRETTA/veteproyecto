import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/features/inventario/application/providers/inventario_provider.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/domain/repositories/i_medicamentos_repository.dart';
import 'package:veteproyecto/features/inventario/presentation/pages/inventario_page.dart';
import 'package:veteproyecto/features/inventario/presentation/widgets/ajuste_masivo_precios_dialog.dart';
import 'package:veteproyecto/features/inventario/presentation/widgets/medicamento_detalle_sheet.dart';
import 'package:veteproyecto/features/inventario/presentation/widgets/medicamento_form_dialog.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

import '../../../../helpers/sesion_test_helpers.dart';

class _FakeMedicamentosRepository implements IMedicamentosRepository {
  _FakeMedicamentosRepository(this.medicamentos);

  final List<Medicamento> medicamentos;
  Medicamento? creado;
  Medicamento? actualizado;
  final List<String> bajas = [];
  final Map<String, double> preciosActualizados = {};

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
  Future<Medicamento?> getByCodigoBarras(String codigoBarras) async =>
      medicamentos
          .where((m) => m.codigoBarras == codigoBarras.trim())
          .cast<Medicamento?>()
          .firstOrNull;

  @override
  Future<Medicamento> create(Medicamento medicamento) async {
    creado = medicamento;
    medicamentos.add(medicamento);
    return medicamento;
  }

  @override
  Future<Medicamento> update(Medicamento medicamento) async {
    actualizado = medicamento;
    return medicamento;
  }

  @override
  Future<bool> darDeBaja(String id) async {
    bajas.add(id);
    return true;
  }

  @override
  Future<bool> reactivar(String id) async => true;

  @override
  Future<void> actualizarPrecios(Map<String, double> precios) async {
    preciosActualizados.addAll(precios);
    for (final entrada in precios.entries) {
      final index = medicamentos.indexWhere((m) => m.id == entrada.key);
      if (index != -1) {
        medicamentos[index] =
            medicamentos[index].copyWith(precio: entrada.value);
      }
    }
  }
}

Medicamento _medicamento({
  required String id,
  required String nombre,
  String? codigoBarras,
  String? laboratorio,
  double costoNeto = 0,
  double precio = 0,
  int stock = 10,
  int stockMinimo = 0,
  bool activo = true,
}) =>
    Medicamento(
      id: id,
      nombre: nombre,
      codigoBarras: codigoBarras,
      laboratorio: laboratorio,
      costoNeto: costoNeto,
      precio: precio,
      stock: stock,
      stockMinimo: stockMinimo,
      activo: activo,
      fechaAlta: DateTime(2026, 1, 1),
    );

Widget _pagina(
  List<Override> sesion,
  _FakeMedicamentosRepository repository, {
  List<Override> extras = const [],
}) =>
    ProviderScope(
      overrides: [
        ...sesion,
        ...extras,
        medicamentosRepositoryProvider.overrideWithValue(repository),
        medicamentosTodosProvider.overrideWith((ref) async => repository.medicamentos),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const InventarioPage(),
      ),
    );

void main() {
  group('InventarioPage', () {
    testWidgets('admin ve tabla, alerta de stock y acciones de gestión',
        (tester) async {
      final repository = _FakeMedicamentosRepository([
        _medicamento(
          id: 'm-1',
          nombre: 'Penicilina',
          codigoBarras: '7790001',
          costoNeto: 100,
          precio: 163.68,
          stock: 2,
          stockMinimo: 5,
        ),
      ]);

      await tester.pumpWidget(_pagina(sesionOverridesAdmin(), repository));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('inventario-tabla')), findsOneWidget);
      expect(find.byKey(const Key('alerta-stock-m-1')), findsOneWidget);
      expect(find.text('Costo'), findsOneWidget);
      expect(find.text('Margen'), findsOneWidget);
      expect(
        find.byKey(const Key('editar-medicamento-m-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('baja-medicamento-m-1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('nuevo-medicamento-fab')), findsOneWidget);
    });

    testWidgets('veterinario ve stock pero no costos ni alta o edición',
        (tester) async {
      final repository = _FakeMedicamentosRepository([
        _medicamento(
          id: 'm-1',
          nombre: 'Penicilina',
          stock: 2,
          stockMinimo: 5,
        ),
      ]);

      await tester.pumpWidget(
        _pagina(sesionOverridesVeterinario(), repository),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('inventario-tabla')), findsOneWidget);
      expect(find.byKey(const Key('alerta-stock-m-1')), findsOneWidget);
      expect(find.text('Costo'), findsNothing);
      expect(find.text('Margen'), findsNothing);
      expect(
        find.byKey(const Key('editar-medicamento-m-1')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('baja-medicamento-m-1')),
        findsNothing,
      );
      expect(find.byKey(const Key('nuevo-medicamento-fab')), findsNothing);
      expect(find.byKey(const Key('ajuste-masivo-button')), findsNothing);
    });

    testWidgets('filtra por nombre y calcula el preview IVA + IIBB en vivo',
        (tester) async {
      final repository = _FakeMedicamentosRepository([
        _medicamento(id: 'm-1', nombre: 'Penicilina'),
        _medicamento(id: 'm-2', nombre: 'Amoxicilina'),
      ]);

      await tester.pumpWidget(_pagina(sesionOverridesAdmin(), repository));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('inventario-search-field')),
        'amoxi',
      );
      await tester.pumpAndSettle();
      expect(find.text('Penicilina'), findsNothing);
      expect(find.text('Amoxicilina'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nuevo-medicamento-fab')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('medicamento-costo-neto')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('medicamento-nombre')),
        'Ibuprofeno',
      );
      await tester.enterText(
        find.byKey(const Key('medicamento-costo-neto')),
        '100',
      );
      await tester.enterText(find.byKey(const Key('medicamento-flete')), '10');
      await tester.enterText(
        find.byKey(const Key('medicamento-ganancia')),
        '20',
      );
      await tester.enterText(find.byKey(const Key('medicamento-iva')), '21');
      await tester.enterText(find.byKey(const Key('medicamento-iibb')), '3');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('costeo-preview')), findsOneWidget);
      expect(find.textContaining('163,68'), findsOneWidget);

      await tester.tap(find.byKey(const Key('medicamento-guardar')));
      await tester.pumpAndSettle();

      expect(repository.creado, isNotNull);
      expect(repository.creado!.nombre, 'Ibuprofeno');
      expect(repository.creado!.precio, 163.68);
      expect(repository.creado!.porcentajeIngresosBrutos, 3);
    });

    testWidgets('permisos atómicos habilitan sólo las acciones correspondientes',
        (tester) async {
      final repository = _FakeMedicamentosRepository([
        _medicamento(id: 'm-1', nombre: 'Penicilina'),
      ]);

      await tester.pumpWidget(
        _pagina(
          sesionOverridesVeterinario(),
          repository,
          extras: [
            permisosProvider.overrideWithValue({
              Permiso.inventarioVer,
              Permiso.inventarioEditar,
            }),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editar-medicamento-m-1')), findsOneWidget);
      expect(find.byKey(const Key('baja-medicamento-m-1')), findsNothing);
      expect(find.byKey(const Key('nuevo-medicamento-fab')), findsNothing);
    });

    testWidgets('al tocar un producto abre la ficha de detalle con su información completa',
        (tester) async {
      final repository = _FakeMedicamentosRepository([
        Medicamento(
          id: 'm-1',
          nombre: 'Penicilina',
          descripcion: 'Antibiótico inyectable',
          laboratorio: 'Lab Vet',
          presentacion: 'Frasco 50ml',
          codigoBarras: '7790001',
          costoNeto: 100,
          porcentajeFlete: 10,
          porcentajeGanancia: 20,
          alicuotaIva: 21,
          porcentajeIngresosBrutos: 3,
          precio: 163.68,
          stock: 2,
          stockMinimo: 5,
          fechaVencimiento: DateTime(2027, 5, 20),
          fechaAlta: DateTime(2026, 1, 1),
        ),
      ]);

      await tester.pumpWidget(_pagina(sesionOverridesAdmin(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('fila-m-1')));
      await tester.pumpAndSettle();

      expect(find.byType(MedicamentoDetalleSheet), findsOneWidget);
      expect(find.text('Penicilina'), findsWidgets);
      expect(find.text('Antibiótico inyectable'), findsOneWidget);
      expect(find.text('Lab Vet'), findsOneWidget);
      expect(find.text('Frasco 50ml'), findsOneWidget);
      expect(find.text('7790001'), findsWidgets);
      expect(find.text('20/05/2027'), findsWidgets);
      expect(find.text('Stock actual'), findsOneWidget);
      expect(find.text('Stock mínimo'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Precio de venta'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();

      expect(find.text('Precio de venta'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      expect(find.text('5'), findsWidgets);
      expect(find.textContaining('163,68'), findsWidgets);
      expect(find.text('10.0 %'), findsOneWidget);
      expect(find.text('20.0 %'), findsOneWidget);
      expect(find.text('21.0 %'), findsOneWidget);
      expect(find.text('3.0 %'), findsOneWidget);
      expect(find.textContaining('63.7'), findsWidgets);
    });

    testWidgets('admin da de baja un medicamento', (tester) async {
      tester.view.physicalSize = const Size(1800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = _FakeMedicamentosRepository([
        _medicamento(id: 'm-1', nombre: 'Penicilina'),
      ]);

      await tester.pumpWidget(_pagina(sesionOverridesAdmin(), repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('baja-medicamento-m-1')));
      await tester.pumpAndSettle();
      expect(find.text('Dar de baja'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Confirmar'));
      await tester.pumpAndSettle();

      expect(repository.bajas, ['m-1']);
      expect(find.text('Medicamento dado de baja'), findsOneWidget);
    });

    testWidgets('MedicamentoFormDialog no guarda sin permiso de escritura',
        (tester) async {
      Medicamento? resultado;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  resultado = await showDialog<Medicamento>(
                    context: context,
                    builder: (context) => MedicamentoFormDialog(
                      puedeVerCostos: false,
                      puedeGuardar: false,
                    ),
                  );
                },
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('medicamento-nombre')),
        'Ibuprofeno',
      );
      await tester.tap(find.byKey(const Key('medicamento-guardar')));
      await tester.pumpAndSettle();

      expect(find.text(mensajeAccionDenegada), findsOneWidget);
      expect(resultado, isNull);
      expect(find.byType(MedicamentoFormDialog), findsOneWidget);
    });

    testWidgets('admin aplica ajuste masivo por laboratorio con vista previa',
        (tester) async {
      final repository = _FakeMedicamentosRepository([
        _medicamento(
          id: 'm-1',
          nombre: 'Penicilina',
          laboratorio: 'Lab Alfa',
          precio: 100,
        ),
        _medicamento(
          id: 'm-2',
          nombre: 'Amoxicilina',
          laboratorio: 'Lab Vet',
          precio: 50,
        ),
        _medicamento(
          id: 'm-3',
          nombre: 'Ibuprofeno',
          laboratorio: 'Lab Vet',
          precio: 80,
        ),
        _medicamento(
          id: 'm-4',
          nombre: 'Inactivo',
          laboratorio: 'Lab Vet',
          precio: 200,
          activo: false,
        ),
      ]);

      await tester.pumpWidget(_pagina(sesionOverridesAdmin(), repository));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ajuste-masivo-button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ajuste-masivo-button')));
      await tester.pumpAndSettle();

      expect(find.byType(AjusteMasivoPreciosDialog), findsOneWidget);
      await tester.tap(find.byKey(const Key('ajuste-masivo-laboratorio')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lab Vet').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('ajuste-masivo-valor')),
        '10',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ajuste-masivo-preview')), findsOneWidget);
      expect(find.textContaining('2 medicamentos'), findsOneWidget);
      expect(find.textContaining('55,00'), findsWidgets);
      expect(find.textContaining('88,00'), findsWidgets);

      await tester.tap(find.byKey(const Key('ajuste-masivo-aplicar')));
      await tester.pumpAndSettle();

      expect(repository.preciosActualizados, {'m-2': 55.0, 'm-3': 88.0});
      expect(
        find.textContaining('Precios actualizados para 2'),
        findsOneWidget,
      );
    });
  });
}
