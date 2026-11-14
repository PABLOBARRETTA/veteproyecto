# Proposal: Historia Clínica v2 — Exportación de Ficha Clínica a PDF

## Intent

Permitir que el veterinario entregue al propietario una ficha clínica imprimible en PDF con datos de la mascota, el propietario y el historial de atenciones, hoy disponible solo en pantalla.

## Scope

### In Scope

- Exportación de la ficha clínica a PDF (A4) con cabecera, datos de mascota/propietario y timeline.
- Compartir/guardar vía selector del sistema (`printing`), respetando los filtros activos.
- Eventos clínicos tipados con campos condicionales.
- Timeline paginado con filtros por tipo, veterinario y fechas.
- Deuda técnica: soft-lock DRY y limpieza de `PdfValidationService`.

### Out of Scope

- Firma digital, email/WhatsApp, cloud.
- Plantillas o branding configurable; carnet (v1); usuarios y roles.

## Capabilities

### New Capabilities

None. Se integra al módulo existente de historia clínica.

### Modified Capabilities

- `historia-clinica`: `tipoEvento`, timeline paginado/filtrado y exportación PDF (REQ-021 a REQ-027).

## Approach

`HistoriaClinicaPdfService` genera el PDF con `pdf` en Dart puro (testeable) y delega compartir en `printing`. Recibe mascota, propietario y los eventos ya filtrados por `HistoriaClinicaNotifier`. Persistencia Hive aditiva y retrocompatible.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/consultas/presentation/services/historia_clinica_pdf_service.dart` | New | Generación y exportación del PDF |
| `lib/features/consultas/domain/entities/consulta.dart`, `tipo_evento.dart` | Modified | `tipoEvento` y campos condicionales |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modified | Hive aditivo y mapeo retrocompatible |
| `lib/features/consultas/application/state/historia_clinica_notifier.dart` | Modified | Paginación y filtros |
| `lib/features/consultas/presentation/pages/historia_clinica_page.dart` | Modified | Botón exportar y filtros |
| `lib/features/consultas/domain/extensions/consulta_status_x.dart` | Modified | Soft-lock DRY |
| `lib/core/services/pdf_validation_service.dart` | Modified | Deduplicación de validaciones |
| `pubspec.yaml` | Modified | `pdf` y `printing` |
| `test/features/consultas/` | New/Modified | Cobertura de PDF, filtros y paginación |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| PDF lento con historial extenso | Med | MultiPage y exportar solo eventos filtrados |
| Datos legacy sin `tipoEvento` | Med | Default `consulta_general` en `fromMap` |
| Fallo al compartir | Low | Snackbar de error sin alterar el estado |
| Solapamiento con `historia-clinica-v1` | Med | Reusar entidades y providers; PRs ordenados |

## Rollback Plan

Revertir el change y quitar `pdf`/`printing` de `pubspec.yaml`. Los campos Hive son aditivos y los registros previos cargan por defaults; sin migración destructiva.

## Dependencies

- `historia-clinica` (entidad `Consulta` y timeline).
- Paquetes `pdf` y `printing`.

## Success Criteria

- [ ] Se exporta un PDF con datos y atenciones visibles, respetando los filtros.
- [ ] El PDF se comparte/guarda correctamente.
- [ ] Registros legacy cargan como `consulta_general`.
- [ ] Paginación y filtros funcionan con más de 100 registros.
- [ ] Tests verdes y `flutter analyze` sin warnings nuevos.
