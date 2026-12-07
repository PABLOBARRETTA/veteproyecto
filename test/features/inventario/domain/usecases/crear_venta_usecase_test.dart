import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';
import 'package:veteproyecto/features/inventario/domain/exceptions/inventario_exceptions.dart';
import 'package:veteproyecto/features/inventario/domain/repositories/i_ventas_repository.dart';
import 'package:veteproyecto/features/inventario/domain/usecases/crear_venta_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';

class MockVentasRepository extends Mock implements IVentasRepository {}

class MockUsuariosRepository extends Mock implements IUsuariosRepository {}

void main() {
  late CrearVentaUseCase useCase;
  late MockVentasRepository ventasRepository;
  late MockUsuariosRepository usuariosRepository;

  Usuario usuario({bool activo = true}) => Usuario(
        id: 'u-1',
        nombre: 'Ana',
        email: 'ana@vet.com',
        rol: RolUsuario.veterinario,
        activo: activo,
        fechaAlta: DateTime(2026, 1, 1),
      );

  const items = [VentaItem(medicamentoId: 'm-1', cantidad: 2)];

  setUpAll(() {
    registerFallbackValue(
      Venta(usuarioId: 'u-fallback', fechaVenta: DateTime(2026)),
    );
  });

  setUp(() {
    ventasRepository = MockVentasRepository();
    usuariosRepository = MockUsuariosRepository();
    useCase = CrearVentaUseCase(ventasRepository, usuariosRepository);
  });

  group('CrearVentaUseCase', () {
    test('valida el usuario en Hive y registra la venta', () async {
      when(() => usuariosRepository.getById('u-1'))
          .thenAnswer((_) async => usuario());
      when(() => ventasRepository.registrar(any()))
          .thenAnswer((_) async => 'v-1');

      final id = await useCase.call(
        usuarioId: '  u-1  ',
        propietarioId: '  p-1  ',
        items: items,
        observaciones: '  Sin observaciones  ',
      );

      expect(id, 'v-1');
      final capturado = verify(() => ventasRepository.registrar(captureAny()))
          .captured
          .single as Venta;
      expect(capturado.usuarioId, 'u-1');
      expect(capturado.propietarioId, 'p-1');
      expect(capturado.observaciones, 'Sin observaciones');
      expect(capturado.items, items);
    });

    test('usa el id del usuario de Hive y propietario vacío como null',
        () async {
      when(() => usuariosRepository.getById('u-1'))
          .thenAnswer((_) async => usuario());
      when(() => ventasRepository.registrar(any()))
          .thenAnswer((_) async => 'v-2');

      await useCase.call(
        usuarioId: 'u-1',
        propietarioId: '   ',
        items: items,
      );

      final capturado = verify(() => ventasRepository.registrar(captureAny()))
          .captured
          .single as Venta;
      expect(capturado.usuarioId, 'u-1');
      expect(capturado.propietarioId, isNull);
      expect(capturado.observaciones, isNull);
    });

    test('rechaza un usuario inexistente en Hive', () async {
      when(() => usuariosRepository.getById('u-1'))
          .thenAnswer((_) async => null);

      await expectLater(
        useCase.call(usuarioId: 'u-1', items: items),
        throwsA(isA<UsuarioVentaInvalidoException>()),
      );
      verifyNever(() => ventasRepository.registrar(any()));
    });

    test('rechaza un usuario dado de baja en Hive', () async {
      when(() => usuariosRepository.getById('u-1'))
          .thenAnswer((_) async => usuario(activo: false));

      await expectLater(
        useCase.call(usuarioId: 'u-1', items: items),
        throwsA(isA<UsuarioVentaInvalidoException>()),
      );
      verifyNever(() => ventasRepository.registrar(any()));
    });

    test('rechaza una venta sin items', () async {
      await expectLater(
        useCase.call(usuarioId: 'u-1', items: const []),
        throwsA(
          isA<InventarioValidationException>()
              .having((e) => e.field, 'field', 'items'),
        ),
      );
      verifyNever(() => usuariosRepository.getById(any()));
    });

    test('rechaza cantidades no positivas', () async {
      await expectLater(
        useCase.call(
          usuarioId: 'u-1',
          items: const [VentaItem(medicamentoId: 'm-1', cantidad: 0)],
        ),
        throwsA(
          isA<InventarioValidationException>()
              .having((e) => e.field, 'field', 'items'),
        ),
      );
      verifyNever(() => usuariosRepository.getById(any()));
    });

    test('rechaza un usuario vacío', () async {
      await expectLater(
        useCase.call(usuarioId: '  ', items: items),
        throwsA(
          isA<InventarioValidationException>()
              .having((e) => e.field, 'field', 'usuarioId'),
        ),
      );
      verifyNever(() => usuariosRepository.getById(any()));
    });
  });
}
