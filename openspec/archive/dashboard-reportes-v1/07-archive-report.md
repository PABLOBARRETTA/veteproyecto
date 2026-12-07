# Archive Report: Dashboard y Reportes v1

**Proyecto**: veteproyecto
**Change**: dashboard-reportes-v1
**Fecha de Cierre**: 2026-11-17
**Artifact Store**: hybrid (OpenSpec file-based + Engram)
**Estado Final**: ✅ ARCHIVED — COMPLETADO Y VERIFICADO

---

## Resumen Ejecutivo

El cambio **dashboard-reportes-v1** completó su ciclo SDD (propose → spec → design → tasks → apply en 5 slices → verify → archive). Se entregó un dashboard gerencial de solo lectura con 7 KPIs y 4 gráficos `fl_chart`, filtro de período (presets + rango personalizado), estados de carga/vacío/error y control de acceso por `reportesVer`.

**Veredicto Final**: PASS WITH WARNINGS — 0 CRITICAL, 1015/1015 tests verdes, 21/25 escenarios compliant (4 PARTIAL no bloqueantes), cobertura del feature 90.8%.

---

## 1. Alcance Implementado vs Planificado

| Componente | Planificado | Implementado | Status |
|------------|-------------|--------------|--------|
| `PeriodoReporte` (presets, validación, `[inicio, fin)`) | ✅ | ✅ | COMPLETE |
| `IConsultasRepository.getByRangoFecha` (DAO + repo impl) | ✅ | ✅ | COMPLETE |
| `ResumenDashboard` + `PuntoSerieMensual` + `sinActividad` | ✅ | ✅ | COMPLETE |
| `ObtenerResumenDashboardUseCase` (KPIs + distribuciones) | ✅ | ✅ | COMPLETE |
| `ObtenerSerieMensualUseCase` (buckets con ceros) | ✅ | ✅ | COMPLETE |
| Permiso `reportesVer` (catálogo 28) + matriz + nav | ✅ | ✅ | COMPLETE |
| Ruta `/reportes` con guarda por permiso | ✅ | ✅ | COMPLETE |
| Providers Riverpod (`autoDispose`) + shell UI | ✅ | ✅ | COMPLETE |
| 4 gráficos `fl_chart` (línea, donut, 2 barras) | ✅ | ✅ | COMPLETE |
| Tests (dominio, data, provider, widget, router) | ✅ | ✅ | COMPLETE |

**Cobertura de Requisitos**: REQ-100 a REQ-109 (10 REQs) + REQ-091/092/093 modificados. 27/27 tareas completas (5 slices).

---

## 2. Veredicto de Verificación (2026-11-16)

**Modo**: Standard (Strict TDD no declarado; tests reales ejecutados)
**Veredicto**: **PASS WITH WARNINGS** — 0 CRITICAL.

### 2.1 Evidencia de comandos

```text
flutter analyze                                             → 0 errors, 5 warnings, 8 infos (preexistentes)
flutter test                                                → 1015/1015 passed
flutter test test/features/reportes/ --coverage             → 37/37 passed + coverage/lcov.info
flutter test (reportes + consultas infra + matriz/router)   → 83/83 passed
```

- **Coverage del feature**: 90.8% de líneas (464/511).
- **Compliance**: 21/25 escenarios COMPLIANT (84%), 4/25 PARTIAL, 0 UNTESTED, 0 FAILING.

### 2.2 Warnings heredados (no bloqueantes)

1. **REQ-101 "Rango inválido"**: validación de dominio probada; `SnackBar` de `periodo_selector.dart` sin test de widget (rama defensiva).
2. **REQ-103 "KPIs en cero"**: solo `kpi_consultas` se asserta en `0` a nivel widget.
3. **REQ-109 "Refresco manual"**: recálculo probado por cambio de preset; `RefreshIndicator.onRefresh` (pull-to-refresh) sin test de gesto.
4. **REQ-109 "Sin efectos secundarios"**: invariante negativo sostenido por inspección estática, sin aserción sobre cajas Hive.
5. **`flutter analyze` con 13 issues preexistentes** (0 errores), ajenos a `lib/features/reportes/**` y a los archivos del change.

### 2.3 Sugerencias registradas

- Widget test de `PeriodoSelector` con `DateRangePicker` (subiría cobertura de 58.8% a ~90%).
- Extender el test de estado vacío a los 7 KPIs en `0`.
- Cubrir `RefreshIndicator.onRefresh` con `tester.fling`.
- Test anti-escritura sobre `dashboardReportesProvider`.
- Limpiar los 13 issues de analyze como deuda técnica separada.

---

## 3. Delta Specs Sincronizados

### 3.1 `dashboard-reportes` (NUEVA)

**Archivo creado**: `openspec/specs/dashboard-reportes-spec.md`

No existía main spec previo para el dominio. Se creó la fuente de verdad con: resumen ejecutivo, alcance in/out, semántica de período y métricas, REQ-100..REQ-109, matriz de trazabilidad, estado de verificación y referencias al detalle completo en el archive.

### 3.2 `roles-permisos` (MODIFICADA) — pendiente de fusión

| Requisito | Cambio |
|-----------|--------|
| REQ-091 | `reportesVer`: Administrador=Sí, Veterinario=Sí, Recepcionista=No |
| REQ-092 | Nav "Reportes" solo con `reportesVer`; orden Mascotas → Clientes → Agenda → Recordatorios → Reportes → Usuarios (admin) |
| REQ-093 | `/reportes` → `reportesVer` en el mapa de rutas |

**NO se creó `openspec/specs/roles-permisos-spec.md`** porque el change base `usuarios-roles-v1` sigue activo y aún no existe main spec de ese dominio. La delta queda registrada en la sección 5 de `dashboard-reportes-spec.md` y DEBE fusionarse cuando `usuarios-roles-v1` se archive.

---

## 4. Estructura de Archive

```
openspec/archive/dashboard-reportes-v1/
├── 01-proposal.md        [PROPOSAL - Alcance, riesgos y rollback]
├── 02-specs.md           [SPEC - REQ-100..109 + REQ-091/092/093, escenarios]
├── 03-design.md          [DESIGN - ADRs, flujo de datos, contratos, UI, tests]
├── 04-tasks.md           [TASKS - 27 tareas en 5 slices, 27/27 completas]
├── 06-verify-report.md   [VERIFY - PASS WITH WARNINGS, 1015/1015 tests]
└── 07-archive-report.md  [THIS FILE - Cierre y deuda heredada]
```

**Ubicación**: `openspec/archive/dashboard-reportes-v1/`
**Nota**: no existe `06-apply-progress.md` en este change; el progreso quedó registrado en Engram (session summaries de cada slice).

---

## 5. Trazabilidad Engram

| Artifact | Observation ID | Topic |
|----------|----------------|-------|
| Proposal | #32 | `sdd/dashboard-reportes-v1/proposal` |
| Specs + Design | #33 | `sdd/dashboard-reportes-v1/specs-design` |
| Tasks | #35 | `sdd/dashboard-reportes-v1/tasks` |
| Verify report | #42 | `sdd/dashboard-reportes-v1/verify-report` |
| Session summaries (slices 1–5) | #34, #37, #39, #40, #41 | — |
| Archive report | #43 | `sdd/dashboard-reportes-v1/archive-report` |

**Discrepancia detectada**: la observación Engram #35 (`tasks`) refleja el Slice 5 sin marcar (revisión previa al apply). El archivo `04-tasks.md` en el archive es la fuente de verdad: **27/27 tareas `[x]`**, confirmado por `06-verify-report.md`.

---

## 6. Checklist de Archive

- ✅ Todos los artefactos presentes (proposal, specs, design, tasks, verify-report)
- ✅ Delta `dashboard-reportes` fusionada en `openspec/specs/dashboard-reportes-spec.md`
- ✅ Change movido de `openspec/changes/` a `openspec/archive/dashboard-reportes-v1/`
- ✅ `openspec/changes/` ya no contiene `dashboard-reportes-v1`
- ✅ Veredicto de verificación confirmado (PASS WITH WARNINGS, 0 CRITICAL)
- ✅ 1015/1015 tests en verde (ejecución real)
- ⚠️ Delta `roles-permisos` pendiente hasta archivar `usuarios-roles-v1`
- ✅ Deuda técnica heredada documentada

---

## 7. Estado Final y Continuidad

| Aspecto | Estado |
|--------|--------|
| Cobertura de Requisitos | 10/10 REQs nuevos + 3 modificados |
| Test Results | 1015/1015 PASS (suite completa) |
| CRITICAL Issues | 0 |
| Cobertura del feature | 90.8% |
| Documentación | Completa, archivada |
| Deuda Técnica | 5 items heredados (non-blocking) |

**Veredicto**: ✅ READY FOR PRODUCTION

### Next Steps

- Fusionar la delta `roles-permisos` cuando se archive `usuarios-roles-v1`.
- Cerrar los 4 gaps PARTIAL de cobertura UI (rango inválido, KPIs en cero, pull-to-refresh, invariante read-only).
- Limpiar los 13 issues de `flutter analyze` como deuda técnica separada.

---

**Fecha de Cierre**: 2026-11-17
**Verificador**: SDD Archive Agent
**Artifact Store**: hybrid
**Status**: ✅ ARCHIVED
