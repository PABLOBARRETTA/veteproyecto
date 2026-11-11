# Apply Progress: Historia Clínica v2

**Change:** historia-clinica-v2
**Modo:** Standard (sin config.yaml estricta; suite completa como safety net)
**Estrategia de entrega:** stacked-to-main (resuelta por el usuario: `--stacked`)
**Branch:** `feature/historia-clinica-v2-pr2` (stacked sobre PR 1)
**Fecha:** 2026-11-10

## Estado Acumulado

| Fase | Estado | Batch |
|------|--------|-------|
| Phase 1: Dominio y Persistencia | ✅ Completa | Batch 1 (este documento) |
| Phase 2: Formulario | ✅ Completa | Batch 1 (este documento) |
| Phase 3: Timeline Paginado + Filtros | ✅ Completa | Batch 2 (este documento) |
| Phase 4: Export PDF + Limpieza | 🔲 Pendiente | Batch 3 (PR 3) |
| Phase 5: Verificación | 🔲 Pendiente | Batch 3 |

## Batch 1 — Unit 1: Eventos tipados + retrocompat + soft-lock DRY (PR 1)

Tareas 1.1–1.5 y 2.1–2.3 completas. La unidad es autónoma: modelo tipado con
retrocompatibilidad, matriz de soft-lock unificada y formulario funcional con
selector de tipo y campos condicionales. Verificación incluida (ver Test Summary).

### Cambios

| Archivo | Acción | Qué se hizo |
|---------|--------|-------------|
| `lib/features/consultas/domain/entities/tipo_evento.dart` | Created | Enum `TipoEvento` (4 valores) con `label`, `color`, `toJson` y `fromJson` retrocompatible (null/desconocido → `consultaGeneral`, REQ-022) (1.1) |
| `lib/features/consultas/domain/entities/consulta.dart` | Modified | Campo `tipoEvento` (default `consultaGeneral`) + opcionales `loteVacuna`, `fechaVencimientoVacuna`, `protocoloAnestesia`, `productoDesparasitante` en constructor, `create` y `copyWith` (1.2) |
| `lib/features/consultas/domain/extensions/consulta_status_x.dart` | Created | Matriz de editabilidad ÚNICA `ConsultaStatusX`: blocked-when-finalizada ahora incluye `tipoEvento` y los 4 campos clínicos condicionales (1.3, REQ-026) |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modified | HiveField 15–19; `toMap`/`fromMap` retrocompatible (`tipoEvento` ausente → `consultaGeneral`); `fromEntity`/`toEntity` con nuevos campos; `isFieldEditableInEstado` delega en `ConsultaStatusX` (1.4) |
| `lib/features/consultas/data/models/consulta_collection.g.dart` | Regenerated | build_runner: adapter con fields 15–19 |
| `lib/features/consultas/infrastructure/persistence/consultas_dao.dart` | Modified | `softDelete` preserva los 5 campos nuevos (sin pérdida de datos, REQ-022) |
| `lib/features/consultas/application/state/consulta_form_notifier.dart` | Modified | `ConsultaFormState`/`ConsultaFormNotifier` con `tipoEvento` + campos condicionales; `updateTipoEvento` limpia campos del tipo anterior (2.1) |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modified | Selector `DropdownButtonFormField<TipoEvento>` + badge coloreado + campos condicionales por tipo (lote/fecha vencimiento, protocolo, producto); `_isEditable` delega en `ConsultaStatusX` (se eliminó la matriz duplicada local); `_guardar` persiste tipo + condicionales solo del tipo activo (2.2) |
| `lib/features/turnos/data/models/veterinario_collection.g.dart` | Regenerated | Efecto secundario benigno de build_runner: reorden de writes por field-id (semánticamente idempotente; suite completa en verde) |
| `test/features/consultas/data/models/consulta_collection_test.dart` | Modified | +4 tests: legacy sin `tipoEvento` (REQ-022), valor desconocido → `consultaGeneral`, roundtrip entity con condicionales, soft-lock `tipoEvento`/condicionales en `finalizada` (1.5) |
| `test/features/consultas/presentation/pages/consulta_form_page_test.dart` | Modified | +4 tests: persiste tipo + lote, default `consulta_general`, selector bloqueado en `finalizada`, campos condicionales por tipo + limpieza al cambiar tipo (2.3) |

### Test Summary

- **Tests nuevos**: 8 (4 model + 4 widget)
- **Suite consultas**: 82/82 (`flutter test test/features/consultas`)
- **Suite completa**: 652/652 (`flutter test`)
- **Approval tests**: los 5 soft-lock existentes de `consulta_collection_test.dart` y los 7 widget soft-lock de `consulta_form_page_test.dart` pasan SIN cambios de expectativa (REQ-026 Esc. 2)
- **flutter analyze**: 5 issues preexistentes en archivos no tocados (`isar_database.dart`, `pubspec.yaml`, `hive_database_turnos_test.dart`, `vete_image_picker_test.dart` ×2) — sin warnings nuevos

### Desviaciones del Diseño

1. Los 4 campos clínicos condicionales (`loteVacuna`, etc.) se agregaron a la lista de
   bloqueados en `finalizada` dentro de la matriz única: al estar `tipoEvento` bloqueado
   (REQ-021 Esc. 3), sus datos clínicos asociados también quedan congelados. La spec solo
   exigía bloquear `tipoEvento`; el diseño no detallaba los condicionales. Es aditivo y no
   rompe comportamiento previo (los campos no existían).
2. `consulta_form_page.dart` sigue con estado local (controllers) en lugar de migrar al
   `ConsultaFormNotifier`: la tarea 2.2 no pide migración (a diferencia de 3.2, que sí pide
   migrar la timeline). El notifier se extendió por paridad de API (2.1) y sus tests siguen
   en verde.
3. `softDelete` del DAO se extendió para preservar los campos nuevos: sin esto, un
   soft-delete descartaría el tipo y los condicionales del registro (violación de REQ-022
   "sin pérdida de datos").

### Issues Found

None. El TypeAdapter generado lee `fields[15] as String`, que no tolera registros binarios
legacy — irrelevante en la práctica porque consultas persiste vía `Box<Map>` +
`toMap`/`fromMap` (retrocompat cubierta en `fromMap`).

## Batch 2 — Unit 2: Timeline paginado + filtros (PR 2)

Tareas 3.1–3.5 completas. El timeline se pagina (20 por página) con navegación
y rango visible, filtros combinables y limpiables, badge de tipo de evento, y
estado vacío con acción de limpiar filtros. Se sumó un ajuste de layout:
`_EmptyState` ahora es scrolleable y `HistoriaClinicaPage` dejó de anidar un
`Scaffold` completo dentro del tab del detalle de mascota.

### Cambios

| Archivo | Acción | Qué se hizo |
|---------|--------|-------------|
| `lib/features/consultas/application/state/historia_clinica_notifier.dart` | Created | `HistoriaClinicaState` + `HistoriaClinicaNotifier`: pageSize 20, filtros tipo/veterinario parcial case-insensitive/rango de fechas combinables, clamp de página fuera de rango (3.1) |
| `lib/features/consultas/application/providers/consultas_provider.dart` | Modified | Registro de `historiaClinicaProvider` (StateNotifierProvider.autoDispose.family) con datos iniciales desde el `FutureProvider` cacheado (3.2) |
| `lib/features/consultas/presentation/pages/historia_clinica_page.dart` | Modified | Migración al notifier; barra de filtros, paginación con rango visible y estado vacío con limpiar filtros (3.2/3.3); `_EmptyState` scrolleable (LayoutBuilder + SingleChildScrollView) y eliminación del `Scaffold`/`AppBar` anidado (FAB vía `Stack`) |
| `lib/features/consultas/presentation/widgets/timeline_entry_card.dart` | Modified | Badge outline de `TipoEvento` junto al chip de estado (3.4) |
| `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` | Modified | Ya no pasa `mascotaNombre` (el AppBar interno se eliminó); el detalle conserva su AppBar/FAB de página |
| `test/features/consultas/application/state/historia_clinica_notifier_test.dart` | Created | Navegación, página fuera de rango, filtros combinados y sin resultados (3.5) |
| `test/features/consultas/presentation/pages/historia_clinica_page_test.dart` | Modified | Paginación/rango, filtros combinados y estado vacío con limpiar filtros |
| `test/features/consultas/presentation/widgets/timeline_entry_card_test.dart` | Modified | Render del badge de tipo de evento |

### Test Summary

- **Suite consultas**: 96/96 (`flutter test test/features/consultas`)
- **Suite mascotas (detalle)**: 14/14 (`flutter test test/features/mascotas/presentation/pages/mascota_detail_page_test.dart`)
- **Overflow corregido de raíz**: se removió el workaround de viewport (800x1000) del test de detalle; con el empty state scrolleable el test pasa en el viewport por defecto (800x600).

### Desviaciones del Diseño

1. El diseño sugería `ScrollController` (infinite scroll o "Cargar más"); se implementó paginación por botones con rango visible, que cubre REQ-023 (navegación y rango) sin scroll infinito.
2. Se eliminó el `Scaffold`/`AppBar` interno de `HistoriaClinicaPage`: la página siempre vive embebida en el `Scaffold` de `MascotaDetailPage`, por lo que el AppBar interno duplicaba chrome. El FAB se mantiene con un `Stack` para conservar la acción "Nueva consulta" acotada al tab.

## Workload / PR Boundary

- **Mode**: stacked PR slice (stacked-to-main)
- **Current work unit**: Unit 2 — Timeline paginado + filtros (PR 2)
- **Boundary**: Base en PR 1; agrega notifier de paginación/filtros, UI de
  filtros/paginación/estado vacío, badge de tipo, tests de notifier/widgets y
  el ajuste de layout (empty state scrolleable, sin Scaffold anidado). Pendiente
  de commit (PR 2).
- **PR 1 (Unit 1)**: ya commiteado en `7700dd3`.
- **PR 3 (Unit 3)**: Fase 4 + 5 — Export PDF + limpieza `PdfValidationService` + verificación (REQ-025/027). Base: PR 2.

## Próximo Batch

- Commit de este slice en `feature/historia-clinica-v2-pr2` y PR contra el branch de PR 1 (PR 2 del stack).
- Batch 3 (Unit 3): crear `feature/historia-clinica-v2-pr3` apuntando al branch de PR 2 e implementar tareas 4.1–4.5 + verificación (5.1–5.3).
