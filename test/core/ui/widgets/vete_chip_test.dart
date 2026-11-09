import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';

import '../../../helpers/widget_test_helpers.dart';

void main() {
  group('VeteChip', () {
    testWidgets('renderiza label correctamente', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteChip(
            label: 'Activo',
            type: ChipType.success,
          ),
        ),
      );

      expect(find.text('Activo'), findsOneWidget);
    });

    testWidgets('usa color success para ChipType.success', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteChip(
            label: 'Activo',
            type: ChipType.success,
          ),
        ),
      );

      final chip = tester.widget<Chip>(find.byType(Chip));
      final colors = VeteColors.dark();

      expect(chip.backgroundColor, colors.success);
    });

    testWidgets('usa color error para ChipType.error', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteChip(
            label: 'Inactivo',
            type: ChipType.error,
          ),
        ),
      );

      final chip = tester.widget<Chip>(find.byType(Chip));
      final colors = VeteColors.dark();

      expect(chip.backgroundColor, colors.error);
    });

    testWidgets('usa color warning para ChipType.warning', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteChip(
            label: 'Pendiente',
            type: ChipType.warning,
          ),
        ),
      );

      final chip = tester.widget<Chip>(find.byType(Chip));
      final colors = VeteColors.dark();

      expect(chip.backgroundColor, colors.warning);
    });

    testWidgets('usa color info para ChipType.info', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteChip(
            label: 'Info',
            type: ChipType.info,
          ),
        ),
      );

      final chip = tester.widget<Chip>(find.byType(Chip));
      final colors = VeteColors.dark();

      expect(chip.backgroundColor, colors.info);
    });

    testWidgets('renderiza icon cuando se especifica', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteChip(
            label: 'Con Icon',
            type: ChipType.success,
            icon: Icons.check,
          ),
        ),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
    });
  });
}
