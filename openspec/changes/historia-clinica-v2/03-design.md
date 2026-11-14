# Design: Historia Clínica v2 — Exportación de Ficha Clínica a PDF

**Change**: historia-clinica-v2
**Basado en**: `01-proposal.md`, `02-specs.md`
**Depende de**: `historia-clinica-v1` (completo en `c6f6ece`)
**Estado**: mayormente as-built; pendiente = REQ-027/028 y cobertura del PDF

## Technical Approach

Se mantiene la arquitectura ya implementada: `HistoriaClinicaPdfService` arma el documento con el paquete `pdf` en Dart puro (testeable, sin platform channels) y delega el compartir/guardar en `printing`. El servicio recibe los eventos ya filtrados por `HistoriaClinicaNotifier`; la paginación es una preocupación exclusiva de la UI y no recorta la ficha. El trabajo restante es de fidelidad (campos de v1 y etiquetas legibles), cobertura de tests y deduplicación de la validación de PDF.

## Architecture Decisions

| Decisión | Alternativas | Elección / rationale |
|----------|--------------|----------------------|
| PDF con `pdf` puro y share con `printing` | WebView/HTML→PDF, screenshot | As-built. Dart puro testeable; `printing` resuelve share/print multiplataforma sin canales propios |
| Exportar `filteredConsultas` completo | Exportar solo `pageItems` | La ficha debe ser completa; paginar es UI (REQ-025). Evita PDFs parciales silenciosos |
| Mantener `PdfValidationService` y cablearlo | Borrarlo y repetir constantes | Ya tiene tests y un tipo de excepción; se elimina solo `formatSizeMB`, que no tiene consumidores (REQ-027) |
| Enriquecedor dentro de `HistoriaClinicaPdfService` | DTO "ficha" separado | El servicio ya concentra el layout; un DTO duplicaría mapeo. Se extrae `detalleEvento(Consulta)` puro para testear contenido sin parsear PDF |
| Estado de dosis con `CalcularEstadoDosisUseCase` y ventana default 30 | Leer `ConfiguracionRecordatorios` desde presentation | Consistente con el timeline; evita acoplar el PDF a `recordatorios_provider` |

## Data Flow

```
Hive 'consultas' → consultasByMascotaProvider → HistoriaClinicaNotifier
                                                        │ filteredConsultas
                                                        ▼
                     _ExportPdfButton ──→ HistoriaClinicaPdfService.buildPdf
                                                        │ Uint8List
                                                        ▼
                                          Printing.sharePdf (selector del SO)
```

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/features/consultas/presentation/services/historia_clinica_pdf_service.dart` | Modify | REQ-028: sumar `nombreVacuna`, `fechaVencimientoDesparasitacion` y estado de dosis; usar `TipoEvento.label` / `ConsultaEstado.label`; extraer `detalleEvento()` |
| `lib/core/services/pdf_validation_service.dart` | Modify | Quitar `formatSizeMB`; dejar `maxPdfSizeBytes`, `validateSize` y el mensaje base como fuente única (REQ-027) |
| `lib/core/presentation/widgets/vete_file_picker.dart` | Modify | Delegar en `PdfValidationService.validateSize`; eliminar `2 * 1024 * 1024` y el texto duplicado |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modify | Safety gate 1 delega en el servicio; conserva el mensaje con nombre de archivo |
| `test/core/services/pdf_validation_service_test.dart` | Modify | Cubrir borde exacto: 2MB pasa, 2MB + 1 byte falla; mensaje base |
| `test/features/consultas/presentation/services/historia_clinica_pdf_service_test.dart` | Create | Bytes con cabecera `%PDF`, 0/1/150 eventos, `detalleEvento()` con vacunación, `fileNameFor` |
| `test/features/consultas/presentation/pages/historia_clinica_page_test.dart` | Modify | Exportación con filtros y snackbar de error, sin perder estado |

## Interfaces / Contracts

```dart
class HistoriaClinicaPdfService {
  Future<Uint8List> buildPdf({
    required Mascota mascota,
    Propietario? propietario,
    required List<Consulta> eventos,
    bool compress = true,
  });

  Future<void> shareOrPrint(Uint8List bytes, {required String fileName});

  String fileNameFor(Mascota mascota);

  /// Puro y público para testear contenido sin parsear el PDF.
  List<String> detalleEvento(Consulta consulta);
}

class PdfValidationService {
  static const int maxPdfSizeBytes = 2 * 1024 * 1024;
  static const String message = 'El PDF supera el límite de 2MB. '
      'Por favor, comprima el archivo externamente.';
  static void validateSize(int sizeBytes); // lanza PdfSizeException
}
```

## Testing Strategy

| Layer | What to Test | Approach |
|-------|--------------|----------|
| Unit | Límite 2MB y mensaje base | `pdf_validation_service_test.dart` |
| Unit | `detalleEvento()` incluye vacuna, desparasitación y etiquetas | `historia_clinica_pdf_service_test.dart` |
| Unit | `fileNameFor()` y PDF válido en 0/1/150 eventos | Mismo archivo; `compress: false` + header `%PDF` |
| Widget | Exportar con filtros y error sin perder estado | `historia_clinica_page_test.dart` con fake de `PrintingPlatform` |

## Migration / Rollout

Sin migración de datos ni feature flags. Solo se agregan campos al PDF y se unifica validación. Los registros legacy siguen cargando por `fromMap` con defaults de v1.

## Open Questions

- [ ] Confirmar si REQ-028 (nombre de vacuna y vencimiento de desparasitación en el PDF) entra en este change o se separa. Se detectó como hueco tras v1; sin esto la ficha exportada pierde datos clínicos ya cargados.
- [ ] ¿El PDF debe incluir también el estado de dosis (alDia/proxima/vencida)? Se propone sí, con ventana default de 30 días.
