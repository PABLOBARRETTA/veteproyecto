# Design: Historia Clínica Digital y Vacunación v1

**Change**: historia-clinica-v1
**Basado en**: `01-proposal.md`, `02-specs.md`
**Depende de**: `historia-clinica-v2` (eventos tipados) y módulo `recordatorios` (ya presentes en `main`)

## Technical Approach

Se reutiliza `Consulta` + `TipoEvento.vacunacion` y los campos Hive ya existentes (`loteVacuna`, `fechaVencimientoVacuna`). Se agrega `nombreVacuna` de forma aditiva y retrocompatible. La lógica de estado de dosis se centraliza en dominio y la consumen tanto el carnet como `CalcularAlertasUseCase`, evitando duplicar reglas. La UI suma una pestaña "Vacunación" al detalle de mascota (que hoy usa `DefaultTabController` de 2 tabs).

## Architecture Decisions

| Decisión | Alternativas | Elección / rationale |
|----------|--------------|----------------------|
| Extender `Consulta` con `nombreVacuna` | Nueva entidad `Vacuna` separada | Reusar timeline, persistencia y alertas existentes; evita migración destructiva y doble fuente de verdad |
| Estado de dosis como función pura de dominio | Cálculo inline en widgets/notifier | Testeable, reutilizable por carnet y recordatorios (REQ-041) |
| Carnet derivado en un `StateNotifier` | Persistir un carnet materializado | Sin datos derivados duplicados; se recalcula al cambiar consultas |
| Agrupar por `nombreVacuna ?? motivo` normalizado | Agrupar solo por `motivo` | "Rabia" y "rabia" son la misma vacuna (REQ-042) |
| Tercera pestaña en `MascotaDetailPage` | Página independiente en el router | Menor fricción; el detalle ya embebe la historia clínica |

## Data Flow

```
Hive 'consultas' → ConsultasRepository → consultasByMascotaProvider
                                               │
                     ┌─────────────────────────┴──────────────────────┐
                     ▼                                                ▼
        VacunacionNotifier (carnet)                    CalcularAlertasUseCase
                     │                                                │
        CalcularEstadoDosisUseCase  ←── regla compartida ──→  alertasProvider
                     ▼
        CarnetVacunacionPage (tab Vacunación)
```

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/features/consultas/domain/entities/consulta.dart` | Modify | Campo `nombreVacuna` + `copyWith`/`create` |
| `lib/features/consultas/domain/entities/estado_dosis.dart` | Create | Enum `alDia/proxima/vencida/sinFecha` + label/color |
| `lib/features/consultas/domain/models/dosis_vacuna.dart` | Create | DTO de carnet: nombre, fechas, estado, consulta origen |
| `lib/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart` | Create | Regla pura de estado por ventana de anticipación |
| `lib/features/consultas/domain/usecases/construir_carnet_vacunacion_usecase.dart` | Create | Agrupa por vacuna (última aplicación) |
| `lib/features/consultas/application/state/vacunacion_notifier.dart` | Create | Estado del carnet por mascota |
| `lib/features/consultas/application/providers/consultas_provider.dart` | Modify | Provider `vacunacionProvider(mascotaId)` |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modify | `@HiveField(21) nombreVacuna` + mapeos |
| `lib/features/consultas/data/models/consulta_collection.g.dart` | Modify | Regenerado con build_runner |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modify | Campo `nombreVacuna` condicional + validación de próxima dosis |
| `lib/features/consultas/presentation/widgets/vacunacion_tab.dart` | Create | Vista del carnet con grupos y estado vacío |
| `lib/features/consultas/presentation/widgets/timeline_entry_card.dart` | Modify | Estado de dosis para eventos `vacunacion` |
| `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` | Modify | `DefaultTabController` a 3 tabs |
| `lib/features/recordatorios/domain/usecases/calcular_alertas_usecase.dart` | Modify | Usar nombre de vacuna y regla compartida |

## Interfaces / Contracts

```dart
enum EstadoDosis { alDia, proxima, vencida, sinFecha }

class CalcularEstadoDosisUseCase {
  const CalcularEstadoDosisUseCase();
  EstadoDosis call({
    required DateTime? proximaDosis,
    required DateTime now,
    required int diasAnticipacion,
  });
}

class DosisVacuna {
  final String nombre;          // nombreVacuna ?? motivo, normalizado
  final DateTime fechaAplicacion;
  final DateTime? proximaDosis;
  final EstadoDosis estado;
  final Consulta origen;
}

class CarnetVacunacion {
  final List<DosisVacuna> aplicadas;
  final List<DosisVacuna> proximas;
  final List<DosisVacuna> vencidas;
  final List<DosisVacuna> sinFecha;
}
```

Regla: `proximaDosis == null` → `sinFecha`; `< hoy` → `vencida`; `<= hoy + diasAnticipacion` → `proxima`; resto → `alDia`. La ventana se toma de `ConfiguracionRecordatorios.anticipacionSanitariasDias` (default 30).

## Testing Strategy

| Layer | What to Test | Approach |
|-------|--------------|----------|
| Unit | `CalcularEstadoDosisUseCase` (4 estados, bordes hoy/ventana) | `test/features/consultas/domain/usecases/` |
| Unit | Agrupación por vacuna y casing | `construir_carnet_vacunacion_usecase_test.dart` |
| Unit | `nombreVacuna` round-trip y legacy sin campo | Extender `consulta_collection_test.dart` |
| Widget | Campos condicionales y validación de próxima dosis | Extender `consulta_form_page_test.dart` |
| Widget | Carnet: grupos, estado vacío, 3 tabs | `vacunacion_tab_test.dart`, `mascota_detail_page_test.dart` |
| Regression | Alerta de vacunación y no duplicados | Extender `calcular_alertas_usecase_test.dart` |

## Migration / Rollout

Migración Hive aditiva: `@HiveField(21)` nullable con default `null`. Los registros previos cargan sin cambios; el nombre visible cae a `motivo`. Regenerar adapter con `flutter pub run build_runner build --delete-conflicting-outputs`. Sin feature flags.

## Open Questions

- [ ] ¿La ventana de anticipación debe poder variar por vacuna en el futuro? (fuera de alcance v1)
- [ ] ¿El carnet debe incluir dosis de desparasitación o limitarse a vacunas? (v1: solo vacunas)
