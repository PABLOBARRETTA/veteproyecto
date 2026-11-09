# Plan de Ejecución: Rediseño Visual Kanagawa Dragon

**Fecha**: 2026-08-01  
**Proyecto**: veteproyecto  
**Fase**: Tareas de Implementación  
**Basado en**: [04-design.md](./04-design.md) | [03-spec.md](./03-spec.md) | [02-proposal.md](./02-proposal.md)

---

## 1. Metadata General

**Modo de Testing**: Strict TDD — ACTIVO  
**Total de Tareas**: 24 (18 código + 6 tests)  
**Estimación Total**: 8-10 horas  
**Fases**: 6  
**Delivery Strategy**: Incremental (fase por fase)

---

## 2. Grafo de Dependencias (DAG)

```
FASE 1: Foundation
├─ TASK-01: VeteColors (CREATE)
│  └─ TASK-01.1: vete_colors_test.dart (TEST)
├─ TASK-02: VeteSpacing + VeteRadii (CREATE)
│  └─ TASK-02.1: design_tokens_test.dart (TEST)
└─ TASK-03: Barrel file tokens.dart (CREATE)
   └─ Depends: TASK-01, TASK-02

FASE 2: Theme
├─ TASK-04: pubspec.yaml (MODIFY)
└─ TASK-05: AppTheme.darkTheme (CREATE)
   ├─ Depends: TASK-01, TASK-02, TASK-04
   └─ TASK-05.1: app_theme_test.dart (TEST)

FASE 3: Widgets Base
├─ TASK-06: VeteAppBar (CREATE)
│  ├─ Depends: TASK-01, TASK-02, TASK-04
│  └─ TASK-06.1: vete_app_bar_test.dart (TEST)
├─ TASK-07: VeteCard (CREATE)
│  ├─ Depends: TASK-01, TASK-02
│  └─ TASK-07.1: vete_card_test.dart (TEST)
├─ TASK-08: VeteChip (CREATE)
│  ├─ Depends: TASK-01, TASK-02
│  └─ TASK-08.1: vete_chip_test.dart (TEST)
└─ TASK-09: Barrel file widgets.dart (CREATE)
   └─ Depends: TASK-06, TASK-07, TASK-08

FASE 4: Assets
├─ TASK-10: Crear assets/images/ (MANUAL)
└─ TASK-11: Copiar logo_veterinaria.png (MANUAL)
   └─ Depends: TASK-10
   └─ COMPLETADO ✅ (usuario ya agregó logo)

FASE 5: Migración Widgets
├─ TASK-12: MascotaDetailHeader (MODIFY)
│  └─ Depends: TASK-08 (VeteChip)
└─ TASK-13: MascotaInfoCard (MODIFY)
   └─ Depends: TASK-02 (VeteRadii)

FASE 6: Migración Páginas
├─ TASK-14: mascotas_page.dart (MODIFY)
├─ TASK-15: mascota_detail_page.dart (MODIFY)
├─ TASK-16: mascota_form_page.dart (MODIFY)
├─ TASK-17: propietarios_page.dart (MODIFY)
└─ TASK-18: propietario_form_page.dart (MODIFY)
   └─ All depend: TASK-06 (VeteAppBar)
```

---

## 3. Tareas Detalladas

### FASE 1: Foundation

#### TASK-01: VeteColors ThemeExtension

**Tipo**: Foundation  
**Acción**: CREATE  
**Complejidad**: M  
**Estimación**: 30min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `lib/core/ui/tokens/vete_colors.dart` (CREATE)

**Dependencias**:
- Ninguna (primera tarea)

**Descripción**:
Crear ThemeExtension con 13 colores de la paleta Kanagawa Dragon. Incluye factory `VeteColors.dark()`, métodos `copyWith` y `lerp`.

**Criterios de Aceptación**:
- [x] AC1: Clase `VeteColors extends ThemeExtension<VeteColors>` existe
- [x] AC2: Clase marcada con `@immutable`
- [x] AC3: Factory `VeteColors.dark()` retorna 13 colores con hex codes exactos:
  - background: `Color(0xFF181820)`
  - primary: `Color(0xFF938AA9)`
  - accent: `Color(0xFF7FB4CA)`
  - textPrimary: `Color(0xFFC5C9C5)`
  - success: `Color(0xFF76946A)`
  - error: `Color(0xFFC34043)`
  - warning: `Color(0xFFFFA066)`
  - info: `Color(0xFF7FB4CA)`
  - surface: `Color(0xFF1F1F28)`
  - textSecondary: `Color(0xFF727169)`
  - divider: `Color(0xFF2A2A37)`
  - onPrimary: `Color(0xFF181820)`
  - onAccent: `Color(0xFF181820)`
- [x] AC4: Método `copyWith` implementado con todos los campos opcionales
- [x] AC5: Método `lerp` implementado para animaciones usando `Color.lerp`
- [x] AC6: Todas las propiedades son `final Color`
- [x] AC7: Constructor principal es `const`
- [x] AC8: Documentación Dartdoc presente con ejemplo de uso

**Strict TDD Workflow**:
1. **RED**: Crear `test/core/ui/tokens/vete_colors_test.dart` primero (TASK-01.1)
2. **GREEN**: Implementar `VeteColors` hasta que todos los tests pasen
3. **REFACTOR**: Verificar que todos los colores sean const y la clase inmutable
4. **COMMIT**: 
   - `test: add VeteColors tests (RED)` 
   - `feat(core/ui): implement VeteColors ThemeExtension (GREEN)`

**Verificación Manual**:
- [x] `flutter test test/core/ui/tokens/vete_colors_test.dart` pasa con 0 fallos
- [x] `flutter analyze` no muestra warnings en vete_colors.dart
- [x] Los 13 colores son accesibles desde factory `VeteColors.dark()`

**Código Esperado** (estructura):
```dart
import 'package:flutter/material.dart';

/// Kanagawa Dragon color palette as ThemeExtension.
///
/// Prevents color hardcoding and enables theme-aware development.
///
/// Example:
/// ```dart
/// final colors = Theme.of(context).extension<VeteColors>()!;
/// Container(color: colors.background);
/// ```
@immutable
class VeteColors extends ThemeExtension<VeteColors> {
  final Color background;
  final Color primary;
  final Color accent;
  final Color textPrimary;
  final Color success;
  final Color error;
  final Color warning;
  final Color info;
  final Color surface;
  final Color textSecondary;
  final Color divider;
  final Color onPrimary;
  final Color onAccent;

  const VeteColors({
    required this.background,
    required this.primary,
    required this.accent,
    required this.textPrimary,
    required this.success,
    required this.error,
    required this.warning,
    required this.info,
    required this.surface,
    required this.textSecondary,
    required this.divider,
    required this.onPrimary,
    required this.onAccent,
  });

  factory VeteColors.dark() {
    return const VeteColors(
      background: Color(0xFF181820),
      primary: Color(0xFF938AA9),
      // ... resto de colores
    );
  }

  @override
  VeteColors copyWith({...}) { /* implementar */ }

  @override
  VeteColors lerp(ThemeExtension<VeteColors>? other, double t) { /* implementar */ }
}
```

---

#### TASK-01.1: Test de VeteColors

**Tipo**: Test  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 20min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `test/core/ui/tokens/vete_colors_test.dart` (CREATE)

**Dependencias**:
- TASK-01 (debe ejecutarse ANTES de implementar VeteColors — Strict TDD)

**Descripción**:
Crear tests unitarios para VeteColors verificando los 13 colores hex, `copyWith` y `lerp`.

**Criterios de Aceptación**:
- [x] AC1: Grupo 'VeteColors.dark' verifica los 13 hex codes exactos
- [x] AC2: Test 'copyWith actualiza solo campos especificados' verifica comportamiento
- [x] AC3: Test 'lerp interpola colores correctamente' verifica animaciones
- [x] AC4: Todos los tests pasan con `flutter test`
- [x] AC5: Coverage de todos los colores (13/13)

**Código Esperado**:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';

void main() {
  group('VeteColors.dark', () {
    late VeteColors colors;

    setUp(() {
      colors = VeteColors.dark();
    });

    test('retorna colores Kanagawa exactos', () {
      expect(colors.background, const Color(0xFF181820));
      expect(colors.primary, const Color(0xFF938AA9));
      expect(colors.accent, const Color(0xFF7FB4CA));
      expect(colors.textPrimary, const Color(0xFFC5C9C5));
      expect(colors.success, const Color(0xFF76946A));
      expect(colors.error, const Color(0xFFC34043));
      expect(colors.warning, const Color(0xFFFFA066));
      expect(colors.info, const Color(0xFF7FB4CA));
      expect(colors.surface, const Color(0xFF1F1F28));
      expect(colors.textSecondary, const Color(0xFF727169));
      expect(colors.divider, const Color(0xFF2A2A37));
      expect(colors.onPrimary, const Color(0xFF181820));
      expect(colors.onAccent, const Color(0xFF181820));
    });
    
    test('copyWith actualiza solo campos especificados', () {
      final updated = colors.copyWith(primary: Colors.red);
      
      expect(updated.primary, Colors.red);
      expect(updated.background, colors.background); // Sin cambios
      expect(updated.accent, colors.accent); // Sin cambios
    });
    
    test('lerp interpola colores correctamente', () {
      final lightColors = colors.copyWith(background: Colors.white);
      final halfway = colors.lerp(lightColors, 0.5) as VeteColors;
      
      expect(halfway, isNotNull);
      expect(halfway.background, isNot(colors.background));
      expect(halfway.background, isNot(Colors.white));
    });
  });
}
```

**Strict TDD Workflow**:
1. **RED**: Escribir este test primero → fallará porque VeteColors no existe
2. **GREEN**: Usuario implementa TASK-01
3. **REFACTOR**: Verificar que no hay código duplicado
4. **COMMIT**: Incluir test + implementación en commits separados

**Verificación Manual**:
- [ ] `flutter test test/core/ui/tokens/vete_colors_test.dart` debe fallar inicialmente (RED)
- [ ] `flutter test test/core/ui/tokens/vete_colors_test.dart` debe pasar después de TASK-01 (GREEN)

---

#### TASK-02: VeteSpacing + VeteRadii

**Tipo**: Foundation  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 20min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `lib/core/ui/tokens/vete_spacing.dart` (CREATE)
- `lib/core/ui/tokens/vete_radii.dart` (CREATE)

**Dependencias**:
- Ninguna (puede ejecutarse en paralelo con TASK-01)

**Descripción**:
Crear tokens de diseño para spacing (padding/margin) y border-radius como clases abstractas con constants estáticas.

**Criterios de Aceptación**:
- [x] AC1: Clase `abstract class VeteSpacing` con 7 niveles constantes:
  - xs: 4.0
  - sm: 8.0
  - md: 12.0
  - lg: 16.0
  - xl: 24.0
  - xxl: 32.0
  - xxxl: 48.0
- [x] AC2: Clase `abstract class VeteRadii` con 4 niveles constantes:
  - sm: 8.0
  - md: 12.0 (estándar para Cards)
  - lg: 16.0
  - full: 9999.0
- [x] AC3: Todas las constantes son `static const double`
- [x] AC4: Documentación Dartdoc presente explicando uso
- [x] AC5: Estándar `VeteRadii.md = 12px` documentado para Cards

**Strict TDD Workflow**:
1. **RED**: Crear `test/core/ui/tokens/design_tokens_test.dart` primero (TASK-02.1)
2. **GREEN**: Implementar VeteSpacing y VeteRadii
3. **REFACTOR**: Verificar que todos los valores son correctos
4. **COMMIT**: 
   - `test: add design tokens tests (RED)`
   - `feat(core/ui): implement VeteSpacing and VeteRadii (GREEN)`

**Verificación Manual**:
- [x] `flutter test test/core/ui/tokens/design_tokens_test.dart` pasa
- [x] Valores son accesibles: `VeteSpacing.lg`, `VeteRadii.md`
- [x] No hay warnings de analyzer

**Código Esperado**:
```dart
// lib/core/ui/tokens/vete_spacing.dart
/// Design tokens for spacing (padding, margin, gaps).
///
/// Example:
/// ```dart
/// Padding(
///   padding: const EdgeInsets.all(VeteSpacing.lg),
///   child: Text('Content'),
/// )
/// ```
abstract class VeteSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;
}

// lib/core/ui/tokens/vete_radii.dart
/// Design tokens for border radius.
///
/// Standard: [md] = 12px for all Cards.
///
/// Example:
/// ```dart
/// BorderRadius.circular(VeteRadii.md)
/// ```
abstract class VeteRadii {
  static const double sm = 8.0;
  static const double md = 12.0;  // Estándar para Cards
  static const double lg = 16.0;
  static const double full = 9999.0;
}
```

---

#### TASK-02.1: Test de Design Tokens

**Tipo**: Test  
**Acción**: CREATE  
**Complejidad**: XS  
**Estimación**: 15min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `test/core/ui/tokens/design_tokens_test.dart` (CREATE)

**Dependencias**:
- TASK-02 (debe ejecutarse ANTES — Strict TDD)

**Descripción**:
Crear tests unitarios para VeteSpacing y VeteRadii verificando los valores exactos.

**Criterios de Aceptación**:
- [x] AC1: Grupo 'VeteSpacing' verifica los 7 valores
- [x] AC2: Grupo 'VeteRadii' verifica los 4 valores
- [x] AC3: Test específico verifica `VeteRadii.md == 12.0` (estándar de Cards)
- [x] AC4: Todos los tests pasan con `flutter test`

**Código Esperado**:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/tokens/vete_radii.dart';

void main() {
  group('VeteSpacing', () {
    test('tiene valores correctos', () {
      expect(VeteSpacing.xs, 4.0);
      expect(VeteSpacing.sm, 8.0);
      expect(VeteSpacing.md, 12.0);
      expect(VeteSpacing.lg, 16.0);
      expect(VeteSpacing.xl, 24.0);
      expect(VeteSpacing.xxl, 32.0);
      expect(VeteSpacing.xxxl, 48.0);
    });
  });

  group('VeteRadii', () {
    test('tiene valores correctos', () {
      expect(VeteRadii.sm, 8.0);
      expect(VeteRadii.md, 12.0);
      expect(VeteRadii.lg, 16.0);
      expect(VeteRadii.full, 9999.0);
    });

    test('md es el estándar de Cards', () {
      expect(VeteRadii.md, 12.0);
    });
  });
}
```

**Strict TDD Workflow**:
1. **RED**: Escribir este test primero → fallará
2. **GREEN**: Usuario implementa TASK-02
3. **COMMIT**: Commits separados

**Verificación Manual**:
- [ ] `flutter test` debe fallar inicialmente (RED)
- [ ] `flutter test` debe pasar después de TASK-02 (GREEN)

---

#### TASK-03: Barrel file tokens.dart

**Tipo**: Foundation  
**Acción**: CREATE  
**Complejidad**: XS  
**Estimación**: 5min  
**Prioridad**: ALTA

**Archivos afectados**:
- `lib/core/ui/tokens/tokens.dart` (CREATE)

**Dependencias**:
- TASK-01 (VeteColors)
- TASK-02 (VeteSpacing + VeteRadii)

**Descripción**:
Crear barrel file que exporta todos los tokens de diseño en un único import.

**Criterios de Aceptación**:
- [x] AC1: Archivo `tokens.dart` exporta `vete_colors.dart`
- [x] AC2: Archivo `tokens.dart` exporta `vete_spacing.dart`
- [x] AC3: Archivo `tokens.dart` exporta `vete_radii.dart`
- [x] AC4: Comentario de documentación explica propósito del barrel file
- [x] AC5: Declaración `library;` presente

**Strict TDD Workflow**:
No aplica — archivo de configuración sin lógica.

**Verificación Manual**:
- [x] Import `import 'package:veteproyecto/core/ui/tokens/tokens.dart';` funciona
- [x] Todos los tokens accesibles: `VeteColors.dark()`, `VeteSpacing.lg`, `VeteRadii.md`
- [x] No hay warnings de analyzer

**Código Esperado**:
```dart
/// Design tokens barrel file.
/// 
/// Exports all design tokens (colors, spacing, radii) in a single import.
///
/// Example:
/// ```dart
/// import 'package:veteproyecto/core/ui/tokens/tokens.dart';
/// 
/// final colors = VeteColors.dark();
/// const padding = EdgeInsets.all(VeteSpacing.lg);
/// final radius = BorderRadius.circular(VeteRadii.md);
/// ```
library;

export 'vete_colors.dart';
export 'vete_spacing.dart';
export 'vete_radii.dart';
```

**Commit**:
```
feat(core/ui): add tokens barrel file
```

---

### FASE 2: Theme

#### TASK-04: Actualizar pubspec.yaml

**Tipo**: Theme  
**Acción**: MODIFY  
**Complejidad**: XS  
**Estimación**: 5min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `pubspec.yaml` (MODIFY)

**Dependencias**:
- Ninguna (puede ejecutarse en paralelo)

**Descripción**:
Agregar dependencia `google_fonts` y configurar assets para logo.

**Criterios de Aceptación**:
- [ ] AC1: Dependencia `google_fonts: ^6.2.1` agregada en `dependencies`
- [ ] AC2: Sección `flutter.assets` incluye `assets/images/`
- [ ] AC3: `flutter pub get` ejecutado exitosamente
- [ ] AC4: No hay conflictos de versiones

**Strict TDD Workflow**:
No aplica — archivo de configuración.

**Verificación Manual**:
- [ ] `flutter pub get` se ejecuta sin errores
- [ ] `google_fonts` aparece en `pubspec.lock`
- [ ] Asset path `assets/images/` registrado

**Cambios Necesarios**:
```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  go_router: ^14.6.2
  flutter_riverpod: ^2.6.1
  google_fonts: ^6.2.1  # ← AGREGAR

flutter:
  uses-material-design: true
  
  assets:
    - assets/images/  # ← AGREGAR
```

**Commit**:
```
chore: add google_fonts dependency and configure assets
```

---

#### TASK-05: AppTheme.darkTheme

**Tipo**: Theme  
**Acción**: CREATE  
**Complejidad**: M  
**Estimación**: 45min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `lib/core/ui/app_theme.dart` (CREATE)

**Dependencias**:
- TASK-01 (VeteColors)
- TASK-02 (VeteSpacing, VeteRadii)
- TASK-04 (pubspec.yaml con google_fonts)

**Descripción**:
Crear configuración de ThemeData que integra VeteColors, fuente Inter (Google Fonts), y Material 3.

**Criterios de Aceptación**:
- [ ] AC1: Clase `AppTheme` con constructor privado `AppTheme._()`
- [ ] AC2: Factory `static ThemeData get darkTheme` implementado
- [ ] AC3: ThemeData configurado con:
  - `useMaterial3: true`
  - `brightness: Brightness.dark`
  - `extensions: [VeteColors.dark()]`
- [ ] AC4: ColorScheme.dark() usa colores Kanagawa (13 colores mapeados)
- [ ] AC5: TextTheme configurado con `GoogleFonts.interTextTheme()`
- [ ] AC6: Pesos de fuente configurados: Regular (400), Medium (500), Bold (700)
- [ ] AC7: CardTheme configurado: elevation 2, borderRadius VeteRadii.md
- [ ] AC8: ChipTheme configurado: borderRadius VeteRadii.sm
- [ ] AC9: AppBarTheme configurado: elevation 0, backgroundColor surface
- [ ] AC10: ElevatedButtonTheme configurado: backgroundColor accent
- [ ] AC11: scaffoldBackgroundColor = colors.background
- [ ] AC12: Documentación Dartdoc presente con ejemplo

**Strict TDD Workflow**:
1. **RED**: Crear `test/core/ui/app_theme_test.dart` primero (TASK-05.1)
2. **GREEN**: Implementar AppTheme hasta que tests pasen
3. **REFACTOR**: Verificar que ThemeData está completo
4. **COMMIT**: 
   - `test: add AppTheme tests (RED)`
   - `feat(core/ui): implement AppTheme with Kanagawa colors and Inter font (GREEN)`

**Verificación Manual**:
- [ ] `flutter test test/core/ui/app_theme_test.dart` pasa
- [ ] Import de google_fonts no genera errores
- [ ] VeteColors es accesible desde ThemeData
- [ ] No hay warnings de analyzer

**Código Esperado** (estructura):
```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'tokens/tokens.dart';

/// Application theme configuration with Kanagawa Dragon palette.
///
/// Example:
/// ```dart
/// MaterialApp(
///   theme: AppTheme.darkTheme,
///   home: MyHomePage(),
/// )
/// ```
class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final colors = VeteColors.dark();
    
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      colorScheme: ColorScheme.dark(
        primary: colors.primary,
        secondary: colors.accent,
        surface: colors.surface,
        background: colors.background,
        error: colors.error,
        onPrimary: colors.onPrimary,
        onSecondary: colors.onAccent,
        onSurface: colors.textPrimary,
        onBackground: colors.textPrimary,
      ),
      
      extensions: <ThemeExtension<dynamic>>[colors],
      
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme.copyWith(
          displayLarge: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
          headlineSmall: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          bodyMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
        ),
      ).apply(
        bodyColor: colors.textPrimary,
        displayColor: colors.textPrimary,
      ),
      
      scaffoldBackgroundColor: colors.background,
      
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VeteRadii.md),
        ),
        color: colors.surface,
      ),
      
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VeteRadii.sm),
        ),
        backgroundColor: colors.surface,
      ),
      
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: colors.surface,
      ),
      
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VeteRadii.sm),
          ),
        ),
      ),
    );
  }
}
```

---

#### TASK-05.1: Test de AppTheme

**Tipo**: Test  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 25min  
**Prioridad**: ALTA

**Archivos afectados**:
- `test/core/ui/app_theme_test.dart` (CREATE)

**Dependencias**:
- TASK-05 (debe ejecutarse ANTES — Strict TDD)

**Descripción**:
Crear tests unitarios para AppTheme verificando configuración de ThemeData.

**Criterios de Aceptación**:
- [ ] AC1: Test verifica `useMaterial3 == true`
- [ ] AC2: Test verifica `brightness == Brightness.dark`
- [ ] AC3: Test verifica VeteColors extension accesible
- [ ] AC4: Test verifica ColorScheme usa colores Kanagawa
- [ ] AC5: Test verifica CardTheme borderRadius == VeteRadii.md
- [ ] AC6: Test verifica scaffoldBackgroundColor == VeteColors.background
- [ ] AC7: Todos los tests pasan

**Código Esperado**:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';

void main() {
  group('AppTheme.darkTheme', () {
    late ThemeData theme;
    late VeteColors colors;

    setUp(() {
      theme = AppTheme.darkTheme;
      colors = VeteColors.dark();
    });

    test('usa Material 3', () {
      expect(theme.useMaterial3, true);
    });

    test('tiene brightness oscuro', () {
      expect(theme.brightness, Brightness.dark);
    });

    test('VeteColors extension es accesible', () {
      final extension = theme.extension<VeteColors>();
      expect(extension, isNotNull);
      expect(extension!.background, colors.background);
    });

    test('ColorScheme usa colores Kanagawa', () {
      expect(theme.colorScheme.primary, colors.primary);
      expect(theme.colorScheme.secondary, colors.accent);
      expect(theme.colorScheme.surface, colors.surface);
      expect(theme.colorScheme.background, colors.background);
    });

    test('CardTheme usa VeteRadii.md', () {
      final shape = theme.cardTheme.shape as RoundedRectangleBorder;
      final radius = shape.borderRadius as BorderRadius;
      expect(radius.topLeft.x, VeteRadii.md);
    });

    test('scaffoldBackgroundColor usa VeteColors.background', () {
      expect(theme.scaffoldBackgroundColor, colors.background);
    });
  });
}
```

**Strict TDD Workflow**:
1. **RED**: Escribir este test primero → fallará
2. **GREEN**: Usuario implementa TASK-05
3. **COMMIT**: Commits separados

**Verificación Manual**:
- [ ] `flutter test` debe fallar inicialmente (RED)
- [ ] `flutter test` debe pasar después de TASK-05 (GREEN)

---

### FASE 3: Widgets Base

#### TASK-06: VeteAppBar

**Tipo**: Widget  
**Acción**: CREATE  
**Complejidad**: M  
**Estimación**: 45min  
**Prioridad**: CRÍTICA

**Archivos afectados**:
- `lib/core/ui/widgets/vete_app_bar.dart` (CREATE)

**Dependencias**:
- TASK-01 (VeteColors)
- TASK-02 (VeteSpacing)
- TASK-04 (pubspec.yaml con assets configurados)

**Descripción**:
Crear VeteAppBar widget reutilizable con logo + título. Implementa `PreferredSizeWidget` para compatibilidad con Scaffold.appBar.

**Criterios de Aceptación**:
- [x] AC1: Clase `VeteAppBar extends StatelessWidget implements PreferredSizeWidget`
- [x] AC2: Constructor `const` con parámetros:
  - `title` (required String)
  - `actions` (optional List<Widget>?)
  - `backgroundColor` (optional Color?)
  - `showLogo` (optional bool, default: true)
- [x] AC3: AppBar renderiza Row con:
  - `Image.asset('assets/images/logo_veterinaria.png', height: 28)` (si showLogo == true)
  - `SizedBox(width: VeteSpacing.md)` (spacing)
  - `Text(title)` con estilo titleMedium
- [x] AC4: Método `get preferredSize` retorna `Size.fromHeight(kToolbarHeight)`
- [x] AC5: backgroundColor usa `VeteColors.surface` si no se especifica
- [x] AC6: Documentación Dartdoc completa con ejemplo
- [x] AC7: Widget es inmutable (const constructor)

**Strict TDD Workflow**:
1. **RED**: Crear `test/core/ui/widgets/vete_app_bar_test.dart` primero (TASK-06.1)
2. **GREEN**: Implementar VeteAppBar
3. **REFACTOR**: Verificar que el widget es const
4. **COMMIT**: 
   - `test: add VeteAppBar tests (RED)`
   - `feat(core/ui): implement VeteAppBar widget (GREEN)`

**Verificación Manual**:
- [x] `flutter test test/core/ui/widgets/vete_app_bar_test.dart` pasa
- [ ] Logo renderiza correctamente en `flutter run -d chrome` (no verificado, restricción: NO correr flutter run)
- [x] No hay warnings de analyzer

**Código Esperado** (estructura):
```dart
import 'package:flutter/material.dart';
import '../tokens/tokens.dart';

/// AppBar reutilizable con branding Vete (logo + título).
///
/// Muestra el logo de la veterinaria a la izquierda seguido del [title].
///
/// Example:
/// ```dart
/// VeteAppBar(
///   title: 'Mascotas',
///   actions: [
///     IconButton(
///       icon: const Icon(Icons.add),
///       onPressed: () => context.go('/mascotas/nuevo'),
///     ),
///   ],
/// )
/// ```
class VeteAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final bool showLogo;

  const VeteAppBar({
    super.key,
    required this.title,
    this.actions,
    this.backgroundColor,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    
    return AppBar(
      backgroundColor: backgroundColor ?? colors.surface,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLogo) ...[
            Image.asset(
              'assets/images/logo_veterinaria.png',
              height: 28,
            ),
            const SizedBox(width: VeteSpacing.md),
          ],
          Text(title),
        ],
      ),
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
```

---

#### TASK-06.1: Test de VeteAppBar

**Tipo**: Test  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 30min  
**Prioridad**: ALTA

**Archivos afectados**:
- `test/core/ui/widgets/vete_app_bar_test.dart` (CREATE)
- `test/helpers/widget_test_helpers.dart` (CREATE — helper compartido)

**Dependencias**:
- TASK-06 (debe ejecutarse ANTES — Strict TDD)

**Descripción**:
Crear tests de widget para VeteAppBar usando WidgetPredicate para verificar logo (sin necesidad de asset real).

**Criterios de Aceptación**:
- [x] AC1: Helper `findImageAssetByPath` creado en widget_test_helpers.dart
- [x] AC2: Helper `wrapWithMaterialApp` creado para simplificar tests
- [x] AC3: Test 'renderiza logo cuando showLogo es true' verifica Image.asset
- [x] AC4: Test 'NO renderiza logo cuando showLogo es false' verifica ausencia
- [x] AC5: Test 'renderiza título correctamente' verifica Text widget
- [x] AC6: Test 'pasa actions a AppBar' verifica actions
- [x] AC7: Todos los tests pasan

**Código Esperado**:
```dart
// test/helpers/widget_test_helpers.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';

/// Helper para encontrar Image.asset por path.
Finder findImageAssetByPath(String assetPath) {
  return find.byWidgetPredicate(
    (widget) => widget is Image && 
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

// test/core/ui/widgets/vete_app_bar_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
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
```

**Strict TDD Workflow**:
1. **RED**: Escribir este test primero → fallará
2. **GREEN**: Usuario implementa TASK-06
3. **COMMIT**: Commits separados

**Verificación Manual**:
- [x] `flutter test` debe fallar inicialmente (RED)
- [x] `flutter test` debe pasar después de TASK-06 (GREEN)

---

#### TASK-07: VeteCard

**Tipo**: Widget  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 30min  
**Prioridad**: ALTA

**Archivos afectados**:
- `lib/core/ui/widgets/vete_card.dart` (CREATE)

**Dependencias**:
- TASK-01 (VeteColors)
- TASK-02 (VeteRadii, VeteSpacing)

**Descripción**:
Crear VeteCard widget base con estilos Kanagawa (borderRadius unificado, color surface).

**Criterios de Aceptación**:
- [x] AC1: Clase `VeteCard extends StatelessWidget`
- [x] AC2: Constructor `const` con parámetros:
  - `child` (required Widget)
  - `padding` (optional EdgeInsetsGeometry?, default: null)
  - `margin` (optional EdgeInsetsGeometry?, default: null)
  - `elevation` (optional double?, default: null)
- [x] AC3: Card usa `VeteRadii.md` para borderRadius
- [x] AC4: Card usa `VeteColors.surface` para backgroundColor
- [x] AC5: Elevation default: 2
- [x] AC6: Si padding es null, Card no agrega Padding wrapper
- [x] AC7: Documentación Dartdoc completa

**Strict TDD Workflow**:
1. **RED**: Crear `test/core/ui/widgets/vete_card_test.dart` primero (TASK-07.1)
2. **GREEN**: Implementar VeteCard
3. **REFACTOR**: Verificar const constructor
4. **COMMIT**: 
   - `test: add VeteCard tests (RED)`
   - `feat(core/ui): implement VeteCard widget (GREEN)`

**Verificación Manual**:
- [x] `flutter test test/core/ui/widgets/vete_card_test.dart` pasa
- [ ] Card renderiza correctamente en `flutter run -d chrome` (no verificado, restricción: NO correr flutter run)
- [x] BorderRadius es consistente (12px)

**Código Esperado**:
```dart
import 'package:flutter/material.dart';
import '../tokens/tokens.dart';

/// Card base con estilos Kanagawa.
///
/// Usa [VeteRadii.md] para borderRadius y [VeteColors.surface] para fondo.
///
/// Example:
/// ```dart
/// VeteCard(
///   padding: const EdgeInsets.all(VeteSpacing.lg),
///   child: Text('Contenido'),
/// )
/// ```
class VeteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? elevation;

  const VeteCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.elevation,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    
    return Card(
      color: colors.surface,
      elevation: elevation ?? 2,
      margin: margin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VeteRadii.md),
      ),
      child: content,
    );
  }
}
```

---

#### TASK-07.1: Test de VeteCard

**Tipo**: Test  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 20min  
**Prioridad**: ALTA

**Archivos afectados**:
- `test/core/ui/widgets/vete_card_test.dart` (CREATE)

**Dependencias**:
- TASK-07 (debe ejecutarse ANTES — Strict TDD)

**Descripción**:
Crear tests de widget para VeteCard verificando borderRadius, padding, y color.

**Criterios de Aceptación**:
- [x] AC1: Test 'renderiza child correctamente' verifica contenido
- [x] AC2: Test 'usa VeteRadii.md como borderRadius' verifica shape
- [x] AC3: Test 'aplica padding cuando se especifica' verifica Padding wrapper (finder ajustado a `.last`; ver Riesgos)
- [x] AC4: Test 'usa elevation 2 por defecto' verifica elevation
- [x] AC5: Todos los tests pasan

**Código Esperado**:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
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

      final padding = tester.widget<Padding>(find.byType(Padding).first);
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
```

**Strict TDD Workflow**:
1. **RED**: Escribir este test primero → fallará
2. **GREEN**: Usuario implementa TASK-07
3. **COMMIT**: Commits separados

**Verificación Manual**:
- [x] `flutter test` debe fallar inicialmente (RED)
- [x] `flutter test` debe pasar después de TASK-07 (GREEN)

---

#### TASK-08: VeteChip

**Tipo**: Widget  
**Acción**: CREATE  
**Complejidad**: M  
**Estimación**: 40min  
**Prioridad**: ALTA

**Archivos afectados**:
- `lib/core/ui/widgets/vete_chip.dart` (CREATE)

**Dependencias**:
- TASK-01 (VeteColors)
- TASK-02 (VeteRadii)

**Descripción**:
Crear VeteChip widget con colores semánticos (success, error, warning, info).

**Criterios de Aceptación**:
- [x] AC1: Enum `ChipType` con valores: success, error, warning, info
- [x] AC2: Clase `VeteChip extends StatelessWidget`
- [x] AC3: Constructor `const` con parámetros:
  - `label` (required String)
  - `type` (required ChipType)
  - `icon` (optional IconData?)
- [x] AC4: Chip usa colores semánticos según type:
  - success → VeteColors.success
  - error → VeteColors.error
  - warning → VeteColors.warning
  - info → VeteColors.info
- [x] AC5: BorderRadius usa VeteRadii.sm
- [x] AC6: Texto usa color onPrimary para contraste
- [x] AC7: Si icon != null, renderiza Icon a la izquierda
- [x] AC8: Documentación Dartdoc completa

**Strict TDD Workflow**:
1. **RED**: Crear `test/core/ui/widgets/vete_chip_test.dart` primero (TASK-08.1)
2. **GREEN**: Implementar VeteChip
3. **REFACTOR**: Verificar mapeo de colores correcto
4. **COMMIT**: 
   - `test: add VeteChip tests (RED)`
   - `feat(core/ui): implement VeteChip widget (GREEN)`

**Verificación Manual**:
- [x] `flutter test test/core/ui/widgets/vete_chip_test.dart` pasa
- [ ] Chips con diferentes tipos renderan colores correctos en `flutter run -d chrome` (no verificado, restricción: NO correr flutter run)
- [x] Contraste de texto es legible

**Código Esperado**:
```dart
import 'package:flutter/material.dart';
import '../tokens/tokens.dart';

/// Tipos semánticos de chips.
enum ChipType {
  success,
  error,
  warning,
  info,
}

/// Chip con colores semánticos Kanagawa.
///
/// Example:
/// ```dart
/// VeteChip(
///   label: 'Activo',
///   type: ChipType.success,
/// )
/// ```
class VeteChip extends StatelessWidget {
  final String label;
  final ChipType type;
  final IconData? icon;

  const VeteChip({
    super.key,
    required this.label,
    required this.type,
    this.icon,
  });

  Color _getBackgroundColor(VeteColors colors) {
    switch (type) {
      case ChipType.success:
        return colors.success;
      case ChipType.error:
        return colors.error;
      case ChipType.warning:
        return colors.warning;
      case ChipType.info:
        return colors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    
    return Chip(
      backgroundColor: _getBackgroundColor(colors),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VeteRadii.sm),
      ),
      avatar: icon != null ? Icon(icon, size: 16, color: colors.onPrimary) : null,
      label: Text(
        label,
        style: TextStyle(color: colors.onPrimary),
      ),
    );
  }
}
```

---

#### TASK-08.1: Test de VeteChip

**Tipo**: Test  
**Acción**: CREATE  
**Complejidad**: S  
**Estimación**: 25min  
**Prioridad**: ALTA

**Archivos afectados**:
- `test/core/ui/widgets/vete_chip_test.dart` (CREATE)

**Dependencias**:
- TASK-08 (debe ejecutarse ANTES — Strict TDD)

**Descripción**:
Crear tests de widget para VeteChip verificando colores semánticos y label.

**Criterios de Aceptación**:
- [x] AC1: Test 'renderiza label correctamente' verifica Text
- [x] AC2: Test 'usa color success para ChipType.success' verifica backgroundColor
- [x] AC3: Test 'usa color error para ChipType.error' verifica backgroundColor
- [x] AC4: Test 'usa color warning para ChipType.warning' verifica backgroundColor
- [x] AC5: Test 'usa color info para ChipType.info' verifica backgroundColor
- [x] AC6: Test 'renderiza icon cuando se especifica' verifica Icon
- [x] AC7: Todos los tests pasan

**Código Esperado**:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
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
            label: 'Activo',
            type: ChipType.success,
            icon: Icons.check,
          ),
        ),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
    });
  });
}
```

**Strict TDD Workflow**:
1. **RED**: Escribir este test primero → fallará
2. **GREEN**: Usuario implementa TASK-08
3. **COMMIT**: Commits separados

**Verificación Manual**:
- [x] `flutter test` debe fallar inicialmente (RED)
- [x] `flutter test` debe pasar después de TASK-08 (GREEN)

---

#### TASK-09: Barrel file widgets.dart

**Tipo**: Widget  
**Acción**: CREATE  
**Complejidad**: XS  
**Estimación**: 5min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/core/ui/widgets/widgets.dart` (CREATE)

**Dependencias**:
- TASK-06 (VeteAppBar)
- TASK-07 (VeteCard)
- TASK-08 (VeteChip)

**Descripción**:
Crear barrel file que exporta todos los widgets Vete en un único import.

**Criterios de Aceptación**:
- [x] AC1: Archivo `widgets.dart` exporta `vete_app_bar.dart`
- [x] AC2: Archivo `widgets.dart` exporta `vete_card.dart`
- [x] AC3: Archivo `widgets.dart` exporta `vete_chip.dart`
- [x] AC4: Comentario de documentación presente
- [x] AC5: Declaración `library;` presente

**Strict TDD Workflow**:
No aplica — archivo de configuración sin lógica.

**Verificación Manual**:
- [x] Import `import 'package:veteproyecto/core/ui/widgets/widgets.dart';` funciona
- [x] Todos los widgets accesibles: `VeteAppBar`, `VeteCard`, `VeteChip`
- [x] No hay warnings de analyzer

**Código Esperado**:
```dart
/// Vete UI widgets barrel file.
/// 
/// Exports all reusable Vete-branded widgets.
///
/// Example:
/// ```dart
/// import 'package:veteproyecto/core/ui/widgets/widgets.dart';
/// 
/// VeteAppBar(title: 'Mascotas')
/// VeteCard(child: Text('Content'))
/// VeteChip(label: 'Activo', type: ChipType.success)
/// ```
library;

export 'vete_app_bar.dart';
export 'vete_card.dart';
export 'vete_chip.dart';
```

**Commit**:
```
feat(core/ui): add widgets barrel file
```

---

### FASE 4: Assets

#### TASK-10: Crear directorio assets/images/

**Tipo**: Asset  
**Acción**: CREATE DIRECTORY  
**Complejidad**: XS  
**Estimación**: 2min  
**Prioridad**: ALTA

**Archivos afectados**:
- `assets/images/` (CREATE DIRECTORY)

**Dependencias**:
- TASK-04 (pubspec.yaml ya configurado)

**Descripción**:
Crear estructura de carpetas para assets (imágenes).

**Criterios de Aceptación**:
- [ ] AC1: Directorio `assets/` existe en raíz del proyecto
- [ ] AC2: Subdirectorio `images/` existe dentro de `assets/`
- [ ] AC3: Estructura: `veteproyecto/assets/images/`

**Strict TDD Workflow**:
No aplica — creación manual de directorio.

**Verificación Manual**:
- [ ] Directorio visible en explorador de archivos
- [ ] Path completo: `c:\Users\PABLO\Documents\nuevoProyectoFlutter\proyectoCurso\proyectovete\veteproyecto\assets\images\`

**Comando (Windows)**:
```cmd
mkdir assets\images
```

**Commit**:
```
chore: create assets/images directory
```

**Estado**: ✅ COMPLETADO (usuario ya creó esta estructura)

---

#### TASK-11: Copiar logo_veterinaria.png

**Tipo**: Asset  
**Acción**: COPY FILE  
**Complejidad**: XS  
**Estimación**: 2min  
**Prioridad**: ALTA

**Archivos afectados**:
- `assets/images/logo_veterinaria.png` (COPY)

**Dependencias**:
- TASK-10 (directorio debe existir)

**Descripción**:
Copiar logo proporcionado por usuario a la carpeta de assets.

**Criterios de Aceptación**:
- [ ] AC1: Archivo `logo_veterinaria.png` existe en `assets/images/`
- [ ] AC2: Formato: PNG con transparencia
- [ ] AC3: Contraste adecuado con fondo oscuro (#181820)
- [ ] AC4: Tamaño < 50KB (optimizado para Web)

**Strict TDD Workflow**:
No aplica — operación manual de archivo.

**Verificación Manual**:
- [ ] Archivo visible en `assets/images/logo_veterinaria.png`
- [ ] Logo renderiza en `flutter run -d chrome` cuando se usa VeteAppBar
- [ ] No hay errores de asset no encontrado

**Nota**:
Usuario debe proporcionar el logo antes de esta tarea. Si no existe, VeteAppBar mostrará error en runtime.

**Commit**:
```
chore: add logo_veterinaria.png asset
```

**Estado**: ✅ COMPLETADO (usuario ya agregó logo según contexto)

---

### FASE 5: Migración Widgets

#### TASK-12: MascotaDetailHeader

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: S  
**Estimación**: 20min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart` (MODIFY)

**Dependencias**:
- TASK-08 (VeteChip)

**Descripción**:
Reemplazar colores hardcoded (`Colors.green.shade100`) con VeteChip semántico para estado activo/inactivo.

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteChip` agregado
- [x] AC2: Chip de estado "Activo" usa `VeteChip(type: ChipType.success)`
- [x] AC3: Chip de estado "Inactivo" usa `VeteChip(type: ChipType.error)`
- [x] AC4: Eliminado uso de `Colors.green.shade100`
- [x] AC5: Widget renderiza correctamente con colores Kanagawa

**Strict TDD Workflow**:
No aplica — modificación de widget existente (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a detalle de mascota
- [ ] Verificar que chip de estado usa colores Kanagawa:
  - Activo → verde (#76946A)
  - Inactivo → rojo (#C34043)
- [ ] No hay errores en consola

**Cambios Necesarios**:
```dart
// ANTES
Container(
  decoration: BoxDecoration(
    color: Colors.green.shade100,
    borderRadius: BorderRadius.circular(8),
  ),
  child: Text('Activo'),
)

// DESPUÉS
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

VeteChip(
  label: mascota.activo ? 'Activo' : 'Inactivo',
  type: mascota.activo ? ChipType.success : ChipType.error,
  icon: mascota.activo ? Icons.check : Icons.close,
)
```

**Commit**:
```
refactor(mascotas): replace hardcoded colors with VeteChip in detail header
```

---

#### TASK-13: MascotaInfoCard

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: S  
**Estimación**: 15min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/mascotas/presentation/widgets/mascota_info_card.dart` (MODIFY)

**Dependencias**:
- TASK-02 (VeteRadii)

**Descripción**:
Unificar borderRadius de Cards a `VeteRadii.md` (12px) para consistencia.

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteRadii` agregado
- [x] AC2: Todos los `BorderRadius.circular(8)` reemplazados con `BorderRadius.circular(VeteRadii.md)`
- [x] AC3: BorderRadius consistente en toda la app (12px)
- [x] AC4: No hay valores hardcoded de borderRadius

**Strict TDD Workflow**:
No aplica — modificación de widget existente (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a detalle de mascota
- [ ] Inspeccionar Cards en DevTools
- [ ] Verificar borderRadius: 12px en todas las esquinas
- [ ] Apariencia visual consistente

**Cambios Necesarios**:
```dart
// ANTES
Card(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  ),
  child: ...,
)

// DESPUÉS
import 'package:veteproyecto/core/ui/tokens/tokens.dart';

Card(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(VeteRadii.md),
  ),
  child: ...,
)
```

**Commit**:
```
refactor(mascotas): unify borderRadius to VeteRadii.md in info card
```

---

### FASE 6: Migración Páginas

#### TASK-14: mascotas_page.dart

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: S  
**Estimación**: 15min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/mascotas/presentation/pages/mascotas_page.dart` (MODIFY)

**Dependencias**:
- TASK-06 (VeteAppBar)

**Descripción**:
Reemplazar AppBar estándar con VeteAppBar en página de listado de mascotas.

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteAppBar` agregado
- [x] AC2: AppBar reemplazado con VeteAppBar
- [x] AC3: Título "Mascotas" mantenido
- [x] AC4: Actions (botón + si existe) mantenidos — N/A (botón agregar es FloatingActionButton, no AppBar action)
- [x] AC5: Logo renderiza correctamente (showLogo: true por defecto)

**Strict TDD Workflow**:
No aplica — modificación de página (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a `/mascotas`
- [ ] Verificar:
  - Logo visible en AppBar
  - Título "Mascotas" presente
  - Botón de agregar funcional (si existe)
- [ ] No hay errores en consola

**Cambios Necesarios**:
```dart
// ANTES
import 'package:flutter/material.dart';

Scaffold(
  appBar: AppBar(
    title: const Text('Mascotas'),
    actions: [...],
  ),
  body: ...,
)

// DESPUÉS
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

Scaffold(
  appBar: const VeteAppBar(
    title: 'Mascotas',
    actions: [...],
  ),
  body: ...,
)
```

**Commit**:
```
refactor(mascotas): replace AppBar with VeteAppBar in mascotas page
```

---

#### TASK-15: mascota_detail_page.dart

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: M  
**Estimación**: 25min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` (MODIFY)

**Dependencias**:
- TASK-06 (VeteAppBar)

**Descripción**:
Eliminar 4 AppBars duplicados y reemplazar con un único VeteAppBar. Incluir menú de acciones (editar, eliminar).

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteAppBar` agregado
- [x] AC2: Los 4 AppBars (loading, error, not found, data) reemplazados con VeteAppBar
- [x] AC3: Título dinámico (nombre de mascota) mantenido en estado "data"
- [x] AC4: PopupMenuButton con opción "Dar de baja" mantenido en actions (no existe IconButton de editar en el código real)
- [x] AC5: Logo renderiza correctamente (showLogo: true por defecto)

**Strict TDD Workflow**:
No aplica — modificación de página (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a detalle de mascota (click en lista)
- [ ] Verificar:
  - Logo visible
  - Título = nombre de mascota
  - Botón editar funcional
  - Menú con opción eliminar
- [ ] No hay múltiples AppBars renderizados
- [ ] No hay errores en consola

**Cambios Necesarios**:
```dart
// ANTES (4 AppBars duplicados encontrados con grep)
AppBar(title: Text(mascota.nombre))
AppBar(title: Text('Detalle'))
// ... otros AppBars duplicados

// DESPUÉS (único AppBar)
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

VeteAppBar(
  title: mascota.nombre,
  actions: [
    IconButton(
      icon: const Icon(Icons.edit),
      onPressed: () => context.go('/mascotas/${mascota.id}/editar'),
    ),
    PopupMenuButton(
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'delete',
          child: Text('Eliminar'),
        ),
      ],
      onSelected: (value) {
        if (value == 'delete') {
          // Lógica de eliminación
        }
      },
    ),
  ],
)
```

**Commit**:
```
refactor(mascotas): consolidate AppBars and use VeteAppBar in detail page
```

---

#### TASK-16: mascota_form_page.dart

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: S  
**Estimación**: 15min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/mascotas/presentation/pages/mascota_form_page.dart` (MODIFY)

**Dependencias**:
- TASK-06 (VeteAppBar)

**Descripción**:
Reemplazar AppBar con VeteAppBar en formulario de mascota (nuevo/editar).

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteAppBar` agregado
- [x] AC2: AppBar reemplazado con VeteAppBar
- [x] AC3: Título "Nueva Mascota" mantenido (página no tiene modo edición en el código actual)
- [x] AC4: Logo renderiza correctamente (showLogo: true por defecto)

**Strict TDD Workflow**:
No aplica — modificación de página (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a `/mascotas/nuevo`
- [ ] Verificar título "Nueva Mascota" con logo
- [ ] Navegar a editar mascota existente
- [ ] Verificar título "Editar Mascota" con logo
- [ ] No hay errores en consola

**Cambios Necesarios**:
```dart
// ANTES
AppBar(
  title: Text(isEditing ? 'Editar Mascota' : 'Nueva Mascota'),
)

// DESPUÉS
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

VeteAppBar(
  title: isEditing ? 'Editar Mascota' : 'Nueva Mascota',
)
```

**Commit**:
```
refactor(mascotas): replace AppBar with VeteAppBar in form page
```

---

#### TASK-17: propietarios_page.dart

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: S  
**Estimación**: 15min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/propietarios/presentation/pages/propietarios_page.dart` (MODIFY)

**Dependencias**:
- TASK-06 (VeteAppBar)

**Descripción**:
Reemplazar AppBar con VeteAppBar en página de listado de propietarios.

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteAppBar` agregado
- [x] AC2: AppBar reemplazado con VeteAppBar
- [x] AC3: Título "Propietarios" mantenido
- [x] AC4: Actions (botón + si existe) mantenidos — N/A (botón agregar es FloatingActionButton, no AppBar action)
- [x] AC5: Logo renderiza correctamente (showLogo: true por defecto)

**Strict TDD Workflow**:
No aplica — modificación de página (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a `/propietarios`
- [ ] Verificar:
  - Logo visible en AppBar
  - Título "Propietarios" presente
  - Botón de agregar funcional (si existe)
- [ ] No hay errores en consola

**Cambios Necesarios**:
```dart
// ANTES
AppBar(
  title: const Text('Propietarios'),
  actions: [...],
)

// DESPUÉS
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

const VeteAppBar(
  title: 'Propietarios',
  actions: [...],
)
```

**Commit**:
```
refactor(propietarios): replace AppBar with VeteAppBar in propietarios page
```

---

#### TASK-18: propietario_form_page.dart

**Tipo**: Migration  
**Acción**: MODIFY  
**Complejidad**: S  
**Estimación**: 15min  
**Prioridad**: MEDIA

**Archivos afectados**:
- `lib/features/propietarios/presentation/pages/propietario_form_page.dart` (MODIFY)

**Dependencias**:
- TASK-06 (VeteAppBar)

**Descripción**:
Reemplazar AppBar con VeteAppBar en formulario de propietario (nuevo/editar).

**Criterios de Aceptación**:
- [x] AC1: Import de `VeteAppBar` agregado
- [x] AC2: AppBar reemplazado con VeteAppBar
- [x] AC3: Título "Nuevo Propietario" mantenido (página no tiene modo edición en el código actual)
- [x] AC4: Logo renderiza correctamente (showLogo: true por defecto)

**Strict TDD Workflow**:
No aplica — modificación de página (testing manual).

**Verificación Manual**:
- [ ] `flutter run -d chrome`
- [ ] Navegar a `/propietarios/nuevo`
- [ ] Verificar título "Nuevo Propietario" con logo
- [ ] Navegar a editar propietario existente
- [ ] Verificar título "Editar Propietario" con logo
- [ ] No hay errores en consola

**Cambios Necesarios**:
```dart
// ANTES
AppBar(
  title: Text(isEditing ? 'Editar Propietario' : 'Nuevo Propietario'),
)

// DESPUÉS
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

VeteAppBar(
  title: isEditing ? 'Editar Propietario' : 'Nuevo Propietario',
)
```

**Commit**:
```
refactor(propietarios): replace AppBar with VeteAppBar in form page
```

---

## 4. Tabla Resumen de Tareas

| ID | Nombre | Tipo | Acción | Complejidad | Estimación | Dependencias | Requisito |
|----|--------|------|--------|-------------|------------|--------------|-----------|
| TASK-01 | VeteColors | Foundation | CREATE | M | 30min | - | REQ-001 |
| TASK-01.1 | vete_colors_test | Test | CREATE | S | 20min | TASK-01 | REQ-001 |
| TASK-02 | VeteSpacing + VeteRadii | Foundation | CREATE | S | 20min | - | REQ-002 |
| TASK-02.1 | design_tokens_test | Test | CREATE | XS | 15min | TASK-02 | REQ-002 |
| TASK-03 | tokens.dart barrel | Foundation | CREATE | XS | 5min | TASK-01, 02 | - |
| TASK-04 | pubspec.yaml | Theme | MODIFY | XS | 5min | - | REQ-003 |
| TASK-05 | AppTheme.darkTheme | Theme | CREATE | M | 45min | TASK-01, 02, 04 | REQ-003 |
| TASK-05.1 | app_theme_test | Test | CREATE | S | 25min | TASK-05 | REQ-003 |
| TASK-06 | VeteAppBar | Widget | CREATE | M | 45min | TASK-01, 02, 04 | REQ-004 |
| TASK-06.1 | vete_app_bar_test | Test | CREATE | S | 30min | TASK-06 | REQ-004 |
| TASK-07 | VeteCard | Widget | CREATE | S | 30min | TASK-01, 02 | REQ-005 |
| TASK-07.1 | vete_card_test | Test | CREATE | S | 20min | TASK-07 | REQ-005 |
| TASK-08 | VeteChip | Widget | CREATE | M | 40min | TASK-01, 02 | REQ-006 |
| TASK-08.1 | vete_chip_test | Test | CREATE | S | 25min | TASK-08 | REQ-006 |
| TASK-09 | widgets.dart barrel | Widget | CREATE | XS | 5min | TASK-06, 07, 08 | - |
| TASK-10 | assets/images/ | Asset | CREATE | XS | 2min | TASK-04 | ✅ DONE |
| TASK-11 | logo_veterinaria.png | Asset | COPY | XS | 2min | TASK-10 | ✅ DONE |
| TASK-12 | MascotaDetailHeader | Migration | MODIFY | S | 20min | TASK-08 | REQ-008 |
| TASK-13 | MascotaInfoCard | Migration | MODIFY | S | 15min | TASK-02 | REQ-009 |
| TASK-14 | mascotas_page | Migration | MODIFY | S | 15min | TASK-06 | REQ-007 |
| TASK-15 | mascota_detail_page | Migration | MODIFY | M | 25min | TASK-06 | REQ-007 |
| TASK-16 | mascota_form_page | Migration | MODIFY | S | 15min | TASK-06 | REQ-007 |
| TASK-17 | propietarios_page | Migration | MODIFY | S | 15min | TASK-06 | REQ-007 |
| TASK-18 | propietario_form_page | Migration | MODIFY | S | 15min | TASK-06 | REQ-007 |

---

## 5. Orden de Ejecución Recomendado

**Secuencia para Strict TDD (tests entrelazados con implementación):**

1. **TASK-01.1** → escribir test (RED)
2. **TASK-01** → implementar VeteColors (GREEN)
3. **TASK-02.1** → escribir test (RED)
4. **TASK-02** → implementar tokens (GREEN)
5. **TASK-03** → barrel file tokens
6. **TASK-04** → actualizar pubspec.yaml
7. **TASK-05.1** → escribir test (RED)
8. **TASK-05** → implementar AppTheme (GREEN)
9. **TASK-06.1** → escribir test (RED)
10. **TASK-06** → implementar VeteAppBar (GREEN)
11. **TASK-07.1** → escribir test (RED)
12. **TASK-07** → implementar VeteCard (GREEN)
13. **TASK-08.1** → escribir test (RED)
14. **TASK-08** → implementar VeteChip (GREEN)
15. **TASK-09** → barrel file widgets
16. **TASK-10, TASK-11** → assets (ya completados ✅)
17. **TASK-12** → MascotaDetailHeader
18. **TASK-13** → MascotaInfoCard
19. **TASK-14 a TASK-18** → páginas (paralelizable)

**Nota**: Tests (.1) se ejecutan ANTES de la implementación principal para cumplir con Strict TDD (Red → Green → Refactor).

---

## 6. Estimaciones Totales

### Por Fase

| Fase | Tareas | Estimación |
|------|--------|------------|
| **Fase 1 (Foundation)** | 5 tareas (3 código + 2 tests) | 1h 30min |
| **Fase 2 (Theme)** | 3 tareas (2 código + 1 test) | 1h 15min |
| **Fase 3 (Widgets Base)** | 7 tareas (4 código + 3 tests) | 3h 15min |
| **Fase 4 (Assets)** | 2 tareas | 0h (completado ✅) |
| **Fase 5 (Migración Widgets)** | 2 tareas | 35min |
| **Fase 6 (Migración Páginas)** | 5 tareas | 1h 25min |
| **TOTAL** | **24 tareas** | **~8 horas** |

### Por Complejidad

| Complejidad | Cantidad | Estimación Total |
|-------------|----------|------------------|
| **XS (5-15min)** | 6 tareas | 45min |
| **S (15-30min)** | 12 tareas | 4h 15min |
| **M (30-60min)** | 6 tareas | 4h 20min |
| **L (1-2h)** | 0 tareas | - |
| **XL (2-3h)** | 0 tareas | - |

### Por Tipo

| Tipo | Cantidad | Estimación Total |
|------|----------|------------------|
| **Foundation** | 5 tareas | 1h 30min |
| **Theme** | 3 tareas | 1h 15min |
| **Widget** | 7 tareas | 3h 15min |
| **Test** | 6 tareas | 2h 15min |
| **Migration** | 7 tareas | 2h |
| **Asset** | 2 tareas | 0h (completado) |

---

## 7. Cronograma Sugerido

### Día 1 (3-4 horas)

**Sesión Mañana (2h):**
- Fase 1 completa (Foundation): TASK-01 a TASK-03 + tests
- Fase 2 completa (Theme): TASK-04 a TASK-05 + test

**Sesión Tarde (2h):**
- Fase 3 inicio (Widgets): TASK-06 a TASK-07 + tests

### Día 2 (3-4 horas)

**Sesión Mañana (2h):**
- Fase 3 fin (Widgets): TASK-08 a TASK-09 + test
- Fase 5 completa (Migración Widgets): TASK-12 a TASK-13

**Sesión Tarde (1.5h):**
- Fase 6 completa (Migración Páginas): TASK-14 a TASK-18

### Día 3 (1 hora opcional)

**Testing Manual Completo:**
- Ejecutar app en Chrome
- Navegar todas las pantallas
- Verificar logo, colores, consistencia visual
- Checklist de verificación final

---

## 8. Riesgos y Mitigaciones

| Tarea | Riesgo | Probabilidad | Impacto | Mitigación |
|-------|--------|--------------|---------|------------|
| TASK-01 | Hex codes incorrectos | BAJA | ALTO | Copiar exactos de 03-spec.md, verificar con test |
| TASK-04 | Conflicto versión google_fonts | BAJA | MEDIO | Usar versión específica ^6.2.1 |
| TASK-06 | Logo no carga en test | MEDIA | BAJO | Usar findImageAssetByPath (no requiere asset real) |
| TASK-06 | Logo no renderiza en runtime | BAJA | ALTO | Verificar pubspec.yaml assets configurado (TASK-04) |
| TASK-10/11 | Asset no existe | NINGUNA | - | YA COMPLETADO por usuario ✅ |
| TASK-15 | 4 AppBars difíciles de encontrar | MEDIA | MEDIO | Usar `grep -r "AppBar" lib/features/mascotas/` |
| TASK-05 | GoogleFonts no carga en Web | BAJA | MEDIO | Fallback automático a fuente del sistema |
| Tests | Tests fallan por tema no configurado | BAJA | MEDIO | Usar wrapWithMaterialApp helper |

### Mitigaciones Generales

1. **Hex codes**: Todos los colores están documentados en 03-spec.md REQ-001. Copiar exactos.
2. **Assets en tests**: WidgetPredicate NO requiere asset real — solo verifica path string.
3. **AppBars duplicados**: Usar grep para encontrar todos antes de TASK-15.
4. **Theme no disponible en tests**: Helper `wrapWithMaterialApp` configura AppTheme.darkTheme automáticamente.
5. **Commits**: Seguir conventional commits (feat, refactor, test, chore).

---

## 9. Checklist de Verificación Final

### Testing Automatizado

- [x] `flutter test` pasa todos los tests (64/64, 0 fallos)
- [x] Coverage de VeteColors: 13/13 colores verificados
- [x] Coverage de VeteSpacing: 7/7 valores verificados
- [x] Coverage de VeteRadii: 4/4 valores verificados
- [x] Tests de widgets (AppBar, Card, Chip) pasan

### Testing Manual

- [ ] `flutter run -d chrome` se ejecuta sin errores
- [ ] Logo visible en todas las páginas con VeteAppBar
- [ ] Colores Kanagawa aplicados en toda la app
- [ ] Fuente Inter renderiza correctamente (verificar en DevTools)
- [ ] BorderRadius consistente (12px en Cards)
- [ ] Chips de estado usan colores semánticos (verde/rojo)
- [ ] No hay warnings de analyzer
- [ ] No hay errores de assets no encontrados

### Páginas a Verificar

- [x] `/mascotas` — VeteAppBar con logo
- [x] `/mascotas/:id` — VeteAppBar + chips semánticos + Cards unificados
- [x] `/mascotas/nuevo` — VeteAppBar con título "Nueva Mascota"
- [ ] `/mascotas/:id/editar` — N/A, la ruta de edición de mascota no existe en el código actual
- [x] `/propietarios` — VeteAppBar con logo
- [x] `/propietarios/nuevo` — VeteAppBar con título "Nuevo Propietario"
- [ ] `/propietarios/:id/editar` — N/A, la ruta de edición de propietario no existe en el código actual

### Commits

- [ ] Commits siguen convencional: `feat:`, `refactor:`, `test:`, `chore:`
- [ ] No hay commits "WIP" o "fix" sin descripción
- [ ] Cada tarea tiene su commit separado
- [ ] Tests y código en commits diferentes (Strict TDD)

---

## 10. Definición de Completado (DoD)

Una tarea se considera **COMPLETADA** cuando:

1. ✅ **Código implementado** según criterios de aceptación
2. ✅ **Tests pasan** (si aplica Strict TDD)
3. ✅ **Documentación Dartdoc** presente (widgets públicos)
4. ✅ **Analyzer sin warnings** en archivos modificados
5. ✅ **Commit realizado** con mensaje convencional
6. ✅ **Verificación manual** exitosa (si aplica)

**Fase COMPLETADA** cuando todas sus tareas cumplen DoD.

**Proyecto COMPLETADO** cuando:
- Las 6 fases están completadas
- Checklist de verificación final 100%
- App funcional en `flutter run -d chrome`
- No hay regresiones visuales

---

## 11. Notas Finales

### Assets (TASK-10, TASK-11)

**Estado**: ✅ COMPLETADO  
Usuario ya agregó `logo_veterinaria.png` en `assets/images/` y configuró `pubspec.yaml`.

### Strict TDD

**Workflow obligatorio para TODAS las tareas de código:**

1. **RED**: Escribir test primero → debe fallar
2. **GREEN**: Implementar código mínimo para pasar test
3. **REFACTOR**: Limpiar código sin romper tests
4. **COMMIT**: Commits separados (test + implementación)

**Excepción**: Tareas de migración (TASK-12 a TASK-18) no requieren tests nuevos — solo verificación manual.

### Paralelización

**Tareas paralelizables** (sin dependencias entre sí):

- **Fase 1**: TASK-01 y TASK-02 pueden ejecutarse en paralelo
- **Fase 3**: TASK-07 y TASK-08 pueden ejecutarse en paralelo (ambas dependen de TASK-01, 02)
- **Fase 6**: TASK-14 a TASK-18 pueden ejecutarse en paralelo (todas dependen de TASK-06)

### Google Fonts

**Estrategia MVP**: Runtime download (simple, funciona sin configuración adicional)  
**Producción futura**: Pre-download fonts con `flutter pub run google_fonts:download`

### Contribución

Para contribuir nuevas tareas, seguir este template:
- Tipo, Acción, Complejidad, Estimación, Prioridad
- Archivos afectados, Dependencias
- Descripción, Criterios de Aceptación
- Strict TDD Workflow, Verificación Manual
- Código esperado

---

**FIN DEL PLAN DE TAREAS**
