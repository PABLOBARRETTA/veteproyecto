import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/mascota_detail_header.dart';

import '../../../../helpers/widget_test_helpers.dart';

void main() {
  group('MascotaDetailHeader', () {
    testWidgets('renderiza VeteChip "Activo" cuando mascota.estado es true',
        (tester) async {
      final mascota = Mascota(
        id: '1',
        nombre: 'Firulais',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-1',
        fechaAlta: DateTime(2024, 1, 1),
        estado: true,
      );

      await tester.pumpWidget(
        wrapWithMaterialApp(
          MascotaDetailHeader(mascota: mascota),
        ),
      );

      expect(find.text('Activo'), findsOneWidget);

      // Verificar que usa VeteChip con ChipType.success
      final veteChip = tester.widget<VeteChip>(
        find.byWidgetPredicate(
          (widget) => widget is VeteChip && widget.label == 'Activo',
        ),
      );
      expect(veteChip.type, ChipType.success);
    });

    testWidgets(
        'renderiza VeteChip "Dado de baja" cuando mascota.estado es false',
        (tester) async {
      final mascota = Mascota(
        id: '2',
        nombre: 'Michi',
        especie: Especie.gato,
        sexo: Sexo.hembra,
        propietarioId: 'prop-2',
        fechaAlta: DateTime(2024, 1, 1),
        estado: false,
      );

      await tester.pumpWidget(
        wrapWithMaterialApp(
          MascotaDetailHeader(mascota: mascota),
        ),
      );

      expect(find.text('Dado de baja'), findsOneWidget);

      // Verificar que usa VeteChip con ChipType.error
      final veteChip = tester.widget<VeteChip>(
        find.byWidgetPredicate(
          (widget) => widget is VeteChip && widget.label == 'Dado de baja',
        ),
      );
      expect(veteChip.type, ChipType.error);
    });

    testWidgets('renderiza nombre de mascota', (tester) async {
      final mascota = Mascota(
        id: '3',
        nombre: 'Rex',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-3',
        fechaAlta: DateTime(2024, 1, 1),
      );

      await tester.pumpWidget(
        wrapWithMaterialApp(
          MascotaDetailHeader(mascota: mascota),
        ),
      );

      expect(find.text('Rex'), findsOneWidget);
    });
  });
}
