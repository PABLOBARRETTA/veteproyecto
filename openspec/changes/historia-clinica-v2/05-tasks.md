# Tasks: Historia Clínica v2

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | ~1200–1500 |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR 1 → PR 2 → PR 3 |
| Delivery strategy | ask-on-risk |
| Chain strategy | stacked-to-main (resuelta por el usuario: `--stacked`) |

Decision needed before apply: Yes (RESUELTA — stacked-to-main vía `--stacked`)
Chained PRs recommended: Yes
Chain strategy: stacked-to-main
400-line budget risk: High

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | Eventos tipados + retrocompat + soft-lock DRY | PR 1 | base main; tests incluidos |
| 2 | Timeline paginado + filtros | PR 2 | depende de PR 1 |
| 3 | Export PDF + limpieza PdfValidationService | PR 3 | depende de PR 2 |

## Phase 1: Dominio y Persistencia (REQ-001/021/022/026)

- [x] 1.1 Crear enum `TipoEvento` en `lib/features/consultas/domain/entities/tipo_evento.dart` (label, color, toJson/fromJson con default legacy → `consultaGeneral`).
- [x] 1.2 Extender `Consulta` en `domain/entities/consulta.dart`: campo `tipoEvento` + opcionales `loteVacuna`, `fechaVencimientoVacuna`, `protocoloAnestesia`, `productoDesparasitante` (create + copyWith).
- [x] 1.3 Crear `ConsultaStatusX` en `lib/features/consultas/domain/extensions/consulta_status_x.dart`: matriz de editabilidad única (agregar `tipoEvento` a bloqueados en `finalizada`).
- [x] 1.4 Actualizar `ConsultaCollection` en `data/models/consulta_collection.dart`: HiveField 15–19, toMap/fromMap retrocompatible (sin `tipoEvento` → `consultaGeneral`), fromEntity/toEntity, `isFieldEditableInEstado` delega en `ConsultaStatusX`.
- [x] 1.5 Tests en `test/features/consultas/data/models/consulta_collection_test.dart`: retrocompat registro legacy (REQ-022); tests soft-lock existentes pasan sin cambios (REQ-026).

## Phase 2: Formulario (REQ-021)

- [x] 2.1 Extender `ConsultaFormState`/`ConsultaFormNotifier` (`application/state/consulta_form_notifier.dart`) con `tipoEvento` y campos opcionales por tipo.
- [x] 2.2 En `presentation/pages/consulta_form_page.dart`: selector de tipo + campos condicionales por tipo; `_isEditable` delega en `ConsultaStatusX`.
- [x] 2.3 Tests en `consulta_form_page_test.dart`: tipo persiste y muestra badge, default `consulta_general`, tipo bloqueado en `finalizada`.

## Phase 3: Timeline Paginado + Filtros (REQ-023/024)

- [ ] 3.1 Crear `HistoriaClinicaState` + `HistoriaClinicaNotifier` en `application/state/historia_clinica_notifier.dart`: pageSize 20, filtros tipo/veterinario (parcial, case-insensitive)/rango fechas, combinables, clamp de página fuera de rango.
- [ ] 3.2 Registrar provider en `application/providers/consultas_provider.dart` y migrar `historia_clinica_page.dart` al notifier.
- [ ] 3.3 En `historia_clinica_page.dart`: barra de filtros, navegación de páginas con rango visible, estado vacío con botón limpiar filtros.
- [ ] 3.4 Badge de `TipoEvento` en `presentation/widgets/timeline_entry_card.dart`.
- [ ] 3.5 Tests notifier (nuevo `test/features/consultas/application/state/historia_clinica_notifier_test.dart`): navegación, página fuera de rango, filtros combinados, sin resultados.

## Phase 4: Export PDF + Limpieza (REQ-025/027)

- [ ] 4.1 Agregar paquetes `pdf` y `printing` a `pubspec.yaml`.
- [ ] 4.2 Crear `HistoriaClinicaPdfService` en `presentation/services/historia_clinica_pdf_service.dart`: cabecera clínica, datos mascota/propietario, eventos visibles (filtrados) DESC con tipo/estado/motivo/veterinario.
- [ ] 4.3 Botón exportar en `historia_clinica_page.dart` con snackbar de error sin perder estado de pantalla.
- [ ] 4.4 Refactor `lib/core/services/pdf_validation_service.dart`: eliminar código muerto/duplicado, conservar límite 2MB y mensaje idéntico; tests existentes sin cambios.
- [ ] 4.5 Test de `HistoriaClinicaPdfService`: PDF refleja eventos visibles; falla de generación reportadas sin crash.

## Phase 5: Verificación

- [ ] 5.1 Ejecutar `flutter analyze` y suite completa `flutter test`.
- [ ] 5.2 Verificar escenario volumen: seed de 150 atenciones, timeline fluido.
- [ ] 5.3 Actualizar `test/features/consultas/integration/historia_clinica_integration_test.dart` según delta.
