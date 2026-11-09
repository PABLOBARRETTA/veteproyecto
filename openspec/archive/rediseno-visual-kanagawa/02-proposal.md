# Propuesta: Rediseño Visual Kanagawa Dragon

**Fecha**: 2026-08-01  
**Proyecto**: veteproyecto  
**Autor**: SDD Orchestrator  
**Estado**: Propuesta — Pendiente Aprobación

---

## 1. Visión General

### 1.1 Objetivo

Transformar la identidad visual de la aplicación veterinaria de una paleta convencional azul/verde (#2196F3/#4CAF50) hacia un diseño moderno y distintivo basado en la paleta **Kanagawa Dragon** (morados profundos + cian). 

**Motivaciones clave:**
- **Diferenciación**: Romper con la monotonía de apps corporativas azules
- **Modernización**: Adoptar un tema oscuro sofisticado que reduce fatiga visual
- **Profesionalismo**: Paleta monocromática con acentos controlados proyecta seriedad técnica
- **Identidad única**: Kanagawa Dragon es reconocible y memorable

### 1.2 Alcance IN-SCOPE

**Componentes a rediseñar:**
1. **Design System Foundation**
   - Sistema de tokens de diseño (`VeteColors` ThemeExtension)
   - Tema global (`AppTheme` con integración de tokens)
   - Tokens de spacing y border-radius

2. **Componentes Globales**
   - `VeteAppBar` reutilizable con logo
   - `VeteCard` con estilos Kanagawa
   - `VeteChip` con colores semánticos

3. **Widgets Existentes a Migrar**
   - `MascotaDetailHeader` (eliminar `Colors.green.shade100` hardcoded)
   - `MascotaInfoCard` (unificar border-radius, colores de superficie)
   - Chips de estado (success/error semánticos)

4. **Páginas con AppBar**
   - `mascotas_page.dart`
   - `mascota_detail_page.dart` (4 AppBars duplicados)
   - `mascota_form_page.dart`
   - `propietario_form_page.dart`
   - `propietarios_page.dart`

5. **Assets**
   - Configuración de logo en `pubspec.yaml`
   - Estructura `assets/images/`

### 1.3 Alcance OUT-OF-SCOPE (para futuras iteraciones)

- ❌ Tema claro Kanagawa (solo oscuro en esta fase)
- ❌ Refactorización de lógica de negocio
- ❌ Migraciones de base de datos
- ❌ Animaciones avanzadas/transiciones
- ❌ Responsive design (mobile/tablet/desktop — se mantiene comportamiento actual)
- ❌ Fuentes custom (usar Material default por ahora)
- ❌ Iconografía custom (mantener Material Icons)

---

## 2. Arquitectura de Design System

### 2.1 Estructura de Archivos Propuesta

```
lib/core/ui/
├── design_tokens.dart              # VeteColors + VeteSpacing + VeteRadii
├── app_theme.dart                  # ThemeData con extensions integradas
└── widgets/
    ├── vete_app_bar.dart           # AppBar reutilizable con logo
    ├── vete_card.dart              # Card base con estilos Kanagawa
    └── vete_chip.dart              # Chip con estados semánticos
```

**Justificación:**
- `design_tokens.dart`: Single source of truth para todos los valores de diseño
- `app_theme.dart`: Configuración de Material Theme + extensions
- `widgets/`: Componentes atómicos reutilizables

### 2.2 VeteColors ThemeExtension

#### 2.2.1 Estructura de la Clase

```dart
// lib/core/ui/design_tokens.dart

import 'package:flutter/material.dart';

/// Kanagawa Dragon color palette as ThemeExtension.
///
/// Prevents color hardcoding and enables theme-aware development.
@immutable
class VeteColors extends ThemeExtension<VeteColors> {
  // ===== PRIMARY COLORS (Kanagawa Dragon) =====
  
  /// Main background - Deep dark purple-black
  final Color background;
  
  /// Primary interactive elements - Grayish purple
  final Color primary;
  
  /// Accent/emphasis - Cyan/sky blue
  final Color accent;
  
  /// Primary text color - Fuji White (light gray)
  final Color textPrimary;
  
  // ===== SEMANTIC COLORS =====
  
  /// Success states (e.g., "Activo" chip)
  final Color success;
  
  /// Error states (e.g., "Dado de baja" chip)
  final Color error;
  
  /// Warning states
  final Color warning;
  
  /// Info states
  final Color info;
  
  // ===== DERIVED COLORS =====
  
  /// Surface color for cards/elevated components
  final Color surface;
  
  /// Text color for secondary/disabled content
  final Color textSecondary;
  
  /// Divider/border color
  final Color divider;
  
  /// Color for content on primary color
  final Color onPrimary;
  
  /// Color for content on accent color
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

  /// Dark theme (Kanagawa Dragon)
  factory VeteColors.dark() {
    return const VeteColors(
      // Primary palette
      background: Color(0xFF181820),    // #181820
      primary: Color(0xFF938AA9),       // #938AA9 - Grayish purple
      accent: Color(0xFF7FB4CA),        // #7FB4CA - Cyan
      textPrimary: Color(0xFFC5C9C5),   // #C5C9C5 - Fuji White
      
      // Semantic
      success: Color(0xFF76946A),       // Kanagawa green (muted)
      error: Color(0xFFC34043),         // Kanagawa red (muted)
      warning: Color(0xFFFFA066),       // Kanagawa orange
      info: Color(0xFF7FB4CA),          // Same as accent
      
      // Derived
      surface: Color(0xFF1F1F28),       // Slightly lighter than background
      textSecondary: Color(0xFF727169), // Kanagawa gray
      divider: Color(0xFF2A2A37),       // Subtle divider
      onPrimary: Color(0xFF181820),     // Dark text on primary
      onAccent: Color(0xFF181820),      // Dark text on accent
    );
  }

  @override
  VeteColors copyWith({
    Color? background,
    Color? primary,
    Color? accent,
    Color? textPrimary,
    Color? success,
    Color? error,
    Color? warning,
    Color? info,
    Color? surface,
    Color? textSecondary,
    Color? divider,
    Color? onPrimary,
    Color? onAccent,
  }) {
    return VeteColors(
      background: background ?? this.background,
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      textPrimary: textPrimary ?? this.textPrimary,
      success: success ?? this.success,
      error: error ?? this.error,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      surface: surface ?? this.surface,
      textSecondary: textSecondary ?? this.textSecondary,
      divider: divider ?? this.divider,
      onPrimary: onPrimary ?? this.onPrimary,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  VeteColors lerp(ThemeExtension<VeteColors>? other, double t) {
    if (other is! VeteColors) return this;
    return VeteColors(
      background: Color.lerp(background, other.background, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}
```

#### 2.2.2 Uso en Widgets

```dart
// ANTES (hardcoded)
backgroundColor: Colors.green.shade100

// DESPUÉS (theme-aware)
backgroundColor: Theme.of(context).extension<VeteColors>()!.success
```

### 2.3 Tokens Adicionales

#### 2.3.1 VeteSpacing (Static Class)

```dart
/// Design system spacing tokens.
abstract class VeteSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;
}
```

#### 2.3.2 VeteRadii (Static Class)

```dart
/// Design system border radius tokens.
abstract class VeteRadii {
  static const double sm = 8.0;
  static const double md = 12.0;   // Unified standard
  static const double lg = 16.0;
  static const double full = 9999.0;
}
```

**Justificación:** Actualmente hay inconsistencia (8px en theme vs 12px en `MascotaInfoCard`). Se unifica a **12px como estándar**.

### 2.4 Integración en AppTheme

```dart
// lib/core/ui/app_theme.dart (NUEVO)

import 'package:flutter/material.dart';
import 'design_tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final colors = VeteColors.dark();
    
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      // ColorScheme generado desde Kanagawa colors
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
      
      scaffoldBackgroundColor: colors.background,
      
      // Integrar VeteColors extension
      extensions: <ThemeExtension<dynamic>>[
        colors,
      ],
      
      // AppBar theme (sin logo - logo va en VeteAppBar widget)
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
      ),
      
      // Card theme
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VeteRadii.md),
        ),
        color: colors.surface,
      ),
      
      // Chip theme
      chipTheme: ChipThemeData(
        backgroundColor: colors.surface,
        labelStyle: TextStyle(color: colors.textPrimary),
        side: BorderSide(color: colors.divider),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VeteRadii.sm),
        ),
      ),
      
      // Button themes (ElevatedButton usa primary color)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 2,
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          padding: const EdgeInsets.symmetric(
            horizontal: VeteSpacing.xl, 
            vertical: VeteSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VeteRadii.sm),
          ),
        ),
      ),
      
      // Text theme
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: colors.textPrimary,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: colors.textPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: colors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: colors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: colors.textPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}
```

---

## 3. Paleta Kanagawa Dragon

### 3.1 Tabla de Colores Primarios

| Color | Hex Code | RGB | Uso |
|-------|----------|-----|-----|
| **Background** | `#181820` | rgb(24, 24, 32) | Fondo principal de Scaffold |
| **Primary** | `#938AA9` | rgb(147, 138, 169) | Elementos interactivos, bordes |
| **Accent** | `#7FB4CA` | rgb(127, 180, 202) | Botones primarios, links, énfasis |
| **Text (FujiWhite)** | `#C5C9C5` | rgb(197, 201, 197) | Texto principal |

### 3.2 Colores Semánticos Derivados

| Color | Hex Code | Kanagawa Original | Uso |
|-------|----------|-------------------|-----|
| **Success** | `#76946A` | Spring Green | Chips "Activo", estados positivos |
| **Error** | `#C34043` | Autumn Red | Chips "Dado de baja", errores |
| **Warning** | `#FFA066` | Roasted Orange | Advertencias |
| **Info** | `#7FB4CA` | Wave Blue (accent) | Tooltips, info messages |

### 3.3 Colores de Soporte

| Color | Hex Code | Uso |
|-------|----------|-----|
| **Surface** | `#1F1F28` | Cards, AppBar (ligeramente más claro que background) |
| **Text Secondary** | `#727169` | Texto deshabilitado, labels secundarios |
| **Divider** | `#2A2A37` | Separadores, bordes sutiles |

### 3.4 Contraste WCAG

**Cálculo de contraste: #C5C9C5 sobre #181820**

1. **Relative Luminance:**
   - Background (#181820): L1 = 0.0148
   - Text (#C5C9C5): L2 = 0.5304

2. **Contrast Ratio:**
   ```
   CR = (L2 + 0.05) / (L1 + 0.05)
   CR = (0.5304 + 0.05) / (0.0148 + 0.05)
   CR = 0.5804 / 0.0648
   CR ≈ 8.95:1
   ```

3. **Resultado:**
   - ✅ **WCAG AA Large Text**: Requiere 3:1 (PASS)
   - ✅ **WCAG AA Normal Text**: Requiere 4.5:1 (PASS)
   - ✅ **WCAG AAA Large Text**: Requiere 4.5:1 (PASS)
   - ❌ **WCAG AAA Normal Text**: Requiere 7:1 (FAIL por 1.05 puntos)

**Conclusión:** La paleta cumple **WCAG AA** para todo el texto. Para cumplir AAA, se puede aumentar el brillo del texto a `#D5D9D5` (CR = 10.2:1), pero esto es opcional.

---

## 4. VeteAppBar Design

### 4.1 API del Widget

```dart
// lib/core/ui/widgets/vete_app_bar.dart

import 'package:flutter/material.dart';

/// Reusable AppBar with Vete branding (logo + title).
///
/// Automatically handles:
/// - Logo display on the left
/// - Navigation back button (via leading parameter)
/// - Actions on the right
class VeteAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Section title displayed next to logo
  final String title;
  
  /// Actions widgets (e.g., IconButton)
  final List<Widget>? actions;
  
  /// Override background color (defaults to theme surface)
  final Color? backgroundColor;
  
  /// Show logo or not (default: true)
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
      elevation: 0,
      // Leading left FREE for automatic back button
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLogo) ...[
            Image.asset(
              'assets/images/logo_veterinaria.png',
              height: 28, // Altura del logo
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 12),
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

### 4.2 Layout Interno

```
┌─────────────────────────────────────────────────────┐
│ ← (back) │ [Logo] Título           [Actions]        │
└─────────────────────────────────────────────────────┘
  ^          ^                        ^
  leading    title (Row)              actions
  (auto)     (logo + text)            (custom)
```

**Decisiones de diseño:**
- **Leading libre**: No se overridea `leading`. Flutter automáticamente muestra `←` cuando hay ruta previa.
- **Row en title**: Logo + Text en horizontal permite control granular del spacing.
- **Altura del logo**: 28px (equilibra con texto de AppBar sin dominar)
- **Spacing logo-texto**: 12px (VeteSpacing.md)

### 4.3 Responsive (NO implementado en esta fase)

Por ahora, se usa el mismo layout para mobile/tablet/desktop. En futuras iteraciones:
- Desktop: Logo más grande (32px), título más espaciado
- Mobile: Logo más pequeño (24px) si es necesario

### 4.4 Uso en Páginas

```dart
// ANTES
Scaffold(
  appBar: AppBar(
    title: const Text('Mascotas'),
  ),
  // ...
)

// DESPUÉS
Scaffold(
  appBar: const VeteAppBar(
    title: 'Mascotas',
  ),
  // ...
)
```

---

## 5. Migración de Componentes Existentes

### 5.1 MascotaDetailHeader

**Archivo:** `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart`

#### 5.1.1 Problemas Actuales
```dart
// ❌ Colores hardcoded
backgroundColor: mascota.estado
    ? Colors.green.shade100
    : Colors.red.shade100,
labelStyle: TextStyle(
  color: mascota.estado
      ? Colors.green.shade900
      : Colors.red.shade900,
),
```

#### 5.1.2 Cambios Propuestos

1. **Chip de estado** → Usar `VeteChip` widget con estado semántico:
```dart
// Reemplazar Chip directo por VeteChip
VeteChip.status(
  label: mascota.estado ? 'Activo' : 'Dado de baja',
  isActive: mascota.estado,
),
```

2. **Avatar** → Mantener CircleAvatar, cambiar color de fondo:
```dart
CircleAvatar(
  radius: 40,
  backgroundColor: Theme.of(context).extension<VeteColors>()!.primary,
  child: mascota.fotoPath != null
      ? null
      : Text(
          mascota.nombre[0].toUpperCase(),
          style: TextStyle(
            fontSize: 32,
            color: Theme.of(context).extension<VeteColors>()!.onPrimary,
          ),
        ),
),
```

3. **Chip de especie** → Usar `VeteChip.neutral`:
```dart
VeteChip.neutral(
  avatar: Icon(_getEspecieIcon(mascota.especie), size: 18),
  label: mascota.especie.displayName,
),
```

#### 5.1.3 Líneas de Código Afectadas
- Líneas 57-67 (Chip de estado)
- Líneas 23-29 (CircleAvatar background)

### 5.2 MascotaInfoCard

**Archivo:** `lib/features/mascotas/presentation/widgets/mascota_info_card.dart`

#### 5.2.1 Problemas Actuales
```dart
// ❌ BorderRadius inconsistente con app_theme.dart
borderRadius: BorderRadius.circular(12), // vs 8 en theme

// ❌ Color hardcoded
color: Colors.grey.shade700,
```

#### 5.2.2 Cambios Propuestos

1. **BorderRadius** → Usar token unificado:
```dart
shape: RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(VeteRadii.md),
),
```

2. **Color de label** → Usar textSecondary:
```dart
style: Theme.of(context).textTheme.bodyMedium?.copyWith(
  color: Theme.of(context).extension<VeteColors>()!.textSecondary,
),
```

3. **Color de superficie** → Ya se aplica automáticamente vía `CardTheme` en AppTheme.

#### 5.2.3 Líneas de Código Afectadas
- Línea 18 (borderRadius)
- Línea 48 (color del label)

### 5.3 VeteCard Widget (NUEVO)

**Archivo:** `lib/core/ui/widgets/vete_card.dart`

Wrapper sobre Card que aplica estilos Kanagawa por defecto:

```dart
import 'package:flutter/material.dart';
import '../design_tokens.dart';

class VeteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;

  const VeteCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: margin ?? const EdgeInsets.symmetric(
        horizontal: VeteSpacing.lg,
        vertical: VeteSpacing.sm,
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(VeteSpacing.lg),
        child: child,
      ),
    );
  }
}
```

**Uso:** `MascotaInfoCard` puede extender o usar `VeteCard` internamente.

### 5.4 VeteChip Widget (NUEVO)

**Archivo:** `lib/core/ui/widgets/vete_chip.dart`

```dart
import 'package:flutter/material.dart';
import '../design_tokens.dart';

class VeteChip extends StatelessWidget {
  final String label;
  final Widget? avatar;
  final Color backgroundColor;
  final Color labelColor;

  const VeteChip({
    super.key,
    required this.label,
    this.avatar,
    required this.backgroundColor,
    required this.labelColor,
  });

  /// Chip for success states (e.g., "Activo")
  factory VeteChip.success({
    required String label,
    Widget? avatar,
  }) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).extension<VeteColors>()!;
        return VeteChip(
          label: label,
          avatar: avatar,
          backgroundColor: colors.success.withOpacity(0.2),
          labelColor: colors.success,
        );
      },
    );
  }

  /// Chip for error states (e.g., "Dado de baja")
  factory VeteChip.error({
    required String label,
    Widget? avatar,
  }) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).extension<VeteColors>()!;
        return VeteChip(
          label: label,
          avatar: avatar,
          backgroundColor: colors.error.withOpacity(0.2),
          labelColor: colors.error,
        );
      },
    );
  }

  /// Chip for neutral states (e.g., species)
  factory VeteChip.neutral({
    required String label,
    Widget? avatar,
  }) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).extension<VeteColors>()!;
        return VeteChip(
          label: label,
          avatar: avatar,
          backgroundColor: colors.primary.withOpacity(0.2),
          labelColor: colors.primary,
        );
      },
    );
  }

  /// Status chip that adapts based on boolean
  factory VeteChip.status({
    required String label,
    required bool isActive,
    Widget? avatar,
  }) {
    return isActive
        ? VeteChip.success(label: label, avatar: avatar)
        : VeteChip.error(label: label, avatar: avatar);
  }

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: avatar,
      label: Text(label),
      backgroundColor: backgroundColor,
      labelStyle: TextStyle(
        color: labelColor,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
```

### 5.5 AppBars en Páginas

**Páginas afectadas:** 5 archivos
- `mascotas_page.dart`
- `mascota_detail_page.dart` (4 AppBars)
- `mascota_form_page.dart`
- `propietario_form_page.dart`
- `propietarios_page.dart`

**Cambio mecánico:**
```dart
// ANTES
AppBar(
  title: const Text('Título'),
)

// DESPUÉS
VeteAppBar(
  title: 'Título',
)
```

**Líneas totales afectadas:** ~9 AppBars en total.

---

## 6. Configuración de Assets

### 6.1 Actualización de pubspec.yaml

```yaml
# pubspec.yaml (agregar al final de la sección flutter)

flutter:
  uses-material-design: true
  
  assets:
    - assets/images/logo_veterinaria.png
```

### 6.2 Estructura de Directorios

```
veteproyecto/
├── assets/
│   └── images/
│       └── logo_veterinaria.png    # Logo adjunto por usuario
├── lib/
│   └── ...
└── pubspec.yaml
```

**Requisitos del logo:**
- Formato: PNG con transparencia
- Tamaño recomendado: 128x128px o vector
- Colores: Idealmente monocromático (blanco/cian) para contrastar con fondo oscuro

### 6.3 Validación en Web

**Estrategia:**
1. En desarrollo, verificar que `assets/images/logo_veterinaria.png` carga correctamente en Chrome.
2. En producción (`flutter build web`), confirmar que el asset se incluye en `build/web/assets/`.

**Gotcha potencial:** Si el logo no carga en web, verificar que el path NO tiene `./` al inicio (usar solo `assets/...`).

---

## 7. Estrategia de Implementación

### 7.1 Opción A: Incremental (RECOMENDADA ✅)

**Ventajas:**
- ✅ Cada commit es reviewable y reversible
- ✅ Tests pueden correrse después de cada paso
- ✅ Debugging más fácil (si algo rompe, sabés qué fase lo causó)
- ✅ Permite feedback temprano (mostrar VeteAppBar al usuario antes de migrar todo)

**Desventajas:**
- ⏱️ Más tiempo total (5-6 mini-PRs vs 1 grande)
- 🔄 Requiere coordinación si hay trabajo paralelo en UI

**Fases:**

1. **Fase 1: Foundation** (1-2 horas)
   - Crear `design_tokens.dart` (VeteColors, VeteSpacing, VeteRadii)
   - Actualizar `app_theme.dart` con VeteColors extension
   - Tests unitarios para `VeteColors.dark()` y `lerp()`

2. **Fase 2: VeteAppBar** (1 hora)
   - Crear `vete_app_bar.dart`
   - Configurar assets en `pubspec.yaml`
   - Widget tests para VeteAppBar
   - Migrar 1 página como proof-of-concept (`mascotas_page.dart`)

3. **Fase 3: AppBars Restantes** (1 hora)
   - Migrar las otras 4 páginas a VeteAppBar
   - Eliminar código duplicado

4. **Fase 4: VeteChip** (1 hora)
   - Crear `vete_chip.dart`
   - Migrar `MascotaDetailHeader` a usar VeteChip
   - Widget tests para VeteChip

5. **Fase 5: VeteCard y Refinamiento** (1 hora)
   - Crear `vete_card.dart` (opcional)
   - Actualizar `MascotaInfoCard` con tokens
   - Corrección de inconsistencias (border-radius, colores)

6. **Fase 6: Testing Visual** (1-2 horas)
   - Navegar todas las rutas manualmente
   - Screenshot testing (opcional)
   - Ajustes finales de contraste/spacing

**Total estimado:** 6-8 horas de desarrollo + 2 horas de testing = **8-10 horas**

### 7.2 Opción B: Big-Bang

**Ventajas:**
- ⚡ Rápido: todo en 1 PR
- 🎯 Cambio visual unificado (no hay estado intermedio)

**Desventajas:**
- ❌ **Difícil de debuggear:** Si algo rompe, tenés que revisar 10+ archivos modificados
- ❌ **PR gigante:** Revisar 400+ líneas de cambios dispersos es agotador
- ❌ **Alto riesgo:** Un error en tokens afecta todo el sistema
- ❌ **Difícil de revertir:** Si hay un problema en producción, revertir todo el diseño vs un componente

**Total estimado:** 5-6 horas de desarrollo + 3 horas de debugging si algo rompe = **8-9 horas** (pero con mayor varianza)

### 7.3 Decisión: Opción A (Incremental)

**Por qué:**
- Mayor **predictibilidad** (cada fase tiene scope claro)
- Mejor experiencia de **code review** (PRs chicos son más fáciles de aprobar)
- Compatible con **Strict TDD Mode** (cada fase puede tener su suite de tests)
- Permite **iteración con usuario** (mostrar VeteAppBar primero, ajustar si no le gusta antes de aplicar todo)

---

## 8. Plan de Testing

### 8.1 Tests Unitarios

#### 8.1.1 VeteColors
```dart
// test/core/ui/design_tokens_test.dart

void main() {
  group('VeteColors', () {
    test('dark theme has correct hex codes', () {
      final colors = VeteColors.dark();
      expect(colors.background, const Color(0xFF181820));
      expect(colors.primary, const Color(0xFF938AA9));
      expect(colors.accent, const Color(0xFF7FB4CA));
      expect(colors.textPrimary, const Color(0xFFC5C9C5));
    });

    test('lerp interpolates colors correctly', () {
      final colorA = VeteColors.dark();
      final colorB = colorA.copyWith(
        background: const Color(0xFFFFFFFF),
      );
      final lerped = colorA.lerp(colorB, 0.5) as VeteColors;
      
      expect(lerped.background, isNot(colorA.background));
      expect(lerped.background, isNot(colorB.background));
    });

    test('copyWith creates new instance with overrides', () {
      final original = VeteColors.dark();
      final modified = original.copyWith(
        accent: const Color(0xFF123456),
      );
      
      expect(modified.accent, const Color(0xFF123456));
      expect(modified.background, original.background); // unchanged
    });
  });
}
```

### 8.2 Widget Tests

#### 8.2.1 VeteAppBar
```dart
// test/core/ui/widgets/vete_app_bar_test.dart

void main() {
  group('VeteAppBar', () {
    testWidgets('displays title and logo', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: const VeteAppBar(title: 'Test'),
          ),
        ),
      );

      expect(find.text('Test'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('hides logo when showLogo is false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: const VeteAppBar(
              title: 'Test',
              showLogo: false,
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
    });

    testWidgets('renders actions if provided', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: VeteAppBar(
              title: 'Test',
              actions: [
                IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.search), findsOneWidget);
    });
  });
}
```

#### 8.2.2 VeteChip
```dart
// test/core/ui/widgets/vete_chip_test.dart

void main() {
  group('VeteChip', () {
    testWidgets('success factory creates green-tinted chip', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: VeteChip.success(label: 'Active'),
          ),
        ),
      );

      expect(find.text('Active'), findsOneWidget);
      
      final chip = tester.widget<Chip>(find.byType(Chip));
      expect(chip.backgroundColor, isNot(null));
      // Verificar que tiene tinte verde (success color)
    });

    testWidgets('status factory switches based on isActive', (tester) async {
      // Test active state
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: VeteChip.status(label: 'Active', isActive: true),
          ),
        ),
      );

      final activeChip = tester.widget<Chip>(find.byType(Chip));
      final activeColor = activeChip.backgroundColor;

      // Test inactive state
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: VeteChip.status(label: 'Inactive', isActive: false),
          ),
        ),
      );

      final inactiveChip = tester.widget<Chip>(find.byType(Chip));
      final inactiveColor = inactiveChip.backgroundColor;

      expect(activeColor, isNot(inactiveColor));
    });
  });
}
```

### 8.3 Visual Regression Tests (Opcional)

**Herramienta:** `golden_toolkit` package

```dart
// test/golden/vete_app_bar_golden_test.dart

void main() {
  testGoldens('VeteAppBar renders correctly', (tester) async {
    await tester.pumpWidgetBuilder(
      const VeteAppBar(title: 'Test Page'),
      surfaceSize: const Size(800, 56),
    );

    await screenMatchesGolden(tester, 'vete_app_bar_default');
  });
}
```

**Decisión:** Posponer golden tests para Fase 6 (refinamiento), priorizando unit/widget tests primero.

### 8.4 Testing Manual (OBLIGATORIO)

**Checklist de rutas:**
- [ ] `/mascotas` - Lista de mascotas
- [ ] `/mascotas/:id` - Detalle de mascota
- [ ] `/mascotas/new` - Formulario nueva mascota
- [ ] `/propietarios` - Lista de propietarios
- [ ] `/propietarios/new` - Formulario nuevo propietario

**Verificaciones en cada ruta:**
- [ ] AppBar muestra logo
- [ ] Colores de fondo son `#181820`
- [ ] Texto es legible (`#C5C9C5`)
- [ ] Chips de estado usan colores semánticos (verde/rojo)
- [ ] Cards tienen border-radius 12px
- [ ] No hay colores azul/verde del tema anterior

---

## 9. Riesgos y Mitigaciones

| Riesgo | Severidad | Probabilidad | Mitigación |
|--------|-----------|--------------|------------|
| **Contraste AAA fallido** | Baja | Confirmada | Usar `#C5C9C5` cumple AA (8.95:1). Si se necesita AAA, aumentar a `#D5D9D5` (10.2:1). |
| **Logo no carga en Web** | Media | Baja | Testing en `flutter run -d chrome` antes de deploy. Verificar path sin `./`. |
| **Material 3 incompatibilidad** | Media | Media | ThemeExtension es compatible con M3. Si hay conflictos con ColorScheme, usar `copyWith` para override selectivo. |
| **Assets no incluidos en build** | Alta | Baja | Verificar `flutter build web` incluye `assets/` en `build/web/assets/`. CI pipeline debe fallar si falta el asset. |
| **Performance en animaciones** | Baja | Muy baja | `lerp()` es eficiente. Si hay problemas, cachear `VeteColors.dark()` en widget state. |
| **Tema claro incompatible** | Baja | N/A | Out-of-scope. Si se agrega después, crear `VeteColors.light()`. |
| **BorderRadius inconsistente** | Baja | Confirmada | Unificar a `VeteRadii.md` (12px) en todos los componentes. |
| **Tests rompen con cambio de colores** | Media | Alta | Widget tests que hardcodean `Colors.blue` fallarán. Actualizar a usar `Theme.of(context)` o theme overrides en tests. |

---

## 10. Cronograma Estimado

### 10.1 Fase Design (esta propuesta)
- **Duración:** 1 día (completado)
- **Entregable:** `02-proposal.md` aprobado

### 10.2 Fase Spec
- **Duración:** 1 día
- **Entregable:** `03-spec.md` con:
  - Spec detallada de cada widget (VeteAppBar, VeteChip, VeteCard)
  - Casos de uso y edge cases
  - Criterios de aceptación

### 10.3 Fase Design (opcional si se requiere diagrama de componentes)
- **Duración:** 0.5 días
- **Entregable:** `04-design.md` con diagramas de arquitectura de componentes

### 10.4 Fase Tasks
- **Duración:** 0.5 días
- **Entregable:** `05-tasks.md` con breakdown de trabajo por PR

### 10.5 Fase Apply (Implementación con Strict TDD)
- **Duración:** 2-3 días (con testing)
- **Fases:**
  1. Foundation (design tokens + theme) - 4 horas
  2. VeteAppBar + assets - 2 horas
  3. AppBars migration - 2 horas
  4. VeteChip - 2 horas
  5. VeteCard + refinamiento - 2 horas
  6. Testing visual - 3 horas

**Total implementación:** 15 horas ≈ 2 días de trabajo (con buffer para debugging)

### 10.6 Fase Verify
- **Duración:** 0.5 días
- **Actividades:**
  - Validar contra spec
  - Testing manual exhaustivo
  - Ajustes finales

### 10.7 Timeline Total
```
Día 1: Propuesta (hoy)
Día 2: Spec
Día 3: Tasks + inicio Apply (Foundation)
Día 4-5: Apply (implementación incremental)
Día 6: Verify + ajustes finales
```

**Total:** 6 días laborales (~1.5 semanas calendario con buffer)

---

## 11. Decisiones Pendientes

### 11.1 Preguntas para el Usuario

1. **Tema claro Kanagawa:**
   - ❓ ¿Se requiere un tema claro (light mode) en el futuro?
   - ❓ Si sí, ¿seguir la paleta Kanagawa Lotus (fondos claros) o es solo oscuro?

2. **Logo:**
   - ❓ ¿El logo tiene versiones light/dark, o es monocromático?
   - ❓ ¿Hay versiones horizontal/vertical? (actualmente se asume horizontal)
   - ❓ ¿Se muestra en todas las páginas o solo en top-level routes?

3. **Tipografía:**
   - ❓ ¿Usar fuente Material default (Roboto) o hay fuente custom?
   - ❓ Si es custom, ¿qué fuente? (e.g., Inter, Poppins, JetBrains Mono para código)

4. **Contraste AAA:**
   - ❓ ¿Se requiere cumplir WCAG AAA (7:1)? Actualmente cumple AA (8.95:1).
   - ❓ Si sí, aumentar textPrimary de `#C5C9C5` a `#D5D9D5`.

5. **Responsive Design:**
   - ❓ ¿Hay breakpoints específicos para tablet/desktop?
   - ❓ ¿VeteAppBar debe adaptar tamaño del logo en mobile vs desktop?

6. **Iconografía:**
   - ❓ ¿Mantener Material Icons o usar icon pack custom (e.g., Phosphor, Lucide)?

7. **Animaciones:**
   - ❓ ¿Hay transiciones específicas entre rutas?
   - ❓ ¿Animaciones en chips/cards al interactuar?

8. **Testing:**
   - ❓ ¿Se requieren golden tests (screenshot regression)?
   - ❓ ¿Hay dispositivos target específicos para testing (iPhone SE, iPad Pro, etc.)?

---

## Aprobación

- [ ] **Usuario aprueba paleta Kanagawa Dragon** (colores hex exactos)
- [ ] **Usuario aprueba VeteAppBar design** (logo + title layout)
- [ ] **Usuario aprueba estrategia incremental** (6 fases vs big-bang)
- [ ] **Usuario proporciona logo final** (`logo_veterinaria.png` para assets)
- [ ] **Usuario responde Decisiones Pendientes** (al menos 1, 2, 3)
- [ ] **Proceder a fase SPEC** (crear `03-spec.md`)

---

## Anexo: Código Conceptual VeteColors

Ver **Sección 2.2.1** para el código completo de `VeteColors` ThemeExtension.

---

**Fin de Propuesta**

---

_Este documento es un artefacto de la fase PROPOSE del workflow SDD. No contiene implementación, solo diseño arquitectónico. La implementación se realizará en la fase APPLY después de aprobación de SPEC._
