import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/mascota_info_card.dart';

import '../../../../helpers/widget_test_helpers.dart';

void main() {
  group('MascotaInfoCard', () {
    testWidgets('renderiza título correctamente', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const MascotaInfoCard(
            title: 'Información General',
            rows: [
              InfoRow(label: 'Nombre', value: 'Firulais'),
            ],
          ),
        ),
      );

      expect(find.text('Información General'), findsOneWidget);
    });

    testWidgets('renderiza todas las filas de información', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const MascotaInfoCard(
            title: 'Detalles',
            rows: [
              InfoRow(label: 'Especie', value: 'Perro'),
              InfoRow(label: 'Sexo', value: 'Macho'),
              InfoRow(label: 'Edad', value: '3 años'),
            ],
          ),
        ),
      );

      expect(find.text('Especie'), findsOneWidget);
      expect(find.text('Perro'), findsOneWidget);
      expect(find.text('Sexo'), findsOneWidget);
      expect(find.text('Macho'), findsOneWidget);
      expect(find.text('Edad'), findsOneWidget);
      expect(find.text('3 años'), findsOneWidget);
    });

    testWidgets('usa VeteRadii.md como borderRadius', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const MascotaInfoCard(
            title: 'Test',
            rows: [
              InfoRow(label: 'Test', value: 'Value'),
            ],
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      final shape = card.shape as RoundedRectangleBorder;
      final radius = shape.borderRadius as BorderRadius;

      expect(radius.topLeft.x, VeteRadii.md);
      expect(radius.topRight.x, VeteRadii.md);
    });
  });
}
