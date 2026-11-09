import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';

import '../../../helpers/widget_test_helpers.dart';

void main() {
  group('VeteCard', () {
    testWidgets('renderiza child correctamente', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteCard(
            child: Text('Test Content'),
          ),
        ),
      );

      expect(find.text('Test Content'), findsOneWidget);
    });

    testWidgets('usa VeteRadii.md como borderRadius', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteCard(
            child: Text('Test'),
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      final shape = card.shape as RoundedRectangleBorder;
      final radius = shape.borderRadius as BorderRadius;

      expect(radius.topLeft.x, VeteRadii.md);
      expect(radius.topRight.x, VeteRadii.md);
    });

    testWidgets('aplica padding cuando se especifica', (tester) async {
      const testPadding = EdgeInsets.all(VeteSpacing.xl);

      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteCard(
            padding: testPadding,
            child: Text('Test'),
          ),
        ),
      );

      // Nota: Card (Material) envuelve su contenido en un Padding propio para
      // el margin (aunque sea EdgeInsets.zero). Por eso el Padding de VeteCard
      // es el último (más interno) en el árbol, no el primero.
      final padding = tester.widget<Padding>(find.byType(Padding).last);
      expect(padding.padding, testPadding);
    });

    testWidgets('usa elevation 2 por defecto', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          const VeteCard(
            child: Text('Test'),
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      expect(card.elevation, 2);
    });
  });
}
