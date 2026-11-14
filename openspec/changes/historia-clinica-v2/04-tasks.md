# Tasks: Historia Clínica v2 — Fidelidad del PDF y deuda técnica

**Change**: historia-clinica-v2
**Basado en**: `01-proposal.md`, `02-specs.md`, `03-design.md`
**Alcance**: solo lo pendiente — REQ-028 (fidelidad), REQ-027 (deuda técnica) y cobertura del PDF.

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 280–380 |
| 400-line budget risk | Medium |
| Chained PRs recommended | No |
| Suggested split | Single PR |
| Delivery strategy | ask-on-risk |
| Chain strategy | pending |

```text
Decision needed before apply: No
Chained PRs recommended: No
Chain strategy: pending
400-line budget risk: Medium
```

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | Fidelidad del PDF + validación unificada + tests | PR 1 | Incluye tests y docs en el mismo PR |

## Phase 1: Fidelidad del PDF (REQ-028)

- [x] 1.1 Inyectar `now` y `diasAnticipacion` (default `DateTime.now()` / `30`) en `HistoriaClinicaPdfService` para tests deterministas.
- [x] 1.2 Extraer `List<String> detalleEvento(Consulta)` público y puro en `historia_clinica_pdf_service.dart`; mover ahí el armado de detalles de `_buildEventoCard`.
- [x] 1.3 Sumar `nombreVacuna` y `fechaVencimientoDesparasitacion` (dd/MM/yyyy) a `detalleEvento`.
- [x] 1.4 Agregar estado de dosis con `CalcularEstadoDosisUseCase` sobre `fechaVencimientoVacuna` (label de `EstadoDosis`).
- [x] 1.5 Reemplazar identificadores crudos por labels: `tipoEvento.label`, `estado.label`, `especie.displayName`, `sexo.displayName`.
- [x] 1.6 Verificar que `_buildEventoCard` no use `.name` en ningún texto visible del PDF.

## Phase 2: Deuda técnica — validación PDF (REQ-027)

- [x] 2.1 Agregar `static const String message` en `PdfValidationService` y usarlo en `validateSize` (fuente única).
- [x] 2.2 Eliminar `formatSizeMB` de `pdf_validation_service.dart` (sin consumidores).
- [x] 2.3 En `vete_file_picker.dart`, reemplazar `2 * 1024 * 1024` y el texto literal por `PdfValidationService.validateSize`, mostrando `PdfSizeException.message`.
- [x] 2.4 En `consulta_form_page.dart`, delegar el gate en `validateSize` conservando el nombre del archivo en el mensaje.
- [x] 2.5 Confirmar con búsqueda que no quedan `2 * 1024 * 1024` ni el texto base duplicados en `lib/`.

## Phase 3: Tests

- [x] 3.1 `test/core/services/pdf_validation_service_test.dart`: borde 2MB pasa, 2MB + 1 byte falla, mensaje base.
- [x] 3.2 Crear `test/features/consultas/presentation/services/historia_clinica_pdf_service_test.dart`.
- [x] 3.3 Cubrir 0/1/150 eventos con header `%PDF` (`compress: false`) y `fileNameFor`.
- [x] 3.4 Cubrir `detalleEvento()`: vacunación (nombre, lote, próxima dosis, estado), desparasitación y labels legibles.
- [x] 3.5 `historia_clinica_page_test.dart`: exportar con filtros usa `filteredConsultas`; error muestra snackbar y conserva filtros/página (fake vía `historiaClinicaPdfServiceProvider`).
- [x] 3.6 Ajustar `vete_file_picker_test.dart` y `historia_clinica_integration_test.dart` al mensaje centralizado.

## Phase 4: Cierre

- [x] 4.1 `flutter analyze` sin warnings nuevos.
- [x] 4.2 `flutter test test/core/services test/features/consultas` en verde.
- [x] 4.3 Verificar REQ-027 y REQ-028 contra sus escenarios y dejar evidencia para `verify`.
