# Tasks: Dashboard y Reportes v1

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 1.300–1.700 |
| Suggested split | 5 slices (ver abajo) |

```text
Decision needed before apply: Yes
Chained PRs recommended: Yes
Chain strategy: pending
400-line budget risk: High
```

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | `getByRangoFecha` + `PeriodoReporte` | PR 1 | tests incluidos |
| 2 | Agregación pura (KPIs y serie) | PR 2 | depende de PR 1 |
| 3 | Permiso, ruta y navegación | PR 3 | independiente de PR 2 |
| 4 | Providers y shell UI | PR 4 | depende de PR 2 y 3 |
| 5 | 4 gráficos `fl_chart` | PR 5 | Cierra el dashboard |

## Slice 1 — Datos y período

- [x] 1.1 Crear `periodo_reporte.dart` (`PresetPeriodo`, presets, `contiene`, validación).
- [x] 1.2 `getByRangoFecha(inicio, fin)` en `i_consultas_repository.dart`.
- [x] 1.3 Implementar en `consultas_dao.dart`: activas, rango `[inicio, fin)`, orden ascendente.
- [x] 1.4 Implementar y mapear en `consultas_repository_impl.dart`.
- [x] 1.5 Tests: `periodo_reporte_test.dart`, `consultas_dao_test.dart`, `consultas_repository_impl_test.dart`.

**Verificación**: `flutter test test/features/reportes/domain/models/ test/features/consultas/infrastructure/` verde.

## Slice 2 — Agregación

- [x] 2.1 Crear `resumen_dashboard.dart` con `ResumenDashboard`, `PuntoSerieMensual` y `sinActividad`.
- [x] 2.2 Crear `obtener_serie_mensual_usecase.dart` (buckets en cero, orden ascendente).
- [x] 2.3 Crear `obtener_resumen_dashboard_usecase.dart`: KPIs, filtro `[inicio, fin)`, turnos por `fechaHoraInicio`, distribuciones.
- [x] 2.4 Tests de ambos use cases (bordes `inicio`/`fin`, turno previo al período).

**Verificación**: `flutter test test/features/reportes/domain/usecases/` verde.

## Slice 3 — Acceso y navegación

- [x] 3.1 Agregar `Permiso.reportesVer` en `permiso.dart`.
- [x] 3.2 Agregar `reportesVer` a Veterinario en `matriz_permisos.dart`.
- [x] 3.3 Mapear `/reportes` → `reportesVer` en `route_permissions.dart`.
- [x] 3.4 En `app_router.dart`: `GoRoute`, `_NavItem('Reportes')`, `_visible` y `labelBehavior` condicional (>5 destinos).
- [x] 3.5 Tests de matriz y router (permitido/denegado y nav).

**Verificación**: Admin/Vet ven "Reportes"; Recepcionista no.

## Slice 4 — Providers y shell UI

- [x] 4.1 Crear `reportes_provider.dart` (`periodoReporteProvider`, use case providers, `dashboardReportesProvider` autoDispose).
- [x] 4.2 Crear `mes_label.dart` (`ene`…`dic` deterministas).
- [x] 4.3 Crear `kpi_grid.dart` responsive con las 7 tarjetas.
- [x] 4.4 Crear `chart_card.dart` (título, leyenda, `AspectRatio(16/9)`, placeholder sin datos).
- [x] 4.5 Crear `periodo_selector.dart` (chips + `showDateRangePicker`).
- [x] 4.6 Crear `reportes_page.dart`: selector usable, `RefreshIndicator`, loading/vacío/error con "Reintentar".
- [x] 4.7 Tests de provider y page (KPIs, vacío, error, selector).

**Verificación**: `flutter test test/features/reportes/presentation/` verde (sin gráficos aún).

## Slice 5 — Gráficos e integración final

- [x] 5.1 `flutter pub add fl_chart`.
- [x] 5.2 Crear `consultas_line_chart.dart` (`LineChart`, `duration: Duration.zero`).
- [x] 5.3 Crear `turnos_estado_pie_chart.dart` (donut de 5 estados).
- [x] 5.4 Crear `pacientes_bar_chart.dart` y `tipos_evento_bar_chart.dart`.
- [x] 5.5 Montar los 4 `ChartCard` en `reportes_page.dart` con `Semantics` y leyendas textuales.
- [x] 5.6 Extender `reportes_page_test.dart`: gráficos presentes, sin datos y recálculo por período.
- [x] 5.7 `flutter analyze` sin warnings nuevos y `flutter test` completo verde.

**Verificación**: 4 gráficos con y sin datos; suite completa verde.
