# Apply Progress: Historia Clínica Digital y Vacunación v1

**Change**: `historia-clinica-v1`
**Mode**: Standard (sin Strict TDD: no hay `strict_tdd` configurado)
**Slices aplicadas**: PR 1 — Slice 1 (`nombreVacuna` en dominio y persistencia); PR 2 — Slice 2 (reglas de estado y carnet); PR 3 — Slice 3 (captura y validación de vacunación); PR 4 — Slice 4 (pestaña Vacunación); PR 5 — Slice 5 (timeline y alertas sanitarias)
**Fecha**: 2026-11-12

## Completed Tasks

- [x] 1.1 `nombreVacuna` agregado a `Consulta` (campo, constructor, `create()` y `copyWith()`).
- [x] 1.2 `@HiveField(21) nombreVacuna` + mapeos en `toMap`, `fromMap`, `fromEntity`, `toEntity`.
- [x] 1.3 `nombreVacuna` preservado en la reconstrucción de `ConsultasDao.softDelete`.
- [x] 1.4 `consulta_collection.g.dart` regenerado con `build_runner` (writeByte 22 / fields[21]).
- [x] 1.5 Tests de round-trip, legacy sin campo, `create()`/`copyWith()` y soft-lock en `nombreVacuna`.
- [x] 2.1 `EstadoDosis` (`alDia/proxima/vencida/sinFecha`) con `label` y `color`.
- [x] 2.2 `DosisVacuna` y `CarnetVacunacion` (con `isEmpty`/`isNotEmpty`).
- [x] 2.3 `CalcularEstadoDosisUseCase` con regla de ventana y bordes por día.
- [x] 2.4 `ConstruirCarnetVacunacionUseCase` agrupando por `nombreVacuna ?? motivo`, sin distinguir casing ni espacios extremos.
- [x] 2.5 Tests unitarios de ambos use cases y de `EstadoDosis`.
- [x] 3.1 `nombreVacuna` + `clearNombreVacuna` en `ConsultaFormState`/`ConsultaFormNotifier`; se limpia al cambiar de tipo.
- [x] 3.2 Controller y campo condicional `nombreVacuna` para `tipoEvento == vacunacion`.
- [x] 3.3 Validación de próxima dosis > fecha de consulta (con `errorText` y revalidación al cambiar fecha), nombre y lote ≤ 100, y limpieza de campos al cambiar de tipo.
- [x] 3.4 Tests de visibilidad, persistencia, edición, limpieza y validaciones de vacunación.
- [x] 4.1 `VacunacionNotifier` + provider `vacunacionProvider(mascotaId)` (carnet derivado, ventana configurable).
- [x] 4.2 `VacunacionTab` con grupos aplicadas/próximas/vencidas/sin fecha y estado vacío con CTA.
- [x] 4.3 Tercera pestaña "Vacunación" en `MascotaDetailPage` (`DefaultTabController` a 3).
- [x] 4.4 Tests del notifier, del tab (grupos, vacío, CTA) y del detalle con 3 pestañas.
- [x] 5.1 `TimelineEntryCard` muestra `nombreVacuna ?? motivo` (trim, fallback a `motivo`) y badge de estado de dosis solo para eventos `vacunacion`.
- [x] 5.2 `CalcularAlertasUseCase` agrupa vacunación por mascota + vacuna normalizada, usa `nombreVacuna` en el motivo y aplica `CalcularEstadoDosisUseCase` como regla compartida.
- [x] 5.3 Deduplicación conservada vía `clavesEnviadas`, con clave de vacunación extendida por vacuna.
- [x] 5.4 Tests de timeline (nombre, fallback, estados, no-vacunación) y de alertas (nombre, agrupación, casing, dedupe por vacuna).

## Files Changed

| File | Action | What Was Done |
|------|--------|---------------|
| `lib/features/consultas/domain/entities/consulta.dart` | Modified | Campo nullable `nombreVacuna` + constructor, `create()` y `copyWith()`. |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modified | `@HiveField(21) nombreVacuna` + mapeos Map y entity. |
| `lib/features/consultas/data/models/consulta_collection.g.dart` | Modified | Adapter regenerado con build_runner. |
| `lib/features/consultas/infrastructure/persistence/consultas_dao.dart` | Modified | Preserva `nombreVacuna` en `softDelete`. |
| `lib/features/consultas/domain/extensions/consulta_status_x.dart` | Modified | `nombreVacuna` bloqueado en `finalizada` (REQ-021). |
| `test/features/consultas/domain/entities/consulta_test.dart` | Modified | Tests de `nombreVacuna` en `create()` y `copyWith()`. |
| `test/features/consultas/data/models/consulta_collection_test.dart` | Modified | Round-trip, legacy sin campo y soft-lock. |
| `lib/features/consultas/domain/entities/estado_dosis.dart` | Created | Enum `alDia/proxima/vencida/sinFecha` + `label`/`color`. |
| `lib/features/consultas/domain/models/dosis_vacuna.dart` | Created | `DosisVacuna` y `CarnetVacunacion` (`isEmpty`/`isNotEmpty`). |
| `lib/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart` | Created | Regla pura de estado con normalización por día. |
| `lib/features/consultas/domain/usecases/construir_carnet_vacunacion_usecase.dart` | Created | Agrupa por vacuna y clasifica por estado. |
| `test/features/consultas/domain/entities/estado_dosis_test.dart` | Created | Labels y colores. |
| `test/features/consultas/domain/usecases/calcular_estado_dosis_usecase_test.dart` | Created | 4 estados y bordes hoy/ventana. |
| `test/features/consultas/domain/usecases/construir_carnet_vacunacion_usecase_test.dart` | Created | Agrupación, casing, fallback, filtros y orden. |
| `lib/features/consultas/application/state/consulta_form_notifier.dart` | Modified | `nombreVacuna` + `clearNombreVacuna`; limpieza al cambiar de tipo. |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modified | Campo condicional `nombreVacuna` + validación de próxima dosis y longitudes. |
| `test/features/consultas/application/state/consulta_form_notifier_test.dart` | Modified | Tests de `nombreVacuna` y limpieza condicional. |
| `test/features/consultas/presentation/pages/consulta_form_page_test.dart` | Modified | Tests de campo condicional, persistencia, edición y validaciones (REQ-044). |
| `lib/features/consultas/application/state/vacunacion_notifier.dart` | Created | Estado del carnet derivado de consultas + ventana de anticipación. |
| `lib/features/consultas/application/providers/consultas_provider.dart` | Modified | Provider `vacunacionProvider(mascotaId)` sobre el notifier. |
| `lib/features/consultas/presentation/widgets/vacunacion_tab.dart` | Created | Carnet con grupos por estado, badges y estado vacío con CTA. |
| `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` | Modified | Tercera pestaña "Vacunación" (`DefaultTabController` a 3). |
| `test/features/consultas/application/state/vacunacion_notifier_test.dart` | Created | Inicialización, agrupación, filtrado, ventana y `now` inyectado. |
| `test/features/consultas/presentation/widgets/vacunacion_tab_test.dart` | Created | Estado vacío, CTA, grupos mixtos, fechas, lote y badges. |
| `test/features/mascotas/presentation/pages/mascota_detail_page_test.dart` | Modified | 3 pestañas y carnet vacío; override de `configuracionProvider`. |
| `lib/features/consultas/presentation/widgets/estado_dosis_badge.dart` | Created | Badge reutilizable de estado de dosis (extraído del tab). |
| `lib/features/consultas/presentation/widgets/timeline_entry_card.dart` | Modified | `nombreVacuna ?? motivo` + badge de estado de dosis para vacunación; `now`/`diasAnticipacion` inyectables. |
| `lib/features/consultas/presentation/widgets/vacunacion_tab.dart` | Modified | Reutiliza `EstadoDosisBadge` compartido. |
| `lib/features/recordatorios/domain/usecases/calcular_alertas_usecase.dart` | Modified | Agrupación por mascota + vacuna, nombre en el motivo, regla compartida y dedupe con retrocompatibilidad. |
| `test/features/consultas/presentation/widgets/timeline_entry_card_test.dart` | Modified | Nombre de vacuna, fallback, estado de dosis y ausencia de badge fuera de vacunación. |
| `test/features/recordatorios/domain/usecases/calcular_alertas_usecase_test.dart` | Modified | REQ-043: nombre, agrupación, casing, dedupe por vacuna y clave legacy. |
| `openspec/changes/historia-clinica-v1/04-tasks.md` | Modified | Slices 1, 2, 3, 4 y 5 marcados completos. |

## Deviations from Design

- Se agregó `nombreVacuna` a `blockedFieldsWhenFinalizada` (`consulta_status_x.dart`). El design no lo listaba explícitamente, pero REQ-021 exige bloquear los campos clínicos condicionales en `finalizada` y ningún slice posterior lo cubría.
- Slice 2: `DosisVacuna.nombre` conserva el casing visible de la última aplicación (trim), mientras la agrupación usa un clave en minúsculas. El design anotaba "normalizado"; se interpretó como normalización solo para identidad (REQ-042), no para el texto mostrado.
- Slice 2: la comparación de fechas se hace por día para que "hoy" cuente como `proxima` y no como `vencida` por la hora.
- Slice 3: la validación de "próxima dosis" se aplica sobre `fechaVencimientoVacuna` (el campo persistido existente), rechazando fechas `<= fechaConsulta`; el date picker arranca en `fechaConsulta + 1 día`.
- Slice 3: `updateNombreVacuna(null)` limpia explícitamente el campo con `clearNombreVacuna`, siguiendo el patrón de `updateFechaVencimientoDesparasitacion`.
- Slice 4: el provider del carnet arranca con la ventana default (30 días) y `VacunacionTab` sincroniza `ConfiguracionRecordatorios.anticipacionSanitariasDias` vía `ref.listen` para evitar que `consultas_provider` dependa de `recordatorios_provider` (import circular).
- Slice 4: el CTA del estado vacío reutiliza la ruta existente `/consultas/nueva` con `extra: mascotaId`; no se agregó preselección del tipo `vacunacion` porque la ruta actual solo recibe el id.
- Slice 5: el timeline usa la ventana default de 30 días (`diasAnticipacionDefault`) en lugar de leer `ConfiguracionRecordatorios`, para no acoplar la historia clínica a `recordatorios_provider` (los tests del timeline no inicializan la caja Hive). La fecha y la ventana quedan inyectables para tests y una integración futura.
- Slice 5: se extrajo `EstadoDosisBadge` a un widget compartido en vez de duplicar el badge entre carnet y timeline.
- Slice 5: la clave de deduplicación de vacunación ahora incluye el nombre normalizado de la vacuna; se conserva además la clave legacy `${tipo}:${mascotaId}:${fecha}` para no reenviar alertas ya gestionadas antes de REQ-043.

## Issues Found

- Durante la verificación los `.g.dart` de `turnos/data/models` estaban borrados en el working tree, impidiendo compilar cualquier test. Se restauraron desde HEAD (los modelos no tenían cambios).

## Remaining Tasks

- Cierre: `flutter analyze` y `flutter test` completos.

## Verification

- `flutter test test/features/consultas/data/models test/features/consultas/domain/entities` → 31 tests OK.
- `flutter test test/features/consultas/infrastructure/persistence/consultas_dao_test.dart` → 6 tests OK.
- `flutter analyze lib/features/consultas test/features/consultas` → No issues found.
- `flutter test test/features/consultas/domain/usecases test/features/consultas/domain/entities/estado_dosis_test.dart` → 16 tests OK.
- `flutter analyze lib/features/consultas/domain test/features/consultas/domain` → No issues found.
- `flutter test test/features/consultas/presentation/pages/consulta_form_page_test.dart test/features/consultas/application/state/consulta_form_notifier_test.dart` → 41 tests OK.
- `flutter analyze` sobre los 4 archivos del Slice 3 → No issues found.
- `flutter test test/features/consultas/application test/features/mascotas/presentation/pages/mascota_detail_page_test.dart` → 34 tests OK.
- `flutter test test/features/consultas/presentation/widgets/vacunacion_tab_test.dart` → 3 tests OK.
- `flutter analyze` sobre los 7 archivos del Slice 4 → No issues found.
- `flutter test test/features/consultas/presentation/widgets test/features/recordatorios/domain/usecases` → 59 tests OK.
- `flutter analyze lib/features/consultas/presentation/widgets lib/features/recordatorios/domain/usecases` + tests del Slice 5 → No issues found.

## Workload / PR Boundary

- Mode: chained PR slice (stacked-to-main).
- Current work unit: Unit 5 — timeline y alertas sanitarias.
- Boundary: comienza sobre PR 2 y termina con card del timeline, badge compartido y cálculo de alertas por mascota + vacuna; no incluye cambios de persistencia ni formulario.
- Estimated review budget impact: bajo (~110 líneas de producción + 2 archivos de test).
