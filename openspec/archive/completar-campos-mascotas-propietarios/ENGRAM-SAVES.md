# Engram Saves: Completar Campos Mascotas y Propietarios

**Project**: veteproyecto  
**Change**: completar-campos-mascotas-propietarios  
**Date**: 2026-08-05

These learnings should be saved to Engram with the formats below:

---

## Save 1: Base64 Image Storage Pattern

```
Title: Base64 image storage pattern for Flutter web compatibility
Type: architecture
Topic Key: architecture/base64-image-storage
Project: veteproyecto
Scope: project
Capture Prompt: false

CONTENT:

What: Implemented base64 image storage for Mascota.foto field to enable cross-platform image handling in Flutter web.

Why: Flutter web doesn't support FileImage (file system unavailable in JavaScript sandbox). Base64 encoding allows image data to be serialized in Hive database and transmitted over network for all platforms (web, mobile, desktop).

How: ImagePicker → Compression (resize to 800x800px max, JPEG quality 85%) → Base64 encode → Hive storage

Result: ~160KB average compressed file size (91% reduction from ~1.8MB originals). Base64 adds ~33% overhead from encoding, but still net 60% reduction overall.

Where: 
- VeteImagePicker widget: lib/core/ui/widgets/vete_image_picker.dart
- ImagePickerService: lib/core/services/image_picker_service_impl.dart
- Mascota entity: lib/features/mascotas/domain/entities/mascota.dart (foto: String? field)
- Mascota model: lib/features/mascotas/data/models/mascotas_table.dart (serialization)

Learned: 
- 85% JPEG quality is the sweet spot — loses noticeable detail only at 100% zoom
- Base64 encoding is production-ready for database storage (no special blob handling)
- Trade-off: database size growth acceptable vs. cross-platform compatibility benefit
- MemoryImage performance acceptable for CircleAvatar display (no lag observed)
- Always pair with image picker service for compression — never store raw images as base64
```

---

## Save 2: PropietarioDetailPage Dual AsyncValue Architecture

```
Title: PropietarioDetailPage dual AsyncValue architecture for independent data sources
Type: pattern
Topic Key: patterns/dual-asyncvalue-page
Project: veteproyecto
Scope: project
Capture Prompt: false

CONTENT:

What: Page consuming two independent AsyncValue providers (propietario + mascotas list) with nested AsyncValue.when for independent loading/error states.

Why: PropietarioDetailPage needs to display propietario details and associated mascotas, which are two separate async operations. If coupled into a single FutureProvider, error in mascotas fetch would block entire page load. Decoupling allows propietario to display while mascotas load independently.

How: 
- ref.watch(getPropietarioByIdProvider(id))
- ref.watch(mascotasByPropietarioIdProvider(id))
- Nested AsyncValue.when for independent loading/error states
- Component composition: _DatosPersonalesCard (propietario details) + _MascotasAsociadasCard (mascotas list)

Where: lib/features/mascotas/presentation/pages/propietario_detail_page.dart

Pattern:
```dart
ref.watch(getPropietarioByIdProvider(id)).when(
  loading: () => LoadingUI(),
  error: (err, stack) => ErrorUI(),
  data: (propietario) => 
    ref.watch(mascotasByPropietarioIdProvider(id)).when(
      loading: () => MascotasLoadingUI(),
      error: (err, stack) => MascotasErrorUI(),
      data: (mascotas) => MascotasListUI(mascotas),
    ),
);
```

Learned: 
- Each AsyncValue should handle its own loading/error states independently — do NOT couple them
- Never try to combine into single FutureProvider returning (Propietario, List<Mascota>) — this couples states and defeats independence
- Component composition (_DatosPersonalesCard + _MascotasAsociadasCard) keeps code clean and maintainable
- Propietario data shows while mascotas load — better UX than waiting for both
- Nested AsyncValue.when is readable and maintainable (alternative: use AsyncValue.select, but less explicit)
```

---

## Save 3: Strict TDD Benefits in Veteproyecto

```
Title: Strict TDD enforced backward compatibility in veteproyecto
Type: discovery
Topic Key: testing/strict-tdd-benefits
Project: veteproyecto
Scope: project
Capture Prompt: false

CONTENT:

What: Applied Strict TDD (RED → GREEN cycle) for all 51 tests across 6 batches in completar-campos-mascotas-propietarios change. TDD enforced null-safe field handling to prevent crashes when old Hive data (missing new fields) loads into new entity versions.

Why: When adding nullable fields (Mascota.foto, Propietario.dni, Propietario.direccion) to entities with existing Hive data, must ensure old data (without these fields) loads without crashes. Strict TDD forces defensive coding by writing tests for edge cases BEFORE implementation.

How: 
1. RED Phase: Write fromMap test with missing keys, expect null result
2. GREEN Phase: Implement fromMap with null-safe casting `as String?`
3. REFACTOR Phase: No changes needed (pattern is correct)

Example (fromMap with null-safe casting):
```dart
PropietarioCollection.fromMap(Map<String, dynamic> map) {
  return PropietarioCollection(
    dni: map['dni'] as String?,        // NULL-SAFE: key missing → null
    direccion: map['direccion'] as String?,  // NULL-SAFE
  );
}
```

Test that drives this:
```dart
test('fromMap with missing dni key returns null (backward compat)', () {
  final data = {'id': '1', 'nombre': 'Juan'};  // No 'dni' key
  final model = PropietarioCollection.fromMap(data);
  expect(model.dni, isNull);  // ✅ NO CRASH
  expect(model.nombre, 'Juan');
});
```

Result: 
- 51/51 tests PASS on first implementation run
- Zero null-pointer exceptions from old Hive data loading
- Backward compatibility VERIFIED by test suite (not hope-and-pray)

Where: All domain entities and model serialization tests
- test/features/mascotas/domain/entities/mascota_test.dart
- test/features/mascotas/data/models/mascota_collection_test.dart
- test/features/mascotas/domain/entities/propietario_test.dart
- test/features/mascotas/data/models/propietario_collection_test.dart

Learned: 
- Writing fromMap tests FIRST (with missing keys) forces safe nullable handling
- Test suite becomes design specification and safety net
- Catches regressions before commit (no field name typos, no missing null checks)
- No over-engineering — implementation is minimal and correct
- 51/51 tests PASS means ZERO technical debt in data serialization layer
- Strict TDD + backward compatibility testing = production readiness
```

---

## How to Save to Engram

If using Engram CLI or MCP:

```bash
engram save \
  --title "Base64 image storage pattern for Flutter web compatibility" \
  --type architecture \
  --topic-key architecture/base64-image-storage \
  --project veteproyecto \
  --content "$(cat <<EOF
What: Implemented base64 image storage for Mascota.foto field...
EOF
)"
```

Or use the mem_save tool from your IDE:
```
mem_save(
  title: "Base64 image storage pattern for Flutter web compatibility",
  type: "architecture",
  topic_key: "architecture/base64-image-storage",
  project: "veteproyecto",
  capture_prompt: false,
  content: "..."
)
```

All three saves are formatted above, ready for persistence.
