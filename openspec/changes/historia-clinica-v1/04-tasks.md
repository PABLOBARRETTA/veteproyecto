# Tasks: Historia Clínica Digital y Vacunación v1

**Change**: historia-clinica-v1
**Basado en**: `01-proposal.md`, `02-specs.md`, `03-design.md`
**Estrategia**: rebanadas verticales / PRs encadenados

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 900–1100 |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR 1 → PR 2 → PR 3 → PR 4 → PR 5 |
| Delivery strategy | ask-on-risk |
| Chain strategy | stacked-to-main |

```text
Decision needed before apply: No
Chained PRs recommended: Yes
Chain strategy: stacked-to-main
400-line budget risk: High
```

### Suggested Work Units

| Unit | Goal | Likely PR | Base / depends on |
|------|------|-----------|-------------------|
| 1 | `nombreVacuna` en dominio y Hive | PR 1 | master |
| 2 | Reglas puras de estado y carnet | PR 2 | PR 1 mergeado |
| 3 | Captura y validación en formulario | PR 3 | PR 1 mergeado |
| 4 | Pestaña Vacunación en detalle | PR 4 | PR 2 mergeado |
| 5 | Timeline y alertas sanitarias | PR 5 | PR 2 mergeado |

## Slice 1 — PR 1: `nombreVacuna` en dominio y persistencia

- [x] 1.1 Agregar `nombreVacuna` a `Consulta`, `create()` y `copyWith()` (`domain/entities/consulta.dart`).
- [x] 1.2 Agregar `@HiveField(21) nombreVacuna` y mapeos en `ConsultaCollection` (`toMap`, `fromMap`, `fromEntity`, `toEntity`).
- [x] 1.3 Preservar `nombreVacuna` en `ConsultasDao.softDelete` (`infrastructure/persistence/consultas_dao.dart`).
- [x] 1.4 Regenerar `consulta_collection.g.dart` con `build_runner`.
- [x] 1.5 Tests: round-trip y legacy sin campo en `consulta_collection_test.dart`; entidad en `consulta_test.dart`.

**Verify**: `flutter test test/features/consultas/data/models test/features/consultas/domain/entities`

## Slice 2 — PR 2: Reglas de estado y carnet (dominio puro)

- [x] 2.1 Crear `EstadoDosis` (label/color) en `domain/entities/estado_dosis.dart`.
- [x] 2.2 Crear `DosisVacuna` y `CarnetVacunacion` en `domain/models/dosis_vacuna.dart`.
- [x] 2.3 Crear `CalcularEstadoDosisUseCase` (sinFecha/vencida/proxima/alDia, bordes hoy y ventana).
- [x] 2.4 Crear `ConstruirCarnetVacunacionUseCase` (agrupa por `nombreVacuna ?? motivo` normalizado, última aplicación).
- [x] 2.5 Tests unitarios en `test/features/consultas/domain/usecases/`.

**Verify**: `flutter test test/features/consultas/domain/usecases`

## Slice 3 — PR 3: Captura y validación de vacunación

- [x] 3.1 Agregar `nombreVacuna` y flags de limpieza a `ConsultaFormState`/`ConsultaFormNotifier`.
- [x] 3.2 Agregar controller y campo condicional `nombreVacuna` en `consulta_form_page.dart` (`_tipoEvento == vacunacion`).
- [x] 3.3 Validar: próxima dosis > fecha aplicación; nombre y lote ≤ 100; limpiar campos al cambiar de tipo.
- [x] 3.4 Tests de campos condicionales y validaciones en `consulta_form_page_test.dart` y `consulta_form_notifier_test.dart`.

**Verify**: `flutter test test/features/consultas/presentation/pages/consulta_form_page_test.dart test/features/consultas/application/state/consulta_form_notifier_test.dart`

## Slice 4 — PR 4: Pestaña Vacunación (carnet UI)

- [x] 4.1 Crear `VacunacionNotifier` y provider `vacunacionProvider(mascotaId)` en `consultas_provider.dart`.
- [x] 4.2 Crear `VacunacionTab` (aplicadas, próximas, vencidas, sinFecha, estado vacío con CTA).
- [x] 4.3 Sumar tercera pestaña "Vacunación" en `mascota_detail_page.dart` (`DefaultTabController` a 3).
- [x] 4.4 Tests: notifier, `vacunacion_tab_test.dart`, `mascota_detail_page_test.dart` (3 tabs).

**Verify**: `flutter test test/features/consultas/application test/features/mascotas/presentation/pages/mascota_detail_page_test.dart`

## Slice 5 — PR 5: Timeline y alertas sanitarias

- [x] 5.1 Mostrar `nombreVacuna ?? motivo` y chip de estado de dosis en `timeline_entry_card.dart`.
- [x] 5.2 Alimentar `CalcularAlertasUseCase` con `nombreVacuna` y agrupar por mascota + vacuna (REQ-043).
- [x] 5.3 Mantener deduplicación por `clavesEnviadas`.
- [x] 5.4 Tests: `timeline_entry_card_test.dart` y extensión de `calcular_alertas_usecase_test.dart`.

**Verify**: `flutter test test/features/consultas/presentation/widgets test/features/recordatorios/domain/usecases`

## Cierre

- [ ] 6.1 `flutter analyze` sin warnings nuevos.
- [ ] 6.2 `flutter test` en verde antes del último PR.
