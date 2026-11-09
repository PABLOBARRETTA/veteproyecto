import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';

import '../../../helpers/widget_test_helpers.dart';

void main() {
  group('VeteAppBar', () {
    testWidgets('renderiza logo cuando showLogo es true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            appBar: VeteAppBar(title: 'Test'),
          ),
        ),
      );

      expect(
        findImageAssetByPath('assets/images/logo_veterinaria.png'),
        findsOneWidget,
      );
    });

    testWidgets('NO renderiza logo cuando showLogo es false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            appBar: VeteAppBar(title: 'Test', showLogo: false),
          ),
        ),
      );

      expect(
        findImageAssetByPath('assets/images/logo_veterinaria.png'),
        findsNothing,
      );
    });

    testWidgets('renderiza título correctamente', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            appBar: VeteAppBar(title: 'Mi Título'),
          ),
        ),
      );

      expect(find.text('Mi Título'), findsOneWidget);
    });

    testWidgets('pasa actions a AppBar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            appBar: VeteAppBar(
              title: 'Test',
              actions: [
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.add), findsOneWidget);
    });
  });
}
