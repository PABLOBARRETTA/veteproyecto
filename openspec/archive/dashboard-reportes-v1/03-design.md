# Design: Dashboard y Reportes v1

**Change**: dashboard-reportes-v1
**Basado en**: `01-proposal.md`, `02-specs.md`
**Depende de**: `IMascotasRepository.getAllIncludingInactive`, `ITurnosRepository.getTurnosByRangoFecha` (existente), nueva `IConsultasRepository.getByRangoFecha`, `Permiso`/`MatrizPermisos` (usuarios-roles-v1), Riverpod, go_router, Hive y widgets Kanagawa

## Technical Approach

Feature aislado `lib/features/reportes/` con layering `domain/models`, `domain/usecases`, `presentation/providers`, `presentation/pages` y `presentation/widgets`. La agregación vive en casos de uso puros: `ObtenerResumenDashboardUseCase` orquesta las lecturas una sola vez y delega el bucketing mensual en `ObtenerSerieMensualUseCase`. Un `FutureProvider.autoDispose` expone `ResumenDashboard` según el `PeriodoReporte` seleccionado. La UI usa `fl_chart` para 4 gráficos, con widgets Kanagawa y un estado vacío explícito. El acceso se gobierna con el permiso `reportesVer` en la matriz, la ruta `/reportes` y la navegación.

Decisiones clave:
- **Un solo fetch por render**: `ObtenerSerieMensualUseCase` es puro y recibe las listas ya filtradas, así que no se repiten lecturas de Hive.
- **Período semiabierto**: `[inicio, fin)` en todo el feature; elimina ambigüedades de borde.
- **Turnos asignados por `fechaHoraInicio`**: se recuperan por intersección (semántica existente del DAO) y se filtran por inicio para no contar turnos que empezaron antes del período.
- **Sin persistencia ni migración**: dashboard de solo lectura.

## Architecture Decisions

| Decisión | Alternativas | Elección / rationale |
|----------|--------------|----------------------|
| Agregación en casos de uso puros | Lógica en providers o widgets | Testeable sin Flutter; reutilizable por una futura exportación PDF/Excel |
| `ObtenerSerieMensualUseCase` puro y parametrizado por listas | Segundo use case que vuelva a leer Hive | Evita doble lectura y mantiene una única fuente de datos por render |
| Período como value object `PeriodoReporte` | `DateTime` sueltos en providers y UI | Encapsula presets, validación y semántica `[inicio, fin)` en un solo lugar |
| Bucketing mensual con meses en cero | Solo meses con datos | El eje temporal debe ser continuo (REQ-104/REQ-106) |
| `getByRangoFecha` en `IConsultasRepository` | Iterar mascotas y consultas (N+1) | Una query de rango sobre la caja `consultas`, consistente con `ITurnosRepository` |
| Activos "al cierre del período" vía `fechaBaja` | Snapshot actual de `estado` | Satisface el filtro de período; se documenta la limitación de reactivaciones |
| `fl_chart` | `CustomPainter` manual | Gráficos accesibles y probados con menos código; `CustomPainter` queda como fallback |
| Providers en `presentation/providers` | `application/providers` | Sigue el layering declarado en `01-proposal.md` |
| `FutureProvider.autoDispose` | `StateNotifier` con estado persistente | El dashboard es de solo lectura; al reabrir la ruta se recalcula solo (REQ-109) |
| `NavigationBar` con `onlyShowSelected` cuando hay >5 destinos | 6 destinos con label siempre visible | Con Reportes, el Administrador llega a 6; mostrar solo el label seleccionado evita que se apriete en móvil |
| Animaciones de gráficos en `Duration.zero` | Animación por defecto | Tests de widget deterministas y sin `pumpAndSettle` frágil |

## Data Flow

```
Hive 'mascotas'  ──→ IMascotasRepository.getAllIncludingInactive() ──┐
Hive 'turnos'    ──→ ITurnosRepository.getTurnosByRangoFecha() ──────┤
Hive 'consultas' ──→ IConsultasRepository.getByRangoFecha() ─────────┤
                                                                     ▼
                                    ObtenerResumenDashboardUseCase(periodo)
                                       │  filtra por [inicio, fin)
                                       │  calcula KPIs y distribuciones
                                       ├─→ ObtenerSerieMensualUseCase
                                       │      (buckets mensuales con ceros)
                                       ▼
                                  ResumenDashboard
                                       ▼
                          dashboardReportesProvider (autoDispose)
                                       ▼
                                  ReportesPage
                       ┌───────────────┼────────────────┐
                  PeriodoSelector   KpiGrid        4 ChartCards
```

## Metric Semantics (implementación de REQ-102)

Pseudocódigo del caso de uso orquestador:

```dart
Future<ResumenDashboard> call(PeriodoReporte periodo) async {
  final mascotas = await _mascotas.getAllIncludingInactive();
  final consultas = await _consultas.getByRangoFecha(periodo.inicio, periodo.fin);
  final turnos = (await _turnos.getTurnosByRangoFecha(periodo.inicio, periodo.fin))
      .where((t) => periodo.contiene(t.fechaHoraInicio))
      .toList();

  final pacientesActivos = mascotas.where((m) =>
      m.fechaAlta.isBefore(periodo.fin) &&
      (m.fechaBaja == null || !m.fechaBaja!.isBefore(periodo.fin))).length;

  final pacientesNuevos = mascotas.where((m) => periodo.contiene(m.fechaAlta)).length;
  final vacunasAplicadas =
      consultas.where((c) => c.tipoEvento == TipoEvento.vacunacion).length;

  final turnosPorEstado = { for (final e in TurnoEstado.values) e: 0 };
  for (final t in turnos) {
    turnosPorEstado[t.estado] = turnosPorEstado[t.estado]! + 1;
  }

  final consultasPorTipo = { for (final t in TipoEvento.values) t: 0 };
  for (final c in consultas) {
    consultasPorTipo[c.tipoEvento] = consultasPorTipo[c.tipoEvento]! + 1;
  }

  final serie = _serieMensual(
    periodo: periodo,
    consultas: consultas,
    mascotas: mascotas,
  );

  return ResumenDashboard(
    periodo: periodo,
    pacientesActivos: pacientesActivos,
    pacientesNuevos: pacientesNuevos,
    consultas: consultas.length,
    vacunasAplicadas: vacunasAplicadas,
    turnosPorEstado: turnosPorEstado,
    consultasPorTipo: consultasPorTipo,
    serieMensual: serie,
  );
}
```

Reglas de bucketing mensual:

```dart
List<PuntoSerieMensual> call({
  required PeriodoReporte periodo,
  required List<Consulta> consultas,
  required List<Mascota> mascotas,
}) {
  final buckets = <DateTime, _Contadores>{};
  var cursor = DateTime(periodo.inicio.year, periodo.inicio.month, 1);
  while (cursor.isBefore(periodo.fin)) {
    buckets[cursor] = _Contadores.zero();
    cursor = DateTime(cursor.year, cursor.month + 1, 1);
  }

  for (final c in consultas) {
    final mes = DateTime(c.fechaConsulta.year, c.fechaConsulta.month, 1);
    buckets[mes]?.consultas++;
  }
  for (final m in mascotas) {
    if (!periodo.contiene(m.fechaAlta)) continue;
    final mes = DateTime(m.fechaAlta.year, m.fechaAlta.month, 1);
    buckets[mes]?.pacientesNuevos++;
  }

  return buckets.entries
      .map((e) => PuntoSerieMensual(
            mes: e.key,
            consultas: e.value.consultas,
            pacientesNuevos: e.value.pacientesNuevos,
          ))
      .toList()
    ..sort((a, b) => a.mes.compareTo(b.mes));
}
```

`ResumenDashboard.sinActividad` es `true` cuando no hay consultas, pacientes nuevos, vacunas ni turnos; `pacientesActivos` puede ser mayor a cero sin que eso rompa el estado vacío del período.

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `pubspec.yaml` | Modify | Agregar `fl_chart` (última estable compatible; `flutter pub add fl_chart`) |
| `lib/features/reportes/domain/models/periodo_reporte.dart` | Create | `PresetPeriodo`, `PeriodoReporte`, presets, validación y `contiene` |
| `lib/features/reportes/domain/models/resumen_dashboard.dart` | Create | `ResumenDashboard` + `PuntoSerieMensual` + `sinActividad` |
| `lib/features/reportes/domain/usecases/obtener_resumen_dashboard_usecase.dart` | Create | Orquestación de lecturas, KPIs y distribuciones |
| `lib/features/reportes/domain/usecases/obtener_serie_mensual_usecase.dart` | Create | Bucketing mensual puro con meses en cero |
| `lib/features/reportes/presentation/providers/reportes_provider.dart` | Create | `periodoReporteProvider`, use case providers y `dashboardReportesProvider` |
| `lib/features/reportes/presentation/pages/reportes_page.dart` | Create | Dashboard con selector, KPIs, 4 gráficos, loading/empty/error |
| `lib/features/reportes/presentation/widgets/periodo_selector.dart` | Create | Chips de preset + `showDateRangePicker` |
| `lib/features/reportes/presentation/widgets/kpi_grid.dart` | Create | Grid responsive de tarjetas KPI |
| `lib/features/reportes/presentation/widgets/chart_card.dart` | Create | Card con título, leyenda y estado vacío por gráfico |
| `lib/features/reportes/presentation/widgets/consultas_line_chart.dart` | Create | `LineChart` de consultas por mes |
| `lib/features/reportes/presentation/widgets/turnos_estado_pie_chart.dart` | Create | `PieChart` donut de turnos por estado |
| `lib/features/reportes/presentation/widgets/pacientes_bar_chart.dart` | Create | `BarChart` de pacientes nuevos por mes |
| `lib/features/reportes/presentation/widgets/tipos_evento_bar_chart.dart` | Create | `BarChart` de consultas por `TipoEvento` |
| `lib/features/reportes/presentation/widgets/mes_label.dart` | Create | Helper puro de etiquetas `ene`…`dic` (sin inicializar locale) |
| `lib/features/consultas/domain/repositories/i_consultas_repository.dart` | Modify | `Future<List<Consulta>> getByRangoFecha(DateTime inicio, DateTime fin)` |
| `lib/features/consultas/infrastructure/persistence/consultas_dao.dart` | Modify | `getByRangoFecha` filtrando `activa == true` y rango semiabierto |
| `lib/features/consultas/infrastructure/repositories/consultas_repository_impl.dart` | Modify | Implementar `getByRangoFecha` y mapear a entidades |
| `lib/features/usuarios/domain/entities/permiso.dart` | Modify | Agregar `reportesVer` |
| `lib/features/usuarios/domain/roles/matriz_permisos.dart` | Modify | Agregar `reportesVer` al set de Veterinario (Administrador ya toma `Permiso.values`) |
| `lib/core/router/route_permissions.dart` | Modify | `/reportes` → `Permiso.reportesVer` |
| `lib/core/router/app_router.dart` | Modify | Ruta `/reportes`, destino "Reportes", `_visible` y `labelBehavior` condicional |
| `test/features/reportes/domain/models/periodo_reporte_test.dart` | Create | Presets, validación y bordes |
| `test/features/reportes/domain/usecases/obtener_resumen_dashboard_usecase_test.dart` | Create | KPIs, filtros de borde y distribuciones |
| `test/features/reportes/domain/usecases/obtener_serie_mensual_usecase_test.dart` | Create | Buckets, meses en cero y orden |
| `test/features/reportes/presentation/providers/reportes_provider_test.dart` | Create | Composición y recálculo por período |
| `test/features/reportes/presentation/pages/reportes_page_test.dart` | Create | KPIs, 4 gráficos, vacío, error y selector |
| `test/features/consultas/infrastructure/persistence/consultas_dao_test.dart` | Modify | Rango semiabierto, solo activas y orden |
| `test/features/consultas/infrastructure/repositories/consultas_repository_impl_test.dart` | Modify | Mapeo de `getByRangoFecha` |
| `test/features/usuarios/domain/roles/matriz_permisos_test.dart` | Modify | `reportesVer` por rol |
| `test/core/router/app_router_test.dart` | Modify | `/reportes` permitido/denegado y nav |
| `test/features/usuarios/router/usuarios_router_test.dart` | Modify | Deep link `/reportes` por rol |

## Interfaces / Contracts

```dart
enum PresetPeriodo {
  mesActual,
  ultimos3Meses,
  ultimos6Meses,
  ultimos12Meses,
  personalizado,
}

class PeriodoReporte {
  final DateTime inicio; // inclusivo, 00:00
  final DateTime fin;    // exclusivo, 00:00 del día siguiente
  final PresetPeriodo preset;
  final String etiqueta;

  const PeriodoReporte({
    required this.inicio,
    required this.fin,
    required this.preset,
    required this.etiqueta,
  });

  factory PeriodoReporte.mesActual({DateTime? ahora});
  factory PeriodoReporte.ultimosMeses(int meses, {DateTime? ahora});
  factory PeriodoReporte.personalizado(DateTime inicio, DateTime finInclusivo);

  bool contiene(DateTime fecha) =>
      !fecha.isBefore(inicio) && fecha.isBefore(fin);
}

class PuntoSerieMensual {
  final DateTime mes; // primer día del mes
  final int consultas;
  final int pacientesNuevos;
}

class ResumenDashboard {
  final PeriodoReporte periodo;
  final int pacientesActivos;
  final int pacientesNuevos;
  final int consultas;
  final int vacunasAplicadas;
  final Map<TurnoEstado, int> turnosPorEstado;
  final Map<TipoEvento, int> consultasPorTipo;
  final List<PuntoSerieMensual> serieMensual;

  int get turnosAtendidos => turnosPorEstado[TurnoEstado.atendido] ?? 0;
  int get turnosCancelados => turnosPorEstado[TurnoEstado.cancelado] ?? 0;
  int get turnosAusentes => turnosPorEstado[TurnoEstado.ausente] ?? 0;

  bool get sinActividad =>
      consultas == 0 &&
      pacientesNuevos == 0 &&
      vacunasAplicadas == 0 &&
      turnosPorEstado.values.every((v) => v == 0);
}
```

Casos de uso:

```dart
class ObtenerResumenDashboardUseCase {
  const ObtenerResumenDashboardUseCase(
    this._mascotas,
    this._turnos,
    this._consultas,
    this._serieMensual,
  );

  Future<ResumenDashboard> call(PeriodoReporte periodo);
}

class ObtenerSerieMensualUseCase {
  const ObtenerSerieMensualUseCase();

  List<PuntoSerieMensual> call({
    required PeriodoReporte periodo,
    required List<Consulta> consultas,
    required List<Mascota> mascotas,
  });
}
```

Nuevo contrato de consultas:

```dart
abstract class IConsultasRepository {
  // ...
  /// Consultas activas con `inicio <= fechaConsulta < fin`, orden ascendente.
  Future<List<Consulta>> getByRangoFecha(DateTime inicio, DateTime fin);
}
```

Implementación en `ConsultasDao` (mantiene `Box<Map>` heredado):

```dart
List<ConsultaCollection> getByRangoFecha(DateTime inicio, DateTime fin) {
  return _box.values
      .map((e) => ConsultaCollection.fromMap(Map<String, dynamic>.from(e)))
      .where((c) =>
          c.activa == true &&
          !c.fechaConsulta.isBefore(inicio) &&
          c.fechaConsulta.isBefore(fin))
      .toList()
    ..sort((a, b) => a.fechaConsulta.compareTo(b.fechaConsulta));
}
```

Providers:

```dart
final periodoReporteProvider =
    StateProvider<PeriodoReporte>((ref) => PeriodoReporte.mesActual());

final obtenerSerieMensualUseCaseProvider =
    Provider<ObtenerSerieMensualUseCase>(
  (ref) => const ObtenerSerieMensualUseCase(),
);

final obtenerResumenDashboardUseCaseProvider =
    Provider<ObtenerResumenDashboardUseCase>((ref) {
  return ObtenerResumenDashboardUseCase(
    ref.watch(mascotasRepositoryProvider),
    ref.watch(turnosRepositoryProvider),
    ref.watch(consultasRepositoryProvider),
    ref.watch(obtenerSerieMensualUseCaseProvider),
  );
});

final dashboardReportesProvider =
    FutureProvider.autoDispose<ResumenDashboard>((ref) async {
  final periodo = ref.watch(periodoReporteProvider);
  return ref.watch(obtenerResumenDashboardUseCaseProvider).call(periodo);
});
```

## UI Design

```
ReportesPage
├─ AppBar "Reportes"
└─ Column
   ├─ PeriodoSelector            // siempre visible, habilitado en loading/empty/error
   └─ Expanded
      └─ RefreshIndicator        // onRefresh: invalidate(dashboardReportesProvider)
         └─ AsyncValue.when
            ├─ loading → CircularProgressIndicator
            ├─ error   → mensaje + "Reintentar"
            └─ data    → ListView
               ├─ KpiGrid
               ├─ ChartCard('Evolución mensual de consultas', key: chart_consultas)
               ├─ ChartCard('Turnos por estado', key: chart_turnos_estado)
               ├─ ChartCard('Pacientes nuevos por mes', key: chart_pacientes)
               └─ ChartCard('Consultas por tipo de evento', key: chart_tipos_evento)
```

Detalles:
- **`PeriodoSelector`**: `SingleChildScrollView` horizontal con `ChoiceChip` para cada preset. "Personalizado" abre `showDateRangePicker` (locale es por `MaterialApp`); si el usuario cancela, se conserva el período actual. Al confirmar, se crea `PeriodoReporte.personalizado` y se setea `periodoReporteProvider`.
- **`KpiGrid`**: `GridView.count` con `shrinkWrap: true`, `NeverScrollableScrollPhysics`, `crossAxisCount` = 2 en móvil, 3 en tablet, 4 en desktop (usa `ResponsiveExtension`). 7 tarjetas: pacientes activos, nuevos, consultas, turnos atendidos, cancelados, ausentes y vacunas.
- **`ChartCard`**: `VeteCard` con título, subtítulo opcional y `AspectRatio(16/9)` para el gráfico. Si su dataset está vacío o todo en cero, muestra un placeholder "Sin datos en el período".
- **Colores**: `turno.estado` → `pendiente` = `warning`, `confirmado` = `info`, `cancelado` = `error`, `atendido` = `success`, `ausente` = `textSecondary`. `TipoEvento` ya expone `color(VeteColors)`. Línea de consultas = `accent`; barras de pacientes = `primary`.
- **Etiquetas de mes**: `mes_label.dart` con `const ['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic']`; evita `initializeDateFormatting` y hace deterministas los tests. El rango visible del selector usa `DateFormatters.formatDate`.
- **Accesibilidad**: cada gráfico va envuelto en `Semantics(label: ...)` con el resumen textual (por ejemplo, "Consultas por mes: 3 puntos, total 12"). Leyendas con texto, no solo color.
- **Rendimiento**: `duration: Duration.zero` en `LineChart`/`PieChart`/`BarChart`; `autoDispose` libera el resultado al salir de la ruta.

Permisos y navegación:
- `Permiso.reportesVer` se agrega al enum. `MatrizPermisos` lo incluye en `veterinario`; `administrador` ya usa `Permiso.values.toSet()`.
- `route_permissions.dart`: `if (s(0) == 'reportes') return Permiso.reportesVer;`.
- `app_router.dart`: `GoRoute('/reportes')` dentro del `ShellRoute`; `_NavItem('Reportes', Icons.insights_outlined)` antes de Usuarios; `_visible` consulta `reportesVer`.
- `HomeShell`: `labelBehavior: items.length > 5 ? NavigationDestinationLabelBehavior.onlyShowSelected : NavigationDestinationLabelBehavior.alwaysShow`.

## Testing Strategy

| Layer | Qué probar | Enfoque |
|-------|------------|---------|
| Unit | `PeriodoReporte`: presets con `ahora` fijo, fin exclusivo, personalizado de un día, rango inválido | `periodo_reporte_test.dart` con fechas inyectadas |
| Unit | KPIs: paciente activo al cierre, nuevo, consultas, vacunas | Fakes de repositorios; casos de borde `inicio`/`fin` |
| Unit | Turnos: asignación por `fechaHoraInicio`, exclusión de turnos que empiezan antes, conteo por los 5 estados | Fakes de `ITurnosRepository` que devuelvan intersecciones y turnos previos |
| Unit | Serie mensual: meses en cero, orden ascendente, rango de un mes | `obtener_serie_mensual_usecase_test.dart` |
| Data | `ConsultasDao.getByRangoFecha`: solo activas, borde superior exclusivo, orden ascendente | Caja Hive temporal |
| Data | `ConsultasRepositoryImpl.getByRangoFecha`: mapeo entidad ↔ collection | Fakes del DAO |
| Provider | `dashboardReportesProvider` compone resumen y serie; cambiar período recalcula | `ProviderContainer` con overrides |
| Widget | KPIs con valores, 4 `ChartCard` presentes, estado vacío, error + reintento | `reportes_page_test.dart` con overrides del provider |
| Widget | Selector: chip activo, rango personalizado aplicado, selector usable en vacío/error | `tester.tap` + `pump` |
| Router | `/reportes` permitido Admin/Vet, denegado Recepcionista; nav muestra/oculta | Extender `app_router_test.dart` y `usuarios_router_test.dart` |
| Unit | Matriz: `reportesVer` true/false por rol | Extender `matriz_permisos_test.dart` |
| Regression | Navegación existente y tests de páginas con Administrador | Overrides de sesión existentes; ajustar si cuentan destinos |

## Migration / Rollout

Sin migración de datos ni cambios de esquema: el dashboard solo lee cajas existentes (`mascotas`, `turnos`, `consultas`). No requiere `build_runner`. `flutter pub add fl_chart` es el único cambio de dependencias. Rollout sugerido en dos rebanadas revisables: (1) dominio + `getByRangoFecha` + providers + tests; (2) UI, permiso, ruta y nav. Rollback: revertir commits por rebanada; quitar la ruta, el destino y `reportesVer` deja la app como antes. `getByRangoFecha` es aditivo y puede permanecer sin efecto.

## Open Questions

- [ ] ¿El Recepcionista debería ver un dashboard operativo acotado (turnos y altas, sin datos clínicos)? (v1: no, por consistencia con `historiaClinicaVer`)
- [ ] ¿"Pacientes activos" debe ser un snapshot actual en lugar de "al cierre del período"? (v1: al cierre, con la limitación documentada de reactivaciones)
- [ ] ¿La exportación PDF/Excel del dashboard justifica un cambio futuro con `printing` ya presente? (v1: fuera de alcance)
