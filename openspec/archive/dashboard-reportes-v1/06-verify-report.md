# 06-verify-report.md — Verificación: Dashboard y Reportes v1

**Change:** dashboard-reportes-v1
**Fase:** Verify
**Fecha:** 2026-11-16
**Modo:** Standard (sin Strict TDD declarado; se ejecutaron tests reales)
**Basado en:** [02-specs.md](./02-specs.md) + [03-design.md](./03-design.md) + [04-tasks.md](./04-tasks.md)

---

## Verification Report

**Change**: dashboard-reportes-v1
**Version**: spec 2026-11-16 (REQ-100..REQ-109 + REQ-091/092/093)
**Mode**: Standard

### Completeness
| Metric | Value |
|--------|-------|
| Tasks total | 27 |
| Tasks complete | 27 |
| Tasks incomplete | 0 |

> Las 27 tareas (Slice 1–5) están marcadas `[x]` en `04-tasks.md` y todos los archivos de producción y test declarados en `03-design.md` existen.

### Build & Tests Execution
**Build / Type-check**: ✅ Passed — `flutter analyze`: 0 errores, 8 infos + 5 warnings, todos preexistentes y fuera de `lib/features/reportes/**` ni de los archivos modificados por el change.

```text
flutter analyze
Analyzing veteproyecto...
13 issues found. (ran in 20.7s)
# 0 errors. Warnings/infos en isar_database.dart, usuario_exceptions.dart,
# pubspec.yaml, test/core/**, test/helpers/** — ninguno del feature reportes.
```

**Tests**: ✅ 1015 passed / ❌ 0 failed / ⚠️ 0 skipped (suite completa)

```text
flutter test
04:02 +1015: All tests passed!

flutter test test/features/reportes/ --coverage --reporter compact
00:18 +37: All tests passed!   # coverage/lcov.info generado
```

**Coverage (feature reportes)**: 90.8% de líneas (464/511), sin threshold configurado → ✅ Above

| Archivo | LF | LH | % |
|---------|----|----|---|
| `domain/usecases/obtener_resumen_dashboard_usecase.dart` | 34 | 34 | 100% |
| `domain/usecases/obtener_serie_mensual_usecase.dart` | 28 | 28 | 100% |
| `presentation/pages/reportes_page.dart` | 92 | 89 | 96.7% |
| `presentation/widgets/{chart_card,consultas_line_chart,kpi_grid,pacientes_bar_chart,tipos_evento_bar_chart,turnos_estado_pie_chart,mes_label}.dart` | 227 | 227 | 100% |
| `domain/models/resumen_dashboard.dart` | 20 | 15 | 75.0% |
| `domain/models/periodo_reporte.dart` | 43 | 33 | 76.7% |
| `presentation/widgets/periodo_selector.dart` | 51 | 30 | 58.8% |
| `presentation/providers/reportes_provider.dart` | 16 | 8 | 50.0% |

### Spec Compliance Matrix
| Requirement | Scenario | Test | Result |
|-------------|----------|------|--------|
| REQ-100 | Navegación permitida | `app_router_test.dart > navega a Reportes desde bottom nav` + `usuarios_router_test.dart > admin navega a Reportes desde bottom nav` | ✅ COMPLIANT |
| REQ-100 | Deep link denegado | `usuarios_router_test.dart > recepcionista recibe sin-permisos en /reportes` | ✅ COMPLIANT |
| REQ-101 | Mes actual | `periodo_reporte_test.dart > PeriodoReporte.mesActual > abarca el mes calendario actual con fin exclusivo` | ✅ COMPLIANT |
| REQ-101 | Últimos 6 meses | `periodo_reporte_test.dart > PeriodoReporte.ultimosMeses > últimos 6 meses arranca en junio 2026` | ✅ COMPLIANT |
| REQ-101 | Rango personalizado | `periodo_reporte_test.dart > PeriodoReporte.personalizado > normaliza a días completos con fin exclusivo` | ✅ COMPLIANT |
| REQ-101 | Rango inválido | `periodo_reporte_test.dart > ... > rechaza un rango con fin anterior al inicio` (unit) | ⚠️ PARTIAL — excepción probada; SnackBar de `/reportes` sin test de widget (`periodo_selector.dart:107-117`) |
| REQ-102 | Turno que empieza antes del período | `obtener_resumen_dashboard_usecase_test.dart > asigna por fechaHoraInicio y cuenta los cinco estados` (t1 23:30 31/08 excluido) | ✅ COMPLIANT |
| REQ-102 | Consulta en el borde superior | `obtener_resumen_dashboard_usecase_test.dart > cuenta solo consultas activas dentro del período` + `obtener_serie_mensual_usecase_test.dart > excluye consultas inactivas y consultas en el borde fin` | ✅ COMPLIANT |
| REQ-103 | KPIs con datos | `reportes_page_test.dart > muestra los 7 KPIs con sus valores (REQ-103)` | ✅ COMPLIANT |
| REQ-103 | KPIs en cero | `reportes_page_test.dart > estado vacío ...` (asserta `kpi_consultas`=0) + `obtener_resumen_dashboard_usecase_test.dart > sinActividad es true` | ⚠️ PARTIAL — solo el KPI de consultas se asserta en `0` a nivel widget |
| REQ-104 | Serie mensual completa | `obtener_serie_mensual_usecase_test.dart > genera un punto por mes con ceros en los meses sin consultas` | ✅ COMPLIANT |
| REQ-104 | Un solo mes | `obtener_serie_mensual_usecase_test.dart > un período de un solo mes genera un único punto` | ✅ COMPLIANT |
| REQ-105 | Distribución por estado | `obtener_resumen_dashboard_usecase_test.dart > asigna por fechaHoraInicio y cuenta los cinco estados` + `reportes_page_test.dart > muestra los 4 gráficos con datos` | ✅ COMPLIANT |
| REQ-105 | Sin turnos | `reportes_page_test.dart > sin actividad muestra placeholders en los 4 gráficos` | ✅ COMPLIANT |
| REQ-106 | Altas en dos meses | `obtener_serie_mensual_usecase_test.dart > cuenta pacientes nuevos por mes de fechaAlta` + `reportes_page_test.dart > muestra los 4 gráficos con datos` | ✅ COMPLIANT |
| REQ-107 | Tipos de evento | `obtener_resumen_dashboard_usecase_test.dart > cuenta solo consultas activas dentro del período` (asserta `consultasPorTipo`) + `reportes_page_test.dart > muestra los 4 gráficos con datos` | ✅ COMPLIANT |
| REQ-108 | Período sin actividad | `reportes_page_test.dart > estado vacío muestra el mensaje y deja usar el selector` | ✅ COMPLIANT |
| REQ-108 | Error de lectura | `reportes_page_test.dart > error muestra "Reintentar" y reintenta el cálculo` + `reportes_provider_test.dart > propaga el error de lectura como AsyncError` | ✅ COMPLIANT |
| REQ-109 | Refresco manual | `reportes_provider_test.dart > cambiar el período recalcula con el nuevo rango` + `reportes_page_test.dart > recalcula los gráficos al cambiar de período` | ⚠️ PARTIAL — recálculo probado; el gesto `RefreshIndicator.onRefresh` no se ejercita en widget test |
| REQ-109 | Sin efectos secundarios | (static only) — el use case solo lee repositorios; no hay `put/delete` en el feature | ⚠️ PARTIAL — invariante negativo sin test explícito |
| REQ-091 | Matriz actualizada | `matriz_permisos_test.dart > administrador/veterinario/recepcionista: matriz exhaustiva 28x1` (`reportesVer = [true,true,false]`) | ✅ COMPLIANT |
| REQ-092 | Navegación del Veterinario | `usuarios_router_test.dart > veterinario ve destino Reportes en nav` | ✅ COMPLIANT |
| REQ-092 | Navegación del Recepcionista | `usuarios_router_test.dart > recepcionista no ve destino Reportes en nav` | ✅ COMPLIANT |
| REQ-093 | Deep link permitido | `usuarios_router_test.dart > rol con permiso → null` (`/reportes`, vet) | ✅ COMPLIANT |
| REQ-093 | Deep link denegado | `usuarios_router_test.dart > recepcionista recibe sin-permisos en /reportes` | ✅ COMPLIANT |

**Compliance summary**: 21/25 escenarios COMPLIANT (84%); 4/25 PARTIAL; 0 UNTESTED; 0 FAILING.

### Correctness (Static Evidence)
| Requirement | Status | Notes |
|------------|--------|-------|
| REQ-100 Acceso `/reportes` + nav | ✅ Implemented | `GoRoute('/reportes')` + `_NavItem('Reportes')` + `_visible` por `Permiso.reportesVer` (`app_router.dart:123,272,296`). |
| REQ-101 Filtro de período | ✅ Implemented | `PeriodoReporte` con presets, `contiene` semiabierto y `personalizado` que valida y normaliza a días completos. |
| REQ-102 Definiciones de métricas | ✅ Implemented | `ObtenerResumenDashboardUseCase` filtra `[inicio, fin)`, asigna turnos por `fechaHoraInicio`, activos vía `fechaBaja` y vacunas vía `tipoEvento == vacunacion`. |
| REQ-103 KPIs | ✅ Implemented | `KpiGrid` con las 7 tarjetas; valores por defecto `0`. |
| REQ-104 Serie mensual de consultas | ✅ Implemented | `ObtenerSerieMensualUseCase` genera buckets con ceros y orden ascendente. |
| REQ-105 Turnos por estado | ✅ Implemented | `turnosPorEstado` inicializa los 5 estados en `0`; `PieChart` donut con leyenda. |
| REQ-106 Pacientes nuevos por mes | ✅ Implemented | Bucket por `fechaAlta` dentro del período; `BarChart`. |
| REQ-107 Consultas por tipo de evento | ✅ Implemented | `consultasPorTipo` inicializa los 4 tipos en `0`; `BarChart`. |
| REQ-108 Carga / vacío / error | ✅ Implemented | `AsyncValue.when` con `reportes_loading`, `reportes_vacio` y `_EstadoError` + botón "Reintentar"; selector fuera del `when`. |
| REQ-109 Solo lectura y recálculo | ✅ Implemented | `FutureProvider.autoDispose` + `RefreshIndicator` invalidan el provider; sin escrituras a Hive. |
| REQ-091/092/093 Permisos | ✅ Implemented | `Permiso.reportesVer` en enum y matriz (Vet), mapeado en `route_permissions.dart:47-48`. |

### Coherence (Design)
| Decision | Followed? | Notes |
|----------|-----------|-------|
| Agregación en casos de uso puros | ✅ Yes | `ObtenerResumenDashboardUseCase` + `ObtenerSerieMensualUseCase` sin dependencias de Flutter. |
| `ObtenerSerieMensualUseCase` puro parametrizado por listas | ✅ Yes | Recibe `consultas` y `mascotas` ya leídas; un solo fetch por render. |
| Período como value object `PeriodoReporte` | ✅ Yes | Presets, validación y `contiene` encapsulados. |
| Bucketing mensual con meses en cero | ✅ Yes | Verificado por test de serie. |
| `getByRangoFecha` en `IConsultasRepository` | ✅ Yes | Interfaz, `ConsultasDao` (semiabierto + `activa`) e implementación mapean el contrato. |
| Activos al cierre vía `fechaBaja` | ✅ Yes | Coincide con el pseudocódigo del diseño. |
| `fl_chart` | ✅ Yes | `fl_chart: ^1.3.1` en `pubspec.yaml:82`; `LineChart`/`PieChart`/`BarChart`. |
| Providers en `presentation/providers` | ✅ Yes | `reportes_provider.dart` con `periodoReporteProvider` y `dashboardReportesProvider`. |
| `FutureProvider.autoDispose` | ✅ Yes | Usado tal cual. |
| `NavigationBar` `onlyShowSelected` con >5 destinos | ✅ Yes | `app_router.dart:341-343`. |
| Animaciones `Duration.zero` | ✅ Yes | Presente en `LineChart`, `PieChart` y ambos `BarChart`. |
| `ChartCard` con `AspectRatio(16/9)` y placeholder | ✅ Yes | Implementado con estado "Sin datos en el período". |
| `KpiGrid` responsive 2/3/4 columnas | ✅ Yes | `GridView.count` + `crossAxisCount` por `ResponsiveExtension`. |
| `mes_label` determinista | ✅ Yes | Const de 3 letras por mes; sin `initializeDateFormatting`. |
| `Semantics` por gráfico | ✅ Yes | Cada `ChartCard` envuelto con resumen textual. |

### Issues Found

**CRITICAL**:
- None.

**WARNING**:
1. **REQ-101 Escenario "Rango inválido" parcial en UI**: la validación de dominio está probada (`ArgumentError`), pero el `SnackBar` de `periodo_selector.dart:110-117` no tiene test de widget. Además `showDateRangePicker` ya impide `end < start`, por lo que la rama es defensiva y quedó sin cobertura (`periodo_selector.dart` 58.8%).
2. **REQ-103 Escenario "KPIs en cero" parcial**: solo se asserta `kpi_consultas = 0` en el widget test; los otros 6 KPIs no se verifican explícitamente en `0`, aunque el default `_resumen()` los deja en cero.
3. **REQ-109 "Refresco manual" parcial**: el recálculo se prueba cambiando preset, no ejercitando `RefreshIndicator.onRefresh` (pull-to-refresh). La lógica existe en `reportes_page.dart`, pero no hay test de gesto.
4. **REQ-109 "Sin efectos secundarios" sin test explícito**: es un invariante negativo; se sostiene por inspección estática (el feature solo lee repositorios) pero no hay aserción sobre cajas Hive.
5. **`flutter analyze` con 13 issues preexistentes** (0 errores). Ninguno corresponde a `lib/features/reportes/**` ni a los archivos modificados, pero quedan abiertos en el repo (`unnecessary_dev_dependency` en `pubspec.yaml`, imports sin usar en `test/helpers/sesion_test_helpers.dart`, etc.).

**SUGGESTION**:
1. Agregar un widget test de `PeriodoSelector` que abra el `DateRangePicker` y confirme que un rango personalizado setea `periodoReporteProvider` (sube `periodo_selector.dart` de 58.8% a ~90%).
2. Extender el test de estado vacío para assertar los 7 KPIs en `0`, no solo `kpi_consultas`.
3. Cubrir `RefreshIndicator.onRefresh` con `tester.fling` o invocando el callback para cerrar REQ-109 "Refresco manual" al 100%.
4. Agregar un test que verifique que `dashboardReportesProvider` no invoca métodos de escritura de Hive (puede hacerse con mocks que fallen si se escriben).
5. Limpiar los 13 issues de `flutter analyze` ajenos al change como deuda técnica separada.

### Verdict
**PASS WITH WARNINGS**
21/25 escenarios fully compliant y 1015/1015 tests verdes en ejecución real; los 4 PARTIAL son de cobertura de UI/bordes (SnackBar de rango inválido, KPIs en cero, pull-to-refresh y el invariante negativo), no fallas funcionales ni de spec.

---

## Evidencia de comandos

```text
flutter analyze                                             → 0 errors, 5 warnings, 8 infos (preexistentes)
flutter test                                                → 1015/1015 passed
flutter test test/features/reportes/ --coverage             → 37/37 passed + coverage/lcov.info
flutter test test/features/reportes/ test/features/consultas/infrastructure/ \
  test/features/usuarios/domain/roles/matriz_permisos_test.dart \
  test/core/router/app_router_test.dart \
  test/features/usuarios/router/usuarios_router_test.dart   → 83/83 passed
```

**Next recommended**: `sdd-archive` (sincronizar delta specs y cerrar el change).

**Status**: success
**Summary**: Verificación de `dashboard-reportes-v1` con tests reales: 1015/1015 verdes, 21/25 escenarios compliant, 4 PARTIAL de cobertura UI, cobertura del feature 90.8%. Veredicto PASS WITH WARNINGS.
**Artifacts**: `openspec/changes/dashboard-reportes-v1/06-verify-report.md`
**Next**: sdd-archive
**Risks**: Gaps de cobertura de UI (rango inválido, KPIs en cero, pull-to-refresh); 13 issues de analyze preexistentes ajenos al change
**Skill Resolution**: fallback-path — `sdd-verify` + `_shared/sdd-phase-common.md` + `references/report-format.md` (sin skill registry; Strict TDD inactivo)
