# Proposal: Dashboard y Reportes v1 — Métricas clave y gráficos gerenciales

## Intent

`veteproyect.md` (sección 5) exige un módulo de Estadísticas y Reportes con dashboard de gráficos. Hoy la app no tiene ninguna vista agregada: pacientes, consultas, turnos y vacunas existen pero solo se ven registro por registro. v1 entrega una vista gerencial con métricas clave y gráficos para decidir con datos.

## Scope

### In Scope

- Dashboard con KPIs del período: pacientes activos, pacientes nuevos, consultas, turnos atendidos/cancelados/ausentes y vacunas aplicadas.
- Gráficos: evolución mensual de consultas, turnos por estado, pacientes nuevos por mes y consultas por tipo de evento.
- Filtro de período: mes actual, últimos 3/6/12 meses y rango personalizado.
- Casos de uso puros de agregación + providers Riverpod + página con widgets Kanagawa.
- Permiso `reportesVer` y entrada de navegación "Reportes".
- Tests de agregación, provider y widget del dashboard.

### Out of Scope

- **Ingresos mensuales**: no existe campo de precio/importe en `Turno` ni `Consulta`; requiere un módulo de facturación previo.
- Exportación PDF/Excel de reportes (cambio futuro).
- Reportes configurables, exportación programada y comparativas entre veterinarios.
- Métricas de recordatorios.

## Capabilities

### New Capabilities

- `dashboard-reportes`: cálculo de métricas agregadas por período y visualización con KPIs y gráficos.

### Modified Capabilities

- `roles-permisos`: nuevo permiso `reportesVer`, su regla en la matriz de permisos y la ruta/nav `/reportes`.

## Approach

Nuevo feature `lib/features/reportes/` con el layering habitual (`domain/models`, `domain/usecases`, `presentation/providers`, `presentation/pages`). Casos de uso puros `ObtenerResumenDashboardUseCase` y `ObtenerSerieMensualUseCase` que combinan conteos de mascotas/propietarios con `ITurnosRepository.getTurnosByRangoFecha` (existente) y una nueva `IConsultasRepository.getByRangoFecha`. Los gráficos usan `fl_chart` (nuevo). Un provider Riverpod expone el resumen según el período. Ruta `/reportes` con guarda por `reportesVer`.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/reportes/**` | New | Modelos, casos de uso, providers, página y widgets de gráficos |
| `lib/features/consultas/domain/repositories/i_consultas_repository.dart` | Modified | Nuevo `getByRangoFecha(inicio, fin)` |
| `lib/features/consultas/data/**` | Modified | Implementación de la query por rango |
| `lib/features/usuarios/domain/entities/permiso.dart` | Modified | `reportesVer` |
| `lib/features/usuarios/domain/roles/matriz_permisos.dart` | Modified | Regla de `reportesVer` por rol |
| `lib/core/router/{route_permissions,app_router}.dart` | Modified | Ruta `/reportes`, permiso y nav |
| `pubspec.yaml` | Modified | Dependencia `fl_chart` |
| `test/features/reportes/**` | New | Agregación, provider y widget |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| N+1 al iterar mascotas para consultas | High | Agregar `getByRangoFecha` al repositorio |
| Definición ambigua de "paciente nuevo"/"vacuna aplicada" | Med | Fijar en specs (`fechaAlta`; `tipoEvento == vacunacion`) |
| Dependencia `fl_chart` (peso/build) | Low | Alternativa `CustomPainter` si hay problemas |
| Métricas lentas con muchos datos | Low | Agregación en memoria sobre listas ya filtradas por rango |

## Rollback Plan

Revertir por rebanada. El dashboard es de solo lectura: no persiste ni migra datos. Quitar la ruta, el permiso y la nav restaura el estado previo; `fl_chart` es la única dependencia nueva a remover.

## Dependencies

- `fl_chart` (nuevo), Riverpod, go_router, Hive y widgets Kanagawa.
- `ITurnosRepository.getTurnosByRangoFecha` (existente) y nueva `IConsultasRepository.getByRangoFecha`.
- `Permiso`, `MatrizPermisos` y `permisoDeRuta` (de usuarios-roles-v1).

## Success Criteria

- [ ] El dashboard muestra los KPIs y los 4 gráficos para el período elegido.
- [ ] Cambiar el período recalcula todas las métricas.
- [ ] Solo los roles con `reportesVer` ven la entrada y acceden a `/reportes`.
- [ ] Sin datos en el período, la vista muestra un estado vacío (no error).
- [ ] `flutter test` verde y `flutter analyze` sin warnings nuevos.
