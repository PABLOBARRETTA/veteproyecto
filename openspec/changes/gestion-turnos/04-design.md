# Design: Gestión de Turnos

**Change**: `gestion-turnos`
**Basado en**: `02-proposal.md`, `03-spec.md`
**Fecha**: 2026-11-09

## Technical Approach

Completar el ciclo de vida de turnos extendiendo el módulo existente, sin tocar el esquema Hive: dos casos de uso delgados sobre `ITurnosRepository`, providers Riverpod con invalidación explícita, `TurnoDetailPage`, rutas `/agenda` en go_router, cards enriquecidas y observaciones en el formulario. Todo aditivo y desarrollado con Strict TDD (RED → GREEN por rebanada).

## Architecture Decisions

| Decisión | Alternativas | Elección y rationale |
|----------|--------------|----------------------|
| Casos de uso de estado | Un `ChangeTurnoEstadoUseCase` genérico | Dos casos explícitos (`Confirm`, `MarkAtendido`): intención clara, tests y providers independientes, mismo patrón que `Cancel`/`MarkAusente` |
| Fuente del detalle | Pasar `Turno` por `extra` | `turnoByIdProvider(id)` family autoDispose: sobrevive a mutaciones, soporta deep link `/agenda/:id` |
| Nombres en cards | Provider que pre-une turno+mascota+veterinario | Cada card observa `mascotaByIdProvider` y nuevo `veterinarioByIdProvider`; fallback al id mientras carga. Menos código y reutiliza providers existentes |
| Acciones en agenda | Mover todas al detalle | Se MANTIENEN cancelar/ausente existentes en la card; el detalle suma confirmar/atendido/reprogramar. Evita regresión y duplica UX ya verificada |
| Navegación al formulario | Rutas go_router `nueva`/`:id/editar` | `Navigator.push` con `existingTurno`, como hoy en agenda: evita una página wrapper que resuelva el turno por id. Detalle sí usa go_router (`/agenda/:id`) |
| Derivación a consulta | Crear `Consulta` automáticamente | Diálogo tras `atendido` → `context.push('/consultas/nueva', extra: turno.mascotaId)`. Solo navegación manual (REQ-004) |
| Invalidación | Recargar manual | Helper local: `ref.invalidate(turnosByRangoFechaProvider)` (todas las familias) + `ref.invalidate(turnoByIdProvider(id))` tras cada mutación |

## Data Flow

```
TurnoDetailPage ──watch──> turnoByIdProvider(id)
      │                          │
      │ action                   ▼
      ▼                    GetTurnoById (repo.getById)
ConfirmTurnoUseCase / MarkTurnoAtendidoUseCase
      │ repo.getById → valida canTransitionTo → copyWith(estado, fechaUltimaModificacion)
      ▼
repo.update ──> TurnosDao (Hive box 'turnos')
      │
      ▼
ref.invalidate(turnosByRangoFechaProvider, turnoByIdProvider(id)) ──> UI refresca
```

`/consultas/nueva` recibe `extra: mascotaId`; no hay escritura de `Consulta` desde turnos.

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/features/turnos/domain/usecases/confirm_turno_usecase.dart` | Create | `pendiente → confirmado` + persistencia |
| `lib/features/turnos/domain/usecases/mark_turno_atendido_usecase.dart` | Create | `confirmado → atendido` + persistencia |
| `lib/features/turnos/application/providers/turnos_provider.dart` | Modify | Providers de ambos use cases, `turnoByIdProvider`, `veterinarioByIdProvider` |
| `lib/features/turnos/presentation/pages/turno_detail_page.dart` | Create | Detalle + acciones por estado + derivación a consulta |
| `lib/features/turnos/presentation/pages/agenda_page.dart` | Modify | Chip de estado, nombres, `onTap` → `/agenda/:id`; conserva acciones actuales |
| `lib/features/turnos/presentation/pages/turno_form_page.dart` | Modify | Campo `observaciones` (solo creación) |
| `lib/core/router/app_router.dart` | Modify | `/agenda`, `/agenda/:id`, destino "Agenda" en `HomeShell` |
| `test/features/turnos/**`, `test/core/router/app_router_test.dart` | Create/Modify | Use cases, providers, detalle, agenda, form, rutas |

## Interfaces / Contracts

```dart
class ConfirmTurnoUseCase {
  const ConfirmTurnoUseCase(ITurnosRepository repo);
  /// TurnoNotFoundException | InvalidTurnoTransitionException
  Future<Turno> call(String turnoId);
}

class MarkTurnoAtendidoUseCase {
  const MarkTurnoAtendidoUseCase(ITurnosRepository repo);
  Future<Turno> call(String turnoId);
}

final confirmTurnoUseCaseProvider = Provider<ConfirmTurnoUseCase>(...);
final markTurnoAtendidoUseCaseProvider = Provider<MarkTurnoAtendidoUseCase>(...);
final turnoByIdProvider =
    FutureProvider.autoDispose.family<Turno?, String>(...);
final veterinarioByIdProvider =
    FutureProvider.autoDispose.family<Veterinario?, String>(...);
```

Acciones del detalle (REQ-005): `pendiente` → Confirmar/Cancelar; `confirmado` → Marcar atendido/Marcar ausente/Cancelar/Reprogramar; terminales → ninguna. Reprogramar: `Navigator.push(TurnoFormPage(existingTurno: turno))`. Chip: `pendiente` warning, `confirmado` info, `atendido` success, `cancelado`/`ausente` error.

## Testing Strategy

| Layer | Qué probar | Approach |
|-------|-----------|----------|
| Unit | Confirm/Atendido: transición válida, `fechaUltimaModificacion`, turno inexistente, transición inválida | Fakes en memoria de `ITurnosRepository` (patrón `cancel_turno_usecase_test`) |
| Unit | Providers resuelven; invalidación tras mutación | `ProviderContainer` + cajas Hive temporales (patrón `turnos_provider_test`) |
| Widget | Detalle: datos, acciones por estado, "Turno no encontrado", derivación aceptar/rechazar | `ProviderScope` con overrides, `wrapWithMaterialApp` |
| Widget | Agenda: chip, nombres, tap navega; acciones existentes intactas. Form: observaciones persiste/nulas | Sembrar cajas Hive y repos fake |
| Router | `/agenda` y `/agenda/:id` matchean | `appRouter.configuration.findMatch` |

## Migration / Rollout

No migration required. Rebanadas: (1) use cases + providers, (2) router + agenda, (3) detalle + derivación, (4) observaciones en form. Rollback por commit; sin pérdida de datos.

## Open Questions

None.
