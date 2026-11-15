# Tasks: Clientes y Mascotas v1

**Change**: clientes-mascotas-v1
**Basado en**: `01-proposal.md`, `02-specs.md`, `03-design.md`
**Estrategia**: rebanadas verticales / PRs encadenados

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 600–850 |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR 1 → PR 2 → PR 3 → PR 4 |
| Delivery strategy | ask-on-risk |
| Chain strategy | stacked-to-main |

```text
Decision needed before apply: Yes
Chained PRs recommended: Yes
Chain strategy: stacked-to-main
400-line budget risk: High
```

### Suggested Work Units

| Unit | Goal | Likely PR | Base / depends on |
|------|------|-----------|-------------------|
| 1 | Dominio: `VisitaCliente` + agregación pura | PR 1 | master |
| 2 | Provider Riverpod del historial | PR 2 | PR 1 mergeado |
| 3 | Card de historial + integración en ficha | PR 3 | PR 2 mergeado |
| 4 | Terminología "Cliente" + navegación cruzada | PR 4 | PR 3 mergeado |

## Slice 1 — PR 1: Dominio (agregación pura)

- [x] 1.1 Crear `enum TipoVisitaCliente { turno, consulta }` y `VisitaCliente` (id, tipo, fecha, mascotaId, mascotaNombre, titulo, estado, referenciaId) en `lib/features/mascotas/domain/models/visita_cliente.dart`.
- [x] 1.2 Crear `GetHistorialVisitasClienteUseCase` con `IMascotasRepository`, `ITurnosRepository` e `IConsultasRepository`; `call(propietarioId)` recorre todas las mascotas (activas e inactivas).
- [x] 1.3 Normalizar: turnos (incluye cancelados, `estado` visible) y consultas activas; `titulo = nombreVacuna ?? motivo` en vacunación; dedupe `'${tipo.name}:$id'`; orden fecha DESC y desempate por `tipo.name`, `id`.
- [x] 1.4 Tests en `test/features/mascotas/domain/usecases/get_historial_visitas_cliente_usecase_test.dart`: multi-mascota, mascota inactiva, consulta `activa=false` excluida, orden DESC, dedupe (REQ-050/051/052).

**Verify**: `flutter test test/features/mascotas/domain/usecases/get_historial_visitas_cliente_usecase_test.dart`

## Slice 2 — PR 2: Provider del historial

- [x] 2.1 Agregar `getHistorialVisitasClienteUseCaseProvider` en `lib/features/mascotas/presentation/providers/propietarios_provider.dart` (repos de mascotas, turnos y consultas).
- [x] 2.2 Agregar `historialVisitasClienteProvider = FutureProvider.autoDispose.family<List<VisitaCliente>, String>`.
- [x] 2.3 Tests con `ProviderContainer` y repos fake en `test/features/mascotas/presentation/providers/propietarios_provider_test.dart`: data, error y cliente vacío (REQ-053).

**Verify**: `flutter test test/features/mascotas/presentation/providers/propietarios_provider_test.dart`

## Slice 3 — PR 3: Card de historial e integración

- [x] 3.1 Crear `lib/features/mascotas/presentation/widgets/historial_visitas_card.dart` con `VeteCard`: loading, error con reintento, vacío "Sin visitas registradas" y lista (fecha, mascota, tipo, estado).
- [x] 3.2 Navegación: turno → `context.push('/agenda/${referenciaId}')`; consulta → `Navigator.push` a `ConsultaDetailPage(consultaId: ...)`; acceso a mascota → `context.push('/mascotas/$mascotaId')`.
- [x] 3.3 Insertar la card en `propietario_detail_page.dart` después de `_MascotasAsociadasCard`.
- [x] 3.4 Tests en `test/features/mascotas/presentation/widgets/historial_visitas_card_test.dart`: los 4 estados y las 3 navegaciones.

**Verify**: `flutter test test/features/mascotas/presentation/widgets/historial_visitas_card_test.dart`

## Slice 4 — PR 4: Terminología "Cliente" y navegación cruzada

- [x] 4.1 Cambiar labels visibles a "Cliente(s)" en `app_router.dart` (nav), `propietarios_page.dart`, `propietario_form_page.dart` y `propietario_detail_page.dart`; conservar rutas `/propietarios*`.
- [x] 4.2 En `mascota_detail_page.dart`, rotular `_PropietarioSection` como "Cliente" y dejar "Ver perfil completo" → `/propietarios/:id`; verificar acceso a Historia Clínica.
- [x] 4.3 Revisar strings de dueño en `mascotas_page.dart` y `mascota_form_page.dart` (REQ-006/018).
- [x] 4.4 Tests de labels y regresión de rutas en `propietario_detail_page_test.dart`, `mascota_detail_page_test.dart`, `mascotas_page_test.dart` y `propietarios_page_test.dart`.

**Verify**: `flutter test test/features/mascotas/presentation/pages`

## Cierre

- [ ] 5.1 `flutter analyze` sin warnings nuevos.
- [ ] 5.2 `flutter test` en verde antes del último PR.
