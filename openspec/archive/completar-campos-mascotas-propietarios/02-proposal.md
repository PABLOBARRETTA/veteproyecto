# Propuesta: Completar Campos Mascotas y Propietarios

**Fecha**: 2026-08-04  
**Proyecto**: veteproyecto  
**Autor**: SDD Propose Agent  
**Estado**: Propuesta Formal  

---

## 1. Resumen Ejecutivo

**Objetivo**: Completar campos faltantes del módulo de Gestión de Pacientes y Clientes según especificación veteproyect.md.

**Alcance**:
1. **Mascotas**: Completar captura de `fechaNacimiento` (ya existe en entity) y cambiar `fotoPath` → `foto` (base64) con UI completa
2. **Propietarios**: Agregar `dni` y `direccion` en entity/model, captura en form, y crear `PropietarioDetailPage`

**Motivación**:
- Cumplir requisitos funcionales del documento veteproyect.md (campos obligatorios para MVP)
- Cerrar módulo de Gestión de Clientes (detail page faltante)
- Mantener compatibilidad con Flutter Web (base64 vs file path)

**Impacto**:
- Usuarios: Pueden registrar información completa de mascotas y propietarios
- Sistema: Base de datos más rica, preparada para historia clínica y reportes
- Arquitectura: Sin breaking changes (campos opcionales, backwards compatible)

---

## 2. Decisiones Arquitectónicas

### Decisión 1: Foto → Base64 String ✅ APROBADO

**Contexto**: 
- Campo actual `fotoPath: String?` sugiere almacenamiento de ruta de archivo
- Flutter Web usa IndexedDB (no file system persistente)
- TODO pendiente en mascota_detail_header confirma que display no está implementado

**Opciones Evaluadas**:

| Opción | Pros | Cons | Veredicto |
|--------|------|------|-----------|
| A: File Path | Menor uso de DB | ❌ No funciona en web | ❌ Incompatible |
| B: Base64 | ✅ Compatible web, self-contained | Mayor tamaño DB | ✅ **SELECCIONADA** |
| C: Firebase Storage | Escalable | Requiere backend externo | 🔮 Post-MVP |

**Decisión**: **Opción B - Base64 String**

**Justificación**:
1. **NFR-002 (Web Compatibility)**: Flutter Web requiere solución compatible con IndexedDB
2. **Self-Contained**: No depende de servicios externos (Firebase, S3)
3. **Simplicidad MVP**: Sin configuración de backend adicional
4. **Mitigable**: Compresión estricta reduce impacto de tamaño

**Cambios Requeridos**:
```diff
// Entity: lib/features/mascotas/domain/entities/mascota.dart
- final String? fotoPath;
+ final String? foto;  // base64 encoded string

// Model: lib/features/mascotas/data/models/mascotas_table.dart
Map<String, dynamic> toMap() => {
-  'fotoPath': fotoPath,
+  'foto': foto,
};

factory MascotaCollection.fromMap(Map map) => MascotaCollection(
-  fotoPath: map['fotoPath'],
+  foto: map['foto'],
);
```

**Tradeoffs**:
- ✅ **Ventaja**: Compatible con web, portable, sin dependencias externas
- ⚠️ **Desventaja**: ~100-300KB por imagen comprimida (límite IndexedDB ~50MB-1GB según navegador)
- 🛡️ **Mitigación**: 
  - Compresión obligatoria (resize 800x800px, quality 85%)
  - Validación tamaño máximo (2MB original)
  - VeteImagePicker widget centraliza lógica

**Referencia**: NFR-002 (Compatibilidad Web), veteproyect.md sección 6 (Gestión en la Nube)

---

### Decisión 2: Campos Opcionales (Nullable) ✅ APROBADO

**Contexto**:
- Hive usa serialización manual (toMap/fromMap)
- Pueden existir registros en Hive boxes sin los nuevos campos
- No hay herramientas de migración automática configuradas

**Decisión**: **Todos los nuevos campos son nullable (`String?`, `DateTime?`)**

**Campos afectados**:
- Mascota: `foto: String?` (renombrado de fotoPath)
- Propietario: `dni: String?`, `direccion: String?`

**Implementación**:
```dart
// Propietario Entity
class Propietario {
  final String id;
  final String nombre;
  final String apellido;
  final String? dni;        // NUEVO - nullable
  final String telefono;
  final String? email;
  final String? direccion;  // NUEVO - nullable
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Propietario({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.dni,        // NUEVO - opcional
    required this.telefono,
    this.email,
    this.direccion,  // NUEVO - opcional
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });
}

// Propietario Model - serialización
Map<String, dynamic> toMap() => {
  'id': id,
  'nombre': nombre,
  'apellido': apellido,
  'dni': dni,                // puede ser null
  'telefono': telefono,
  'email': email,
  'direccion': direccion,    // puede ser null
  'estado': estado,
  'fechaAlta': fechaAlta.toIso8601String(),
  'fechaBaja': fechaBaja?.toIso8601String(),
};

factory PropietarioCollection.fromMap(Map map) =>
  PropietarioCollection(
    id: map['id'],
    nombre: map['nombre'],
    apellido: map['apellido'],
    dni: map['dni'] as String?,              // ✅ Backwards compatible
    telefono: map['telefono'],
    email: map['email'] as String?,
    direccion: map['direccion'] as String?,  // ✅ Backwards compatible
    estado: map['estado'] ?? true,
    fechaAlta: DateTime.parse(map['fechaAlta']),
    fechaBaja: map['fechaBaja'] != null
        ? DateTime.parse(map['fechaBaja'])
        : null,
  );
```

**Justificación**:
1. **Backwards Compatibility**: Registros existentes sin estos campos seguirán funcionando
2. **Sin Migración**: No requiere script de migración de Hive boxes
3. **Semántica Clara**: `null` = "no ingresado aún" vs empty string (ambiguo)
4. **Flexibilidad**: Usuarios pueden omitir datos opcionales en forms

**Testing Requirement** (STRICT TDD):
```dart
// test/features/mascotas/data/models/propietario_collection_test.dart
test('fromMap debe manejar campos nuevos ausentes (backwards compatibility)', () {
  // ARRANGE - Map sin dni ni direccion (registro viejo)
  final mapSinNuevosCampos = {
    'id': 'prop-1',
    'nombre': 'Juan',
    'apellido': 'Pérez',
    'telefono': '1234567890',
    'email': 'juan@example.com',
    'estado': true,
    'fechaAlta': '2024-01-01T00:00:00.000',
    // SIN 'dni' ni 'direccion'
  };

  // ACT
  final propietario = PropietarioCollection.fromMap(mapSinNuevosCampos);

  // ASSERT
  expect(propietario.dni, isNull);       // ✅ No debe explotar
  expect(propietario.direccion, isNull); // ✅ No debe explotar
  expect(propietario.nombre, 'Juan');    // ✅ Campos viejos siguen funcionando
});

test('toMap debe incluir campos nuevos (forwards compatibility)', () {
  // ARRANGE
  final propietario = Propietario(
    id: 'prop-1',
    nombre: 'María',
    apellido: 'González',
    dni: '12345678',
    telefono: '0987654321',
    email: 'maria@example.com',
    direccion: 'Av. Siempre Viva 742',
    fechaAlta: DateTime(2026, 8, 4),
  );

  // ACT
  final map = PropietarioCollection(/* ... */).toMap();

  // ASSERT
  expect(map['dni'], '12345678');
  expect(map['direccion'], 'Av. Siempre Viva 742');
});
```

**Tradeoffs**:
- ✅ **Ventaja**: Sin migración, sin breaking changes
- ⚠️ **Desventaja**: UI debe manejar null (placeholders "Sin datos", "Agregar foto")
- 🛡️ **Mitigación**: Componentes UI con manejo elegante de null (ver sección 4)

---

### Decisión 3: PropietarioDetailPage - Crear Completo ✅ APROBADO

**Contexto**:
- Actualmente NO existe página de detalle para propietarios
- MascotaDetailPage existe como patrón de referencia
- veteproyect.md requiere "Visualización de mascotas asociadas" en gestión de clientes

**Decisión**: **Crear `PropietarioDetailPage` completa en este ciclo**

**Alcance de la página**:
1. Header con VeteAppBar (logo + "Detalle de Propietario")
2. Sección "Datos Personales" con MascotaInfoCard:
   - Nombre completo
   - DNI (placeholder "Sin datos" si null)
   - Teléfono
   - Email (placeholder si null)
   - Dirección (placeholder si null)
3. Sección "Mascotas Asociadas" (lista de mascotas del propietario)
4. Estados: loading, error, not found, data (igual que MascotaDetailPage)
5. Integración con Riverpod provider

**Patrón reutilizado**:
```dart
// Similar a mascota_detail_page.dart
class PropietarioDetailPage extends ConsumerWidget {
  final String propietarioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietarioAsync = ref.watch(
      getPropietarioByIdProvider(propietarioId),
    );

    return Scaffold(
      appBar: const VeteAppBar(title: 'Detalle de Propietario'),
      body: propietarioAsync.when(
        data: (propietario) => _buildDataState(propietario),
        loading: () => _buildLoadingState(),
        error: (error, _) => _buildErrorState(error),
      ),
    );
  }

  Widget _buildDataState(Propietario propietario) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(VeteSpacing.lg),
      child: Column(
        children: [
          MascotaInfoCard(
            title: 'Datos Personales',
            rows: [
              InfoRow(label: 'Nombre', value: '${propietario.nombre} ${propietario.apellido}'),
              InfoRow(label: 'DNI', value: propietario.dni ?? 'Sin datos'),
              InfoRow(label: 'Teléfono', value: propietario.telefono),
              InfoRow(label: 'Email', value: propietario.email ?? 'Sin datos'),
              InfoRow(label: 'Dirección', value: propietario.direccion ?? 'Sin datos'),
            ],
          ),
          const SizedBox(height: VeteSpacing.lg),
          // TODO: Sección mascotas asociadas (requiere query)
        ],
      ),
    );
  }
}
```

**Componentes reutilizados**:
- ✅ `VeteAppBar` (Kanagawa branding)
- ✅ `MascotaInfoCard` (funciona para cualquier datos tabulares)
- ✅ `InfoRow` (label: value pattern)
- ✅ `VeteColors` (palette)
- ✅ `VeteSpacing` (spacing tokens)

**Ruta de navegación**:
```dart
// go_router configuration
GoRoute(
  path: '/propietarios/:id',
  name: 'propietario-detail',
  builder: (context, state) {
    final id = state.pathParameters['id']!;
    return PropietarioDetailPage(propietarioId: id);
  },
),
```

**Justificación**:
1. **Completitud**: Cierra módulo "Gestión de Clientes" (faltaba detail page)
2. **Consistencia UX**: Patrón simétrico con MascotaDetailPage
3. **Requisito funcional**: veteproyect.md especifica visualización completa

**Esfuerzo estimado**: Medio (reusa 80% de patrón existente)

---

### Decisión 4: VeteImagePicker - Widget Técnico Especializado

**Contexto**:
- Base64 aprobado → necesita widget que maneje compresión, validación, preview
- Riesgo de IndexedDB saturado si no hay control estricto de tamaño
- Requiere reutilización en múltiples forms (mascotas, futuras entidades con foto)

**Decisión**: **Crear VeteImagePicker widget con especificación técnica estricta**

**Especificación Técnica**:

**Ubicación**: `lib/core/ui/widgets/vete_image_picker.dart`

**Interface**:
```dart
class VeteImagePicker extends StatefulWidget {
  /// Callback con base64 string (null si se removió)
  final ValueChanged<String?> onImageSelected;
  
  /// Imagen actual (base64), puede ser null
  final String? initialImage;
  
  /// Tamaño máximo ANTES de compresión (bytes)
  final int maxSizeBytes;
  
  /// Dimensiones target después de resize (px)
  final int targetSize;
  
  /// Calidad de compresión JPEG (0-100)
  final int quality;

  const VeteImagePicker({
    required this.onImageSelected,
    this.initialImage,
    this.maxSizeBytes = 2 * 1024 * 1024,  // 2MB default
    this.targetSize = 800,                 // 800x800px default
    this.quality = 85,                     // 85% default
  });
}
```

**Comportamiento**:

1. **Display State**:
   - Si `initialImage != null`: Mostrar preview (Image.memory de base64 decoded)
   - Si `initialImage == null`: Mostrar botón "Agregar foto" con icono

2. **Selección**:
   - Tap en botón → `ImagePicker.pickImage(source: ImageSource.gallery)`
   - Validar tamaño original: si > `maxSizeBytes` → mostrar SnackBar error
   - Si válido → comprimir imagen

3. **Compresión Pipeline**:
   ```dart
   Future<Uint8List> _compressImage(Uint8List originalBytes) async {
     // 1. Decode
     final img.Image? image = img.decodeImage(originalBytes);
     if (image == null) throw Exception('Invalid image format');
     
     // 2. Resize (mantener aspect ratio)
     final img.Image resized = img.copyResize(
       image,
       width: targetSize,
       height: targetSize,
       interpolation: img.Interpolation.linear,
     );
     
     // 3. Encode JPEG con quality
     final compressedBytes = img.encodeJpg(resized, quality: quality);
     
     return Uint8List.fromList(compressedBytes);
   }
   ```

4. **Base64 Encoding**:
   ```dart
   final base64String = base64Encode(compressedBytes);
   onImageSelected(base64String);
   ```

5. **Remove**:
   - Tap en icono X sobre preview → `onImageSelected(null)`

6. **Error Handling**:
   - Imagen inválida → SnackBar "Formato no soportado"
   - Tamaño excedido → SnackBar "La imagen debe ser menor a 2MB"
   - Picker cancelado → no action

**UI Design** (Kanagawa):
```dart
Widget build(BuildContext context) {
  final colors = Theme.of(context).extension<VeteColors>()!;
  
  if (_currentBase64 != null) {
    // Preview mode
    return Stack(
      alignment: Alignment.topRight,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(VeteRadii.md),
          child: Image.memory(
            base64Decode(_currentBase64!),
            height: 150,
            width: 150,
            fit: BoxFit.cover,
          ),
        ),
        IconButton(
          icon: Icon(Icons.close, color: colors.error),
          onPressed: _removeImage,
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
          ),
        ),
      ],
    );
  } else {
    // Empty mode
    return OutlinedButton.icon(
      onPressed: _pickImage,
      icon: Icon(Icons.add_photo_alternate, color: colors.accent),
      label: Text('Agregar foto', style: TextStyle(color: colors.accent)),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: colors.accent),
        padding: const EdgeInsets.symmetric(
          horizontal: VeteSpacing.lg,
          vertical: VeteSpacing.md,
        ),
      ),
    );
  }
}
```

**Dependencies requeridas**:
```yaml
# pubspec.yaml
dependencies:
  image_picker: ^1.0.0      # File picker (funciona en web con html input)
  image: ^4.1.0             # Compression y resize

# NOTA: image_picker funciona en web sin image_picker_web adicional (desde v1.0.0)
```

**Testing Strategy** (Strict TDD):
```dart
// test/core/ui/widgets/vete_image_picker_test.dart
group('VeteImagePicker', () {
  testWidgets('muestra botón "Agregar foto" cuando initialImage es null', (tester) async {
    // ...
  });

  testWidgets('muestra preview cuando initialImage tiene base64', (tester) async {
    // ...
  });

  testWidgets('llama onImageSelected(null) al presionar botón X', (tester) async {
    // ...
  });

  // Compression tests (unit)
  test('comprime imagen 2000x2000 a 800x800', () async {
    // Mock image bytes
    // Verify output size
  });

  test('rechaza imágenes mayores a maxSizeBytes', () async {
    // Mock 3MB image
    // Verify no callback called
  });
});
```

**Mitigación de Riesgo IndexedDB**:
- ✅ Validación estricta pre-compresión (2MB)
- ✅ Compresión obligatoria (resize + quality)
- ✅ Tamaño estimado post-compresión: ~100-300KB
- ✅ Widget centralizado (fácil ajustar parámetros globalmente)
- ✅ Futuro: agregar telemetry de tamaños (analytics)

**Referencia**: NFR-003 (Tiempo de respuesta), Riesgo #1 (Saturación IndexedDB)

---

## 3. Scope Definition

### In Scope ✅

**Domain Layer**:
1. Renombrar `fotoPath` → `foto` en Mascota entity
2. Actualizar serialización Mascota model (toMap/fromMap)
3. Agregar `dni: String?` en Propietario entity
4. Agregar `direccion: String?` en Propietario entity
5. Actualizar serialización Propietario model (toMap/fromMap)
6. Tests unitarios backwards compatibility (fromMap con campos faltantes)

**UI - Forms**:
7. Agregar DatePicker para `fechaNacimiento` en mascota_form_page
8. Agregar VeteImagePicker para `foto` en mascota_form_page
9. Agregar TextFormField DNI con validación en propietario_form_page
10. Agregar TextFormField dirección (multiline) en propietario_form_page

**UI - Display**:
11. Completar TODO: mostrar `foto` (base64) en mascota_detail_header
12. Crear `PropietarioDetailPage` completa (datos + mascotas asociadas)

**Widgets**:
13. Crear `VeteImagePicker` widget con compresión
14. Agregar barrel export en core/ui/widgets/widgets.dart

**Tests**:
15. Tests unitarios entities (Mascota, Propietario con nuevos campos)
16. Tests unitarios models (serialización forwards/backwards compatibility)
17. Tests widget VeteImagePicker (display, selección, compresión mock)
18. Tests widget PropietarioDetailPage (states, display)

**Dependencies**:
19. Agregar `image_picker` y `image` a pubspec.yaml

### Out of Scope ❌

**Funcionalidad Extendida**:
- ❌ Edición de registros existentes (puede existir o no - verificar en spec)
- ❌ Búsqueda por DNI (futuro)
- ❌ Validación DNI con API RENAPER (fuera de MVP)
- ❌ Geolocalización de dirección (futuro)
- ❌ Múltiples fotos por mascota (futura galería)

**Optimizaciones Avanzadas**:
- ❌ Lazy loading de imágenes en listas (optimización post-MVP)
- ❌ Thumbnails separados (requiere segundo campo)
- ❌ Firebase Storage migration (post-MVP)
- ❌ Service Worker para cache de imágenes

**Otros Módulos**:
- ❌ Historia Clínica (fase futura)
- ❌ Turnos (fase futura)
- ❌ Reportes con foto (fase futura)

---

## 4. Non-Functional Requirements

### NFR-001: Compatibilidad Backwards
- **Requisito**: Registros existentes sin nuevos campos deben seguir funcionando
- **Validación**: Tests de fromMap con maps sin dni/direccion/foto
- **Criterio**: 0 errores al cargar registros viejos

### NFR-002: Compatibilidad Web ✅ CRÍTICO
- **Requisito**: Solución de foto debe funcionar en Flutter Web
- **Solución**: Base64 en IndexedDB
- **Validación**: Ejecutar app en Chrome, agregar foto, recargar página
- **Criterio**: Foto persiste después de refresh

### NFR-003: Performance IndexedDB
- **Requisito**: Imágenes no deben saturar navegador
- **Solución**: Compresión estricta (800x800px, quality 85%)
- **Validación**: Agregar 20 fotos, medir tamaño Hive box (DevTools)
- **Criterio**: 20 fotos < 10MB total (~500KB promedio por foto)

### NFR-004: UX - Manejo de Null
- **Requisito**: UI debe manejar gracefully campos opcionales null
- **Solución**: Placeholders elegantes ("Sin datos", "Agregar foto")
- **Validación**: Visual QA en detail pages
- **Criterio**: Sin "null" text visible, sin crashes

### NFR-005: Validación DNI
- **Requisito**: DNI debe validar formato argentino (7-8 dígitos)
- **Solución**: Regex `^\d{7,8}$` en form validator
- **Validación**: Tests de validación form
- **Criterio**: DNI inválido muestra error, válido permite submit

---

## 5. Risks and Mitigations

### Alto Impacto

**R1: Saturación IndexedDB con Base64**
- **Probabilidad**: Media
- **Impacto**: Alto (app deja de funcionar si navegador rechaza writes)
- **Mitigación**:
  - ✅ Compresión obligatoria en VeteImagePicker
  - ✅ Validación tamaño pre-compresión (2MB max)
  - ✅ Resize a 800x800px (reduce ~70% tamaño original)
  - ✅ Quality 85% JPEG (balance calidad/tamaño)
  - ✅ Futuro: Telemetry de tamaño total Hive box (warning >50MB)
- **Plan B**: Si se alcanza límite, migrar a Firebase Storage (documentado como post-MVP)

**R2: Breaking Changes en Serialización**
- **Probabilidad**: Baja (con nullable)
- **Impacto**: Alto (data loss, crashes)
- **Mitigación**:
  - ✅ Strict TDD: tests FIRST verificando backwards compatibility
  - ✅ Campos nullable (fromMap con key faltante = null)
  - ✅ QA manual: probar app con Hive box existente antes de release
- **Plan B**: Rollback + data migration script (no debería ser necesario)

### Medio Impacto

**R3: Modo Edición No Existe**
- **Probabilidad**: Media (no confirmado en exploración)
- **Impacto**: Medio (registros viejos quedan sin actualizar)
- **Mitigación**:
  - ⚠️ Verificar en fase Spec si mascota_form_page y propietario_form_page soportan edición
  - ✅ Si NO existe: agregar al scope (low effort, reusa form)
  - ✅ Si SÍ existe: verificar que nuevos campos aparezcan en modo edit
- **Plan B**: Crear forms de edición separados (duplica effort)

**R4: ImagePicker Web UX Subóptima**
- **Probabilidad**: Alta (web file picker es básico)
- **Impacto**: Medio (UX menos pulida que nativa)
- **Mitigación**:
  - ✅ Usar package oficial `image_picker` (mejor UX que html input raw)
  - ✅ Feedback visual claro (preview thumbnail)
  - ✅ Mensajes de error descriptivos
- **Aceptación**: Web file pickers son inherentemente limitados vs mobile

### Bajo Impacto

**R5: DNI Internacional**
- **Probabilidad**: Baja (app aparentemente para Argentina)
- **Impacto**: Bajo (validación falla para otros países)
- **Mitigación**:
  - ✅ Documentar limitación en código (comment)
  - ✅ Hacer campo opcional (no bloquea uso internacional)
- **Futuro**: Agregar selector país + validación dinámica

---

## 6. Success Criteria

### Funcionales
- ✅ Usuario puede seleccionar fecha de nacimiento en form de mascota
- ✅ Usuario puede subir foto de mascota (< 2MB)
- ✅ Foto se muestra comprimida en detail page
- ✅ Usuario puede ingresar DNI de propietario (7-8 dígitos validados)
- ✅ Usuario puede ingresar dirección multiline de propietario
- ✅ PropietarioDetailPage muestra todos los datos (incluyendo DNI y dirección)
- ✅ Placeholders elegantes para campos null ("Sin datos", "Agregar foto")

### Técnicos
- ✅ 100% tests passing (Strict TDD)
- ✅ Backwards compatibility verificada (test con map sin nuevos campos)
- ✅ Forwards compatibility verificada (toMap incluye nuevos campos)
- ✅ Compresión funcional (imagen 2000x2000 → ~800x800, <300KB)
- ✅ Flutter analyze: 0 warnings
- ✅ Foto persiste en IndexedDB después de refresh

### Performance
- ✅ 20 fotos comprimidas < 10MB total en Hive
- ✅ Form submission < 3 segundos con foto (NFR-003)
- ✅ Detail page load < 2 segundos con foto

### UX
- ✅ Sin "null" text visible en UI
- ✅ Mensajes de error claros en español
- ✅ Preview de foto antes de guardar
- ✅ Botón remove foto funcional

---

## 7. Dependencies and Prerequisites

### Técnicas
- ✅ Hive configurado (ya existe)
- ✅ Riverpod providers configurados (ya existe)
- ✅ go_router configurado (ya existe)
- ✅ Kanagawa theme implementado (ya existe)
- ✅ MascotaInfoCard widget (reutilizable, ya existe)
- ✅ VeteAppBar widget (ya existe)
- ⚠️ Agregar dependencies: `image_picker`, `image`

### Conocimiento
- Developer debe entender:
  - ✅ Hive manual serialization (toMap/fromMap)
  - ✅ Base64 encoding/decoding
  - ✅ Image compression (resize, quality)
  - ✅ Reactive forms validation (ya usado)
  - ✅ Riverpod AsyncValue states (ya usado)

### Recursos
- ⚠️ Imágenes de prueba (mínimo 5 fotos >1MB para QA)
- ⚠️ Registro de propietario sin DNI/dirección (para test backwards compatibility)

---

## 8. Alternatives Considered

### Alt 1: Firebase Storage para Fotos
- **Pro**: Escalable, mejor performance
- **Con**: Requiere backend, costo, complejidad
- **Decisión**: Rejected para MVP, consideración post-MVP
- **Razón**: Base64 es suficiente para volumen MVP, Firebase agrega dependencia externa innecesaria

### Alt 2: Campos Requeridos (no nullable)
- **Pro**: Simplifica validación UI
- **Con**: Requiere migración datos, fuerza ingreso de datos faltantes
- **Decisión**: Rejected
- **Razón**: Breaking change innecesario, usuarios pueden no tener DNI a mano

### Alt 3: PropietarioDetailPage en Fase Separada
- **Pro**: Reduce scope actual
- **Con**: Módulo queda incompleto, requiere otro ciclo SDD
- **Decisión**: Rejected
- **Razón**: Effort es bajo (reusa patrón), mejor cerrar módulo ahora

### Alt 4: Imagen URL Externa (sin hosting)
- **Pro**: Menor DB size
- **Con**: Requiere que usuario provea URL, no self-contained
- **Decisión**: Rejected
- **Razón**: UX pobre (usuario debe subir a Imgur/etc primero), no alineado con app self-contained

---

## 9. Timeline and Effort Estimate

### Por Fase (Strict TDD)

**Fase 1: Domain & Data** (~2-3 horas)
- Tasks 1-6: Entity changes + serialización + tests
- Estimate: 30min por task (TDD: test FIRST, then code)
- Critical path: Tests backwards compatibility

**Fase 2: VeteImagePicker** (~2-3 horas)
- Task 13: Widget + compression logic + tests
- Estimate: 2 horas (compression testing complejo)
- Critical path: Mocking image picker en tests

**Fase 3: Forms** (~2-3 horas)
- Tasks 7-10: Agregar inputs a forms existentes
- Estimate: 30-45min por task
- Critical path: Integración VeteImagePicker en mascota_form

**Fase 4: Display** (~3-4 horas)
- Task 11: Completar TODO en mascota_detail_header
- Task 12: Crear PropietarioDetailPage completa
- Estimate: 1 hora (TODO), 2 horas (detail page completa)
- Critical path: Query mascotas asociadas en PropietarioDetailPage

**Fase 5: Testing & QA** (~1-2 horas)
- Tests widgets
- Tests integration
- Manual QA (foto, backwards compatibility)

**Total Estimado**: **10-15 horas** (1.5-2 días de desarrollo)

**Breakdown por rol**:
- Domain/Data: 20% (tests + serialización)
- Widgets: 25% (VeteImagePicker complejo)
- Forms: 20% (integración)
- Display: 25% (PropietarioDetailPage nueva)
- Testing/QA: 10%

---

## 10. Approval Checklist

### Para Proceder a Fase Spec
- [x] Decisión Base64 validada (NFR-002 web compatibility)
- [x] Decisión nullable validada (backwards compatibility)
- [x] Scope PropietarioDetailPage validado
- [x] VeteImagePicker especificación técnica completa
- [x] Riesgos identificados y mitigados
- [x] Dependencies listadas (image_picker, image)
- [x] Strict TDD confirmado para Domain layer
- [ ] **User Approval Required** ← PENDING

### Bloqueadores
- ❌ Ninguno identificado

### Preguntas Abiertas
- ⚠️ ¿Existe modo edición en mascota_form_page y propietario_form_page? (verificar en Spec)
- ⚠️ ¿PropietarioDetailPage debe mostrar mascotas asociadas o solo datos del propietario? (scope confirmado: SÍ mostrar mascotas)

---

## 11. Next Steps

### Immediate (si se aprueba)
1. **User Review**: Validar esta propuesta
2. **sdd-spec**: Escribir especificación detallada (requisitos funcionales, validaciones, casos de uso)
3. **sdd-design**: Diseño técnico detallado (diagramas clase, flujo datos, mockups UI)

### Post-Approval
4. **sdd-tasks**: Descomponer en tareas atómicas TDD
5. **sdd-apply**: Implementación con Strict TDD (test FIRST)
6. **sdd-verify**: Validación contra spec + success criteria
7. **sdd-archive**: Cierre y aprendizajes

---

**Propuesta generada**: 2026-08-04  
**Estado**: ⏳ Pending User Approval  
**Próxima fase**: sdd-spec (si se aprueba)

---

_Esta propuesta fue generada siguiendo el protocolo SDD. Todas las decisiones arquitectónicas están documentadas con tradeoffs y mitigaciones._
