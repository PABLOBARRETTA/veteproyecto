# Diseño Técnico: Completar Campos Mascotas y Propietarios

**Fecha**: 2026-08-04  
**Proyecto**: veteproyecto  
**Estado**: Diseño Técnico  
**Basado en**: 02-proposal.md (APROBADO), 03-spec.md (APROBADO)

---

## 1. Arquitectura General

### 1.1 Capas Afectadas

```
┌──────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER                         │
├──────────────────────────────────────────────────────────────┤
│  NUEVOS:                                                      │
│  • VeteImagePicker (widget reusable)                         │
│  • PropietarioDetailPage (screen)                            │
│                                                               │
│  MODIFICADOS:                                                │
│  • MascotaFormPage (+ fechaNacimiento + VeteImagePicker)     │
│  • PropietarioFormPage (+ dni + direccion)                   │
│  • MascotaDetailHeader (+ foto display con base64)           │
│                                                               │
│  PROVIDERS (Riverpod):                                       │
│  • propietariosProvider (sin cambios)                        │
│  • getPropietarioByIdProvider (sin cambios)                  │
│  • getMascotasByPropietarioIdProvider (NUEVO)                │
│  • imagePickerServiceProvider (NUEVO - para testing)         │
└──────────────────────────────────────────────────────────────┘
                              ↓
┌──────────────────────────────────────────────────────────────┐
│                      DOMAIN LAYER                             │
├──────────────────────────────────────────────────────────────┤
│  MODIFICADOS:                                                │
│  • Mascota Entity (+ foto: String? base64)                   │
│  • Propietario Entity (+ dni: String?, direccion: String?)   │
│                                                               │
│  REPOSITORIOS:                                               │
│  • IMascotasRepository (+getMascotasByPropietarioId)         │
└──────────────────────────────────────────────────────────────┘
                              ↓
┌──────────────────────────────────────────────────────────────┐
│                       DATA LAYER                              │
├──────────────────────────────────────────────────────────────┤
│  MODIFICADOS:                                                │
│  • MascotaCollection (toMap/fromMap + foto field)            │
│  • PropietarioCollection (toMap/fromMap + dni + direccion)   │
│  • MascotasDao (+getMascotasByPropietarioId query)           │
│  • MascotasRepositoryImpl (implementa nuevo método)          │
└──────────────────────────────────────────────────────────────┘
                              ↓
┌──────────────────────────────────────────────────────────────┐
│                     PERSISTENCE (Hive)                        │
├──────────────────────────────────────────────────────────────┤
│  Box 'mascotas': Map con foto: String? (base64)              │
│  Box 'propietarios': Map con dni: String?, direccion: String?│
└──────────────────────────────────────────────────────────────┘
```

### 1.2 Principios de Diseño

- **Clean Architecture**: Separación estricta de responsabilidades
- **Testability**: Abstracción de ImagePicker para mocking
- **Web Compatibility**: Base64 para imágenes (IndexedDB-friendly)
- **Backward Compatibility**: Nuevos campos opcionales (nullable)
- **Reusability**: VeteImagePicker como widget standalone
- **Kanagawa Design System**: Uso consistente de VeteColors, VeteSpacing, VeteRadii

---

## 2. VeteImagePicker - Diseño Detallado

### 2.1 State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle: Initial
    Idle --> Picking: User taps "Agregar foto"
    Picking --> Validating: XFile received
    Picking --> Idle: User cancelled picker
    Validating --> Error: Size > 2MB
    Validating --> Compressing: Size OK
    Error --> Idle: Error shown (SnackBar)
    Compressing --> Ready: Compression success
    Compressing --> Error: Compression failed
    Ready --> Picking: User taps preview (change photo)
    Ready --> Idle: User taps X (remove photo)
    Idle --> [*]
```

**Estados**:
- **Idle**: Sin foto, botón "Agregar foto" visible
- **Picking**: File picker abierto, esperando selección usuario
- **Validating**: XFile recibido, verificando tamaño original
- **Compressing**: Comprimiendo imagen (resize + encode JPEG)
- **Ready**: Foto lista, preview visible con botón X
- **Error**: Error mostrado (SnackBar), vuelve a Idle

### 2.2 Data Flow - Pipeline Completo

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        VETE IMAGE PICKER PIPELINE                        │
└─────────────────────────────────────────────────────────────────────────┘

1. USER INTERACTION
   │
   ├─ Button: "Agregar foto" (OutlinedButton.icon)
   │  └─ onPressed: _pickImage()
   │
   └─> ImagePickerService.pickImage(source: ImageSource.gallery)
           │
           ├─ Calls: ImagePicker().pickImage(
           │    source: ImageSource.gallery,
           │    maxWidth: 4000,    // Pre-limit antes de compression
           │    maxHeight: 4000,
           │  )
           │
           └─> Returns: XFile?
                  │
                  ├─ null → User cancelled → setState(idle)
                  │
                  └─> XFile received
                         │
                         ↓

2. FILE SELECTION & VALIDATION
   │
   ├─ Read bytes: final bytes = await xFile.readAsBytes()
   │
   ├─ Check size: bytes.length < 2MB (2 * 1024 * 1024)
   │  │
   │  ├─ FALSE → Show SnackBar("La imagen debe ser menor a 2MB")
   │  │         → setState(idle)
   │  │         → ABORT
   │  │
   │  └─ TRUE → Continue to compression
   │
   └─> Pass bytes to _compressImage(bytes)
          │
          ↓

3. COMPRESSION PIPELINE (package `image`)
   │
   ├─ Decode: img.Image? image = img.decodeImage(bytes)
   │  │
   │  ├─ null → FormatException("Invalid image")
   │  │       → Show SnackBar("Formato no soportado")
   │  │       → setState(idle)
   │  │       → ABORT
   │  │
   │  └─> img.Image object (pixel matrix)
   │         │
   │         ↓
   │
   ├─ Calculate Target Dimensions (maintain aspect ratio):
   │  │
   │  │  const targetSize = 800;
   │  │  
   │  │  if (image.width > image.height) {
   │  │    // Landscape
   │  │    width = targetSize;
   │  │    height = (image.height * targetSize / image.width).round();
   │  │  } else {
   │  │    // Portrait or Square
   │  │    height = targetSize;
   │  │    width = (image.width * targetSize / image.height).round();
   │  │  }
   │  │
   │  └─> width, height (max dimension = 800px)
   │         │
   │         ↓
   │
   ├─ Resize Image:
   │  │
   │  │  final resized = img.copyResize(
   │  │    image,
   │  │    width: width,
   │  │    height: height,
   │  │    interpolation: img.Interpolation.linear,  // Quality vs speed
   │  │  );
   │  │
   │  └─> img.Image resized (800x800 max)
   │         │
   │         ↓
   │
   ├─ Encode JPEG with Quality:
   │  │
   │  │  final compressed = img.encodeJpg(
   │  │    resized,
   │  │    quality: 85,  // Sweet spot: 85% quality, ~70% size reduction
   │  │  );
   │  │
   │  └─> List<int> compressed (JPEG bytes)
   │         │
   │         ↓
   │
   └─> Return Uint8List.fromList(compressed)
          │
          ↓

4. BASE64 ENCODING
   │
   ├─ Convert: final base64String = base64Encode(compressedBytes)
   │
   └─> String (base64 encoded)
          │
          │  Example size:
          │  • Original: 1920x1080 JPEG @ 1.8MB
          │  • Resized: 800x450 JPEG @ 85% quality
          │  • Compressed bytes: ~120KB
          │  • Base64 string: ~160KB (33% overhead)
          │
          ↓

5. CALLBACK & UI UPDATE
   │
   ├─ Call: widget.onImageSelected(base64String)
   │  └─> Parent (MascotaFormPage) updates state
   │
   ├─ Update internal state:
   │  └─> setState(() {
   │        _imageBase64 = base64String;
   │        _isLoading = false;
   │      })
   │
   └─> Display Preview:
          │
          └─ Image.memory(
               base64Decode(_imageBase64!),
               width: 150,
               height: 150,
               fit: BoxFit.cover,
             )
             │
             └─> User sees preview thumbnail
                    │
                    ├─ Tap X → Clear → Call onImageSelected(null)
                    └─ Tap preview → _pickImage() (replace photo)
```

### 2.3 Compression Logic - Código Detallado

```dart
// lib/core/ui/widgets/vete_image_picker.dart

import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import '../../../core/providers/image_picker_provider.dart';
import '../../../core/ui/theme/vete_colors.dart';
import '../../../core/ui/theme/vete_spacing.dart';
import '../../../core/ui/theme/vete_radii.dart';

class VeteImagePicker extends ConsumerStatefulWidget {
  final void Function(String? base64Image) onImageSelected;
  final String? initialImage; // Para edit mode

  const VeteImagePicker({
    super.key,
    required this.onImageSelected,
    this.initialImage,
  });

  @override
  ConsumerState<VeteImagePicker> createState() => _VeteImagePickerState();
}

class _VeteImagePickerState extends ConsumerState<VeteImagePicker> {
  String? _imageBase64;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _imageBase64 = widget.initialImage;
  }

  /// Pick image from gallery and compress
  Future<void> _pickImage() async {
    try {
      setState(() => _isLoading = true);

      // 1. Pick image via abstracted service (testable)
      final picker = ref.read(imagePickerServiceProvider);
      final xFile = await picker.pickImage(source: ImageSource.gallery);

      if (xFile == null) {
        // User cancelled
        setState(() => _isLoading = false);
        return;
      }

      // 2. Read bytes
      final bytes = await xFile.readAsBytes();

      // 3. Validate size (before compression)
      const maxSizeBytes = 2 * 1024 * 1024; // 2MB
      if (bytes.length > maxSizeBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('La imagen debe ser menor a 2MB'),
              backgroundColor: VeteColors.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // 4. Compress image
      final compressedBytes = await _compressImage(bytes);

      // 5. Encode to base64
      final base64String = base64Encode(compressedBytes);

      // 6. Update state and callback
      setState(() {
        _imageBase64 = base64String;
        _isLoading = false;
      });

      widget.onImageSelected(base64String);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al procesar imagen: ${e.toString()}'),
            backgroundColor: VeteColors.error,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  /// Compress image: resize + JPEG encoding
  /// 
  /// Steps:
  /// 1. Decode bytes to Image object (pixel matrix)
  /// 2. Calculate target dimensions (maintain aspect ratio, max 800px)
  /// 3. Resize using linear interpolation
  /// 4. Encode as JPEG with 85% quality
  /// 
  /// Returns: Compressed bytes (~150-300KB for typical photos)
  Future<Uint8List> _compressImage(Uint8List originalBytes) async {
    // 1. Decode
    final img.Image? image = img.decodeImage(originalBytes);
    if (image == null) {
      throw const FormatException('Invalid image format');
    }

    // 2. Calculate target dimensions
    const targetSize = 800;
    int width, height;

    if (image.width > image.height) {
      // Landscape: limit width
      width = targetSize;
      height = (image.height * targetSize / image.width).round();
    } else {
      // Portrait or Square: limit height
      height = targetSize;
      width = (image.width * targetSize / image.height).round();
    }

    // 3. Resize with linear interpolation (good quality vs performance)
    final resized = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );

    // 4. Encode as JPEG (quality 85 = sweet spot)
    final compressed = img.encodeJpg(resized, quality: 85);

    return Uint8List.fromList(compressed);
  }

  /// Remove current image
  void _removeImage() {
    setState(() => _imageBase64 = null);
    widget.onImageSelected(null);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: VeteColors.accent,
        ),
      );
    }

    if (_imageBase64 != null) {
      // Preview mode
      return _buildPreview();
    }

    // Empty mode
    return _buildAddButton();
  }

  Widget _buildAddButton() {
    return OutlinedButton.icon(
      onPressed: _pickImage,
      icon: const Icon(Icons.add_photo_alternate),
      label: const Text('Agregar foto'),
      style: OutlinedButton.styleFrom(
        foregroundColor: VeteColors.accent,
        side: BorderSide(color: VeteColors.accent),
        padding: EdgeInsets.symmetric(
          horizontal: VeteSpacing.lg,
          vertical: VeteSpacing.md,
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return GestureDetector(
      onTap: _pickImage, // Tap preview to change photo
      child: Stack(
        children: [
          // Image preview
          ClipRRect(
            borderRadius: BorderRadius.circular(VeteRadii.md),
            child: Image.memory(
              base64Decode(_imageBase64!),
              width: 150,
              height: 150,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 150,
                  height: 150,
                  color: VeteColors.surface,
                  child: Icon(
                    Icons.broken_image,
                    size: 48,
                    color: VeteColors.textSecondary,
                  ),
                );
              },
            ),
          ),
          // Remove button (top-right)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              decoration: BoxDecoration(
                color: VeteColors.surface.withOpacity(0.9),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(Icons.close, color: VeteColors.error, size: 20),
                padding: EdgeInsets.all(VeteSpacing.xs),
                constraints: const BoxConstraints(),
                onPressed: _removeImage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

### 2.4 Error Handling

| Error Scenario | Detection | User Feedback | Recovery |
|----------------|-----------|---------------|----------|
| **User cancelled picker** | `xFile == null` | None (silent) | Return to idle state |
| **File > 2MB** | `bytes.length > maxSizeBytes` | SnackBar "La imagen debe ser menor a 2MB" | Stay idle, allow retry |
| **Invalid format** | `img.decodeImage() == null` | SnackBar "Formato no soportado" | Stay idle, allow retry |
| **Compression failed** | Exception in `_compressImage()` | SnackBar "Error al procesar imagen: {error}" | Stay idle, allow retry |
| **Base64 decode failed** | `base64Decode()` throws | ErrorBuilder in Image.memory | Show broken_image icon |

**Defensive Programming**:
- All async operations wrapped in try-catch
- Mounted checks before showing SnackBars
- Error builder in Image.memory for corrupted base64
- Null checks for XFile and decoded Image

### 2.5 Performance Considerations

**Compression Impact**:
- Original: 1920x1080 JPEG @ 1.8MB → ~80ms decode
- Resize: 800x450 @ linear interpolation → ~120ms
- Encode: JPEG quality 85 → ~90ms
- Total: ~290ms (acceptable for user interaction)

**Memory Usage**:
- Original bytes: 1.8MB in memory (temporary)
- Decoded Image: 1920x1080x4 bytes = ~8.3MB (pixel buffer, temporary)
- Resized Image: 800x450x4 bytes = ~1.4MB (temporary)
- Compressed bytes: ~120KB (kept in memory)
- Base64 string: ~160KB (kept in state + callback)

**Optimization Notes**:
- Use `img.Interpolation.linear` (not cubic) → 3x faster, minimal quality loss
- Quality 85 → optimal balance (vs 90 = +30% size, minimal visual gain)
- No need for isolate (compression < 300ms = acceptable UI freeze)
- Consider isolate if images > 4000x4000 (rare in mobile photography)

---

## 3. PropietarioDetailPage - Component Tree

### 3.1 Complete Component Hierarchy

```dart
PropietarioDetailPage (ConsumerWidget)
└─ Scaffold
   ├─ VeteAppBar
   │  ├─ title: 'Detalle de Propietario'
   │  └─ showLogo: true
   │
   └─ body: ref.watch(getPropietarioByIdProvider(propietarioId)).when(
      │
      ├─ loading: () =>
      │  └─ Center
      │     └─ CircularProgressIndicator(color: VeteColors.accent)
      │
      ├─ error: (error, _) =>
      │  └─ _ErrorState
      │     └─ Center
      │        └─ Column(mainAxisAlignment: center, spacing: VeteSpacing.lg)
      │           ├─ Icon(Icons.error_outline, size: 64, color: VeteColors.error)
      │           ├─ Text('Error al cargar propietario', style: textError)
      │           ├─ Text(error.toString(), style: textSecondary, center)
      │           └─ ElevatedButton(
      │                onPressed: () => ref.invalidate(getPropietarioByIdProvider),
      │                child: Text('Reintentar'),
      │              )
      │
      └─ data: (propietario) =>
         └─ SingleChildScrollView
            └─ Padding(all: VeteSpacing.lg)
               └─ Column(
                     crossAxisAlignment: start,
                     children: [
                       _DatosPersonalesCard,
                       SizedBox(height: VeteSpacing.lg),
                       _MascotasAsociadasCard,
                     ],
                  )
```

### 3.2 _DatosPersonalesCard (Detailed)

```dart
Widget _buildDatosPersonalesCard(Propietario propietario) {
  return VeteCard(
    padding: EdgeInsets.all(VeteSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Text(
          'Datos Personales',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: VeteColors.textPrimary,
          ),
        ),
        SizedBox(height: VeteSpacing.md),
        
        // Info rows (using MascotaInfoCard pattern - reusable)
        _InfoRow(
          label: 'Nombre',
          value: '${propietario.nombre} ${propietario.apellido}',
        ),
        
        _InfoRow(
          label: 'DNI',
          value: propietario.dni ?? 'Sin datos',
          valueColor: propietario.dni != null 
              ? VeteColors.textPrimary 
              : VeteColors.textSecondary,
        ),
        
        _InfoRow(
          label: 'Teléfono',
          value: propietario.telefono,
          trailing: IconButton(
            icon: Icon(Icons.phone, color: VeteColors.accent),
            onPressed: () => _launchPhone(propietario.telefono),
            tooltip: 'Llamar',
          ),
        ),
        
        _InfoRow(
          label: 'Email',
          value: propietario.email ?? 'Sin datos',
          valueColor: propietario.email != null 
              ? VeteColors.textPrimary 
              : VeteColors.textSecondary,
          trailing: propietario.email != null
              ? IconButton(
                  icon: Icon(Icons.email, color: VeteColors.accent),
                  onPressed: () => _launchEmail(propietario.email!),
                  tooltip: 'Enviar email',
                )
              : null,
        ),
        
        _InfoRow(
          label: 'Dirección',
          value: propietario.direccion ?? 'Sin datos',
          valueColor: propietario.direccion != null 
              ? VeteColors.textPrimary 
              : VeteColors.textSecondary,
          trailing: propietario.direccion != null
              ? IconButton(
                  icon: Icon(Icons.map, color: VeteColors.accent),
                  onPressed: () => _launchMaps(propietario.direccion!),
                  tooltip: 'Ver en mapa',
                )
              : null,
        ),
      ],
    ),
  );
}

// Reusable info row widget
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final Widget? trailing;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: VeteSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: VeteColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? VeteColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
```

### 3.3 _MascotasAsociadasCard (Detailed)

```dart
Widget _buildMascotasAsociadasCard(String propietarioId, WidgetRef ref) {
  final mascotasAsync = ref.watch(
    getMascotasByPropietarioIdProvider(propietarioId),
  );

  return VeteCard(
    padding: EdgeInsets.all(VeteSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Mascotas Asociadas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: VeteColors.textPrimary,
              ),
            ),
            // Badge with count
            mascotasAsync.when(
              data: (mascotas) => _CountBadge(count: mascotas.length),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
        SizedBox(height: VeteSpacing.md),
        
        // AsyncValue handler
        mascotasAsync.when(
          loading: () => Center(
            child: Padding(
              padding: EdgeInsets.all(VeteSpacing.lg),
              child: CircularProgressIndicator(color: VeteColors.accent),
            ),
          ),
          
          error: (error, _) => _ErrorState(
            message: 'Error al cargar mascotas',
            onRetry: () => ref.invalidate(
              getMascotasByPropietarioIdProvider(propietarioId),
            ),
          ),
          
          data: (mascotas) {
            if (mascotas.isEmpty) {
              return _EmptyMascotasState();
            }
            return _MascotasList(mascotas: mascotas);
          },
        ),
      ],
    ),
  );
}

// Empty state
class _EmptyMascotasState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(VeteSpacing.xl),
        child: Column(
          children: [
            Icon(
              Icons.pets_outlined,
              size: 64,
              color: VeteColors.textSecondary,
            ),
            SizedBox(height: VeteSpacing.md),
            Text(
              'Sin mascotas asociadas',
              style: TextStyle(
                color: VeteColors.textSecondary,
                fontSize: 16,
              ),
            ),
            SizedBox(height: VeteSpacing.sm),
            Text(
              'Las mascotas registradas aparecerán aquí',
              style: TextStyle(
                color: VeteColors.textTertiary,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Mascotas list (ListView.builder pattern)
class _MascotasList extends StatelessWidget {
  final List<Mascota> mascotas;

  const _MascotasList({required this.mascotas});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,  // Important: nested in SingleChildScrollView
      physics: const NeverScrollableScrollPhysics(),
      itemCount: mascotas.length,
      separatorBuilder: (_, __) => Divider(
        color: VeteColors.divider,
        height: 1,
      ),
      itemBuilder: (context, index) {
        final mascota = mascotas[index];
        return _MascotaTile(mascota: mascota);
      },
    );
  }
}

// Individual mascota tile
class _MascotaTile extends StatelessWidget {
  final Mascota mascota;

  const _MascotaTile({required this.mascota});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: VeteSpacing.md,
        vertical: VeteSpacing.sm,
      ),
      
      // Leading: Avatar with photo or placeholder
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: VeteColors.surface,
        backgroundImage: mascota.foto != null
            ? MemoryImage(base64Decode(mascota.foto!))
            : null,
        child: mascota.foto == null
            ? Icon(Icons.pets, color: VeteColors.textSecondary, size: 24)
            : null,
      ),
      
      // Title: Nombre
      title: Text(
        mascota.nombre,
        style: TextStyle(
          color: VeteColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Subtitle: Especie
      subtitle: Text(
        mascota.especie.displayName,
        style: TextStyle(
          color: VeteColors.textSecondary,
          fontSize: 14,
        ),
      ),
      
      // Trailing: Estado chip
      trailing: VeteChip(
        label: mascota.estado ? 'Activo' : 'Dado de baja',
        type: mascota.estado ? ChipType.success : ChipType.error,
      ),
      
      // Navigation
      onTap: () => context.push('/mascotas/${mascota.id}'),
    );
  }
}

// Count badge
class _CountBadge extends StatelessWidget {
  final int count;

  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: VeteSpacing.sm,
        vertical: VeteSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: VeteColors.accent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(VeteRadii.full),
      ),
      child: Text(
        count.toString(),
        style: TextStyle(
          color: VeteColors.accent,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
```

### 3.4 Design Decision: ListView.builder vs MascotaInfoCard

**Question**: ¿Por qué usar `ListView.builder` con `ListTile` en lugar de reusar `MascotaInfoCard`?

**Analysis**:

| Aspect | MascotaInfoCard | ListView.builder + ListTile |
|--------|----------------|----------------------------|
| **Purpose** | Display static label-value pairs | Display interactive list items |
| **Interaction** | None (read-only display) | Tap to navigate (`onTap`) |
| **Layout** | Tabular (2 columns: label \| value) | Linear (leading, title, subtitle, trailing) |
| **Visual Hierarchy** | Flat (all rows equal weight) | Emphasized (photo + name prominent) |
| **Estado Display** | Not designed for chips | Perfect for trailing badge |
| **Navigation** | Not applicable | Built-in ripple + navigation |
| **Semantics** | Generic info rows | List item with avatar (A11y) |

**Decision**: **Use ListView.builder + ListTile**

**Rationale**:
1. **Interaction Required**: Users need to tap mascotas to navigate to detail
2. **Visual Prominence**: Photos + estado chips need emphasis (not tabular data)
3. **Platform Conventions**: ListTile follows Material Design guidelines for lists
4. **Reusability**: MascotaInfoCard is perfect for "Datos Personales" (label-value pairs), but wrong pattern for interactive lists

**Implementation**:
- **DatosPersonalesCard**: Use `_InfoRow` (MascotaInfoCard pattern) → perfect for static data
- **MascotasAsociadasCard**: Use `ListView.builder` + `ListTile` → perfect for interactive lists

---

## 4. Riverpod Provider Architecture

### 4.1 Existing Providers (No Changes)

```dart
// lib/features/mascotas/presentation/providers/propietarios_provider.dart

// List provider (existing, unchanged)
@riverpod
Future<List<Propietario>> propietarios(PropietariosRef ref) async {
  final repository = ref.watch(propietariosRepositoryProvider);
  final result = await repository.getPropietarios();
  return result.fold(
    (failure) => throw failure,
    (propietarios) => propietarios,
  );
}

// Detail provider (existing, unchanged)
@riverpod
Future<Propietario?> getPropietarioById(
  GetPropietarioByIdRef ref,
  String id,
) async {
  final repository = ref.watch(propietariosRepositoryProvider);
  final result = await repository.getPropietarioById(id);
  return result.fold(
    (failure) => throw failure,
    (propietario) => propietario,
  );
}
```

**Why No Changes**:
- Providers already return full `Propietario` entity
- New fields (`dni`, `direccion`) are part of entity → automatically available
- Hive serialization handles new nullable fields transparently

### 4.2 New Provider: getMascotasByPropietarioId

```dart
// lib/features/mascotas/presentation/providers/mascotas_provider.dart

// NEW: Get mascotas filtered by propietario ID
@riverpod
Future<List<Mascota>> getMascotasByPropietarioId(
  GetMascotasByPropietarioIdRef ref,
  String propietarioId,
) async {
  final repository = ref.watch(mascotasRepositoryProvider);
  final result = await repository.getMascotasByPropietarioId(propietarioId);
  return result.fold(
    (failure) => throw failure,
    (mascotas) => mascotas,
  );
}
```

**Provider Characteristics**:
- **Family Provider**: Takes `propietarioId` parameter → separate cache per ID
- **Auto-Caching**: Riverpod caches results per propietarioId
- **Auto-Invalidation**: When a mascota is created/updated/deleted, this provider invalidates
- **Error Handling**: Throws failure → caught by AsyncValue.when(error: ...)

### 4.3 Repository Interface Extension

```dart
// lib/features/mascotas/domain/repositories/i_mascotas_repository.dart

abstract class IMascotasRepository {
  // Existing methods
  Future<Either<Failure, List<Mascota>>> getMascotas();
  Future<Either<Failure, Mascota?>> getMascotaById(String id);
  Future<Either<Failure, void>> createMascota(Mascota mascota);
  Future<Either<Failure, void>> updateMascota(Mascota mascota);
  Future<Either<Failure, void>> deleteMascota(String id);

  // NEW: Get mascotas by propietario ID
  Future<Either<Failure, List<Mascota>>> getMascotasByPropietarioId(
    String propietarioId,
  );
}
```

### 4.4 Repository Implementation

```dart
// lib/features/mascotas/data/repositories/mascotas_repository_impl.dart

class MascotasRepositoryImpl implements IMascotasRepository {
  final MascotasDao _mascotasDao;

  MascotasRepositoryImpl(this._mascotasDao);

  // ... existing methods ...

  @override
  Future<Either<Failure, List<Mascota>>> getMascotasByPropietarioId(
    String propietarioId,
  ) async {
    try {
      final mascotasCollection = await _mascotasDao.getMascotasByPropietarioId(
        propietarioId,
      );
      
      final mascotas = mascotasCollection
          .map((collection) => collection.toEntity())
          .toList();
      
      return Right(mascotas);
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }
}
```

### 4.5 DAO Implementation

```dart
// lib/features/mascotas/data/datasources/mascotas_dao.dart

class MascotasDao {
  static const String _boxName = 'mascotas';

  // ... existing methods ...

  /// Get all mascotas filtered by propietarioId
  /// 
  /// Returns: List of MascotaCollection with matching propietarioId
  /// Note: This is an in-memory filter, not a Hive query
  ///       (Hive boxes don't support indexed queries without hive_generator)
  Future<List<MascotaCollection>> getMascotasByPropietarioId(
    String propietarioId,
  ) async {
    final box = await Hive.openBox<dynamic>(_boxName);
    
    // Get all mascotas as maps
    final allMascotasMaps = box.values
        .cast<Map<dynamic, dynamic>>()
        .toList();
    
    // Filter by propietarioId
    final filteredMaps = allMascotasMaps.where((map) {
      final mascotaPropietarioId = map['propietarioId'] as String?;
      return mascotaPropietarioId == propietarioId;
    }).toList();
    
    // Convert to MascotaCollection
    return filteredMaps
        .map((map) => MascotaCollection.fromMap(map))
        .toList();
  }
}
```

**Performance Note**:
- No indexed queries in Hive (without hive_generator + TypeAdapter)
- Uses in-memory filtering: O(n) where n = total mascotas
- Acceptable for MVP (< 1000 mascotas typical)
- Future optimization: Add Hive index on `propietarioId` or migrate to SQLite

### 4.6 Reactivity Flow

```
┌──────────────────────────────────────────────────────────────────┐
│                     REACTIVITY FLOW DIAGRAM                       │
└──────────────────────────────────────────────────────────────────┘

1. USER OPENS PropietarioDetailPage
   │
   └─> Build: ref.watch(getPropietarioByIdProvider(propietarioId))
       │
       ├─ Status: loading → Show CircularProgressIndicator
       │
       └─> Repository.getPropietarioById(id)
           │
           └─> HiveDao.getPropietarioById(id)
               │
               └─> Returns: Propietario with dni, direccion
                   │
                   └─> Status: data → Display _DatosPersonalesCard
                                       │
                                       └─> Shows: dni, direccion
                                           (already in entity)

2. SIMULTANEOUSLY: Watch mascotas
   │
   └─> Build: ref.watch(getMascotasByPropietarioIdProvider(propietarioId))
       │
       ├─ Status: loading → Show CircularProgressIndicator in card
       │
       └─> Repository.getMascotasByPropietarioId(propietarioId)
           │
           └─> HiveDao filter mascotas by propietarioId
               │
               └─> Returns: List<Mascota> with foto field
                   │
                   └─> Status: data → Display _MascotasList
                                       │
                                       └─> Each ListTile shows:
                                           • Avatar with foto (base64)
                                           • Nombre, especie
                                           • Estado chip

3. USER CREATES NEW MASCOTA
   │
   └─> MascotaFormPage.save()
       │
       └─> Repository.createMascota(mascota)
           │
           └─> HiveDao.createMascota(mascota)
               │
               └─> Hive.put(id, mascota.toMap())
                   │
                   └─> TRIGGERS:
                       │
                       ├─> ref.invalidate(mascotasProvider)
                       │   └─> List page rebuilds
                       │
                       └─> ref.invalidate(
                             getMascotasByPropietarioIdProvider(propietarioId)
                           )
                           └─> PropietarioDetailPage rebuilds mascotas card
                               (new mascota appears)

4. USER EDITS PROPIETARIO (adds dni or direccion)
   │
   └─> PropietarioFormPage.save()
       │
       └─> Repository.updatePropietario(propietario)
           │
           └─> HiveDao.updatePropietario(propietario)
               │
               └─> Hive.put(id, propietario.toMap())
                   │
                   └─> TRIGGERS:
                       │
                       └─> ref.invalidate(getPropietarioByIdProvider(id))
                           └─> PropietarioDetailPage rebuilds
                               (dni, direccion now visible)
```

**Key Points**:
1. **No Provider Changes for New Fields**: `dni` and `direccion` are already in entity
2. **Auto-Invalidation**: Any Hive write invalidates affected providers
3. **Independent AsyncValues**: Propietario and mascotas load separately (better UX)
4. **Caching**: Riverpod caches per propietarioId → no duplicate requests

---

## 5. Domain Layer Changes

### 5.1 Entity Updates

#### Mascota Entity

```dart
// lib/features/mascotas/domain/entities/mascota.dart

class Mascota {
  final String id;
  final String nombre;
  final Especie especie;
  final String raza;
  final String? foto;  // CHANGED: fotoPath → foto (base64)
  final DateTime? fechaNacimiento;  // EXISTING (already in entity)
  final String propietarioId;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Mascota({
    required this.id,
    required this.nombre,
    required this.especie,
    required this.raza,
    this.foto,  // CHANGED
    this.fechaNacimiento,
    required this.propietarioId,
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });

  // Copy with method
  Mascota copyWith({
    String? id,
    String? nombre,
    Especie? especie,
    String? raza,
    String? foto,  // CHANGED
    DateTime? fechaNacimiento,
    String? propietarioId,
    bool? estado,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) {
    return Mascota(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      especie: especie ?? this.especie,
      raza: raza ?? this.raza,
      foto: foto ?? this.foto,  // CHANGED
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      propietarioId: propietarioId ?? this.propietarioId,
      estado: estado ?? this.estado,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }
}
```

#### Propietario Entity

```dart
// lib/features/mascotas/domain/entities/propietario.dart

class Propietario {
  final String id;
  final String nombre;
  final String apellido;
  final String? dni;        // NEW
  final String telefono;
  final String? email;
  final String? direccion;  // NEW
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Propietario({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.dni,        // NEW
    required this.telefono,
    this.email,
    this.direccion,  // NEW
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });

  // Copy with method
  Propietario copyWith({
    String? id,
    String? nombre,
    String? apellido,
    String? dni,        // NEW
    String? telefono,
    String? email,
    String? direccion,  // NEW
    bool? estado,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) {
    return Propietario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      dni: dni ?? this.dni,  // NEW
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      direccion: direccion ?? this.direccion,  // NEW
      estado: estado ?? this.estado,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }
}
```

---

## 6. Data Layer Changes

### 6.1 Model Serialization

#### MascotaCollection

```dart
// lib/features/mascotas/data/models/mascotas_table.dart

class MascotaCollection {
  final String id;
  final String nombre;
  final String especie;
  final String raza;
  final String? foto;  // CHANGED: fotoPath → foto
  final DateTime? fechaNacimiento;
  final String propietarioId;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  // ... constructor ...

  /// Convert to Map for Hive storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'especie': especie,
      'raza': raza,
      'foto': foto,  // CHANGED: Stores base64 string
      'fechaNacimiento': fechaNacimiento?.toIso8601String(),
      'propietarioId': propietarioId,
      'estado': estado,
      'fechaAlta': fechaAlta.toIso8601String(),
      'fechaBaja': fechaBaja?.toIso8601String(),
    };
  }

  /// Create from Map (Hive read)
  /// 
  /// BACKWARDS COMPATIBLE:
  /// - Old records without 'foto' → foto = null
  /// - Old records with 'fotoPath' → IGNORED (not migrated)
  factory MascotaCollection.fromMap(Map<dynamic, dynamic> map) {
    return MascotaCollection(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      especie: map['especie'] as String,
      raza: map['raza'] as String,
      foto: map['foto'] as String?,  // CHANGED: May be null for old records
      fechaNacimiento: map['fechaNacimiento'] != null
          ? DateTime.parse(map['fechaNacimiento'] as String)
          : null,
      propietarioId: map['propietarioId'] as String,
      estado: map['estado'] as bool? ?? true,
      fechaAlta: DateTime.parse(map['fechaAlta'] as String),
      fechaBaja: map['fechaBaja'] != null
          ? DateTime.parse(map['fechaBaja'] as String)
          : null,
    );
  }

  /// Convert to domain entity
  Mascota toEntity() {
    return Mascota(
      id: id,
      nombre: nombre,
      especie: Especie.values.firstWhere((e) => e.name == especie),
      raza: raza,
      foto: foto,  // CHANGED
      fechaNacimiento: fechaNacimiento,
      propietarioId: propietarioId,
      estado: estado,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja,
    );
  }
}
```

#### PropietarioCollection

```dart
// lib/features/mascotas/data/models/propietarios_table.dart

class PropietarioCollection {
  final String id;
  final String nombre;
  final String apellido;
  final String? dni;        // NEW
  final String telefono;
  final String? email;
  final String? direccion;  // NEW
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  // ... constructor ...

  /// Convert to Map for Hive storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'apellido': apellido,
      'dni': dni,        // NEW: May be null
      'telefono': telefono,
      'email': email,
      'direccion': direccion,  // NEW: May be null
      'estado': estado,
      'fechaAlta': fechaAlta.toIso8601String(),
      'fechaBaja': fechaBaja?.toIso8601String(),
    };
  }

  /// Create from Map (Hive read)
  /// 
  /// BACKWARDS COMPATIBLE:
  /// - Old records without 'dni' → dni = null
  /// - Old records without 'direccion' → direccion = null
  factory PropietarioCollection.fromMap(Map<dynamic, dynamic> map) {
    return PropietarioCollection(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      apellido: map['apellido'] as String,
      dni: map['dni'] as String?,  // NEW: Null-safe cast
      telefono: map['telefono'] as String,
      email: map['email'] as String?,
      direccion: map['direccion'] as String?,  // NEW: Null-safe cast
      estado: map['estado'] as bool? ?? true,
      fechaAlta: DateTime.parse(map['fechaAlta'] as String),
      fechaBaja: map['fechaBaja'] != null
          ? DateTime.parse(map['fechaBaja'] as String)
          : null,
    );
  }

  /// Convert to domain entity
  Propietario toEntity() {
    return Propietario(
      id: id,
      nombre: nombre,
      apellido: apellido,
      dni: dni,        // NEW
      telefono: telefono,
      email: email,
      direccion: direccion,  // NEW
      estado: estado,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja,
    );
  }
}
```

### 6.2 Backwards Compatibility Guarantee

**Test Cases**:

```dart
// test/features/mascotas/data/models/propietario_collection_test.dart

group('PropietarioCollection backwards compatibility', () {
  test('fromMap debe manejar registros sin dni ni direccion', () {
    // ARRANGE - Old record (before this change)
    final oldMap = {
      'id': 'prop-1',
      'nombre': 'Juan',
      'apellido': 'Pérez',
      'telefono': '1234567890',
      'email': 'juan@example.com',
      'estado': true,
      'fechaAlta': '2024-01-01T00:00:00.000',
      // NO 'dni', NO 'direccion'
    };

    // ACT
    final propietario = PropietarioCollection.fromMap(oldMap);

    // ASSERT
    expect(propietario.dni, isNull);
    expect(propietario.direccion, isNull);
    expect(propietario.nombre, 'Juan');  // Old fields still work
  });

  test('toMap debe incluir campos nuevos (forwards compatibility)', () {
    // ARRANGE
    final propietario = PropietarioCollection(
      id: 'prop-1',
      nombre: 'María',
      apellido: 'González',
      dni: '12345678',
      direccion: 'Av. Siempre Viva 742',
      telefono: '0987654321',
      fechaAlta: DateTime(2026, 8, 4),
    );

    // ACT
    final map = propietario.toMap();

    // ASSERT
    expect(map['dni'], '12345678');
    expect(map['direccion'], 'Av. Siempre Viva 742');
  });
});

// test/features/mascotas/data/models/mascota_collection_test.dart

group('MascotaCollection backwards compatibility', () {
  test('fromMap debe manejar registros sin foto', () {
    // ARRANGE - Old record
    final oldMap = {
      'id': 'masc-1',
      'nombre': 'Firulais',
      'especie': 'canino',
      'raza': 'Labrador',
      'propietarioId': 'prop-1',
      'estado': true,
      'fechaAlta': '2024-01-01T00:00:00.000',
      // NO 'foto', NO 'fechaNacimiento'
    };

    // ACT
    final mascota = MascotaCollection.fromMap(oldMap);

    // ASSERT
    expect(mascota.foto, isNull);
    expect(mascota.fechaNacimiento, isNull);
    expect(mascota.nombre, 'Firulais');
  });

  test('fromMap debe IGNORAR campo fotoPath viejo', () {
    // ARRANGE - Record with old 'fotoPath' field
    final oldMap = {
      'id': 'masc-1',
      'nombre': 'Firulais',
      'especie': 'canino',
      'raza': 'Labrador',
      'fotoPath': '/path/to/old/photo.jpg',  // OLD FIELD (ignored)
      'propietarioId': 'prop-1',
      'estado': true,
      'fechaAlta': '2024-01-01T00:00:00.000',
    };

    // ACT
    final mascota = MascotaCollection.fromMap(oldMap);

    // ASSERT
    expect(mascota.foto, isNull);  // Old fotoPath NOT migrated
    expect(mascota.nombre, 'Firulais');
  });
});
```

---

## 7. Mocking Strategy for Tests

### 7.1 Problem Statement

**Challenge**: ImagePicker uses platform channels (camera/gallery native APIs) → not available in Flutter test environment.

**Consequences Without Mocking**:
- Widget tests of VeteImagePicker would fail (no platform channels)
- Integration tests can't verify photo upload flow
- TDD becomes impossible (can't write tests first)

### 7.2 Solution: Dependency Injection + Abstraction

#### Step 1: Abstract ImagePickerService

```dart
// lib/core/services/image_picker_service.dart

import 'package:image_picker/image_picker.dart';

/// Abstract interface for image picking
/// 
/// Allows mocking in tests while using real implementation in production
abstract class ImagePickerService {
  /// Pick image from specified source
  /// 
  /// Returns: XFile if image selected, null if cancelled
  Future<XFile?> pickImage({required ImageSource source});
}
```

#### Step 2: Production Implementation

```dart
// lib/core/services/image_picker_service_impl.dart

import 'package:image_picker/image_picker.dart';
import 'image_picker_service.dart';

/// Production implementation using real ImagePicker
class ImagePickerServiceImpl implements ImagePickerService {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<XFile?> pickImage({required ImageSource source}) async {
    return await _picker.pickImage(
      source: source,
      maxWidth: 4000,   // Pre-limit before compression
      maxHeight: 4000,
    );
  }
}
```

#### Step 3: Riverpod Provider

```dart
// lib/core/providers/image_picker_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../services/image_picker_service.dart';
import '../services/image_picker_service_impl.dart';

part 'image_picker_provider.g.dart';

@riverpod
ImagePickerService imagePickerService(ImagePickerServiceRef ref) {
  return ImagePickerServiceImpl();
}
```

### 7.3 VeteImagePicker Integration

```dart
// lib/core/ui/widgets/vete_image_picker.dart (excerpt)

class _VeteImagePickerState extends ConsumerState<VeteImagePicker> {
  Future<void> _pickImage() async {
    try {
      setState(() => _isLoading = true);

      // Use abstracted service (testable via ProviderScope override)
      final picker = ref.read(imagePickerServiceProvider);
      final xFile = await picker.pickImage(source: ImageSource.gallery);

      if (xFile == null) {
        setState(() => _isLoading = false);
        return;
      }

      // ... rest of logic ...
    } catch (e) {
      // ... error handling ...
    }
  }
}
```

### 7.4 Mock Implementation for Tests

```dart
// test/mocks/mock_image_picker_service.dart

import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/core/services/image_picker_service.dart';

/// Mock for ImagePickerService using Mocktail
/// 
/// Usage in tests:
/// ```dart
/// final mock = MockImagePickerService();
/// when(() => mock.pickImage(source: any(named: 'source')))
///     .thenAnswer((_) async => fakeXFile);
/// ```
class MockImagePickerService extends Mock implements ImagePickerService {}
```

### 7.5 Test Scenarios

#### Test 1: Successful Image Selection

```dart
// test/core/ui/widgets/vete_image_picker_test.dart

import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/core/ui/widgets/vete_image_picker.dart';
import 'package:veteproyecto/core/providers/image_picker_provider.dart';
import '../../mocks/mock_image_picker_service.dart';

void main() {
  late MockImagePickerService mockPicker;

  setUp(() {
    mockPicker = MockImagePickerService();
    // Register fallback value for any(named: ...)
    registerFallbackValue(ImageSource.gallery);
  });

  testWidgets('muestra preview cuando se selecciona imagen válida', (tester) async {
    // ARRANGE - Create fake 1x1 PNG (smallest valid image)
    final fakePngBytes = _createFakePng();
    final fakeXFile = XFile.fromData(fakePngBytes, name: 'test.png');

    when(() => mockPicker.pickImage(source: any(named: 'source')))
        .thenAnswer((_) async => fakeXFile);

    String? capturedBase64;

    // ACT
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Override provider with mock
          imagePickerServiceProvider.overrideWithValue(mockPicker),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) => capturedBase64 = base64,
            ),
          ),
        ),
      ),
    );

    // Initial state: "Agregar foto" button visible
    expect(find.text('Agregar foto'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    // Tap button to pick image
    await tester.tap(find.text('Agregar foto'));
    await tester.pump(); // Start async operation

    // Wait for compression + encoding
    await tester.pumpAndSettle();

    // ASSERT
    expect(find.byType(Image), findsOneWidget); // Preview visible
    expect(find.text('Agregar foto'), findsNothing); // Button hidden
    expect(capturedBase64, isNotNull); // Callback received base64
    expect(capturedBase64, startsWith('iVBORw0KG')); // Valid base64 PNG header

    // Verify mock was called
    verify(() => mockPicker.pickImage(source: ImageSource.gallery)).called(1);
  });

  testWidgets('muestra error cuando imagen es muy grande (> 2MB)', (tester) async {
    // ARRANGE - Create 3MB fake image
    final largeBytes = Uint8List(3 * 1024 * 1024); // 3MB of zeros
    final fakeXFile = XFile.fromData(largeBytes, name: 'large.jpg');

    when(() => mockPicker.pickImage(source: any(named: 'source')))
        .thenAnswer((_) async => fakeXFile);

    String? capturedBase64;

    // ACT
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imagePickerServiceProvider.overrideWithValue(mockPicker),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) => capturedBase64 = base64,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Agregar foto'));
    await tester.pump();
    await tester.pumpAndSettle();

    // ASSERT
    expect(find.text('La imagen debe ser menor a 2MB'), findsOneWidget); // SnackBar
    expect(find.byType(Image), findsNothing); // No preview
    expect(capturedBase64, isNull); // Callback NOT called
  });

  testWidgets('permite remover foto con botón X', (tester) async {
    // ARRANGE
    final fakePngBytes = _createFakePng();
    final fakeXFile = XFile.fromData(fakePngBytes, name: 'test.png');

    when(() => mockPicker.pickImage(source: any(named: 'source')))
        .thenAnswer((_) async => fakeXFile);

    String? capturedBase64;

    // ACT
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imagePickerServiceProvider.overrideWithValue(mockPicker),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) => capturedBase64 = base64,
            ),
          ),
        ),
      ),
    );

    // Add photo
    await tester.tap(find.text('Agregar foto'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);

    // Remove photo
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // ASSERT
    expect(find.byType(Image), findsNothing); // Preview removed
    expect(find.text('Agregar foto'), findsOneWidget); // Button restored
    expect(capturedBase64, isNull); // Callback received null
  });

  testWidgets('maneja cancelación del picker (user cancels)', (tester) async {
    // ARRANGE - Mock returns null (user cancelled)
    when(() => mockPicker.pickImage(source: any(named: 'source')))
        .thenAnswer((_) async => null);

    String? capturedBase64 = 'initial';

    // ACT
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imagePickerServiceProvider.overrideWithValue(mockPicker),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: VeteImagePicker(
              onImageSelected: (base64) => capturedBase64 = base64,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Agregar foto'));
    await tester.pumpAndSettle();

    // ASSERT
    expect(find.text('Agregar foto'), findsOneWidget); // Still in idle state
    expect(find.byType(Image), findsNothing); // No preview
    expect(capturedBase64, 'initial'); // Callback NOT called
  });
}

/// Helper: Create minimal 1x1 PNG (67 bytes)
Uint8List _createFakePng() {
  // Minimal valid PNG: 1x1 transparent pixel
  return base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
  );
}
```

### 7.6 Integration Test with Hive

```dart
// test/features/mascotas/presentation/pages/mascota_form_page_integration_test.dart

testWidgets('guarda mascota con foto en Hive', (tester) async {
  // ARRANGE
  await Hive.initFlutter();
  await Hive.openBox('mascotas');

  final mockPicker = MockImagePickerService();
  final fakePngBytes = _createFakePng();
  final fakeXFile = XFile.fromData(fakePngBytes, name: 'test.png');

  when(() => mockPicker.pickImage(source: any(named: 'source')))
      .thenAnswer((_) async => fakeXFile);

  // ACT
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        imagePickerServiceProvider.overrideWithValue(mockPicker),
      ],
      child: MaterialApp(
        home: MascotaFormPage(),
      ),
    ),
  );

  // Fill form
  await tester.enterText(find.byKey(const Key('nombre_field')), 'Firulais');
  await tester.tap(find.text('Canino')); // Especie dropdown
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('raza_field')), 'Labrador');

  // Add photo
  await tester.tap(find.text('Agregar foto'));
  await tester.pumpAndSettle();

  // Save
  await tester.tap(find.text('Guardar'));
  await tester.pumpAndSettle();

  // ASSERT - Verify saved in Hive
  final box = Hive.box('mascotas');
  expect(box.length, 1);

  final savedMap = box.values.first as Map;
  expect(savedMap['nombre'], 'Firulais');
  expect(savedMap['foto'], isNotNull); // Base64 string saved
  expect(savedMap['foto'], startsWith('iVBORw0KG')); // Valid PNG base64
});
```

### 7.7 Why This Strategy Works

| Aspect | Explanation |
|--------|-------------|
| **Testable** | Abstract interface allows mocking via Mocktail |
| **Isolated** | Tests don't depend on real camera/gallery (platform channels) |
| **Fast** | No real file I/O or compression (fake images are tiny) |
| **Realistic** | XFile.fromData() creates real XFile objects |
| **Flexible** | Can test success, error, cancellation, size validation |
| **TDD-Friendly** | Write tests before implementing VeteImagePicker |
| **Riverpod-Native** | Uses ProviderScope.overrides (standard pattern) |

---

## 8. Class Diagrams

### 8.1 VeteImagePicker Class Structure

```mermaid
classDiagram
    class VeteImagePicker {
        +Function(String?) onImageSelected
        +String? initialImage
        +State createState()
    }

    class _VeteImagePickerState {
        -String? _imageBase64
        -bool _isLoading
        -Future~void~ _pickImage()
        -Future~Uint8List~ _compressImage(bytes)
        -void _removeImage()
        +Widget build(context)
        -Widget _buildAddButton()
        -Widget _buildPreview()
    }

    class ImagePickerService {
        <<interface>>
        +Future~XFile?~ pickImage(source)
    }

    class ImagePickerServiceImpl {
        -ImagePicker _picker
        +Future~XFile?~ pickImage(source)
    }

    class MockImagePickerService {
        +Future~XFile?~ pickImage(source)
    }

    VeteImagePicker --> _VeteImagePickerState : creates
    _VeteImagePickerState --> ImagePickerService : uses via provider
    ImagePickerServiceImpl ..|> ImagePickerService : implements
    MockImagePickerService ..|> ImagePickerService : implements (test)
```

### 8.2 PropietarioDetailPage Dependencies

```mermaid
classDiagram
    class PropietarioDetailPage {
        +String propietarioId
        +Widget build(context, ref)
    }

    class PropietariosProvider {
        +Future~Propietario?~ getPropietarioById(id)
    }

    class MascotasProvider {
        +Future~List~Mascota~~ getMascotasByPropietarioId(id)
    }

    class IMascotasRepository {
        <<interface>>
        +Future~Either~ getMascotasByPropietarioId(id)
    }

    class MascotasRepositoryImpl {
        -MascotasDao _dao
        +Future~Either~ getMascotasByPropietarioId(id)
    }

    class MascotasDao {
        +Future~List~MascotaCollection~~ getMascotasByPropietarioId(id)
    }

    class Propietario {
        +String id
        +String? dni
        +String? direccion
    }

    class Mascota {
        +String id
        +String? foto
        +String propietarioId
    }

    PropietarioDetailPage --> PropietariosProvider : watches
    PropietarioDetailPage --> MascotasProvider : watches
    PropietariosProvider --> Propietario : returns
    MascotasProvider --> IMascotasRepository : depends on
    IMascotasRepository <|.. MascotasRepositoryImpl : implements
    MascotasRepositoryImpl --> MascotasDao : delegates to
    MascotasDao --> Mascota : returns list
```

### 8.3 Entity Relationships

```mermaid
erDiagram
    PROPIETARIO ||--o{ MASCOTA : "tiene"
    PROPIETARIO {
        string id PK
        string nombre
        string apellido
        string dni "NEW, nullable"
        string telefono
        string email "nullable"
        string direccion "NEW, nullable"
        bool estado
        datetime fechaAlta
        datetime fechaBaja "nullable"
    }
    MASCOTA {
        string id PK
        string nombre
        string especie
        string raza
        string foto "CHANGED: base64, nullable"
        datetime fechaNacimiento "nullable"
        string propietarioId FK
        bool estado
        datetime fechaAlta
        datetime fechaBaja "nullable"
    }
```

---

## 9. Sequence Diagrams

### 9.1 User Adds Photo Flow

```mermaid
sequenceDiagram
    actor User
    participant MascotaFormPage
    participant VeteImagePicker
    participant ImagePickerService
    participant ImagePackage
    participant State

    User->>MascotaFormPage: Fill form fields
    User->>VeteImagePicker: Tap "Agregar foto"
    VeteImagePicker->>VeteImagePicker: setState(loading: true)
    VeteImagePicker->>ImagePickerService: pickImage(source: gallery)
    ImagePickerService->>ImagePackage: Show native gallery picker
    ImagePackage-->>User: Display gallery
    User->>ImagePackage: Select image (1.5MB)
    ImagePackage-->>ImagePickerService: XFile
    ImagePickerService-->>VeteImagePicker: XFile
    
    VeteImagePicker->>VeteImagePicker: Read bytes
    VeteImagePicker->>VeteImagePicker: Validate size (< 2MB) ✓
    VeteImagePicker->>VeteImagePicker: _compressImage(bytes)
    
    Note over VeteImagePicker: Compression Pipeline
    VeteImagePicker->>VeteImagePicker: img.decodeImage(bytes)
    VeteImagePicker->>VeteImagePicker: Calculate dimensions (800x800)
    VeteImagePicker->>VeteImagePicker: img.copyResize()
    VeteImagePicker->>VeteImagePicker: img.encodeJpg(quality: 85)
    
    VeteImagePicker->>VeteImagePicker: base64Encode(compressed)
    VeteImagePicker->>State: setState(imageBase64: base64, loading: false)
    VeteImagePicker->>MascotaFormPage: onImageSelected(base64)
    MascotaFormPage->>State: Update form state (foto field)
    
    State-->>VeteImagePicker: Rebuild
    VeteImagePicker-->>User: Show preview thumbnail
    
    User->>MascotaFormPage: Tap "Guardar"
    MascotaFormPage->>Repository: createMascota(mascota with foto)
    Repository->>Hive: Store map with foto: base64
    Hive-->>Repository: Success
    Repository-->>MascotaFormPage: Right(void)
    MascotaFormPage->>Navigator: pop()
```

### 9.2 User Views PropietarioDetailPage Flow

```mermaid
sequenceDiagram
    actor User
    participant PropietarioDetailPage
    participant PropietariosProvider
    participant MascotasProvider
    participant Repository
    participant Hive

    User->>PropietarioDetailPage: Navigate to detail (id: "prop-1")
    
    Note over PropietarioDetailPage: Simultaneous watches
    
    PropietarioDetailPage->>PropietariosProvider: watch(getPropietarioById("prop-1"))
    PropietariosProvider->>Repository: getPropietarioById("prop-1")
    Repository->>Hive: Read from 'propietarios' box
    Hive-->>Repository: Map with dni, direccion
    Repository-->>PropietariosProvider: Right(Propietario)
    PropietariosProvider-->>PropietarioDetailPage: AsyncValue.data(propietario)
    
    PropietarioDetailPage->>MascotasProvider: watch(getMascotasByPropietarioId("prop-1"))
    MascotasProvider->>Repository: getMascotasByPropietarioId("prop-1")
    Repository->>Hive: Read all from 'mascotas' box
    Hive-->>Repository: List of maps
    Repository->>Repository: Filter by propietarioId == "prop-1"
    Repository-->>MascotasProvider: Right(List<Mascota>)
    MascotasProvider-->>PropietarioDetailPage: AsyncValue.data(mascotas)
    
    PropietarioDetailPage-->>User: Display _DatosPersonalesCard
    Note over PropietarioDetailPage: Shows: nombre, dni, telefono, email, direccion
    
    PropietarioDetailPage-->>User: Display _MascotasAsociadasCard
    Note over PropietarioDetailPage: Shows: List of mascotas with photos, estado chips
    
    User->>PropietarioDetailPage: Tap mascota tile
    PropietarioDetailPage->>Navigator: push('/mascotas/${mascota.id}')
```

### 9.3 Widget Test with Mock Flow

```mermaid
sequenceDiagram
    participant Test
    participant ProviderScope
    participant MockPicker
    participant VeteImagePicker
    participant Tester

    Test->>Test: setUp: Create MockPicker
    Test->>MockPicker: when(pickImage).thenAnswer(() => fakeXFile)
    
    Test->>ProviderScope: Build with override
    ProviderScope->>VeteImagePicker: Inject MockPicker
    
    Test->>Tester: pumpWidget(ProviderScope(...))
    Tester-->>VeteImagePicker: Build initial state
    
    Test->>Tester: tap(find.text("Agregar foto"))
    Tester->>VeteImagePicker: onPressed()
    VeteImagePicker->>ProviderScope: ref.read(imagePickerServiceProvider)
    ProviderScope-->>VeteImagePicker: MockPicker instance
    VeteImagePicker->>MockPicker: pickImage(source: gallery)
    MockPicker-->>VeteImagePicker: fakeXFile (stubbed)
    
    VeteImagePicker->>VeteImagePicker: Process fakeXFile
    VeteImagePicker->>VeteImagePicker: Compress & encode
    VeteImagePicker->>VeteImagePicker: setState(imageBase64)
    
    Test->>Tester: pumpAndSettle()
    Tester-->>VeteImagePicker: Rebuild with preview
    
    Test->>Tester: expect(find.byType(Image), findsOneWidget)
    Tester-->>Test: ✓ Assertion passes
    
    Test->>MockPicker: verify(pickImage).called(1)
    MockPicker-->>Test: ✓ Verified
```

---

## 10. Technical Decisions

### Decision 1: Base64 vs File Path

**Context**: Mobile apps traditionally store image paths, but Flutter Web uses IndexedDB.

**Options**:
1. **File Path**: Store path string, load from file system
2. **Base64**: Store encoded string directly in database
3. **Cloud Storage**: Upload to Firebase/S3, store URL

**Decision**: **Base64**

**Rationale**:
- Web compatibility (IndexedDB doesn't support file system)
- Self-contained (no external dependencies)
- Acceptable size with compression (~200KB per photo)
- MVP simplicity (no backend setup)

**Tradeoffs**:
- ✅ Pro: Works on all platforms (mobile, web, desktop)
- ✅ Pro: No network dependency
- ⚠️ Con: Larger database size
- 🛡️ Mitigation: Strict 2MB limit + compression

---

### Decision 2: ListView.builder vs MascotaInfoCard for Mascotas List

**Context**: PropietarioDetailPage needs to display list of mascotas with photos, estado, and navigation.

**Options**:
1. **MascotaInfoCard**: Reuse existing widget (label-value pattern)
2. **ListView.builder + ListTile**: Standard list pattern
3. **Custom Grid**: GridView with cards

**Decision**: **ListView.builder + ListTile**

**Rationale**:
- ListTile designed for interactive lists (onTap, leading, trailing)
- CircleAvatar perfect for small photos
- Material Design conventions (users expect tap-to-navigate)
- MascotaInfoCard is tabular (label-value), not interactive

**When to Use Each**:
- **MascotaInfoCard**: Static data (DatosPersonalesCard)
- **ListTile**: Interactive lists (MascotasAsociadasCard)

---

### Decision 3: ImagePickerService Abstraction

**Context**: ImagePicker uses platform channels, can't be tested directly.

**Options**:
1. **Direct Usage**: Call ImagePicker directly in widget
2. **Abstract Interface**: Create ImagePickerService + provider
3. **Static Wrapper**: Static class wrapping ImagePicker

**Decision**: **Abstract Interface (Option 2)**

**Rationale**:
- Testable: ProviderScope.overrides with mock
- Flexible: Can swap implementations (e.g., fake picker for tests)
- Riverpod-native: Uses provider pattern (consistent with architecture)
- Isolated: Widget doesn't depend on platform channels

**Test Impact**:
- ✅ Unit tests: Mock returns fake XFile.fromData()
- ✅ Widget tests: Override provider with mock
- ✅ Integration tests: Test full compression pipeline

---

### Decision 4: Compression Quality 85%

**Context**: Balance between image quality and file size.

**Options**:
1. **Quality 95**: High quality, ~80% original size
2. **Quality 85**: Good quality, ~70% original size (SELECTED)
3. **Quality 70**: Noticeable artifacts, ~50% original size

**Decision**: **Quality 85**

**Rationale**:
- Sweet spot: minimal perceptual quality loss
- Significant size reduction (~30% vs quality 95)
- Industry standard (Instagram uses ~82-85)
- 800x800px resize further reduces size

**Benchmarks** (typical 1920x1080 photo):
- Original: 1.8MB
- Resized 800x450 @ 85%: ~200KB (89% reduction)
- Resized 800x450 @ 95%: ~320KB (82% reduction)
- Resized 800x450 @ 70%: ~120KB (93% reduction, visible artifacts)

---

### Decision 5: Nullable Fields (Backward Compatibility)

**Context**: Existing Hive records don't have new fields (dni, direccion, foto).

**Options**:
1. **Required Fields**: Force migration script
2. **Nullable Fields**: Opt-in, backward compatible (SELECTED)
3. **Default Values**: Empty strings for missing fields

**Decision**: **Nullable Fields (Option 2)**

**Rationale**:
- Zero-migration: Works with existing databases
- Semantic clarity: `null` = "not provided" vs `""` = "empty value" (ambiguous)
- Gradual adoption: Users can add data over time
- No data loss: Old records remain valid

**Forwards Compatibility**:
- New records save all fields (toMap includes dni, direccion, foto)
- Old readers ignore unknown fields (fromMap uses null-safe casts)

---

## 11. Implementation Notes

### 11.1 Edge Cases

| Edge Case | Handling |
|-----------|----------|
| **User cancels picker** | XFile == null → setState(idle), no callback |
| **Image > 2MB** | Show SnackBar, stay idle, allow retry |
| **Invalid format** | decodeImage() == null → SnackBar, stay idle |
| **Compression fails** | Catch exception → SnackBar, stay idle |
| **Base64 decode fails** | Image.memory errorBuilder → show broken_image icon |
| **Hive read fails** | Repository returns Left(CacheFailure) → AsyncValue.error |
| **No mascotas for propietario** | Display _EmptyMascotasState (icon + message) |
| **Old records without new fields** | fromMap uses null-safe casts → fields = null |

### 11.2 Performance Considerations

**Image Compression**:
- Runs on main isolate (acceptable, < 300ms for typical photos)
- Consider isolate if processing 4K+ images (rare in mobile)

**Hive Queries**:
- `getMascotasByPropietarioId`: O(n) in-memory filter (acceptable for < 1000 records)
- Future optimization: Add Hive index or migrate to SQLite with indexed queries

**Base64 Overhead**:
- 33% size increase (3 bytes → 4 characters)
- Acceptable with compression (200KB base64 vs 150KB bytes)

### 11.3 Kanagawa Design System Compliance

**Colors**:
- Accent: `#7FB4CA` (buttons, loading, chip)
- Error: `#C34043` (SnackBar, error state, dado de baja chip)
- Success: `#76946A` (activo chip)
- Surface: `#1F1F28` (background, avatar)
- Text Primary: `#DCD7BA`
- Text Secondary: `#727169`
- Text Tertiary: `#54546D`
- Divider: `#2A2A37`

**Spacing**:
- xs: 4px
- sm: 8px
- md: 16px
- lg: 24px
- xl: 32px

**Radii**:
- sm: 8px
- md: 12px
- lg: 16px
- full: 999px (CircleAvatar, badges)

**Typography**:
- Heading: 18px, bold
- Body: 16px, w600
- Secondary: 14px, normal
- Caption: 12px, normal

### 11.4 Testing Coverage Requirements

**VeteImagePicker**:
- ✅ Successful image selection (< 2MB)
- ✅ Size validation (> 2MB)
- ✅ User cancellation
- ✅ Invalid format
- ✅ Remove photo (X button)
- ✅ Replace photo (tap preview)

**PropietarioDetailPage**:
- ✅ Display propietario data (with dni, direccion)
- ✅ Display mascotas list (with photos, estado)
- ✅ Empty state (no mascotas)
- ✅ Loading state
- ✅ Error state
- ✅ Navigation to mascota detail

**Model Serialization**:
- ✅ Backward compatibility (old records without new fields)
- ✅ Forward compatibility (new records with all fields)
- ✅ Null handling (fromMap with missing keys)

**Integration**:
- ✅ Save mascota with photo to Hive
- ✅ Save propietario with dni/direccion to Hive
- ✅ Filter mascotas by propietarioId

---

## 12. Open Questions & Future Work

### Open Questions

1. **Migration Strategy**: Should we provide a one-time migration UI for users to add missing fields?
   - **Current**: Fields optional, users add data organically
   - **Alternative**: Show "Complete profile" prompts on detail pages

2. **Photo Quality Settings**: Should users be able to choose compression quality?
   - **Current**: Fixed at 85%
   - **Alternative**: Settings page with quality slider (70-95)

3. **Offline Sync**: How to handle photo uploads when offline?
   - **Current**: N/A (local-only)
   - **Future**: Queue system for cloud sync (post-MVP)

### Future Work

1. **Cloud Storage**: Migrate to Firebase Storage for photos (reduce DB size)
2. **Hive Indexing**: Add index on `propietarioId` for faster queries
3. **Image Cropping**: Allow users to crop/rotate photos before saving
4. **Multi-Photo**: Support multiple photos per mascota (gallery)
5. **Photo Library**: Reuse photos across multiple mascotas (e.g., siblings)

---

## 13. Review Checklist

- [x] Data flow documented (VeteImagePicker pipeline)
- [x] Component tree detailed (PropietarioDetailPage hierarchy)
- [x] State management specified (Riverpod providers)
- [x] Mocking strategy defined (ImagePickerService abstraction)
- [x] Class diagrams created
- [x] Sequence diagrams created
- [x] Technical decisions documented with rationale
- [x] Edge cases identified and handled
- [x] Performance considerations analyzed
- [x] Kanagawa compliance verified
- [x] Test coverage requirements specified
- [x] Backward compatibility guaranteed
- [x] Open questions and future work listed

---

**Next Phase**: `sdd-tasks` (Task Breakdown)
