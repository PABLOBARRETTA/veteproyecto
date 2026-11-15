# Design: Clientes y Mascotas v1

**Change**: clientes-mascotas-v1
**Basado en**: `01-proposal.md`, `02-specs.md`
**Depende de**: `ITurnosRepository.getTurnosByMascotaId`, `IConsultasRepository.getByMascotaId`, `IMascotasRepository.getByPropietarioId` (ya implementados)

## Technical Approach

Historial derivado en dominio puro: un `GetHistorialVisitasClienteUseCase` recibe los tres repositorios, obtiene todas las mascotas del cliente (incluidas inactivas), agrega turnos y consultas activas por mascota, normaliza a `VisitaCliente`, deduplica y ordena por fecha descendente. No hay cambios de esquema ni migración. La UI incorpora la card en `propietario_detail_page` y unifica strings visibles a "Cliente" sin renombrar clases ni rutas. Riverpod expone el resultado como `FutureProvider.autoDispose.family`.

## Architecture Decisions

| Decisión | Alternativas | Elección / rationale |
|----------|--------------|----------------------|
| Agregación en caso de uso puro | Lógica en provider o widget | Testeable sin Flutter; reutilizable por PDF/reportes futuros |
| Modelo `VisitaCliente` normalizado | Lista heterogénea de `Turno`/`Consulta` | La UI no ramifica por tipo; navegación vía `referenciaId` |
| Incluir mascotas inactivas | Solo mascotas activas | `getByPropietarioId` ya devuelve todas; el historial no debe perderse |
| Incluir turnos cancelados | Excluirlos | Historial completo; el estado "Cancelado" comunica el resultado |
| Consultas solo activas | Incluir soft-deleted | `getByMascotaId` ya filtra `activa==true`; consistente con timeline clínico |
| Strings "Cliente" sin renombrar dominio | Refactor masivo a `Cliente` | Evita migración y ruptura de rutas/repos; el cambio es de presentación |
| Consulta detalle vía `Navigator.push` | Nueva ruta `/consultas/:id` | `ConsultaDetailPage` no tiene ruta; `HistoriaClinicaPage` ya lo abre así |
| Turno detalle vía `go_router` | Push directo | Ya existe `/agenda/:id` (`TurnoDetailPage`) |

## Data Flow

```
Hive 'mascotas' ──→ IMascotasRepository.getByPropietarioId(clienteId)
                                  │  (todas, activas e inactivas)
                                  ▼
Hive 'turnos'   ──→ ITurnosRepository.getTurnosByMascotaId(id) ──┐
                                                                  ├─→ GetHistorialVisitasClienteUseCase
Hive 'consultas'──→ IConsultasRepository.getByMascotaId(id) ─────┘        │ normaliza + dedupe + sort
                                                                          ▼
                                                     historialVisitasClienteProvider(clienteId)
                                                                          ▼
                                        PropietarioDetailPage → _HistorialVisitasCard
```

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/features/mascotas/domain/models/visita_cliente.dart` | Create | DTO normalizado de visita |
| `lib/features/mascotas/domain/usecases/get_historial_visitas_cliente_usecase.dart` | Create | Agregación, dedupe y orden |
| `lib/features/mascotas/presentation/providers/propietarios_provider.dart` | Modify | `historialVisitasClienteProvider` + use case provider |
| `lib/features/mascotas/presentation/widgets/historial_visitas_card.dart` | Create | Card con loading/error/empty/lista |
| `lib/features/mascotas/presentation/pages/propietario_detail_page.dart` | Modify | Inserción de card y títulos "Cliente" |
| `lib/features/mascotas/presentation/pages/{mascotas,propietarios,mascota_detail}_page.dart`, `propietario_form_page.dart`, `mascota_form_page.dart` | Modify | Strings visibles "Cliente" |
| `lib/core/router/app_router.dart` | Modify | Label de navegación "Clientes" (rutas intactas) |
| `test/features/mascotas/**` | New/Modify | Use case, provider y widgets |

## Interfaces / Contracts

```dart
enum TipoVisitaCliente { turno, consulta }

class VisitaCliente {
  final String id;                 // id del turno o consulta
  final TipoVisitaCliente tipo;
  final DateTime fecha;
  final String mascotaId;
  final String mascotaNombre;
  final String titulo;             // motivo del turno / motivo o vacuna
  final String estado;             // label visible ya resuelto
  final String referenciaId;       // id para navegar al detalle origen
}

class GetHistorialVisitasClienteUseCase {
  GetHistorialVisitasClienteUseCase(
    this._mascotas,
    this._turnos,
    this._consultas,
  );

  Future<List<VisitaCliente>> call(String propietarioId);
}
```

Reglas: clave de dedupe `'${tipo.name}:$id'`; orden por `fecha` DESC y desempate por `tipo.name` e `id` para resultados deterministas. `titulo` usa `nombreVacuna ?? motivo` en consultas de vacunación, igual que `TimelineEntryCard`. Si una mascota falla al consultarse, se propaga el error (el provider expone estado de error con reintento).

## Testing Strategy

| Layer | What to Test | Approach |
|-------|--------------|----------|
| Unit | Agregación de 2+ mascotas, inclusión de inactivas, exclusión de consultas inactivas | Fakes en `test/features/mascotas/domain/usecases/` |
| Unit | Orden DESC, desempate y dedupe `(tipo,id)` | Casos con fechas iguales y fuentes repetidas |
| Provider | `historialVisitasClienteProvider` con repos fake | `ProviderContainer` en `propietarios_provider_test.dart` |
| Widget | Card: loading, error/reintento, vacío, navegación a turno/consulta/mascota | `historial_visitas_card_test.dart` |
| Widget | Títulos y labels "Cliente" sin romper keys existentes | Extender `propietario_detail_page_test.dart` |
| Regression | Rutas `/propietarios*`, `/mascotas*` y `/agenda/:id` intactas | Tests de navegación existentes |

## Migration / Rollout

No requiere migración: sin cambios de esquema, entidades persistidas ni rutas. El rollback son los commits por rebanada y no pierde datos.

## Open Questions

- [ ] ¿Los turnos cancelados deben mostrarse por defecto o requerir un filtro? (v1: se muestran con estado "Cancelado")
- [ ] ¿El historial debe paginar cuando un cliente acumula cientos de visitas? (v1: lista completa, con `ListView` no scrollable dentro de la ficha)
