# Especificación: Rediseño Visual Kanagawa Dragon

**Fecha**: 2026-08-01  
**Proyecto**: veteproyecto  
**Fase**: Especificación  
**Estado**: Aprobado  
**Basado en**: [02-proposal.md](./02-proposal.md)  
**Archivado**: 2026-11-07 (desde `openspec/archive/rediseno-visual-kanagawa/03-spec.md`)

---

## 1. Contexto

Proyecto Flutter Web con Clean Architecture. Se implementa un rediseño visual completo basado en la paleta **Kanagawa Dragon** para reemplazar la identidad visual convencional azul/verde.

**Propuesta aprobada** en [02-proposal.md](./02-proposal.md):
- VeteColors ThemeExtension con 13 colores
- VeteAppBar con logo + title (Row)
- Tokens de spacing/radii
- Migración incremental en 6 fases

---

## 2. Definiciones Finales

### 2.1 Logo

**Especificaciones del Asset:**
- **Archivo**: `logo_veterinaria.png` (proporcionado por usuario)
- **Requisito de contraste**: Versión que contraste con fondo `#181820` (background oscuro)
- **Formato recomendado**: PNG con transparencia
- **Resolución**: Optimizado para Web (< 50KB)
- **Dimensiones mínimas**: 112px × 112px (para soportar altura 28px en @4x DPI)

**Ubicaciones de uso:**
1. **VeteAppBar**: Presente en TODAS las pantallas con appBar
   - Altura: 28px
   - Posición: Izquierda del título (dentro de Row)
   - Spacing: 12px entre logo y texto (VeteSpacing.md)
2. **Home Screen** (implementación futura): Versión destacada/centralizada en pantalla principal

### 2.2 Tipografía

**Fuente primaria: Inter (Google Font)**

**Justificación:**
- Legibilidad superior a Roboto en tamaños pequeños
- Diseño contemporáneo (2016-2020)
- Soporte completo para números tabulares (importante en datos veterinarios)
- Open Font License (MIT-style)

**Configuración:**
```yaml
dependencies:
  google_fonts: ^6.2.1
```

**Pesos utilizados:**
- **Regular (400)**: Texto de cuerpo, labels
- **Medium (500)**: Títulos de sección, subtítulos
- **Bold (700)**: Headings, énfasis fuerte

**Integración:**
```dart
textTheme: GoogleFonts.interTextTheme(
  ThemeData.dark().textTheme.copyWith(
    bodyMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
    titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    headlineSmall: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
  ),
),
```

### 2.3 Testing Strategy

**Strict TDD Mode: ACTIVO**

**Requisitos obligatorios:**
- ✅ Todos los widgets nuevos (VeteAppBar, VeteCard, VeteChip) deben tener test ANTES de implementar
- ✅ Workflow Red → Green → Refactor
- ✅ Commits separados: test + implementation

**Widget tests obligatorios** (ver sección 3 para detalles):
- `vete_colors_test.dart`
- `design_tokens_test.dart`
- `app_theme_test.dart`
- `vete_app_bar_test.dart`
- `vete_card_test.dart`
- `vete_chip_test.dart`

---

## 3. Requisitos Funcionales

### REQ-001: VeteColors ThemeExtension

**Prioridad**: CRÍTICA  
**Tipo**: Foundation Component  
**Impacto**: Toda la aplicación

#### Descripción

Sistema de colores centralizado implementado como `ThemeExtension<VeteColors>` con la paleta Kanagawa Dragon.

#### Criterios de Aceptación

1. ✅ **Estructura de clase**:
   - `VeteColors` implementa `ThemeExtension<VeteColors>`
   - Clase marcada como `@immutable`
   - 13 campos `final Color` declarados

2. ✅ **Factory `VeteColors.dark()`** con colores exactos:

   **Primarios:**
   - `background: Color(0xFF181820)` — Fondo principal de Scaffold
   - `primary: Color(0xFF938AA9)` — Elementos interactivos, bordes
   - `accent: Color(0xFF7FB4CA)` — Botones primarios, énfasis
   - `textPrimary: Color(0xFFC5C9C5)` — Texto principal (Fuji White)

   **Semánticos:**
   - `success: Color(0xFF76946A)` — Estados positivos, chips "Activo"
   - `error: Color(0xFFC34043)` — Estados de error, chips "Inactivo"
   - `warning: Color(0xFFFFA066)` — Advertencias
   - `info: Color(0xFF7FB4CA)` — Tooltips, mensajes informativos

   **Derivados:**
   - `surface: Color(0xFF1F1F28)` — Cards, AppBar
   - `textSecondary: Color(0xFF727169)` — Texto deshabilitado
   - `divider: Color(0xFF2A2A37)` — Separadores, bordes sutiles
   - `onPrimary: Color(0xFF181820)` — Texto sobre primary
   - `onAccent: Color(0xFF181820)` — Texto sobre accent

3. ✅ **Métodos obligatorios**:
   ```dart
   @override
   VeteColors copyWith({...}) { /* todos los campos opcionales */ }
   
   @override
   VeteColors lerp(ThemeExtension<VeteColors>? other, double t) {
     // Color.lerp para todos los campos
   }
   ```

4. ✅ **Accesibilidad desde BuildContext**:
   ```dart
   Theme.of(context).extension<VeteColors>()!.primary
   ```

#### Escenarios de Uso

**Escenario 1: Aplicar color de fondo**
```dart
Given: Un Scaffold que necesita el fondo Kanagawa
When: Se usa VeteColors.background
Then: El fondo es #181820

Container(
  color: Theme.of(context).extension<VeteColors>()!.background,
)
```

**Escenario 2: Chip de estado activo**
```dart
Given: Una mascota con estado activo
When: Se renderiza un chip de estado
Then: El color de fondo es #76946A (success)

Chip(
  backgroundColor: Theme.of(context).extension<VeteColors>()!.success,
  label: const Text('Activo'),
)
```

**Escenario 3: Texto secundario**
```dart
Given: Un label secundario o deshabilitado
When: Se necesita contraste reducido
Then: Se usa textSecondary (#727169)

Text(
  'Última actualización: 2026-08-01',
  style: TextStyle(
    color: Theme.of(context).extension<VeteColors>()!.textSecondary,
  ),
)
```

#### Tests Requeridos

**Archivo**: `test/core/ui/vete_colors_test.dart`

```dart
testWidgets('VeteColors.dark() retorna colores correctos', (tester) async {
  final colors = VeteColors.dark();
  expect(colors.background, const Color(0xFF181820));
  expect(colors.primary, const Color(0xFF938AA9));
  expect(colors.accent, const Color(0xFF7FB4CA));
  // ... todos los 13 colores
});

test('copyWith() actualiza solo campos especificados', () {
  final original = VeteColors.dark();
  final modified = original.copyWith(primary: Colors.red);
  expect(modified.primary, Colors.red);
  expect(modified.background, original.background); // Sin cambio
});

test('lerp() interpola colores correctamente', () {
  final dark = VeteColors.dark();
  final light = VeteColors.dark().copyWith(background: Colors.white);
  final halfway = dark.lerp(light, 0.5) as VeteColors;
  // Verificar interpolación a mitad de camino
});
```

#### Dependencias

- Flutter SDK ≥ 3.0.0 (para ThemeExtension)

---

### REQ-002: VeteSpacing y VeteRadii

**Prioridad**: CRÍTICA  
**Tipo**: Design Tokens  
**Impacto**: Consistencia de layout

#### Descripción

Tokens de diseño para spacing (padding/margin) y border-radius, implementados como clases estáticas.

#### Criterios de Aceptación

1. ✅ **VeteSpacing** con 7 niveles:
   ```dart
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

2. ✅ **VeteRadii** con 4 niveles:
   ```dart
   abstract class VeteRadii {
     static const double sm = 8.0;
     static const double md = 12.0;   // ← Estándar para Cards
     static const double lg = 16.0;
     static const double full = 9999.0;
   }
   ```

3. ✅ **Estándar unificado**:
   - `VeteRadii.md = 12px` para TODAS las Cards (elimina inconsistencia actual de 8px vs 12px)
   - `VeteRadii.sm = 8px` para Chips y botones pequeños

#### Escenarios de Uso

**Escenario 1: Padding consistente**
```dart
Given: Un widget que necesita padding estándar
When: Se usa VeteSpacing.lg
Then: El padding es 16px en todos los lados

Padding(
  padding: const EdgeInsets.all(VeteSpacing.lg),
  child: Text('Contenido'),
)
```

**Escenario 2: BorderRadius de Card**
```dart
Given: Una Card que debe tener bordes redondeados estándar
When: Se usa VeteRadii.md
Then: El borderRadius es 12px

Card(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(VeteRadii.md),
  ),
  child: ...,
)
```

**Escenario 3: Spacing entre elementos de lista**
```dart
Given: Una columna de items con separación visual
When: Se usa VeteSpacing.md como separador
Then: El espacio entre items es 12px

Column(
  children: [
    Item1(),
    const SizedBox(height: VeteSpacing.md),
    Item2(),
  ],
)
```

#### Tests Requeridos

**Archivo**: `test/core/ui/design_tokens_test.dart`

```dart
test('VeteSpacing tiene valores correctos', () {
  expect(VeteSpacing.xs, 4.0);
  expect(VeteSpacing.sm, 8.0);
  expect(VeteSpacing.md, 12.0);
  expect(VeteSpacing.lg, 16.0);
  expect(VeteSpacing.xl, 24.0);
  expect(VeteSpacing.xxl, 32.0);
  expect(VeteSpacing.xxxl, 48.0);
});

test('VeteRadii tiene valores correctos', () {
  expect(VeteRadii.sm, 8.0);
  expect(VeteRadii.md, 12.0);
  expect(VeteRadii.lg, 16.0);
  expect(VeteRadii.full, 9999.0);
});

test('VeteRadii.md es el estándar de Cards', () {
  expect(VeteRadii.md, 12.0);
});
```

#### Dependencias

- Ninguna

---

### REQ-003: AppTheme con Inter Font

**Prioridad**: CRÍTICA  
**Tipo**: Theme Configuration  
**Impacto**: Toda la aplicación

#### Descripción

Configuración de `ThemeData` que integra VeteColors, fuente Inter, y Material 3.

#### Criterios de Aceptación

1. ✅ **Clase `AppTheme` con factory**:
   ```dart
   class AppTheme {
     AppTheme._();
     static ThemeData get darkTheme { /* ... */ }
   }
   ```

2. ✅ **ThemeData configurado**:
   - `useMaterial3: true`
   - `brightness: Brightness.dark`
   - `extensions: <ThemeExtension<dynamic>>[VeteColors.dark()]`
   - `fontFamily: 'Inter'` (vía GoogleFonts)

3. ✅ **ColorScheme.dark() con colores Kanagawa**:
   ```dart
   ColorScheme.dark(
     primary: colors.primary,         // #938AA9
     secondary: colors.accent,        // #7FB4CA
     surface: colors.surface,         // #1F1F28
     background: colors.background,   // #181820
     error: colors.error,             // #C34043
     onPrimary: colors.onPrimary,     // #181820
     onSecondary: colors.onAccent,    // #181820
     onSurface: colors.textPrimary,   // #C5C9C5
     onBackground: colors.textPrimary,// #C5C9C5
   )
   ```

4. ✅ **Configuración de componentes**:
   - **CardTheme**: elevation 2, borderRadius VeteRadii.md, color surface
   - **ChipTheme**: borderRadius VeteRadii.sm, color surface
   - **AppBarTheme**: elevation 0, backgroundColor surface
   - **ElevatedButtonTheme**: backgroundColor accent, borderRadius VeteRadii.sm

5. ✅ **pubspec.yaml actualizado**:
   ```yaml
   dependencies:
     google_fonts: ^6.2.1
   ```

6. ✅ **TextTheme con Inter**:
   ```dart
   textTheme: GoogleFonts.interTextTheme(
     ThemeData.dark().textTheme.copyWith(
       bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
       titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
       headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
     ),
   )
   ```

#### Escenarios de Uso

**Escenario 1: Aplicación del tema en main.dart**
```dart
Given: La aplicación necesita tema oscuro Kanagawa
When: Se configura MaterialApp.router con AppTheme.darkTheme
Then: Toda la app usa VeteColors y fuente Inter

MaterialApp.router(
  title: 'Vete App',
  theme: AppTheme.darkTheme,
  routerConfig: appRouter,
)
```

**Escenario 2: Card hereda estilos automáticamente**
```dart
Given: Un Card sin configuración explícita de estilo
When: Se renderiza en un Scaffold con AppTheme
Then: El Card tiene borderRadius 12px, elevation 2, color #1F1F28

Card(
  child: ListTile(title: Text('Item')),
)
```

#### Tests Requeridos

**Archivo**: `test/core/ui/app_theme_test.dart`

```dart
test('darkTheme contiene VeteColors extension', () {
  final theme = AppTheme.darkTheme;
  final colors = theme.extension<VeteColors>();
  expect(colors, isNotNull);
  expect(colors!.background, const Color(0xFF181820));
});

test('darkTheme usa fuente Inter', () {
  final theme = AppTheme.darkTheme;
  expect(theme.textTheme.bodyMedium?.fontFamily, contains('Inter'));
});

test('darkTheme.scaffoldBackgroundColor es Kanagawa background', () {
  final theme = AppTheme.darkTheme;
  expect(theme.scaffoldBackgroundColor, const Color(0xFF181820));
});

test('CardTheme tiene borderRadius 12px', () {
  final theme = AppTheme.darkTheme;
  final shape = theme.cardTheme.shape as RoundedRectangleBorder;
  final radius = shape.borderRadius as BorderRadius;
  expect(radius.topLeft.x, VeteRadii.md);
});

test('useMaterial3 está habilitado', () {
  final theme = AppTheme.darkTheme;
  expect(theme.useMaterial3, true);
});
```

#### Dependencias

- REQ-001 (VeteColors)
- REQ-002 (VeteRadii para CardTheme)
- `google_fonts` package

---

### REQ-004: VeteAppBar Widget

**Prioridad**: ALTA  
**Tipo**: Reusable Component  
**Impacto**: Todas las páginas con AppBar (5 páginas)

#### Descripción

AppBar reutilizable que integra el logo de la veterinaria, título, y actions de forma consistente.

#### Criterios de Aceptación

1. ✅ **Implementación de interface**:
   ```dart
   class VeteAppBar extends StatelessWidget implements PreferredSizeWidget
   ```

2. ✅ **Constructor con parámetros**:
   ```dart
   const VeteAppBar({
     super.key,
     required this.title,
     this.actions,
     this.backgroundColor,
     this.showLogo = true,
   });
   ```

3. ✅ **Layout de title como Row**:
   ```dart
   title: Row(
     mainAxisSize: MainAxisSize.min,
     children: [
       if (showLogo) ...[
         Image.asset(
           'assets/images/logo_veterinaria.png',
           height: 28,
           fit: BoxFit.contain,
         ),
         const SizedBox(width: VeteSpacing.md), // 12px
       ],
       Text(title),
     ],
   )
   ```

4. ✅ **Leading NO overrideado**:
   - Flutter muestra automáticamente botón `←` cuando hay ruta previa
   - No se debe especificar `leading: null` ni `automaticallyImplyLeading: false`

5. ✅ **backgroundColor default**:
   ```dart
   backgroundColor: backgroundColor ?? Theme.of(context).extension<VeteColors>()!.surface
   ```

6. ✅ **preferredSize**:
   ```dart
   @override
   Size get preferredSize => const Size.fromHeight(kToolbarHeight);
   ```

#### Escenarios de Uso

**Escenario 1: AppBar simple en página de listado**
```dart
Given: Una página de listado sin actions
When: Se usa VeteAppBar con solo título
Then: Se muestra logo + título, sin botón back (página root)

Scaffold(
  appBar: const VeteAppBar(title: 'Mascotas'),
  body: MascotasListView(),
)
```

**Escenario 2: AppBar con actions en página de detalle**
```dart
Given: Una página de detalle con menú de opciones
When: Se usa VeteAppBar con actions
Then: Se muestra logo + título + actions + botón back automático

Scaffold(
  appBar: VeteAppBar(
    title: 'Firulais',
    actions: [
      PopupMenuButton(
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'edit', child: Text('Editar')),
          const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
        ],
      ),
    ],
  ),
  body: MascotaDetailView(),
)
```

**Escenario 3: AppBar sin logo (caso especial)**
```dart
Given: Una página que no requiere branding (ej: configuración)
When: Se usa VeteAppBar con showLogo: false
Then: Se muestra solo título (sin logo)

Scaffold(
  appBar: const VeteAppBar(
    title: 'Configuración',
    showLogo: false,
  ),
  body: ConfigView(),
)
```

**Escenario 4: AppBar con backgroundColor personalizado**
```dart
Given: Un contexto que requiere AppBar con fondo especial
When: Se especifica backgroundColor
Then: Se usa ese color en vez de VeteColors.surface

Scaffold(
  appBar: VeteAppBar(
    title: 'Emergencia',
    backgroundColor: Theme.of(context).extension<VeteColors>()!.error,
  ),
  body: EmergencyView(),
)
```

#### Tests Requeridos

**Archivo**: `test/core/ui/widgets/vete_app_bar_test.dart`

```dart
testWidgets('Renderiza logo cuando showLogo: true', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        appBar: VeteAppBar(title: 'Test'),
      ),
    ),
  );
  
  expect(find.byType(Image), findsOneWidget);
  final image = tester.widget<Image>(find.byType(Image));
  expect((image.image as AssetImage).assetName, 'assets/images/logo_veterinaria.png');
});

testWidgets('NO renderiza logo cuando showLogo: false', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        appBar: VeteAppBar(title: 'Test', showLogo: false),
      ),
    ),
  );
  
  expect(find.byType(Image), findsNothing);
});

testWidgets('Renderiza título correctamente', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        appBar: VeteAppBar(title: 'Mascotas'),
      ),
    ),
  );
  
  expect(find.text('Mascotas'), findsOneWidget);
});

testWidgets('Renderiza actions cuando se proporcionan', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        appBar: VeteAppBar(
          title: 'Test',
          actions: [
            IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          ],
        ),
      ),
    ),
  );
  
  expect(find.byIcon(Icons.search), findsOneWidget);
});

testWidgets('Usa VeteColors.surface como backgroundColor default', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        appBar: VeteAppBar(title: 'Test'),
      ),
    ),
  );
  
  final appBar = tester.widget<AppBar>(find.byType(AppBar));
  final colors = VeteColors.dark();
  expect(appBar.backgroundColor, colors.surface);
});

test('preferredSize es kToolbarHeight', () {
  const veteAppBar = VeteAppBar(title: 'Test');
  expect(veteAppBar.preferredSize, const Size.fromHeight(kToolbarHeight));
});
```

#### Dependencias

- REQ-001 (VeteColors)
- REQ-002 (VeteSpacing)
- REQ-007 (logo asset configurado)

---

### REQ-005: VeteCard Widget

**Prioridad**: MEDIA  
**Tipo**: Reusable Component  
**Impacto**: Componentes de listado y detalle

#### Descripción

Card base con estilos Kanagawa preconfigu rados para mantener consistencia visual.

#### Criterios de Aceptación

1. ✅ **Widget wrapper**:
   ```dart
   class VeteCard extends StatelessWidget {
     final Widget child;
     final EdgeInsets? margin;
     final EdgeInsets? padding;
     
     const VeteCard({
       super.key,
       required this.child,
       this.margin,
       this.padding,
     });
   }
   ```

2. ✅ **Configuración de Card**:
   ```dart
   Card(
     margin: margin ?? EdgeInsets.zero,
     elevation: 2,
     shape: RoundedRectangleBorder(
       borderRadius: BorderRadius.circular(VeteRadii.md), // 12px
     ),
     color: Theme.of(context).extension<VeteColors>()!.surface,
     child: padding != null
         ? Padding(padding: padding!, child: child)
         : child,
   )
   ```

3. ✅ **Valores por defecto**:
   - BorderRadius: 12px (VeteRadii.md)
   - Elevation: 2
   - Color: VeteColors.surface (#1F1F28)
   - Margin: EdgeInsets.zero (para que el usuario tenga control total)
   - Padding: null (opcional, solo si se especifica)

#### Escenarios de Uso

**Escenario 1: Card simple en ListView**
```dart
Given: Un item de lista que necesita Card con estilos Kanagawa
When: Se usa VeteCard sin padding/margin personalizado
Then: El Card usa estilos por defecto (12px radius, elevation 2)

ListView.separated(
  itemBuilder: (context, index) => VeteCard(
    child: ListTile(
      title: Text('Item $index'),
    ),
  ),
  separatorBuilder: (_, __) => const SizedBox(height: VeteSpacing.md),
)
```

**Escenario 2: Card con padding interno personalizado**
```dart
Given: Una sección de detalle que necesita padding interno específico
When: Se especifica padding en VeteCard
Then: El contenido tiene ese padding dentro del Card

VeteCard(
  padding: const EdgeInsets.all(VeteSpacing.xl), // 24px
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Detalles', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: VeteSpacing.md),
      Text('Información...'),
    ],
  ),
)
```

**Escenario 3: Card con margin personalizado**
```dart
Given: Una grid de Cards que necesita spacing específico
When: Se especifica margin en VeteCard
Then: El Card tiene ese margen externo

GridView.builder(
  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: VeteSpacing.md,
    crossAxisSpacing: VeteSpacing.md,
  ),
  itemBuilder: (context, index) => VeteCard(
    margin: const EdgeInsets.all(VeteSpacing.sm),
    child: Center(child: Text('Card $index')),
  ),
)
```

#### Tests Requeridos

**Archivo**: `test/core/ui/widgets/vete_card_test.dart`

```dart
testWidgets('Renderiza child correctamente', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteCard(
          child: Text('Test Content'),
        ),
      ),
    ),
  );
  
  expect(find.text('Test Content'), findsOneWidget);
});

testWidgets('Usa borderRadius 12px', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteCard(child: Text('Test')),
      ),
    ),
  );
  
  final card = tester.widget<Card>(find.byType(Card));
  final shape = card.shape as RoundedRectangleBorder;
  final radius = shape.borderRadius as BorderRadius;
  expect(radius.topLeft.x, VeteRadii.md);
});

testWidgets('Usa VeteColors.surface como color', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteCard(child: Text('Test')),
      ),
    ),
  );
  
  final card = tester.widget<Card>(find.byType(Card));
  final colors = VeteColors.dark();
  expect(card.color, colors.surface);
});

testWidgets('Aplica padding cuando se especifica', (tester) async {
  const testPadding = EdgeInsets.all(VeteSpacing.xl);
  
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteCard(
          padding: testPadding,
          child: Text('Test'),
        ),
      ),
    ),
  );
  
  final padding = tester.widget<Padding>(find.byType(Padding).first);
  expect(padding.padding, testPadding);
});

testWidgets('Elevation es 2', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteCard(child: Text('Test')),
      ),
    ),
  );
  
  final card = tester.widget<Card>(find.byType(Card));
  expect(card.elevation, 2);
});
```

#### Dependencias

- REQ-001 (VeteColors)
- REQ-002 (VeteRadii)

---

### REQ-006: VeteChip Widget

**Prioridad**: ALTA  
**Tipo**: Reusable Component  
**Impacto**: Indicadores de estado en listados y detalles

#### Descripción

Chip con estados semánticos (success/error/warning/info) para mostrar estados de mascotas y otros indicadores.

#### Criterios de Aceptación

1. ✅ **Enum de tipos**:
   ```dart
   enum VeteChipType { success, error, warning, info }
   ```

2. ✅ **Widget structure**:
   ```dart
   class VeteChip extends StatelessWidget {
     final String label;
     final VeteChipType type;
     
     const VeteChip({
       super.key,
       required this.label,
       required this.type,
     });
   }
   ```

3. ✅ **Mapeo de colores según tipo**:
   - `VeteChipType.success` → `VeteColors.success` (#76946A)
   - `VeteChipType.error` → `VeteColors.error` (#C34043)
   - `VeteChipType.warning` → `VeteColors.warning` (#FFA066)
   - `VeteChipType.info` → `VeteColors.info` (#7FB4CA)

4. ✅ **Configuración de Chip**:
   ```dart
   Chip(
     label: Text(label),
     backgroundColor: _getBackgroundColor(context, type),
     labelStyle: TextStyle(
       color: _getTextColor(context, type),
       fontWeight: FontWeight.w500,
     ),
     shape: RoundedRectangleBorder(
       borderRadius: BorderRadius.circular(VeteRadii.sm), // 8px
     ),
   )
   ```

5. ✅ **Contraste de texto**:
   - Text color debe ser `VeteColors.onPrimary` (#181820 — oscuro) para asegurar contraste sobre fondos claros/saturados

#### Escenarios de Uso

**Escenario 1: Estado "Activo" (mascota activa)**
```dart
Given: Una mascota con estado activo (estado = true)
When: Se renderiza VeteChip con tipo success
Then: El chip tiene fondo verde Kanagawa (#76946A)

VeteChip(
  label: 'Activo',
  type: VeteChipType.success,
)
```

**Escenario 2: Estado "Inactivo" (mascota dada de baja)**
```dart
Given: Una mascota dada de baja (estado = false)
When: Se renderiza VeteChip con tipo error
Then: El chip tiene fondo rojo Kanagawa (#C34043)

VeteChip(
  label: 'Inactivo',
  type: VeteChipType.error,
)
```

**Escenario 3: Advertencia (pendiente de vacunas)**
```dart
Given: Una mascota con vacunas pendientes
When: Se renderiza VeteChip con tipo warning
Then: El chip tiene fondo naranja (#FFA066)

VeteChip(
  label: 'Vacunas pendientes',
  type: VeteChipType.warning,
)
```

**Escenario 4: Información (última visita)**
```dart
Given: Un indicador informativo
When: Se renderiza VeteChip con tipo info
Then: El chip tiene fondo cyan (#7FB4CA)

VeteChip(
  label: 'Última visita: 15/07/2026',
  type: VeteChipType.info,
)
```

#### Tests Requeridos

**Archivo**: `test/core/ui/widgets/vete_chip_test.dart`

```dart
testWidgets('Renderiza label correctamente', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteChip(
          label: 'Test Label',
          type: VeteChipType.success,
        ),
      ),
    ),
  );
  
  expect(find.text('Test Label'), findsOneWidget);
});

testWidgets('Usa color success cuando type == VeteChipType.success', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteChip(label: 'Activo', type: VeteChipType.success),
      ),
    ),
  );
  
  final chip = tester.widget<Chip>(find.byType(Chip));
  final colors = VeteColors.dark();
  expect(chip.backgroundColor, colors.success);
});

testWidgets('Usa color error cuando type == VeteChipType.error', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteChip(label: 'Inactivo', type: VeteChipType.error),
      ),
    ),
  );
  
  final chip = tester.widget<Chip>(find.byType(Chip));
  final colors = VeteColors.dark();
  expect(chip.backgroundColor, colors.error);
});

testWidgets('Usa color warning cuando type == VeteChipType.warning', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteChip(label: 'Pendiente', type: VeteChipType.warning),
      ),
    ),
  );
  
  final chip = tester.widget<Chip>(find.byType(Chip));
  final colors = VeteColors.dark();
  expect(chip.backgroundColor, colors.warning);
});

testWidgets('Usa borderRadius 8px', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteChip(label: 'Test', type: VeteChipType.info),
      ),
    ),
  );
  
  final chip = tester.widget<Chip>(find.byType(Chip));
  final shape = chip.shape as RoundedRectangleBorder;
  final radius = shape.borderRadius as BorderRadius;
  expect(radius.topLeft.x, VeteRadii.sm);
});

testWidgets('Texto tiene color oscuro para contraste', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: VeteChip(label: 'Test', type: VeteChipType.success),
      ),
    ),
  );
  
  final chip = tester.widget<Chip>(find.byType(Chip));
  final colors = VeteColors.dark();
  expect(chip.labelStyle?.color, colors.onPrimary);
});
```

#### Dependencias

- REQ-001 (VeteColors)
- REQ-002 (VeteRadii)

---

### REQ-007: Assets Configuration

**Prioridad**: CRÍTICA  
**Tipo**: Configuration  
**Impacto**: VeteAppBar (todas las páginas)

#### Descripción

Configurar el logo de la veterinaria como asset de Flutter para que pueda cargarse en Web.

#### Criterios de Aceptación

1. ✅ **Estructura de carpetas**:
   ```
   veteproyecto/
   ├── assets/
   │   └── images/
   │       └── logo_veterinaria.png
   └── pubspec.yaml
   ```

2. ✅ **pubspec.yaml actualizado**:
   ```yaml
   flutter:
     assets:
       - assets/images/
   ```

3. ✅ **Verificación en Web**:
   - Comando: `flutter run -d chrome`
   - Logo debe renderizarse sin errores de "Asset not found"
   - Logo debe verse nítido en pantallas HiDPI

4. ✅ **Especificaciones del asset**:
   - Formato: PNG con transparencia (alpha channel)
   - Tamaño de archivo: < 50KB
   - Resolución recomendada: 112×112px mínimo (para soportar @4x DPI)
   - Contraste: Debe ser visible sobre fondo #181820

#### Escenarios de Uso

**Escenario 1: Carga del logo en VeteAppBar**
```dart
Given: VeteAppBar necesita renderizar el logo
When: Se usa Image.asset('assets/images/logo_veterinaria.png')
Then: El logo se carga sin errores en Web y móvil

Image.asset(
  'assets/images/logo_veterinaria.png',
  height: 28,
  fit: BoxFit.contain,
)
```

**Escenario 2: Logo en pantalla principal (implementación futura)**
```dart
Given: Home screen necesita logo destacado
When: Se usa el mismo asset con tamaño mayor
Then: El logo escala correctamente sin pixelarse

Image.asset(
  'assets/images/logo_veterinaria.png',
  height: 120,
  fit: BoxFit.contain,
)
```

#### Tests Requeridos

**Manual Testing:**
1. Ejecutar `flutter run -d chrome`
2. Navegar a cualquier página con VeteAppBar
3. Verificar que el logo se renderiza correctamente
4. Inspeccionar con DevTools → Network → verificar que `logo_veterinaria.png` se carga exitosamente
5. Verificar legibilidad en pantallas HiDPI (Retina, 4K)

**Automatizado** (opcional):
```dart
testWidgets('Logo asset existe y se puede cargar', (tester) async {
  await tester.runAsync(() async {
    await rootBundle.load('assets/images/logo_veterinaria.png');
  });
  // Si no arroja excepción, el asset existe
});
```

#### Dependencias

- Ninguna (prerequisito para REQ-004)

---

### REQ-008: Migración de MascotaDetailHeader

**Prioridad**: MEDIA  
**Tipo**: Widget Migration  
**Impacto**: Página de detalle de mascota

#### Descripción

Actualizar `MascotaDetailHeader` para eliminar colores hardcoded y usar VeteChip + VeteColors.

#### Criterios de Aceptación

1. ✅ **Eliminar hardcoded colors**:
   ```dart
   // ANTES ❌
   backgroundColor: mascota.estado
       ? Colors.green.shade100
       : Colors.red.shade100,
   labelStyle: TextStyle(
     color: mascota.estado
         ? Colors.green.shade900
         : Colors.red.shade900,
   ),
   
   // DESPUÉS ✅
   // (Usar VeteChip en su lugar)
   ```

2. ✅ **Reemplazar Chip por VeteChip**:
   ```dart
   VeteChip(
     label: mascota.estado ? 'Activo' : 'Inactivo',
     type: mascota.estado ? VeteChipType.success : VeteChipType.error,
   )
   ```

3. ✅ **CircleAvatar usa VeteColors.primary**:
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
   )
   ```

4. ✅ **Text usa VeteColors.textPrimary**:
   ```dart
   Text(
     mascota.nombre,
     style: Theme.of(context).textTheme.headlineSmall?.copyWith(
       color: Theme.of(context).extension<VeteColors>()!.textPrimary,
     ),
   )
   ```

#### Escenarios de Uso

**Escenario 1: Mascota activa**
```dart
Given: Una mascota con estado = true
When: Se renderiza MascotaDetailHeader
Then: El chip es verde (#76946A) con texto "Activo"
```

**Escenario 2: Mascota inactiva**
```dart
Given: Una mascota con estado = false
When: Se renderiza MascotaDetailHeader
Then: El chip es rojo (#C34043) con texto "Inactivo"
```

#### Tests Requeridos

**Actualizar**: `test/features/mascotas/presentation/widgets/mascota_detail_header_test.dart` (si existe)

```dart
testWidgets('Renderiza VeteChip con tipo success cuando mascota está activa', (tester) async {
  final mascota = Mascota(/* ... estado: true ... */);
  
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: MascotaDetailHeader(mascota: mascota),
      ),
    ),
  );
  
  expect(find.byType(VeteChip), findsOneWidget);
  final chip = tester.widget<VeteChip>(find.byType(VeteChip));
  expect(chip.type, VeteChipType.success);
  expect(chip.label, 'Activo');
});

testWidgets('CircleAvatar usa VeteColors.primary', (tester) async {
  final mascota = Mascota(/* ... fotoPath: null ... */);
  
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: MascotaDetailHeader(mascota: mascota),
      ),
    ),
  );
  
  final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
  final colors = VeteColors.dark();
  expect(avatar.backgroundColor, colors.primary);
});
```

#### Dependencias

- REQ-001 (VeteColors)
- REQ-006 (VeteChip)

---

### REQ-009: Migración de MascotaInfoCard

**Prioridad**: BAJA  
**Tipo**: Widget Migration  
**Impacto**: Página de detalle de mascota

#### Descripción

Actualizar `MascotaInfoCard` para usar VeteRadii y opcionalmente VeteCard.

#### Criterios de Aceptación

1. ✅ **Reemplazar borderRadius hardcoded**:
   ```dart
   // ANTES ❌
   BorderRadius.circular(12)
   
   // DESPUÉS ✅
   BorderRadius.circular(VeteRadii.md)
   ```

2. ✅ **Opcional: Usar VeteCard**:
   ```dart
   // OPCIÓN A: Wrapper con VeteCard
   VeteCard(
     padding: const EdgeInsets.all(VeteSpacing.lg),
     child: Column(/* contenido actual */),
   )
   
   // OPCIÓN B: Mantener Card directo pero con token
   Card(
     shape: RoundedRectangleBorder(
       borderRadius: BorderRadius.circular(VeteRadii.md),
     ),
     child: Padding(
       padding: const EdgeInsets.all(VeteSpacing.lg),
       child: Column(/* contenido actual */),
     ),
   )
   ```

#### Escenarios de Uso

**Escenario 1: Card con borderRadius unificado**
```dart
Given: MascotaInfoCard necesita mostrar detalles
When: Se usa VeteRadii.md
Then: El borderRadius es consistente con otras Cards (12px)
```

#### Tests Requeridos

**Actualizar** test existente (si existe) para verificar borderRadius = VeteRadii.md

#### Dependencias

- REQ-002 (VeteRadii)
- REQ-005 (VeteCard, opcional)

---

### REQ-010: Migración de AppBars en Páginas

**Prioridad**: ALTA  
**Tipo**: Pages Migration  
**Impacto**: 5 páginas principales

#### Descripción

Reemplazar AppBar estándar por VeteAppBar en todas las páginas para mostrar logo consistentemente.

#### Criterios de Aceptación

**Página 1: mascotas_page.dart**
```dart
// ANTES ❌
appBar: AppBar(
  title: const Text('Mascotas'),
),

// DESPUÉS ✅
appBar: const VeteAppBar(
  title: 'Mascotas',
),
```

**Página 2: mascota_detail_page.dart**
```dart
// ANTES ❌ (4 AppBars duplicados en el código actual)
appBar: AppBar(
  title: Text(mascota.nombre),
  actions: [
    PopupMenuButton(/* ... */),
  ],
),

// DESPUÉS ✅ (un solo AppBar)
appBar: VeteAppBar(
  title: mascota.nombre,
  actions: [
    PopupMenuButton(
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'edit', child: Text('Editar')),
        const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
      ],
      onSelected: (value) {
        if (value == 'edit') {
          context.push('/mascotas/edit/${mascota.id}');
        } else if (value == 'delete') {
          _confirmDelete(context, ref, mascota);
        }
      },
    ),
  ],
),
```

**Página 3: mascota_form_page.dart**
```dart
// ANTES ❌
appBar: AppBar(
  title: Text(isEditMode ? 'Editar Mascota' : 'Nueva Mascota'),
),

// DESPUÉS ✅
appBar: VeteAppBar(
  title: isEditMode ? 'Editar Mascota' : 'Nueva Mascota',
),
```

**Página 4: propietarios_page.dart**
```dart
// ANTES ❌
appBar: AppBar(
  title: const Text('Propietarios'),
),

// DESPUÉS ✅
appBar: const VeteAppBar(
  title: 'Propietarios',
),
```

**Página 5: propietario_form_page.dart**
```dart
// ANTES ❌
appBar: AppBar(
  title: Text(isEditMode ? 'Editar Propietario' : 'Nuevo Propietario'),
),

// DESPUÉS ✅
appBar: VeteAppBar(
  title: isEditMode ? 'Editar Propietario' : 'Nuevo Propietario',
),
```

#### Escenarios de Uso

**Escenario 1: Navegación entre páginas con logo persistente**
```dart
Given: Usuario está en MascotasPage
When: Hace clic en una mascota para ver detalle
Then: MascotaDetailPage muestra VeteAppBar con logo + nombre de mascota
When: Presiona botón back
Then: Regresa a MascotasPage que también muestra VeteAppBar con logo
```

#### Tests Requeridos

**Actualizar** widget tests de cada página para verificar:
1. VeteAppBar está presente
2. Logo se renderiza (verificar `find.byType(Image)`)
3. Título correcto
4. Actions presentes donde corresponda

Ejemplo:
```dart
testWidgets('MascotasPage muestra VeteAppBar con título correcto', (tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const MascotasPage(),
      ),
    ),
  );
  
  expect(find.byType(VeteAppBar), findsOneWidget);
  expect(find.text('Mascotas'), findsOneWidget);
  expect(find.byType(Image), findsOneWidget); // Logo presente
});
```

#### Dependencias

- REQ-004 (VeteAppBar)

---

### REQ-011: Google Fonts Integration

**Prioridad**: CRÍTICA  
**Tipo**: Configuration  
**Impacto**: Toda la aplicación

#### Descripción

Configurar fuente Inter desde Google Fonts para reemplazar Roboto (Material default).

#### Criterios de Aceptación

1. ✅ **pubspec.yaml actualizado**:
   ```yaml
   dependencies:
     flutter:
       sdk: flutter
     google_fonts: ^6.2.1
   ```

2. ✅ **app_theme.dart usa GoogleFonts**:
   ```dart
   import 'package:google_fonts/google_fonts.dart';
   
   class AppTheme {
     static ThemeData get darkTheme {
       final colors = VeteColors.dark();
       
       return ThemeData(
         // ... otras configuraciones ...
         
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
             bodyLarge: const TextStyle(
               fontSize: 16,
               fontWeight: FontWeight.w400,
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
       );
     }
   }
   ```

3. ✅ **Fuente se renderiza correctamente en Web**:
   - Verificar en Chrome DevTools → Network → buscar request a `fonts.googleapis.com`
   - Inspeccionar cualquier Text widget → `font-family` debe ser `'Inter'`

#### Escenarios de Uso

**Escenario 1: Texto de cuerpo usa Inter Regular**
```dart
Given: Un Text widget sin estilos personalizados
When: Se renderiza en la app con AppTheme.darkTheme
Then: La fuente es Inter con peso 400

Text('Esto es texto de cuerpo')
// Resultado: font-family: 'Inter', font-weight: 400
```

**Escenario 2: Título de sección usa Inter Medium**
```dart
Given: Un Text con style titleMedium
When: Se renderiza
Then: La fuente es Inter con peso 500

Text(
  'Información del Propietario',
  style: Theme.of(context).textTheme.titleMedium,
)
// Resultado: font-family: 'Inter', font-weight: 500, font-size: 16px
```

**Escenario 3: Heading usa Inter Bold**
```dart
Given: Un Text con style headlineSmall
When: Se renderiza
Then: La fuente es Inter con peso 700

Text(
  'Detalles de Mascota',
  style: Theme.of(context).textTheme.headlineSmall,
)
// Resultado: font-family: 'Inter', font-weight: 700, font-size: 24px
```

#### Tests Requeridos

**Automatizado**:
```dart
test('AppTheme.darkTheme usa fuente Inter', () {
  final theme = AppTheme.darkTheme;
  expect(theme.textTheme.bodyMedium?.fontFamily, contains('Inter'));
});

test('TextTheme tiene pesos correctos', () {
  final theme = AppTheme.darkTheme;
  expect(theme.textTheme.bodyMedium?.fontWeight, FontWeight.w400);
  expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w500);
  expect(theme.textTheme.headlineSmall?.fontWeight, FontWeight.w700);
});
```

**Manual**:
1. Ejecutar `flutter run -d chrome`
2. Abrir Chrome DevTools → Elements
3. Inspeccionar cualquier `<p>` o `<h1>` generado por Flutter
4. Verificar `font-family: Inter` en Computed Styles
5. Verificar Network tab → filtrar "font" → debe haber request a `fonts.gstatic.com/s/inter/...`

#### Dependencias

- Ninguna (prerequisito para REQ-003)

---

## 4. Requisitos No Funcionales

### NFR-001: Strict TDD Workflow

**Descripción**: Todos los widgets nuevos (VeteAppBar, VeteCard, VeteChip) deben seguir Test-Driven Development.

**Criterios:**
- ✅ Test escrito ANTES de la implementación (Red phase)
- ✅ Implementación mínima para pasar el test (Green phase)
- ✅ Refactorización con tests pasando (Refactor phase)
- ✅ Commits separados: `test: add VeteAppBar tests` → `feat: implement VeteAppBar`

**Justificación:**
- Garantiza que los componentes son testeables por diseño
- Previene regresiones en futuras migraciones
- Documenta el comportamiento esperado

---

### NFR-002: Compatibilidad Web

**Descripción**: La app debe funcionar correctamente en navegadores Web (Chrome, Firefox, Safari).

**Criterios:**
- ✅ Assets (logo) se cargan correctamente en Web (`flutter run -d chrome`)
- ✅ Logo tiene buena resolución en pantallas HiDPI (Retina, 4K)
- ✅ Fuente Inter se carga desde Google Fonts (no local)
- ✅ Colores Kanagawa se renderizan fielmente (no hay conversiones RGB inesperadas)

**Verificación:**
```bash
flutter run -d chrome
# Abrir en localhost:xxxxx
# Inspeccionar DevTools → verificar assets y fuentes
```

---

### NFR-003: Accesibilidad

**Descripción**: La app debe cumplir estándares básicos de accesibilidad (WCAG AA).

**Criterios:**
- ✅ Contraste WCAG AA cumplido:
  - Texto primario (#C5C9C5) sobre fondo (#181820): **8.95:1** (PASS)
  - Botones con accent (#7FB4CA): verificar contraste con texto
- ✅ VeteChip debe tener `Semantics` para lectores de pantalla:
  ```dart
  Semantics(
    label: 'Estado: $label',
    child: Chip(...),
  )
  ```
- ✅ Logo debe tener `Semantics.image` con tooltip:
  ```dart
  Semantics(
    image: true,
    label: 'Logo Veterinaria',
    child: Image.asset(...),
  )
  ```

**Verificación:**
- Usar herramientas de auditoría: Chrome DevTools → Lighthouse → Accessibility
- Target score: ≥ 90/100

---

### NFR-004: Performance

**Descripción**: El rediseño no debe degradar el rendimiento de la aplicación.

**Criterios:**
- ✅ ThemeExtension no causa rebuilds innecesarios:
  - `VeteColors` es `@immutable`
  - `copyWith` y `lerp` tienen complejidad O(1)
- ✅ Logo es PNG optimizado:
  - Tamaño de archivo: < 50KB
  - Usar herramientas como `pngquant` o `ImageOptim` si es necesario
- ✅ Google Fonts se cachea correctamente (verificar en DevTools → Network → response headers `cache-control`)

**Verificación:**
- Flutter DevTools → Performance tab → verificar frame rendering ≤ 16ms
- No debe haber stuttering al navegar entre páginas

---

## 5. Estructura de Implementación

Esta sección define el orden recomendado para la fase TASKS/APPLY.

### Fase 1: Foundation (Design Tokens)

**Tareas:**
1. Crear `lib/core/ui/design_tokens.dart` con:
   - `VeteColors` (factory `dark()`, `copyWith`, `lerp`)
   - `VeteSpacing` (7 constantes)
   - `VeteRadii` (4 constantes)
2. Crear `test/core/ui/vete_colors_test.dart`
3. Crear `test/core/ui/design_tokens_test.dart`

**Criterio de completitud:**
- ✅ Todos los tests de design_tokens pasan
- ✅ `VeteColors.dark()` retorna 13 colores correctos

---

### Fase 2: Theme Configuration

**Tareas:**
4. Actualizar `pubspec.yaml` (google_fonts + assets)
5. Actualizar `lib/core/ui/app_theme.dart`:
   - Integrar `VeteColors` en `extensions`
   - Configurar `GoogleFonts.interTextTheme`
   - Configurar `CardTheme`, `ChipTheme`, `AppBarTheme`
6. Crear `test/core/ui/app_theme_test.dart`

**Criterio de completitud:**
- ✅ `AppTheme.darkTheme.extension<VeteColors>()` retorna colores
- ✅ `textTheme.bodyMedium.fontFamily` contiene 'Inter'

---

### Fase 3: Widgets Base

**Tareas:**
7. TDD: Escribir `test/core/ui/widgets/vete_app_bar_test.dart`
8. Implementar `lib/core/ui/widgets/vete_app_bar.dart`
9. TDD: Escribir `test/core/ui/widgets/vete_card_test.dart`
10. Implementar `lib/core/ui/widgets/vete_card.dart`
11. TDD: Escribir `test/core/ui/widgets/vete_chip_test.dart`
12. Implementar `lib/core/ui/widgets/vete_chip.dart`

**Criterio de completitud:**
- ✅ Todos los widget tests pasan
- ✅ Widgets son reutilizables (no hardcoded values)

---

### Fase 4: Assets

**Tareas:**
13. Crear carpeta `assets/images/`
14. Copiar `logo_veterinaria.png` a `assets/images/`
15. Verificar manualmente: `flutter run -d chrome` → logo se renderiza

**Criterio de completitud:**
- ✅ No hay errores "AssetImage not found" en consola
- ✅ Logo visible en navegador

---

### Fase 5: Migración de Widgets Existentes

**Tareas:**
16. Actualizar `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart`:
    - Reemplazar `Chip` hardcoded por `VeteChip`
    - Usar `VeteColors.primary` en `CircleAvatar`
17. Actualizar `lib/features/mascotas/presentation/widgets/mascota_info_card.dart`:
    - Reemplazar `BorderRadius.circular(12)` por `BorderRadius.circular(VeteRadii.md)`
18. Actualizar tests de widgets si existen

**Criterio de completitud:**
- ✅ No hay referencias a `Colors.green.shade100` o similares
- ✅ Widget tests actualizados pasan

---

### Fase 6: Migración de Páginas

**Tareas:**
19. Actualizar `lib/features/mascotas/presentation/pages/mascotas_page.dart`
20. Actualizar `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` (eliminar 3 AppBars duplicados)
21. Actualizar `lib/features/mascotas/presentation/pages/mascota_form_page.dart`
22. Actualizar `lib/features/propietarios/presentation/pages/propietarios_page.dart`
23. Actualizar `lib/features/propietarios/presentation/pages/propietario_form_page.dart`
24. Actualizar `lib/main.dart` para usar `AppTheme.darkTheme`

**Criterio de completitud:**
- ✅ Todas las páginas muestran `VeteAppBar` con logo
- ✅ No hay `AppBar` duplicados
- ✅ Widget tests de páginas pasan

---

## 6. Criterios de Éxito Final

El rediseño se considera completo cuando se cumplen TODOS estos criterios:

### 6.1 Implementación Completa

- ✅ Las 24 tareas de implementación están completadas
- ✅ Todos los archivos nuevos creados:
  - `lib/core/ui/design_tokens.dart`
  - `lib/core/ui/app_theme.dart`
  - `lib/core/ui/widgets/vete_app_bar.dart`
  - `lib/core/ui/widgets/vete_card.dart`
  - `lib/core/ui/widgets/vete_chip.dart`
  - `assets/images/logo_veterinaria.png`
- ✅ Todos los archivos migrados actualizados

### 6.2 Testing

- ✅ Todos los tests pasan: `flutter test --coverage`
- ✅ Coverage mínimo: 80% en archivos nuevos (design_tokens, widgets)
- ✅ Tests específicos:
  - `vete_colors_test.dart` (3+ tests)
  - `design_tokens_test.dart` (2+ tests)
  - `app_theme_test.dart` (5+ tests)
  - `vete_app_bar_test.dart` (6+ tests)
  - `vete_card_test.dart` (5+ tests)
  - `vete_chip_test.dart` (6+ tests)

### 6.3 Visual

- ✅ App se ejecuta en Chrome sin errores: `flutter run -d chrome`
- ✅ Logo se renderiza en todas las páginas con VeteAppBar
- ✅ Fuente Inter se aplica globalmente (verificar en DevTools)
- ✅ Paleta Kanagawa Dragon visible:
  - Fondo #181820 en Scaffold
  - Cards #1F1F28
  - Texto #C5C9C5
  - Chips verde/rojo según estado

### 6.4 Código Limpio

- ✅ No hay colores hardcoded (búsqueda global de `Colors.` debe retornar solo imports y constantes permitidas)
- ✅ No hay valores mágicos:
  - ❌ `BorderRadius.circular(12)`
  - ✅ `BorderRadius.circular(VeteRadii.md)`
- ✅ No hay AppBar duplicados en `mascota_detail_page.dart`

### 6.5 Compatibilidad

- ✅ Web: Logo y fuente se cargan correctamente en Chrome/Firefox
- ✅ Accesibilidad: Lighthouse score ≥ 90/100
- ✅ Performance: Frame rendering ≤ 16ms (verificar con DevTools)

---

## 7. Escenarios de Validación Manual

### Escenario 1: Navegación con Logo Persistente

**Pasos:**
1. Ejecutar `flutter run -d chrome`
2. Verificar logo en AppBar de `MascotasPage`
3. Hacer clic en una mascota para ver detalle
4. Verificar logo persiste en `MascotaDetailPage`
5. Presionar botón back (flecha izquierda)
6. Logo debe seguir visible en `MascotasPage`

**Resultado esperado:**
- ✅ Logo visible en ambas páginas
- ✅ Botón back automático funciona
- ✅ No hay parpadeo/reload del logo al navegar

---

### Escenario 2: Chips de Estado Semánticos

**Pasos:**
1. Abrir detalle de una mascota activa
2. Verificar chip "Activo" usa color verde Kanagawa (#76946A)
3. Dar de baja la mascota (editar estado → guardar)
4. Volver a detalle
5. Verificar chip cambia a "Inactivo" con color rojo (#C34043)

**Resultado esperado:**
- ✅ Chip success es verde
- ✅ Chip error es rojo
- ✅ Texto del chip es legible (contraste adecuado)

---

### Escenario 3: Tema Oscuro Global

**Pasos:**
1. Abrir app en Chrome
2. Inspeccionar elemento `<body>` en DevTools
3. Verificar `background-color: rgb(24, 24, 32)` (#181820)
4. Inspeccionar cualquier Card
5. Verificar `background-color: rgb(31, 31, 40)` (#1F1F28)
6. Inspeccionar cualquier Text
7. Verificar `color: rgb(197, 201, 197)` (#C5C9C5)

**Resultado esperado:**
- ✅ Scaffold usa fondo Kanagawa
- ✅ Cards usan color surface
- ✅ Texto usa textPrimary
- ✅ NO hay colores azules (#2196F3) ni verdes Material (#4CAF50)

---

### Escenario 4: Fuente Inter Aplicada

**Pasos:**
1. Abrir app en Chrome
2. Abrir DevTools → Elements
3. Inspeccionar cualquier `<p>` generado por Flutter
4. En panel "Computed" buscar `font-family`
5. Verificar valor contiene `Inter`
6. Ir a DevTools → Network → filtrar "font"
7. Verificar hay request a `fonts.gstatic.com` con response 200

**Resultado esperado:**
- ✅ `font-family: Inter, ...` en todos los textos
- ✅ Fuente se descarga de Google Fonts (no local)
- ✅ No hay Roboto en computed styles

---

### Escenario 5: Responsive Logo (HiDPI)

**Pasos:**
1. Ejecutar app en Chrome
2. Abrir DevTools → Toggle device toolbar
3. Seleccionar "Laptop with HiDPI screen" o "iPhone 14 Pro" (3x DPI)
4. Verificar logo se ve nítido (no pixelado)

**Resultado esperado:**
- ✅ Logo mantiene calidad en pantallas Retina
- ✅ Tamaño del logo es proporcional (28px de altura)

---

## 8. Glosario

| Término | Definición |
|---------|------------|
| **Kanagawa Dragon** | Paleta de colores oscura del tema Kanagawa Wave, caracterizada por morados profundos y acentos cian |
| **VeteColors** | ThemeExtension personalizado que encapsula la paleta Kanagawa para la app veterinaria |
| **Design Tokens** | Valores constantes (colores, spacing, radii) que garantizan consistencia visual |
| **ThemeExtension** | Mecanismo de Flutter para extender ThemeData con propiedades custom |
| **Strict TDD** | Test-Driven Development con workflow rígido: Red → Green → Refactor |
| **Widget Test** | Test automatizado que verifica el rendering y comportamiento de widgets |
| **Asset** | Archivo estático (imagen, fuente) empaquetado con la app |
| **Google Fonts** | Servicio de Google que sirve fuentes web; también es un package de Flutter |

---

## 9. Referencias

- **Propuesta**: [02-proposal.md](./02-proposal.md)
- **Paleta Kanagawa Dragon**: [GitHub - rebelot/kanagawa.nvim](https://github.com/rebelot/kanagawa.nvim)
- **WCAG 2.1**: [Web Content Accessibility Guidelines](https://www.w3.org/WAI/WCAG21/quickref/)
- **Flutter ThemeExtension**: [API Docs](https://api.flutter.dev/flutter/material/ThemeExtension-class.html)
- **Google Fonts Package**: [pub.dev](https://pub.dev/packages/google_fonts)

---

**Fin de la Especificación**
