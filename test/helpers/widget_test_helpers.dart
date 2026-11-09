import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';

/// Helper para encontrar Image.asset por path.
Finder findImageAssetByPath(String assetPath) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == assetPath,
    description: 'Image.asset("$assetPath")',
  );
}

/// Wrapper para MaterialApp con tema Kanagawa.
Widget wrapWithMaterialApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: child),
  );
}
