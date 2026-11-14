# Apply Progress: Historia Clínica v2 — Fidelidad del PDF y deuda técnica

**Change**: `historia-clinica-v2`
**Mode**: Standard (sin Strict TDD: no hay `strict_tdd` configurado)
**Slices aplicadas**: PR 1–3 (base, ya mergeados en `00afe2f`) + Batch 3 (PR 3 rework: REQ-028, REQ-027 y cobertura del PDF)
**Fecha**: 2026-11-14

## Completed Tasks

### Batch 3 (este apply)

- [x] 1.1 `now` (`DateTime Function()`, default `DateTime.now`) y `diasAnticipacion` (default `30`) inyectados en `HistoriaClinicaPdfService`; `fileNameFor` y el header usan `now()`.
- [x] 1.2 `detalleEvento(Consulta)` público y puro; `_buildEventoCard` delega en él.
- [x] 1.3 `nombreVacuna` y `fechaVencimientoDesparasitacion` (dd/MM/yyyy) incluidos en `detalleEvento`.
- [x] 1.4 Estado de dosis calculado con `CalcularEstadoDosisUseCase` sobre `fechaVencimientoVacuna`, mostrando `EstadoDosis.label`.
- [x] 1.5 Identificadores crudos reemplazados por `tipoEvento.label`, `estado.label`, `especie.displayName`, `sexo.displayName`.
- [x] 1.6 `_buildEventoCard` sin `.name` en texto visible (cubierto por test de bytes del PDF).
- [x] 2.1 `PdfValidationService.message` como fuente única, usado por `validateSize`.
- [x] 2.2 `formatSizeMB` eliminado (sin consumidores).
- [x] 2.3 `vete_file_picker.dart` delega en `PdfValidationService.validateSize` y muestra `PdfSizeException.message`.
- [x] 2.4 `consulta_form_page.dart` delega el gate y conserva el nombre del archivo: `'${e.message} (Archivo: ${file.filename})'`.
- [x] 2.5 Búsqueda en `lib/`: `2 * 1024 * 1024` y el texto base solo existen en `pdf_validation_service.dart`.
- [x] 3.1 `pdf_validation_service_test.dart`: borde 2MB pasa, 2MB + 1 byte falla, mensaje base.
- [x] 3.2 Creado `test/features/consultas/presentation/services/historia_clinica_pdf_service_test.dart`.
- [x] 3.3 Cobertura 0/1/150 eventos con header `%PDF` (`compress: false`) y `fileNameFor` determinista.
- [x] 3.4 Cobertura de `detalleEvento()`: vacunación (nombre, lote, próxima dosis, estado), desparasitación y labels legibles.
- [x] 3.5 `historia_clinica_page_test.dart`: exportación con filtros usa `filteredConsultas`; error muestra snackbar y conserva filtros/página (fake vía `historiaClinicaPdfServiceProvider`).
- [x] 3.6 `historia_clinica_integration_test.dart` ajustado a `PdfValidationService.message`; `vete_file_picker_test.dart` no tenía aserción de ese texto, sin cambios.
- [x] 4.1 `flutter analyze` completo: 5 issues preexistentes, 0 nuevos.
- [x] 4.2 `flutter test test/core/services test/features/consultas` en verde (181 tests).
- [x] 4.3 REQ-027/REQ-028 verificados contra sus escenarios en `02-specs.md`; evidencia en este archivo.

## Files Changed

| File | Action | What Was Done |
|------|--------|---------------|
| `lib/features/consultas/presentation/services/historia_clinica_pdf_service.dart` | Modified | `now`/`diasAnticipacion` inyectables, `detalleEvento` público, estado de dosis y labels legibles. |
| `lib/core/services/pdf_validation_service.dart` | Modified | `message` como fuente única; `formatSizeMB` eliminado. |
| `lib/core/presentation/widgets/vete_file_picker.dart` | Modified | Validación delegada a `PdfValidationService.validateSize`. |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modified | Gate de guardado delegado, conserva el nombre del archivo. |
| `test/core/services/pdf_validation_service_test.dart` | Modified | Bordes de 2MB y mensaje centralizado. |
| `test/features/consultas/presentation/services/historia_clinica_pdf_service_test.dart` | Created | Cobertura de PDF, `fileNameFor` y `detalleEvento`. |
| `test/features/consultas/presentation/pages/historia_clinica_page_test.dart` | Modified | Exportación con filtros, error con snackbar y conservación de estado. |
| `test/features/consultas/integration/historia_clinica_integration_test.dart` | Modified | Aserción contra `PdfValidationService.message`. |
| `openspec/changes/historia-clinica-v2/04-tasks.md` | Modified | Fases 1–4 marcadas completas. |

## Deviations from Design

- El forecast estimaba 280–380 líneas; el batch real quedó en ~500 líneas contando tests (~304 modificadas + 195 del archivo nuevo). Se mantiene PR único porque el usuario lo indicó y `04-tasks.md` no exigía decisión de chain (`Decision needed before apply: No`). Se registra como `size:exception` de facto.
- No se creó un helper público adicional para labels de tipo/estado: el test de bytes del PDF ya cubre REQ-028 sin ampliar superficie de API.
- El mensaje del formulario conserva el nombre del archivo (`Archivo: {filename}`) en lugar de reemplazarlo por el mensaje base, para no perder contexto de UI.

## Issues Found

- `ScaffoldMessenger.of(context)` requiere ancestro `Scaffold`: los tests de exportación envuelven la página en `Scaffold(body: ...)`.
- El timeline está ordenado DESC por `fechaConsulta`; la página 2 de 25 eventos muestra los 5 más antiguos.
- `Consulta.fechaConsulta` no puede ser futura (validación de dominio); los tests usan fechas de 2024.
- Ruido esperado de `pdf`: `Helvetica has no Unicode support` y `Unable to find a font to draw "—"`.

## Verification

- `flutter analyze` (completo) → 5 issues preexistentes, ninguno nuevo:
  - `avoid_print` en `lib/core/database/isar_database.dart:25`.
  - `unnecessary_dev_dependency` (`hive`) en `pubspec.yaml:99`.
  - `depend_on_referenced_packages` en `test/core/database/hive_database_turnos_test.dart:5`.
  - `unused_local_variable` ×2 en `test/core/ui/widgets/vete_image_picker_test.dart:256,277`.
- `flutter analyze` sobre los 7 archivos del batch → No issues found.
- `flutter test test/core/services test/features/consultas` → 181 tests OK.
- `flutter test test/features/consultas/presentation/pages/historia_clinica_page_test.dart` → 9 tests OK.

## Workload / PR Boundary

- Mode: single PR.
- Current work unit: Unit 1 — fidelidad del PDF + validación unificada + tests.
- Boundary: comienza sobre los PR 1–3 mergeados (`00afe2f`) y termina con REQ-027, REQ-028 y la cobertura del PDF; no toca persistencia, dominio ni UI fuera de los puntos de validación.
- Estimated review budget impact: ~500 líneas (producción + tests), por encima del forecast pero en un solo PR acordado.
