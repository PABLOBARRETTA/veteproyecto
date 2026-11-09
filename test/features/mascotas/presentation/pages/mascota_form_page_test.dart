import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/create_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascota_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class _FakeUpdateMascotaUseCase implements UpdateMascotaUseCase {
  Mascota? updated;

  @override
  Future<Mascota> call(Mascota mascota) async {
    updated = mascota;
    return mascota;
  }
}

class _FakeCreateMascotaUseCase implements CreateMascotaUseCase {
  Mascota? created;

  @override
  Future<Mascota> call(Mascota mascota) async {
    created = mascota;
    return mascota;
  }
}

void main() {
  final propietario = Propietario(
    id: 'prop-1',
    nombre: 'Juan',
    apellido: 'Pérez',
    telefono: '123456',
    fechaAlta: DateTime(2024, 1, 1),
  );

  final mascota = Mascota(
    id: 'mascota-1',
    nombre: 'Rex',
    especie: Especie.gato,
    sexo: Sexo.hembra,
    propietarioId: 'prop-1',
    raza: 'Siames',
    peso: 4.5,
    fechaNacimiento: DateTime(2020, 5, 10),
    fechaAlta: DateTime(2024, 1, 1),
  );

  List<Override> overrides(_FakeUpdateMascotaUseCase fake) => [
        mascotaByIdProvider('mascota-1').overrideWith((ref) async => mascota),
        propietariosListProvider.overrideWith((ref) async => [propietario]),
        updateMascotaUseCaseProvider.overrideWith((ref) => fake),
      ];

  group('MascotaFormPage — modo edición', () {
    testWidgets('precarga datos y actualiza con UpdateMascotaUseCase',
        (tester) async {
      final fake = _FakeUpdateMascotaUseCase();

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(fake),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const MascotaFormPage(mascotaId: 'mascota-1'),
                      ),
                    ),
                    child: const Text('abrir edición'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir edición'));
      await tester.pumpAndSettle();

      expect(find.text('Editar Mascota'), findsOneWidget);
      expect(find.text('Rex'), findsOneWidget);
      expect(find.text('Siames'), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
      expect(find.text('10/05/2020'), findsOneWidget);

      await tester.ensureVisible(find.text('Guardar Mascota'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Mascota'));
      await tester.pumpAndSettle();

      expect(fake.updated, isNotNull);
      expect(fake.updated!.id, 'mascota-1');
      expect(fake.updated!.propietarioId, 'prop-1');
      expect(fake.updated!.fechaAlta, mascota.fechaAlta);
      expect(fake.updated!.nombre, 'Rex');
      expect(fake.updated!.raza, 'Siames');
      expect(find.text('Mascota actualizada exitosamente'), findsOneWidget);
    });
  });

  group('MascotaFormPage — modo alta', () {
    testWidgets('muestra mensaje de éxito al registrar una mascota',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fake = _FakeCreateMascotaUseCase();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            propietariosListProvider.overrideWith((ref) async => [propietario]),
            createMascotaUseCaseProvider.overrideWith((ref) => fake),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MascotaFormPage(),
                      ),
                    ),
                    child: const Text('abrir alta'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir alta'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Rex');
      await tester.tap(find.byType(DropdownButtonFormField<Propietario>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Juan Pérez').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Guardar Mascota'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar Mascota'));
      await tester.pumpAndSettle();

      expect(fake.created, isNotNull);
      expect(fake.created!.nombre, 'Rex');
      expect(fake.created!.propietarioId, 'prop-1');
      expect(find.text('Mascota registrada exitosamente'), findsOneWidget);
    });
  });
}
