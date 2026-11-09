# Diseño Técnico: Rediseño Visual Kanagawa Dragon

**Fecha**: 2026-08-01  
**Proyecto**: veteproyecto  
**Fase**: Diseño Técnico  
**Basado en**: [02-proposal.md](./02-proposal.md) | [03-spec.md](./03-spec.md)

---

## 1. Introducción

Este documento resuelve **decisiones arquitectónicas técnicas** para implementar el rediseño visual Kanagawa. NO repite la especificación — se enfoca en **CÓMO** implementar los requisitos funcionales.

**Preguntas clave resueltas:**
1. Estructura de carpetas en `lib/core/ui/`
2. Política de barrel files vs imports individuales
3. Estrategia de mocks para assets en tests
4. Integración de Google Fonts en Flutter Web
5. Visibilidad de exports (público vs privado)
6. Orden exacto de implementación de 24 tareas
7. Convenciones de código y documentación
8. Testing strategy detallada

---

## 2. Decisión 1: Estructura de Carpetas en `lib/core/ui/`

### 2.1 Contexto Actual

```
lib/core/ui/
├── app_theme.dart
└── responsive_breakpoints.dart
```

### 2.2 Alternativas Consideradas

**Opción A: Tokens en raíz de `lib/core/ui/`**
```
lib/core/ui/
├── design_tokens.dart       # VeteColors + VeteSpacing + VeteRadii
├── app_theme.dart
├── responsive_breakpoints.dart
└── widgets/
    ├── vete_app_bar.dart
    ├── vete_card.dart
    └── vete_chip.dart
```

**Pros:**
- Imports más cortos: `import 'package:veteproyecto/core/ui/design_tokens.dart';`
- Menor profundidad de carpetas

**Cons:**
- No escala bien si se agregan más tokens (shadows, animations, typography, etc.)
- Raíz de `ui/` se satura con múltiples archivos

**Opción B: Tokens en subcarpeta `tokens/`**
```
lib/core/ui/
├── tokens/
│   ├── vete_colors.dart
│   ├── vete_spacing.dart
│   ├── vete_radii.dart
│   └── tokens.dart          # Barrel file
├── widgets/
│   ├── vete_app_bar.dart
│   ├── vete_card.dart
│   ├── vete_chip.dart
│   └── widgets.dart         # Barrel file
├── app_theme.dart
└── responsive_breakpoints.dart
```

**Pros:**
- Escalabilidad: Fácil agregar `vete_typography.dart`, `vete_shadows.dart`, etc.
- Separación clara de responsabilidades (tokens vs widgets vs theme)
- Convención común en Design Systems (Material Design usa subcarpetas)

**Cons:**
- Imports ligeramente más largos
- Un nivel extra de profundidad

### 2.3 Decisión FINAL

**Elegida: Opción B (subcarpetas tokens/ y widgets/)**

**Justificación:**
1. **Escalabilidad futura**: El proyecto está en fase MVP pero eventualmente necesitará:
   - Módulo Historia Clínica con componentes complejos
   - Módulo Turnos con calendarios y chips de estado
   - Potencial tema claro Kanagawa
   
2. **Separación de concerns**: Los tokens son **foundation** (cambian raramente), mientras que los widgets son **composition** (se agregan frecuentemente).

3. **Convención Flutter**: Material Design usa `material/colors/`, `material/text_theme/`, etc. Seguimos el mismo patrón.

4. **Barrel files compensan el import largo**: En features se importa `tokens/tokens.dart`, no archivos individuales.

### 2.4 Estructura Final Implementada

```
lib/core/ui/
├── tokens/
│   ├── vete_colors.dart      # VeteColors ThemeExtension
│   ├── vete_spacing.dart     # VeteSpacing static class
│   ├── vete_radii.dart       # VeteRadii static class
│   └── tokens.dart           # Barrel file (export all)
├── widgets/
│   ├── vete_app_bar.dart     # VeteAppBar widget
│   ├── vete_card.dart        # VeteCard widget
│   ├── vete_chip.dart        # VeteChip widget
│   └── widgets.dart          # Barrel file (export all)
├── app_theme.dart            # AppTheme con VeteColors + Inter
└── responsive_breakpoints.dart # Sin cambios (fuera de scope)
```

**Regla de organización:**
- `tokens/`: Foundation (colores, spacing, radii) — cambia raramente
- `widgets/`: Componentes reutilizables — se agrega frecuentemente
- `app_theme.dart`: Configuración de Material Theme — cambia cuando se agregan tokens

---

## 3. Decisión 2: Política de Barrel Files

### 3.1 Alternativas Consideradas

**Opción A: Barrel Files en `tokens/` y `widgets/`**

```dart
// lib/core/ui/tokens/tokens.dart
export 'vete_colors.dart';
export 'vete_spacing.dart';
export 'vete_radii.dart';

// lib/core/ui/widgets/widgets.dart
export 'vete_app_bar.dart';
export 'vete_card.dart';
export 'vete_chip.dart';

// Uso en features
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

class MascotaDetailHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.lg),
      child: ...,
    );
  }
}
```

**Pros:**
- Imports limpios en features (2 líneas en vez de 5+)
- Facilita agregar nuevos widgets sin tocar imports existentes
- Patrón común en Flutter (`material.dart`, `cupertino.dart` son barrel files)
- Tree-shaking elimina código no usado en build de producción

**Cons:**
- Puede importar más símbolos de los necesarios (mitigado por tree-shaking)
- Un nivel de indirección extra para debuguear

**Opción B: Imports Individuales**

```dart
// Uso en features
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
```

**Pros:**
- Más explícito qué se está usando
- Sin indirección (útil al hacer "Go to definition")

**Cons:**
- Imports largos (4-6 líneas por widget típico)
- Alto mantenimiento (cada nuevo widget requiere actualizar todos los imports)

### 3.2 Decisión FINAL

**Elegida: Opción A (Barrel Files)**

**Justificación:**
1. **Tamaño del proyecto**: Actualmente pequeño (5 widgets base), pero crecerá con Historia Clínica y Turnos. Barrel files previenen imports masivos.

2. **Convención Clean Architecture**: La capa `core/` típicamente usa barrel files para exports públicos. Los features NO deberían saber la estructura interna de `ui/`.

3. **Performance**: No hay costo en runtime. Flutter tree-shaking elimina código no usado en `flutter build web --release`.

4. **Mantenibilidad**: Agregar `VeteButton` en el futuro NO requiere tocar 15 archivos de features — solo actualizar `widgets/widgets.dart`.

### 3.3 Implementación de Barrel Files

#### 3.3.1 Archivo `lib/core/ui/tokens/tokens.dart`

```dart
/// Design tokens barrel file.
/// 
/// Exports all design tokens (colors, spacing, radii) in a single import.
library;

export 'vete_colors.dart';
export 'vete_spacing.dart';
export 'vete_radii.dart';
```

#### 3.3.2 Archivo `lib/core/ui/widgets/widgets.dart`

```dart
/// Vete UI widgets barrel file.
/// 
/// Exports all reusable Vete-branded widgets.
library;

export 'vete_app_bar.dart';
export 'vete_card.dart';
export 'vete_chip.dart';
```

#### 3.3.3 Convención de Imports en Features

```dart
// BIEN ✅ — Usar barrel files
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

// MAL ❌ — No importar archivos individuales
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
```

**Excepción**: En `app_theme.dart` SÍ se importan archivos individuales (porque está en la misma capa `core/ui/`).

---

## 4. Decisión 3: Mocks para Logo en Tests (REQ-004)

### 4.1 Problema

`VeteAppBar` renderiza:
```dart
Image.asset('assets/images/logo_veterinaria.png', height: 28)
```

En **widget tests**, `Image.asset()` falla porque:
- No hay AssetBundle cargado en tests
- Flutter Test no carga assets automáticamente (salvo que se configure en `pubspec.yaml`)

### 4.2 Alternativas Consideradas

#### Opción A: MockAssetBundle con WidgetPredicate

**Implementación:**
```dart
// test/core/ui/widgets/vete_app_bar_test.dart
testWidgets('VeteAppBar renderiza logo', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        appBar: VeteAppBar(title: 'Test'),
      ),
    ),
  );
  
  // Verificar que Image.asset fue llamado con path correcto
  final imageFinder = find.byWidgetPredicate(
    (widget) => widget is Image && 
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName == 
                'assets/images/logo_veterinaria.png'
  );
  expect(imageFinder, findsOneWidget);
});
```

**Pros:**
- No requiere asset real en tests
- Rápido (no carga archivos)
- Verifica que se usa el path correcto (principal fuente de errores)

**Cons:**
- No verifica que el asset existe realmente en `assets/images/`
- No detecta typos en `pubspec.yaml`

#### Opción B: Asset Real en Tests

**Implementación:**
```yaml
# pubspec.yaml (sin cambios)
flutter:
  assets:
    - assets/images/

# El test carga el asset real automáticamente
```

**Pros:**
- Verifica que el asset existe en el filesystem
- Más cercano a producción

**Cons:**
- Requiere asset real en repo de tests (aumenta tamaño del repo)
- Tests más lentos (I/O de archivo)
- Necesita `flutter test --update-goldens` si cambias el logo

#### Opción C: Parametrizar Asset Path (Dependency Injection)

**Implementación:**
```dart
class VeteAppBar extends StatelessWidget {
  final String title;
  final String logoPath; // ⚠️ Expone implementación
  
  const VeteAppBar({
    required this.title,
    this.logoPath = 'assets/images/logo_veterinaria.png',
  });
  
  // En tests:
  VeteAppBar(title: 'Test', logoPath: 'test/fixtures/fake_logo.png')
}
```

**Pros:**
- Testeable sin mocks
- Flexible para casos especiales

**Cons:**
- Expone implementación interna (`logoPath` no debería ser público)
- Viola encapsulamiento
- Usuario podría romper branding pasando otro logo

### 4.3 Decisión FINAL

**Elegida: Opción A (MockAssetBundle con WidgetPredicate)**

**Justificación:**
1. **Strict TDD activo**: Necesitamos tests rápidos que se ejecuten frecuentemente. Cargar assets reales ralentiza el ciclo Red → Green.

2. **Principal riesgo = path incorrecto**: El 90% de errores de assets son typos en el path string. Opción A detecta esto.

3. **Test de integración futuro**: Para verificar que el asset existe, se creará un test de integración separado (fuera de scope de esta fase).

4. **Encapsulamiento**: Opción C rompe el principio de que `VeteAppBar` es dueño de su branding. El logo NO debe ser configurable.

### 4.4 Implementación Detallada

#### 4.4.1 Helper de Test

```dart
// test/helpers/widget_test_helpers.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Helper para encontrar Image.asset por path.
/// 
/// Útil para verificar assets en widget tests sin cargar el asset real.
/// 
/// Ejemplo:
/// ```dart
/// expect(
///   findImageAssetByPath('assets/images/logo.png'),
///   findsOneWidget,
/// );
/// ```
Finder findImageAssetByPath(String assetPath) {
  return find.byWidgetPredicate(
    (widget) => widget is Image && 
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName == assetPath,
    description: 'Image.asset("$assetPath")',
  );
}

/// Wrapper para MaterialApp con tema Kanagawa.
/// 
/// Simplifica tests evitando configurar AppTheme.darkTheme repetidamente.
/// 
/// Ejemplo:
/// ```dart
/// await tester.pumpWidget(
///   wrapWithMaterialApp(
///     VeteCard(child: Text('Test')),
///   ),
/// );
/// ```
Widget wrapWithMaterialApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: child),
  );
}

/// Wrapper para MaterialApp con Scaffold y VeteAppBar.
/// 
/// Ejemplo:
/// ```dart
/// await tester.pumpWidget(
///   wrapWithVeteScaffold(
///     title: 'Test Page',
///     body: Text('Content'),
///   ),
/// );
/// ```
Widget wrapWithVeteScaffold({
  required String title,
  required Widget body,
  List<Widget>? actions,
}) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(
      appBar: VeteAppBar(
        title: title,
        actions: actions,
      ),
      body: body,
    ),
  );
}
```

#### 4.4.2 Uso en `vete_app_bar_test.dart`

```dart
// test/core/ui/widgets/vete_app_bar_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  group('VeteAppBar', () {
    testWidgets('renderiza logo cuando showLogo es true', (tester) async {
      await tester.pumpWidget(
        wrapWithVeteScaffold(
          title: 'Test',
          body: const SizedBox(),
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
  });
}
```

---

## 5. Decisión 4: Integración de Google Fonts en Web

### 5.1 Contexto

Google Fonts en Flutter Web tiene dos estrategias:

**Estrategia A (Default): Download Fonts en Runtime**
- `google_fonts` descarga fuentes en runtime desde `fonts.google.com`
- Requiere conectividad
- Puede causar FOUT (Flash of Unstyled Text)
- **Simple configuración** — funciona sin pasos adicionales

**Estrategia B: Bundle Fonts (Producción)**
- Pre-descarga fuentes y las bundlea en assets
- No requiere conectividad en runtime
- Mejor performance (sin latencia de red)
- **Configuración manual** — requiere script y `pubspec.yaml`

### 5.2 Decisión FINAL

**Elegida: Estrategia Híbrida (A para MVP, B para Producción Futura)**

**Justificación:**
1. **MVP rápido**: Estrategia A permite iterar sin pasos de build adicionales
2. **Desarrollo local**: No requiere conectividad constante (fuentes se cachean)
3. **Suficiente para demo**: El cliente verá la fuente Inter correctamente
4. **Migración futura clara**: Cuando se lance a producción, ejecutar script de pre-download

### 5.3 Implementación para Esta Fase (MVP)

#### 5.3.1 Configuración en `app_theme.dart`

```dart
// lib/core/ui/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'tokens/tokens.dart';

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
      
      // ===== GOOGLE FONTS =====
      // Runtime download strategy (simple, suitable for MVP)
      // For production: pre-download with `flutter pub run google_fonts:download`
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme.copyWith(
          displayLarge: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
          ),
          displayMedium: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
          headlineSmall: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          bodyMedium: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          bodySmall: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ).apply(
        bodyColor: colors.textPrimary,
        displayColor: colors.textPrimary,
      ),
      
      scaffoldBackgroundColor: colors.background,
      
      // ... resto de configuración de componentes ...
    );
  }
}
```

#### 5.3.2 Fallback Automático

Si `fonts.google.com` no está disponible, Flutter usa fuente del sistema automáticamente:
- **Windows**: Segoe UI
- **macOS**: San Francisco
- **Android**: Roboto
- **Linux**: Ubuntu / sans-serif

**Implicación**: La app NO rompe si no hay conectividad, solo usa fuente alternativa.

### 5.4 Testing de Tipografía

**Widget tests NO verifican fuente específica** (no es crítico para lógica).

**Test manual** (ejecutar una vez en desarrollo):
1. `flutter run -d chrome`
2. Abrir DevTools → Elements
3. Inspeccionar un `Text` widget
4. Verificar en Computed styles: `font-family: Inter, ...`

### 5.5 Migración Futura a Estrategia B (Producción)

Cuando se requiera build de producción, ejecutar:

```bash
# Paso 1: Pre-download fonts
flutter pub run google_fonts:download -f Inter

# Paso 2: Configurar pubspec.yaml
flutter:
  fonts:
    - family: Inter
      fonts:
        - asset: google_fonts/Inter-Regular.ttf
          weight: 400
        - asset: google_fonts/Inter-Medium.ttf
          weight: 500
        - asset: google_fonts/Inter-Bold.ttf
          weight: 700

# Paso 3: Actualizar app_theme.dart
textTheme: GoogleFonts.interTextTheme(
  ThemeData.dark().textTheme,
).apply(
  fontFamily: 'Inter', // Fuerza uso de fuente bundleada
)
```

**NO implementar esto ahora** — dejar como deuda técnica documentada.

---

## 6. Decisión 5: Exports y Visibilidad

### 6.1 VeteColors — ¿Público o Privado?

**Decisión: VeteColors es PÚBLICO**

```dart
// lib/core/ui/tokens/vete_colors.dart
class VeteColors extends ThemeExtension<VeteColors> {
  // Clase pública
}

// Uso en features
final colors = Theme.of(context).extension<VeteColors>()!;
Container(color: colors.background);
```

**Alternativa rechazada:**
```dart
// lib/core/ui/tokens/vete_colors.dart
class _VeteColors extends ThemeExtension<_VeteColors> { ... } // Privada

// Helper público
VeteColors veteColorsOf(BuildContext context) {
  return Theme.of(context).extension<_VeteColors>()!;
}

// Uso (más verboso)
Container(color: veteColorsOf(context).background);
```

**Justificación para clase pública:**
1. **Idiomático con ThemeExtension**: Material Design expone `ColorScheme` públicamente
2. **No agrega abstracción innecesaria**: Los helpers no aportan valor si solo delegan a `Theme.of(context)`
3. **Performance**: Evita call stack extra (helper → extension)

### 6.2 Tokens — ¿Classes Abstractas o Top-Level Constants?

**Decisión: Mantener Abstract Classes**

```dart
// lib/core/ui/tokens/vete_spacing.dart
abstract class VeteSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  // ...
}

// Uso
Padding(padding: EdgeInsets.all(VeteSpacing.lg))
```

**Alternativa rechazada:**
```dart
// Top-level constants
const double veteSpacingXs = 4.0;
const double veteSpacingSm = 8.0;
// ...

// Uso
Padding(padding: EdgeInsets.all(veteSpacingLg))
```

**Justificación para abstract class:**
1. **Namespace claro**: `VeteSpacing.xs` es más legible que `veteSpacingXs`
2. **Agrupación conceptual**: Los valores relacionados están juntos
3. **Convención de Material**: `EdgeInsets`, `BorderRadius`, `FontWeight` son clases con constants estáticas
4. **Evita contaminación del namespace global**: Sin top-level constants en el scope

### 6.3 Widgets — Constructores Const

**Decisión: TODOS los widgets Vete tienen constructores `const`**

```dart
class VeteAppBar extends StatelessWidget implements PreferredSizeWidget {
  const VeteAppBar({super.key, required this.title, ...});
}

class VeteCard extends StatelessWidget {
  const VeteCard({super.key, required this.child, ...});
}

class VeteChip extends StatelessWidget {
  const VeteChip({super.key, required this.label, ...});
}
```

**Justificación:**
- **Performance**: Const widgets se crean una sola vez en compile-time
- **Flutter best practice**: Todos los widgets sin estado mutable deben ser const
- **Lint compliance**: `prefer_const_constructors` de `flutter_lints`

---

## 7. Decisión 6: Orden de Implementación y Dependencias

### 7.1 Grafo de Dependencias

```
                  ┌─────────────┐
                  │ Fase 1      │
                  │ Foundation  │
                  └──────┬──────┘
                         │
        ┌────────────────┼────────────────┐
        │                │                │
        ▼                ▼                ▼
  VeteColors      VeteSpacing       VeteRadii
     (1)              (2)              (2)
        │                │                │
        └────────────────┴────────────────┘
                         │
                         ▼
                  ┌─────────────┐
                  │ Fase 2      │
                  │ Theme       │
                  └──────┬──────┘
                         │
                         ▼
         pubspec.yaml (4) + AppTheme (5)
                         │
        ┌────────────────┴────────────────┐
        │                                 │
        ▼                                 ▼
  ┌─────────────┐                 ┌─────────────┐
  │ Fase 3      │                 │ Fase 4      │
  │ Widgets     │                 │ Assets      │
  └──────┬──────┘                 └──────┬──────┘
         │                                │
         ├──VeteAppBar (6)                ├──Crear dir (10)
         ├──VeteCard (7)                  └──Copiar logo (11)
         └──VeteChip (8)                  
         │
         └─────────────┬──────────────────┘
                       │
                       ▼
              ┌─────────────────┐
              │ Fase 5          │
              │ Migración       │
              │ Widgets         │
              └────────┬────────┘
                       │
                       ├──MascotaDetailHeader (12)
                       └──MascotaInfoCard (13)
                       │
                       ▼
              ┌─────────────────┐
              │ Fase 6          │
              │ Migración       │
              │ Páginas         │
              └────────┬────────┘
                       │
                       ├──mascotas_page (14)
                       ├──mascota_detail_page (15)
                       ├──mascota_form_page (16)
                       ├──propietarios_page (17)
                       └──propietario_form_page (18)
```

### 7.2 Tareas Detalladas (24 Total)

#### FASE 1: Foundation (3 tareas + 2 tests)

**Tarea 1: VeteColors**
- **Archivo**: `lib/core/ui/tokens/vete_colors.dart`
- **Acción**: CREATE
- **Contenido**: Clase VeteColors con 13 colores (REQ-001)
- **Dependencias**: Ninguna
- **Test**: `test/core/ui/tokens/vete_colors_test.dart` (Tarea 1.1)

**Tarea 2: VeteSpacing + VeteRadii**
- **Archivos**:
  - `lib/core/ui/tokens/vete_spacing.dart`
  - `lib/core/ui/tokens/vete_radii.dart`
- **Acción**: CREATE
- **Contenido**: Abstract classes con constants (REQ-002)
- **Dependencias**: Ninguna
- **Test**: `test/core/ui/tokens/design_tokens_test.dart` (Tarea 2.1)

**Tarea 3: Barrel file tokens**
- **Archivo**: `lib/core/ui/tokens/tokens.dart`
- **Acción**: CREATE
- **Contenido**: Export vete_colors, vete_spacing, vete_radii
- **Dependencias**: Tarea 1, 2

---

#### FASE 2: Theme (2 tareas + 1 test)

**Tarea 4: Actualizar pubspec.yaml**
- **Archivo**: `pubspec.yaml`
- **Acción**: MODIFY
- **Cambios**:
  - Agregar `google_fonts: ^6.2.1` en dependencies
  - Agregar `assets/images/` en flutter.assets
- **Dependencias**: Ninguna

**Tarea 5: AppTheme.darkTheme**
- **Archivo**: `lib/core/ui/app_theme.dart`
- **Acción**: CREATE
- **Contenido**: Clase AppTheme con factory darkTheme (REQ-003)
- **Dependencias**: Tarea 1, 2, 4
- **Test**: `test/core/ui/app_theme_test.dart` (Tarea 5.1)

---

#### FASE 3: Widgets Base (4 tareas + 3 tests)

**Tarea 6: VeteAppBar**
- **Archivo**: `lib/core/ui/widgets/vete_app_bar.dart`
- **Acción**: CREATE
- **Contenido**: VeteAppBar widget (REQ-004)
- **Dependencias**: Tarea 1, 2, 4 (necesita assets configurados)
- **Test**: `test/core/ui/widgets/vete_app_bar_test.dart` (Tarea 6.1)

**Tarea 7: VeteCard**
- **Archivo**: `lib/core/ui/widgets/vete_card.dart`
- **Acción**: CREATE
- **Contenido**: VeteCard widget (REQ-005)
- **Dependencias**: Tarea 1, 2
- **Test**: `test/core/ui/widgets/vete_card_test.dart` (Tarea 7.1)

**Tarea 8: VeteChip**
- **Archivo**: `lib/core/ui/widgets/vete_chip.dart`
- **Acción**: CREATE
- **Contenido**: VeteChip widget (REQ-006)
- **Dependencias**: Tarea 1, 2
- **Test**: `test/core/ui/widgets/vete_chip_test.dart` (Tarea 8.1)

**Tarea 9: Barrel file widgets**
- **Archivo**: `lib/core/ui/widgets/widgets.dart`
- **Acción**: CREATE
- **Contenido**: Export vete_app_bar, vete_card, vete_chip
- **Dependencias**: Tarea 6, 7, 8

---

#### FASE 4: Assets (2 tareas)

**Tarea 10: Crear directorio assets/images/**
- **Acción**: CREATE DIRECTORY
- **Path**: `assets/images/`
- **Dependencias**: Tarea 4 (pubspec ya actualizado)

**Tarea 11: Copiar logo_veterinaria.png**
- **Acción**: COPY FILE (manual — usuario proporciona)
- **Path**: `assets/images/logo_veterinaria.png`
- **Dependencias**: Tarea 10
- **Nota**: Usuario debe proporcionar el logo antes de esta tarea

---

#### FASE 5: Migración Widgets (2 tareas)

**Tarea 12: MascotaDetailHeader**
- **Archivo**: `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart`
- **Acción**: MODIFY
- **Cambios**: Reemplazar `Colors.green.shade100` con VeteChip (REQ-008)
- **Dependencias**: Tarea 8 (VeteChip)

**Tarea 13: MascotaInfoCard**
- **Archivo**: `lib/features/mascotas/presentation/widgets/mascota_info_card.dart`
- **Acción**: MODIFY
- **Cambios**: Unificar borderRadius a VeteRadii.md (REQ-009)
- **Dependencias**: Tarea 2 (VeteRadii)

---

#### FASE 6: Migración Páginas (5 tareas)

**Tarea 14: mascotas_page.dart**
- **Archivo**: `lib/features/mascotas/presentation/pages/mascotas_page.dart`
- **Acción**: MODIFY
- **Cambios**: Reemplazar AppBar con VeteAppBar
- **Dependencias**: Tarea 6 (VeteAppBar)

**Tarea 15: mascota_detail_page.dart**
- **Archivo**: `lib/features/mascotas/presentation/pages/mascota_detail_page.dart`
- **Acción**: MODIFY
- **Cambios**: Eliminar 4 AppBars duplicados, reemplazar con VeteAppBar
- **Dependencias**: Tarea 6 (VeteAppBar)

**Tarea 16: mascota_form_page.dart**
- **Archivo**: `lib/features/mascotas/presentation/pages/mascota_form_page.dart`
- **Acción**: MODIFY
- **Cambios**: Reemplazar AppBar con VeteAppBar
- **Dependencias**: Tarea 6 (VeteAppBar)

**Tarea 17: propietarios_page.dart**
- **Archivo**: `lib/features/propietarios/presentation/pages/propietarios_page.dart`
- **Acción**: MODIFY
- **Cambios**: Reemplazar AppBar con VeteAppBar
- **Dependencias**: Tarea 6 (VeteAppBar)

**Tarea 18: propietario_form_page.dart**
- **Archivo**: `lib/features/propietarios/presentation/pages/propietario_form_page.dart`
- **Acción**: MODIFY
- **Cambios**: Reemplazar AppBar con VeteAppBar
- **Dependencias**: Tarea 6 (VeteAppBar)

---

### 7.3 Totales

- **Código principal**: 18 tareas
- **Tests**: 6 tareas
- **Total**: 24 tareas

### 7.4 Estrategia de Ejecución

**Orden estricto por fases** (respeta dependencias):

1. **Fase 1 completa** (Foundation) — 3 tareas + 2 tests
2. **Fase 2 completa** (Theme) — 2 tareas + 1 test
3. **Fase 3 completa** (Widgets Base) — 4 tareas + 3 tests
4. **Fase 4 completa** (Assets) — 2 tareas
5. **Fase 5 completa** (Migración Widgets) — 2 tareas
6. **Fase 6 completa** (Migración Páginas) — 5 tareas

**Dentro de cada fase**, las tareas pueden ejecutarse **en paralelo** si no tienen dependencias entre sí. Ejemplo:
- Fase 1: VeteColors (1) DEBE completarse antes de Barrel file (3)
- Fase 6: Las 5 tareas de páginas pueden ejecutarse en paralelo

---

## 8. Decisión 7: Convenciones de Código

### 8.1 Orden de Imports

Seguir [Effective Dart](https://dart.dev/guides/language/effective-dart/style#ordering):

```dart
// 1. Dart SDK
import 'dart:async';
import 'dart:convert';

// 2. Flutter SDK
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 3. External packages (alfabéticamente)
import 'package:google_fonts/google_fonts.dart';

// 4. Internal packages (project code, alfabéticamente)
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

// 5. Relative imports (último)
import '../widgets/mascota_card.dart';
import 'mascota_detail_page.dart';
```

**Enforcement**: Configurar `flutter_lints` (ya incluido en proyecto).

### 8.2 Documentación (Dartdoc)

**Todos los widgets públicos** deben tener documentación con:
1. **Descripción breve** (qué hace)
2. **Ejemplo de uso** (bloque `///`)
3. **Parámetros** (documentados si no son obvios)

**Ejemplo:**

```dart
/// AppBar reutilizable con branding Vete (logo + título).
///
/// Muestra el logo de la veterinaria a la izquierda seguido del [title].
/// El parámetro [leading] se deja libre para que Flutter maneje automáticamente
/// el botón de retroceso en rutas navegables.
///
/// Ejemplo:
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
  /// Título mostrado en el AppBar.
  final String title;

  /// Acciones opcionales mostradas a la derecha (ej: IconButton).
  final List<Widget>? actions;

  /// Color de fondo del AppBar.
  /// 
  /// Si es `null`, usa `VeteColors.surface` del tema actual.
  final Color? backgroundColor;

  /// Controla si se muestra el logo de la veterinaria.
  /// 
  /// Por defecto es `true`. Establecer en `false` para pantallas sin branding.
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
    // ...
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
```

**Nivel de detalle:**
- **Classes públicas**: OBLIGATORIO dartdoc + ejemplo
- **Parámetros privados**: Opcional (solo si no es obvio)
- **Methods privados**: Opcional (solo si lógica compleja)

### 8.3 Naming Conventions

#### 8.3.1 Widgets

**Prefijo `Vete`** para todos los widgets del design system:
- ✅ `VeteAppBar`, `VeteCard`, `VeteChip`
- ❌ `AppBar`, `Card`, `Chip` (colisiona con Material)

#### 8.3.2 Tokens

**PascalCase** para classes, **camelCase** para properties:
- ✅ `VeteSpacing.lg`, `VeteRadii.md`, `VeteColors.dark()`
- ❌ `VeteSpacing.LG`, `vete_spacing.lg`

#### 8.3.3 Tests

**Patrón `{nombre}_test.dart`**:
- ✅ `vete_app_bar_test.dart`
- ❌ `vete_app_bar.test.dart`, `test_vete_app_bar.dart`

#### 8.3.4 Archivos

**snake_case** para todos los archivos:
- ✅ `vete_colors.dart`, `mascota_detail_page.dart`
- ❌ `VeteColors.dart`, `MascotaDetailPage.dart`

---

## 9. Decisión 8: Testing Strategy Detallada

### 9.1 Cobertura por Capa

| Capa | Tipo de Test | Cobertura Mínima |
|------|--------------|------------------|
| **Tokens** (VeteColors, VeteSpacing, VeteRadii) | Unit Tests | 100% — valores exactos |
| **Theme** (AppTheme) | Unit Tests | ThemeData configuración correcta |
| **Widgets** (VeteAppBar, VeteCard, VeteChip) | Widget Tests | Renderizado + parámetros |
| **Páginas Migradas** | Manual Testing | Verificación visual |

### 9.2 Tests Unitarios (Tokens)

**Archivo**: `test/core/ui/tokens/vete_colors_test.dart`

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
      final modified = colors.copyWith(primary: Colors.red);
      
      expect(modified.primary, Colors.red);
      expect(modified.background, colors.background); // Sin cambio
      expect(modified.accent, colors.accent); // Sin cambio
    });

    test('lerp interpola colores correctamente', () {
      final lightColors = colors.copyWith(background: Colors.white);
      final halfway = colors.lerp(lightColors, 0.5) as VeteColors;
      
      // Verificar interpolación (mitad entre #181820 y #FFFFFF)
      expect(halfway.background, isNot(colors.background));
      expect(halfway.background, isNot(Colors.white));
    });
  });
}
```

**Archivo**: `test/core/ui/tokens/design_tokens_test.dart`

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

### 9.3 Widget Tests (Componentes)

**Archivo**: `test/core/ui/widgets/vete_app_bar_test.dart`

Ver sección 4.4.2 para implementación completa.

**Archivo**: `test/core/ui/widgets/vete_card_test.dart`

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
          VeteCard(
            child: const Text('Test Content'),
          ),
        ),
      );

      expect(find.text('Test Content'), findsOneWidget);
    });

    testWidgets('usa VeteRadii.md como borderRadius', (tester) async {
      await tester.pumpWidget(
        wrapWithMaterialApp(
          VeteCard(
            child: const Text('Test'),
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
          VeteCard(
            padding: testPadding,
            child: const Text('Test'),
          ),
        ),
      );

      final padding = tester.widget<Padding>(find.byType(Padding).first);
      expect(padding.padding, testPadding);
    });
  });
}
```

**Archivo**: `test/core/ui/widgets/vete_chip_test.dart`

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
  });
}
```

### 9.4 Test Helpers Compartidos

**Archivo**: `test/helpers/widget_test_helpers.dart`

Ver sección 4.4.1 para implementación completa.

### 9.5 Testing de Páginas Migradas

**NO se requieren tests automáticos** para las páginas migradas en Fase 6.

**Estrategia: Manual Testing**

Checklist de verificación visual (ejecutar `flutter run -d chrome`):

- [ ] **mascotas_page.dart**: VeteAppBar con logo + título "Mascotas"
- [ ] **mascota_detail_page.dart**: VeteAppBar con logo + título dinámico (nombre mascota) + menu actions
- [ ] **mascota_form_page.dart**: VeteAppBar con logo + título "Nueva Mascota" / "Editar Mascota"
- [ ] **propietarios_page.dart**: VeteAppBar con logo + título "Propietarios"
- [ ] **propietario_form_page.dart**: VeteAppBar con logo + título "Nuevo Propietario" / "Editar Propietario"
- [ ] **MascotaDetailHeader**: Chip de estado usa VeteChip (color success/error)
- [ ] **MascotaInfoCard**: BorderRadius unificado a 12px

---

## 10. Decisión 9: Data Flow y Migración

### 10.1 Data Flow de Tema

```
main.dart
   │
   └─> MaterialApp.router(theme: AppTheme.darkTheme)
          │
          ├─> Theme.of(context) disponible en TODA la app
          │
          ├─> ColorScheme extraído automáticamente
          │   └─> Usado por Material widgets (ElevatedButton, etc.)
          │
          └─> VeteColors extension accesible vía:
              Theme.of(context).extension<VeteColors>()!
```

**Implicación**: Una vez configurado `main.dart`, todos los widgets tienen acceso a VeteColors sin configuración adicional.

### 10.2 Migración sin Breaking Changes

**Estrategia**: Migración incremental — las páginas nuevas usan VeteAppBar, las viejas mantienen AppBar hasta Fase 6.

**Riesgo mitigado**: No hay "big bang" — cada commit migra una página, reduciendo superficie de error.

### 10.3 Rollback Plan

Si hay problemas críticos en producción:

1. **Revertir main.dart**: Cambiar `AppTheme.darkTheme` a `ThemeData.dark()`
2. **Resultado**: La app vuelve a tema Material default
3. **Widgets Vete**: Permanecen en codebase pero no afectan visualmente (usan fallback a ColorScheme)

**Tiempo de rollback**: < 5 minutos (un commit revert).

---

## 11. Conclusión

### 11.1 Resumen de Decisiones

| Decisión | Elección | Rationale |
|----------|----------|-----------|
| Estructura de carpetas | `tokens/` y `widgets/` subcarpetas | Escalabilidad, separación de concerns |
| Barrel files | SÍ en `tokens/` y `widgets/` | Imports limpios, facilita crecimiento |
| Mocks de assets | WidgetPredicate sin asset real | Tests rápidos, detecta errores de path |
| Google Fonts | Runtime download (MVP) | Simple, suficiente para desarrollo |
| VeteColors visibilidad | Público | Idiomático con ThemeExtension |
| Tokens estructura | Abstract classes | Namespace claro, convención Material |
| Orden de implementación | 6 fases, 24 tareas | Respeta dependencias, permite paralelismo |
| Documentación | Dartdoc obligatorio en widgets | Mantenibilidad a largo plazo |
| Testing strategy | Unit + Widget tests, sin tests de páginas | Cubre lógica crítica, manual para UI |

### 11.2 Archivos a Crear

**Nuevos archivos (18):**
1. `lib/core/ui/tokens/vete_colors.dart`
2. `lib/core/ui/tokens/vete_spacing.dart`
3. `lib/core/ui/tokens/vete_radii.dart`
4. `lib/core/ui/tokens/tokens.dart`
5. `lib/core/ui/widgets/vete_app_bar.dart`
6. `lib/core/ui/widgets/vete_card.dart`
7. `lib/core/ui/widgets/vete_chip.dart`
8. `lib/core/ui/widgets/widgets.dart`
9. `lib/core/ui/app_theme.dart`
10. `test/core/ui/tokens/vete_colors_test.dart`
11. `test/core/ui/tokens/design_tokens_test.dart`
12. `test/core/ui/app_theme_test.dart`
13. `test/core/ui/widgets/vete_app_bar_test.dart`
14. `test/core/ui/widgets/vete_card_test.dart`
15. `test/core/ui/widgets/vete_chip_test.dart`
16. `test/helpers/widget_test_helpers.dart`
17. `assets/images/` (directorio)
18. `assets/images/logo_veterinaria.png` (proporcionado por usuario)

**Archivos modificados (8):**
1. `pubspec.yaml`
2. `lib/main.dart` (configurar AppTheme.darkTheme)
3. `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart`
4. `lib/features/mascotas/presentation/widgets/mascota_info_card.dart`
5. `lib/features/mascotas/presentation/pages/mascotas_page.dart`
6. `lib/features/mascotas/presentation/pages/mascota_detail_page.dart`
7. `lib/features/mascotas/presentation/pages/mascota_form_page.dart`
8. `lib/features/propietarios/presentation/pages/propietarios_page.dart`
9. `lib/features/propietarios/presentation/pages/propietario_form_page.dart`

### 11.3 Riesgos Identificados

| Riesgo | Mitigación |
|--------|------------|
| Logo no contrasta con fondo oscuro | Usuario debe validar asset antes de Tarea 11 |
| Google Fonts no carga en producción | Fallback automático a fuente del sistema |
| Tests fallan por asset bundle | Usar WidgetPredicate (no requiere asset real) |
| Migración de páginas rompe navegación | Migrar una página a la vez, probar localmente |
| VeteColors no accesible en build() | Documentar pattern: `Theme.of(context).extension<VeteColors>()!` |

### 11.4 Ready for Tasks Phase

✅ **Todas las decisiones técnicas resueltas**  
✅ **Estructura de archivos definida**  
✅ **Orden de implementación establecido**  
✅ **Testing strategy clara**  
✅ **Convenciones de código documentadas**

**Siguiente fase**: `sdd-tasks` — generar 24 tareas implementables a partir de este diseño.
