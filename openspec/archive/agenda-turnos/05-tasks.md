# 05-tasks.md — Desglose de Tareas: Agenda y Gestión de Turnos

**Change:** agenda-turnos
**Fase:** Tasks
**Fecha:** 2026-09-03
**Basado en:** [03-spec.md](./03-spec.md) (REQ-001..REQ-009) + [04-design.md](./04-design.md) (CONFIRMADO)
**Modo:** Strict TDD activo — `flutter test`. Estructura espejo `test/features/turnos/` ↔ `lib/features/turnos/`, siguiendo la convención de `test/features/consultas/`.

**Aclaración de nombres**: el pedido original menciona un "OverlapValidator". El nombre real fijado en [04-design.md §5](./04-design.md) es **`ValidateTurnoOverlapUseCase`** (clase con método `call(propuesto, existentes, {bufferMinutes = 0})`). Todas las tareas usan ese nombre.

**Orden de dependencias obligatorio**: Batch 1 (dominio) → Batch 2 (infra Hive) → Batch 3 (aplicación/use cases) → Batch 4 (UI) → Batch 5 (E2E). Cada batch tiene un gate de tests verdes antes de avanzar al siguiente.

Cada tarea de implementación sigue TDD estricto: primero el test (debe fallar/no compilar), después la implementación mínima para que pase.

---

## Estrategia de Entrega — Feature Branch Chain

**Nota de terminología**: lo solicitado (rama intermedia dedicada, sin merge directo a `main`, sub-ramas ordenadas y dependientes) corresponde técnicamente a **Feature Branch Chain**, no a "Stacked PRs a main" (esa variante sí integra cada slice directo en `main`). Se implementa como Feature Branch Chain por ser la que matchea el flujo pedido.

| Campo | Valor |
|---|---|
| Estrategia | Feature Branch Chain |
| Rama tracker | `feature/agenda-turnos` (creada desde `main`, PR tracker en modo draft/no-merge hasta que toda la cadena esté integrada) |
| Presupuesto por PR | 400 líneas (adiciones + eliminaciones), estricto |
| Regla de auto-split | Todo batch/sub-sección que proyecte >400 líneas se parte en sub-ramas hijas ordenadas cronológicamente, cada una con base en la rama del PR inmediatamente anterior |
| CI | Cada PR hijo corre `flutter test` de su propio alcance antes de mergear contra su padre; el tracker corre el gate completo (`flutter test test/features/turnos/`) recién al final de la cadena |

Convención de nombres de rama: `feature/agenda-turnos-NN-slug`, numeradas en orden estricto de merge (01, 02, 03...). Cada hija apunta como base a la rama de la hija anterior (no al tracker directamente, salvo la primera).

---

## Batch 1 — Dominio puro & Unit Tests

Sin dependencias de Hive/Flutter. 100% Dart puro, testeable en aislamiento.

### 1.1 Enum `TurnoEstado`
- [x] **T1.1.1** Escribir `test/features/turnos/domain/entities/turno_estado_test.dart`: cubrir las 25 combinaciones de la tabla de transiciones (§3.2 de 03-spec.md, REQ-004 Esc.4.1–4.4) vía `canTransitionTo`, más `toJson`/`fromJson`. Debe fallar (archivo no existe).
- [x] **T1.1.2** Implementar `lib/features/turnos/domain/entities/turno_estado.dart` (enum + `TurnoEstadoExtension.canTransitionTo`/`toJson`/`fromJson`) hasta que el test pase. **REQ-004**

### 1.2 Enum `ListaEsperaEstado`
- [x] **T1.2.1** Escribir `test/features/turnos/domain/entities/lista_espera_estado_test.dart`: valores `esperando`/`promovida`/`cancelada`, serialización `name`/`fromName`.
- [x] **T1.2.2** Implementar `lib/features/turnos/domain/entities/lista_espera_estado.dart` hasta pasar test. **REQ-005, REQ-007**

### 1.3 Excepciones de dominio
- [x] **T1.3.1** Escribir `test/features/turnos/domain/exceptions/turno_exceptions_test.dart`: cada excepción (`TurnoOverlapException`, `TurnoNotFoundException`, `VeterinarioNotFoundException`, `VeterinarioInactivoException`, `InvalidTurnoTransitionException`, `ListaEsperaEntryNotFoundException`) implementa `Exception` y expone sus campos (`message`/`turnoId`/`veterinarioId`/`desde`+`hasta`/`entryId`).
- [x] **T1.3.2** Implementar `lib/features/turnos/domain/exceptions/turno_exceptions.dart` hasta pasar test.

### 1.4 Entidad `Veterinario`
- [x] **T1.4.1** Escribir `test/features/turnos/domain/entities/veterinario_test.dart`: constructor válido, `Veterinario.create()` genera UUID v4 + `activo=true` + `fechaAlta`, `ArgumentError` si `nombre.trim().length < 2`, `copyWith`, `operator ==` por `id`.
- [x] **T1.4.2** Implementar `lib/features/turnos/domain/entities/veterinario.dart` hasta pasar test.

### 1.5 Entidad `ListaEsperaEntry`
- [x] **T1.5.1** Escribir `test/features/turnos/domain/entities/lista_espera_entry_test.dart`: constructor válido con/sin `veterinarioId`, `ListaEsperaEntry.create()` (estado inicial `esperando`, `fechaSolicitud=now`), `ArgumentError` si `motivo.length < 3` o `mascotaId` vacío, `copyWith`. **REQ-005**
- [x] **T1.5.2** Implementar `lib/features/turnos/domain/entities/lista_espera_entry.dart` hasta pasar test.

### 1.6 Entidad `Turno`
- [x] **T1.6.1** Escribir `test/features/turnos/domain/entities/turno_test.dart`: constructor válido, `Turno.create()` (estado default `pendiente`, UUID v4), `ArgumentError` si `motivo.length<3` / `fechaHoraFin` no posterior a `fechaHoraInicio` / `mascotaId` o `veterinarioId` vacíos, `copyWith`, `operator ==` por `id`. **REQ-001 (invariantes)**
- [x] **T1.6.2** Implementar `lib/features/turnos/domain/entities/turno.dart` hasta pasar test.

### 1.7 `ValidateTurnoOverlapUseCase` (validador de solapamiento puro)
- [x] **T1.7.1** Escribir `test/features/turnos/domain/usecases/validate_turno_overlap_usecase_test.dart` cubriendo:
  - Sin solapamiento (existentes en otro rango) → `false`
  - Intersección real → `true` (**REQ-001 Esc.1.2**)
  - Contiguos (`fin_A == inicio_B`) con `bufferMinutes=0` → `false` (**REQ-001 Esc.1.3 / REQ-009 Esc.9.1**)
  - Contiguos con `bufferMinutes=15` → `true` (**REQ-009 Esc.9.2**)
  - Lista de `existentes` vacía → `false`
  - Auto-exclusión: el caller ya excluyó el propio turno de `existentes` antes de invocar (**REQ-002 Esc.2.3**) — el test verifica que el uso caso no reintroduce ese filtro internamente.
  - Debe fallar (clase no existe).
- [x] **T1.7.2** Implementar `lib/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart` (`ValidateTurnoOverlapUseCase.call(...)`, ver fórmula exacta en 04-design.md §5) hasta pasar todos los casos. **REQ-001, REQ-002, REQ-009**

### Gate Batch 1
- [x] **T1.8** Ejecutar `flutter test test/features/turnos/domain/` — 100% verde antes de iniciar Batch 2.

---

## Batch 2 — Infraestructura Hive

Depende de Batch 1 (las Collections convierten desde/hacia las entidades de dominio).

### 2.1 Collections + adapters generados (`@HiveType`/`build_runner`)
- [x] **T2.1.1** Escribir `test/features/turnos/data/models/turno_collection_test.dart`: round-trip `fromEntity`/`toEntity`, campos nullables (`observaciones`, `fechaUltimaModificacion`).
- [x] **T2.1.2** Implementar `lib/features/turnos/data/models/turno_collection.dart` (`@HiveType(typeId: 5)`) hasta pasar test.
- [x] **T2.1.3** Correr `flutter pub run build_runner build --delete-conflicting-outputs` para generar `turno_collection.g.dart`; verificar `TurnoCollectionAdapter().typeId == 5`.
- [x] **T2.1.4** Escribir `test/features/turnos/data/models/veterinario_collection_test.dart`: round-trip `fromEntity`/`toEntity`.
- [x] **T2.1.5** Implementar `lib/features/turnos/data/models/veterinario_collection.dart` (`@HiveType(typeId: 4)`) hasta pasar test.
- [x] **T2.1.6** Generar `veterinario_collection.g.dart` vía build_runner; verificar `typeId == 4`.
- [x] **T2.1.7** Escribir `test/features/turnos/data/models/lista_espera_entry_collection_test.dart`: round-trip `fromEntity`/`toEntity`.
- [x] **T2.1.8** Implementar `lib/features/turnos/data/models/lista_espera_entry_collection.dart` (`@HiveType(typeId: 6)`) hasta pasar test.
- [x] **T2.1.9** Generar `lista_espera_entry_collection.g.dart` vía build_runner; verificar `typeId == 6`.

### 2.2 Wiring de `Hive.registerAdapter` + apertura de cajas tipadas
- [x] **T2.2.1** Escribir/extender test de wiring (ej. `test/core/database/hive_database_turnos_test.dart`) que invoque `openHiveDatabase()` sobre un Hive en tempDir y verifique `Hive.isAdapterRegistered(4)`, `(5)`, `(6)` == `true`, y que `veterinarios`/`turnos`/`lista_espera` abren como `Box<VeterinarioCollection>`/`Box<TurnoCollection>`/`Box<ListaEsperaEntryCollection>` (no `Box<Map>`).
- [x] **T2.2.2** Modificar `lib/core/database/isar_database.dart::openHiveDatabase()`: agregar `Hive.registerAdapter(VeterinarioCollectionAdapter())`/`TurnoCollectionAdapter()`/`ListaEsperaEntryCollectionAdapter()` + `Hive.openBox<T>(...)` tipado para las 3 cajas nuevas, **después** de las cajas existentes (`mascotas`/`propietarios`/`consultas`), sin modificar esas líneas (ADR-3). **REQ-001..REQ-009 (persistencia base)**

### 2.3 DAOs
- [x] **T2.3.1** Escribir `test/features/turnos/infrastructure/persistence/turnos_dao_test.dart`: `create`/`getById`/`getByRangoFecha` (incluye caso borde medianoche, **REQ-008 Esc.8.3**)/`getByVeterinario`/`getByMascotaId`/`update`, usando `Hive.init(tempDir)`.
- [x] **T2.3.2** Implementar `lib/features/turnos/infrastructure/persistence/turnos_dao.dart` (`TurnosDao`) hasta pasar test.
- [x] **T2.3.3** Escribir `test/features/turnos/infrastructure/persistence/veterinarios_dao_test.dart`: `create`/`getById`/`getAll({soloActivos})`/`update`/`deactivate`.
- [x] **T2.3.4** Implementar `lib/features/turnos/infrastructure/persistence/veterinarios_dao.dart` hasta pasar test.
- [x] **T2.3.5** Escribir `test/features/turnos/infrastructure/persistence/lista_espera_dao_test.dart`: `create`/`getById`/`getCandidatos({veterinarioId})` orden FIFO por `fechaSolicitud`/`marcarPromovida`/`cancelar`.
- [x] **T2.3.6** Implementar `lib/features/turnos/infrastructure/persistence/lista_espera_dao.dart` hasta pasar test.

### 2.4 Repositorios
- [x] **T2.4.1** Escribir `test/features/turnos/domain/repositories/i_veterinarios_repository_test.dart` + `test/features/turnos/infrastructure/repositories/veterinarios_repository_impl_test.dart`: conversión entity↔collection y delegación a `VeterinariosDao`.
- [x] **T2.4.2** Implementar `lib/features/turnos/domain/repositories/i_veterinarios_repository.dart` + `infrastructure/repositories/veterinarios_repository_impl.dart` hasta pasar test.
- [x] **T2.4.3** Escribir `test/features/turnos/infrastructure/repositories/lista_espera_repository_impl_test.dart`.
- [x] **T2.4.4** Implementar `lib/features/turnos/domain/repositories/i_lista_espera_repository.dart` + `infrastructure/repositories/lista_espera_repository_impl.dart` hasta pasar test.
- [x] **T2.4.5** Escribir `test/features/turnos/infrastructure/repositories/turnos_repository_impl_test.dart`, incluyendo la verificación defensiva de solapamiento antes de `create`/`update` (lanza `TurnoOverlapException` reutilizando `ValidateTurnoOverlapUseCase`, ver 04-design.md §8.5).
- [x] **T2.4.6** Implementar `lib/features/turnos/domain/repositories/i_turnos_repository.dart` + `infrastructure/repositories/turnos_repository_impl.dart` hasta pasar test. **REQ-001, REQ-002, REQ-008**

### 2.5 Seeding de desarrollo (mock de veterinarios para probar sin UI)
- [x] **T2.5.1** Escribir `test/core/database/dev_seed_test.dart`: el helper de seeding inserta 2–3 `VeterinarioCollection` de ejemplo si `veterinariosBox` está vacía, y es idempotente (no duplica si ya hay datos).
- [x] **T2.5.2** Implementar `lib/core/database/dev_seed.dart::seedVeterinariosIfEmpty(Box<VeterinarioCollection>)`, invocado condicionalmente tras `openHiveDatabase()` sólo bajo el flag `isDevelopment` ya usado en ADR-3, para permitir probar el flujo de turnos manualmente sin una UI de alta de veterinarios.

### Gate Batch 2
- [x] **T2.6** Ejecutar `flutter test test/features/turnos/infrastructure/ test/features/turnos/data/ test/core/database/` — 100% verde antes de Batch 3.

---

## Batch 3 — Capa de aplicación (Use Cases)

Depende de Batch 1 (dominio) y Batch 2 (repositorios reales, aunque los tests de este batch usan fakes/mocks de las interfaces, no Hive real).

### 3.1 `CreateTurnoUseCase`
- [x] **T3.1.1** Escribir `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` cubriendo Esc.1.1–1.5 (éxito, rechazo por solapamiento, contiguos OK, veterinario inexistente, mascota inexistente — nota: la validación de mascota puede delegarse a una verificación externa si `IVeterinariosRepository`/`ITurnosRepository` no conocen `MascotasDao`; documentar el fake usado) con fakes de `ITurnosRepository`/`IVeterinariosRepository`/`ValidateTurnoOverlapUseCase`. **REQ-001**
- [x] **T3.1.2** Implementar `lib/features/turnos/domain/usecases/create_turno_usecase.dart` hasta pasar test.

### 3.2 `RescheduleTurnoUseCase`
- [x] **T3.2.1** Escribir `test/features/turnos/domain/usecases/reschedule_turno_usecase_test.dart` cubriendo Esc.2.1–2.3 (éxito, rechazo por solapamiento contra otro turno, auto-exclusión del propio turno). **REQ-002**
- [x] **T3.2.2** Implementar `lib/features/turnos/domain/usecases/reschedule_turno_usecase.dart` hasta pasar test.

### 3.3 `CancelTurnoUseCase`
- [x] **T3.3.1** Escribir `test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart` cubriendo Esc.3.1–3.4 (cancelación válida desde `Pendiente`/`Confirmado`, rechazo por transición inválida desde estado terminal, generación de `PromocionPropuesta` con candidatos SIN auto-confirmar ninguno) con fake de `IListaEsperaRepository`. **REQ-003, REQ-006**
- [x] **T3.3.2** Implementar `lib/features/turnos/application/models/promocion_propuesta.dart` + `domain/usecases/cancel_turno_usecase.dart` (incluye `CancelTurnoResult`) hasta pasar test.
  - **Nota de alcance:** esta delegación implementó solo el cambio de estado a `Cancelado` + validación de estados terminales + identificación del espacio liberado (el `Turno` retornado ya expone `veterinarioId`/`fechaHoraInicio`/`fechaHoraFin`). `PromocionPropuesta`/`CancelTurnoResult`/`IListaEsperaRepository` quedaron explícitamente fuera y diferidos — ver 06-apply-progress.md §20.

### 3.4 `PromoteListaEsperaEntryUseCase`
- [x] **T3.4.1** Escribir `test/features/turnos/domain/usecases/promote_lista_espera_entry_usecase_test.dart` cubriendo Esc.7.1–7.2 (promoción manual exitosa, rechazo por hueco ya ocupado vía re-chequeo defensivo de `ValidateTurnoOverlapUseCase`). **REQ-007**
- [x] **T3.4.2** Implementar `lib/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart` hasta pasar test.

### 3.5 Casos de uso de consulta
- [x] **T3.5.1** Escribir `test/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase_test.dart` cubriendo Esc.8.1–8.4 (incluido, excluido, borde medianoche, rango vacío → lista vacía no-null). **REQ-008**
- [x] **T3.5.2** Implementar `lib/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart` (wrapper delegando a `ITurnosRepository.getTurnosByRangoFecha`) hasta pasar test.
- [x] **T3.5.3** Escribir `test/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase_test.dart` cubriendo matching inclusivo por `veterinarioId` (entries con ese id o sin preferencia — confirmado por el contrato real de `ListaEsperaRepositoryImpl` de Batch 2, no un filtro por franja horaria). **REQ-006**
- [x] **T3.5.4** Implementar `lib/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart` hasta pasar test.

### Gate Batch 3
- [x] **T3.6** Ejecutar `flutter test test/features/turnos/domain/usecases/` — 100% verde antes de Batch 4. **Cerrado (sub-rama 19, 2026-10-02): 41/41 tests passed — "All tests passed!" (34 previos de las sub-ramas 15/16/17/18 + 7 nuevos de esta sub-rama). Batch 3 completo (3.1–3.5). Ver 06-apply-progress.md §22.**

---

## Batch 4 — UI de calendario y listas

Depende de Batch 3 (casos de uso) y Batch 2 (providers necesitan DAOs/repos reales).

### 4.1 Providers Riverpod
- [x] **T4.1.1** Escribir `test/features/turnos/application/providers/turnos_provider_test.dart`: resolución DAO→repo→caso de uso con `ProviderContainer`, `StateProvider<PromocionPropuesta?>` inicia en `null`. **Alcance acotado decidido con el usuario (sub-rama 20, 2026-10-02): en vez de `StateProvider<PromocionPropuesta?>` (diferido junto con `CancelTurnoResult`/`listaEsperaNotifierProvider`/`agendaCalendarProvider` complejo) se cubrieron `selectedVeterinarioIdProvider`/`selectedDateProvider` — ver 06-apply-progress.md §23.**
- [x] **T4.1.2** Implementar `lib/features/turnos/application/providers/turnos_provider.dart` hasta pasar test.

### 4.2 Formulario de reserva de turno
- [x] **T4.2.1** Escribir widget test `test/features/turnos/presentation/pages/turno_form_page_test.dart`: dropdown de veterinario poblado desde `veterinariosActivosProvider`, selectores de fecha/hora, validación de `motivo`, submit invoca `CreateTurnoUseCase`, muestra mensaje ante `TurnoOverlapException`/`VeterinarioNotFoundException`. **REQ-001**
- [x] **T4.2.2** Implementar `lib/features/turnos/presentation/pages/turno_form_page.dart` hasta pasar test.
  - *Trabajo preparatorio (sub-rama 21, 2026-10-02): los 5 sub-widgets del formulario (`DatePickerField`, `TimeSlotPicker`, `VeterinarioDropdown`, `MascotaSelectorTile`, `MotivoConsultaInput`) ya están implementados y verdes en `lib/features/turnos/presentation/widgets/` con tests propios en `test/features/turnos/presentation/widgets/` (17/17).*
  - *Cerrado (sub-rama 22-turno-form-page, 2026-10-03): `TurnoFormPage` compuesta con los 5 sub-widgets + modo edición de solo-lectura (restricción real de `RescheduleTurnoUseCase`) + selector de mascota vía `showModalBottomSheet`. 8/8 tests nuevos verdes, 180/180 en `test/features/turnos/` (sin regresión). Ver 06-apply-progress.md §25.*

### 4.3 Vista de agenda (diario/semanal/mensual)
- [x] **T4.3.1** Escribir widget test `test/features/turnos/presentation/pages/agenda_page_test.dart`: consulta `turnosByRangoFechaProvider`, agrupación client-side por día en vista "diario" (**REQ-008**), cambio a vista semanal/mensual reagrupa localmente sin nueva llamada a Hive. **Nota de desviación (sub-rama 24): el cambio de vista SÍ dispara una nueva consulta al provider (parámetro de family distinto); la re-agrupación local aplica sobre la lista ya traída — ver 06-apply-progress.md §28.2.**
- [x] **T4.3.2** Implementar `lib/features/turnos/presentation/pages/agenda_page.dart` + lógica de agrupación client-side (ej. `presentation/widgets/agenda_grouping.dart`) hasta pasar test.
  - *Trabajo preparatorio (sub-rama 23-agenda-grouping, 2026-10-03): `groupTurnosByHora`/`groupTurnosByDia` (funciones puras, sin Flutter/Riverpod/Hive) ya están implementadas y verdes en `lib/features/turnos/presentation/helpers/agenda_grouping.dart` (corrección de ubicación respecto a la sugerencia original de `presentation/widgets/`, ver 06-apply-progress.md §26) con tests propios en `test/features/turnos/presentation/helpers/` (8/8). T4.3.1/T4.3.2 NO se marcan `[x]` todavía — atadas a `AgendaPage` completa, sub-rama `24-agenda-page`.*
  - *Cerrado (sub-rama 24-agenda-page, 2026-11-02): `AgendaPage` con vistas diaria/semanal/mensual (`SegmentedButton`), agrupación client-side vía `groupTurnosByHora`/`groupTurnosByDia`, filtrado por veterinario (`selectedVeterinarioIdProvider` + `VeterinarioDropdown`), navegación de período anterior/siguiente sobre `selectedDateProvider` y FAB hacia `TurnoFormPage`. 5/5 tests nuevos verdes, **193/193 en `test/features/turnos/`** (sin regresión; incluye el fix test-only del helper AM/PM de `turno_form_page_test.dart`, ver 06-apply-progress.md §27). Cierre documentado en 06-apply-progress.md §28.*

### 4.4 Panel de lista de espera con promoción de un clic
- [x] **T4.4.1** Escribir widget test `test/features/turnos/presentation/widgets/lista_espera_panel_test.dart`: muestra la `PromocionPropuesta` activa tras cancelar un turno (candidatos en orden FIFO), botón "Promover" invoca `PromoteListaEsperaEntryUseCase` una sola vez por clic y **nunca automáticamente** (ADR-2, **REQ-007**), limpia la propuesta tras éxito o al descartarla manualmente.
- [x] **T4.4.2** Implementar `lib/features/turnos/presentation/widgets/lista_espera_panel.dart` hasta pasar test.
  - *Cerrado (sub-rama 25-lista-espera-panel, 2026-11-02): `ListaEsperaPanel` + `ListaEsperaTile` + diálogo de confirmación explícita (`dialogo_confirmar_promocion`) — la promoción solo se invoca tras "Promover" + "Confirmar" del operador, nunca automáticamente. Incluye el cierre del diferido de §20.3/§23: `PromocionPropuesta` implementada en `lib/features/turnos/application/models/promocion_propuesta.dart` y `promocionPropuestaProvider` (`StateProvider<PromocionPropuesta?>`) agregado a `turnos_provider.dart`. 8/8 tests nuevos verdes. Ver 06-apply-progress.md §29.*

### Gate Batch 4
- [x] **T4.5** Ejecutar `flutter test test/features/turnos/presentation/ test/features/turnos/application/` — 100% verde antes de Batch 5. **✅ CERRADO (2026-11-02): 51/51 verde — "All tests passed!" (ver 06-apply-progress.md §29.4).**

---

## Batch 5 — Pruebas de integración E2E

Depende de todos los batches anteriores.

- [x] **T5.1** Escribir `test/features/turnos/integration/turnos_flow_integration_test.dart` (patrón de `test/features/consultas/integration/historia_clinica_integration_test.dart`, con `Hive.init(tempDir)` + `runAsync` para I/O real) cubriendo el flujo completo:
  1. Agendar un turno vía `TurnoFormPage` (**REQ-001**)
  2. Intentar agendar un turno duplicado en el mismo horario/veterinario → rechazo visible por solapamiento (**REQ-001 Esc.1.2**)
  3. Cancelar el turno original vía la UI (**REQ-003**)
  4. Verificar que aparece la propuesta de promoción en `ListaEsperaPanel` (**REQ-006**)
  5. Promover con un clic y verificar que el nuevo `Turno` persiste en `turnosBox` y la `ListaEsperaEntry` queda `promovida` (**REQ-007**)
  **✅ CERRADO (2026-11-06): `turnos_flow_integration_test.dart` — 1/1 E2E verde (5 pasos, Hive real, tempDir dentro del proyecto). Ver 06-apply-progress.md §30.**
- [x] **T5.2** Ajustar wiring/seeding si hace falta para que el test corra con Hive en tempDir, reutilizando el helper de seeding de **T2.5.2** para tener al menos 1 veterinario disponible sin UI de alta.
  **✅ CERRADO (2026-11-06): reutiliza `seedVeterinariosIfEmpty` (T2.5.2) + `Hive.init` sobre `build/test_hive_e2e/` (dentro del proyecto, no en TEMP del sistema).**
- [x] **T5.3** Ejecutar `flutter test test/features/turnos/` (todas las capas) — 100% verde antes de `sdd-verify`.
  **✅ CERRADO (2026-11-06): 205/205 — "All tests passed!" (gate final T5.3). Listo para `sdd-verify`.**

### Enmienda post-verify — REQ-006 Esc.6.2 (`Confirmado → Ausente`)

- [x] **T5.4** Escribir `test/features/turnos/domain/usecases/mark_turno_ausente_usecase_test.dart` cubriendo Esc.6.2 (Confirmado → Ausente, propuesta con candidatos FIFO, sin auto-promoción, turno inexistente, rechazo y no-mutación desde `Pendiente`/terminales). **REQ-006, REQ-004, REQ-007**
  **✅ CERRADO (2026-11-06): RED por compilación (`MarkTurnoAusenteUseCase` inexistente) → 10/10 verde.**
- [x] **T5.5** Implementar `lib/features/turnos/application/models/mark_turno_ausente_result.dart` + `lib/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart` + `markTurnoAusenteUseCaseProvider` en `turnos_provider.dart` hasta pasar test.
  **✅ CERRADO (2026-11-06): espejo de `CancelTurnoUseCase`; NO crea turnos ni promueve (ADR-2).**
- [x] **T5.6** Cablear `AgendaPage` (`btn_marcar_ausente_<id>`, solo si `canTransitionTo(ausente)`) → publicar `promocionPropuestaProvider`, y agregar widget test en `agenda_page_test.dart` (Confirmado muestra la acción y la propuesta; Pendiente no la muestra). **REQ-006 Esc.6.2, REQ-007**
  **✅ CERRADO (2026-11-06): RED por `Found 0 widgets with key [<'btn_marcar_ausente_t2'>]` → 7/7 del archivo. Gate: 217/217 en `test/features/turnos/`. Ver 06-apply-progress.md §31.**

---

## Estimación de Líneas de Código (LOC) por Batch

Calibrado contra archivos reales de `lib/features/consultas/` (ver referencias). Estimación = producción + tests, aproximada.

| Batch | Archivos clave (referencia de calibración) | LOC prod. aprox. | LOC tests aprox. | **Total aprox.** |
|---|---|---|---|---|
| **1 — Dominio puro** | `turno.dart`(~160, cf. `consulta.dart`~140) + `veterinario.dart`(~70) + `lista_espera_entry.dart`(~70) + `turno_estado.dart`(~70, cf. `consulta_estado.dart`~55) + `lista_espera_estado.dart`(~20) + `turno_exceptions.dart`(~60) + `validate_turno_overlap_usecase.dart`(~50) | ~500 | ~750 | **~1250** |
| **2 — Infra Hive** | 3 Collections(~380, cf. `consulta_collection.dart`~180) + 3 `.g.dart` generados(~270, cf. `consulta_collection.g.dart`~80) + wiring(~30) + 3 DAOs(~230, cf. `consultas_dao.dart`~80) + 3 repos(~250, cf. `consultas_repository_impl.dart`~100) + seed(~40) | ~1200 | ~1030 | **~2230** |
| **3 — Use Cases** | 6 casos de uso(~320 total, ~50-70 c/u) | ~320 | ~670 | **~990** |
| **4 — UI** | form(~350, cf. `consulta_form_page.dart`~380) + agenda(~300) + panel(~150) + provider(~90, cf. `consultas_provider.dart`~60) | ~890 | ~640 | **~1530** |
| **5 — E2E** | 1 test de integración (cf. `historia_clinica_integration_test.dart`~330, flujo más largo con 5 pasos) | 0 (ajustes menores) | ~380 | **~380** |
| **TOTAL** | | ~2910 | ~3470 | **~6380** |

---

## Cadena de PRs (Feature Branch Chain, presupuesto estricto 400 líneas)

**LOC total estimado**: ~6380 líneas (producción + tests). Con presupuesto estricto de 400/PR, los cortes por sub-sección usados en la iteración anterior (~600–890 LOC cada uno) NO alcanzan — se subdividen más fino. Resultado: **25 PRs hijos** + 1 PR tracker (draft).

| # | Rama (`feature/agenda-turnos-NN-slug`) | Base | Contenido | LOC aprox. | Gate |
|---|---|---|---|---|---|
| 01 | `01-enums-excepciones` | tracker | §1.1 `TurnoEstado` + §1.2 `ListaEsperaEstado` + §1.3 excepciones | ~230 | — |
| 02 | `02-entidad-veterinario` | 01 | §1.4 `Veterinario` | ~160 | — |
| 03 | `03-entidad-lista-espera` | 02 | §1.5 `ListaEsperaEntry` | ~160 | — |
| 04 | `04-entidad-turno` | 03 | §1.6 `Turno` | ~340 | — |
| 05 | `05-validador-solapamiento` | 04 | §1.7 `ValidateTurnoOverlapUseCase` | ~270 | **T1.8** (`test/features/turnos/domain/`) |
| 06 | `06-collection-turno` | 05 | §2.1 `TurnoCollection` + adapter generado | ~270* | — |
| 07 | `07-collection-veterinario` | 06 | §2.1 `VeterinarioCollection` + adapter generado | ~180* | — |
| 08 | `08-collection-lista-espera` | 07 | §2.1 `ListaEsperaEntryCollection` + adapter generado | ~180* | — |
| 09 | `09-wiring-hive` | 08 | §2.2 `registerAdapter`+`openBox` tipado (3 cajas) en `openHiveDatabase()` | ~150 | — |
| 10 | `10-dao-turnos` | 09 | §2.3 `TurnosDao` (incluye borde medianoche REQ-008 Esc.8.3) | ~230 | — |
| 11 | `11-dao-veterinarios-lista-espera` | 10 | §2.3 `VeterinariosDao` + `ListaEsperaDao` | ~340 | — |
| 12 | `12-repo-veterinarios-lista-espera` | 11 | §2.4 `IVeterinariosRepository`/impl + `IListaEsperaRepository`/impl | ~350 | — |
| 13 | `13-repo-turnos` | 12 | §2.4 `ITurnosRepository`/impl (con verificación defensiva de solapamiento) | ~300 | — |
| 14 | `14-seed-dev` | 13 | §2.5 seeding de veterinarios de desarrollo | ~80 | **T2.6** (`test/features/turnos/infrastructure/`, `data/`, `test/core/database/`) |
| 15 | `15-usecase-create-turno` | 14 | §3.1 `CreateTurnoUseCase` | ~220 | — |
| 16 | `16-usecase-reschedule-turno` | 15 | §3.2 `RescheduleTurnoUseCase` | ~180 | — |
| 17 | `17-usecase-cancel-turno` | 16 | §3.3 `CancelTurnoUseCase` + `PromocionPropuesta` | ~250 | — |
| 18 | `18-usecase-promote-lista-espera` | 17 | §3.4 `PromoteListaEsperaEntryUseCase` | ~150 | — |
| 19 | `19-usecases-consulta` | 18 | §3.5 `GetTurnosByRangoFechaUseCase` + `GetPromotableListaEsperaEntriesUseCase` | ~220 | **T3.6 ✅ CERRADO** (`test/features/turnos/domain/usecases/` — 41/41 verde) |
| 20 | `20-providers-riverpod` | 19 | §4.1 `turnos_provider.dart` | ~150 | — |
| 21 | `21-widgets-form-inputs` | 20 | Sub-widgets del formulario (selector veterinario, date/time picker) usados por §4.2 | ~280 | — |
| 22 | `22-turno-form-page` | 21 | §4.2 `TurnoFormPage` (composición + validación + submit) | ~300 (real ~540, size:exception aceptado) | — |
| 23 | `23-agenda-grouping` | 22 | §4.3 lógica pura de agrupación client-side (diario/semanal/mensual) | ~200 | — |
| 24 | `24-agenda-page` | 23 | §4.3 `AgendaPage` (widget que consume el provider + grouping) | ~300 (real ~590, candidato a `size:exception`, ver 06-apply-progress.md §28.6) | — |
| 25 | `25-lista-espera-panel` | 24 | §4.4 `ListaEsperaPanel` (promoción de un clic, ADR-2/REQ-007) + `PromocionPropuesta`/provider (diferidos de §20.3/§23) | ~300 (real ~470, candidato a `size:exception`, ver 06-apply-progress.md §29.7) | **T4.5 ✅ CERRADO** (`test/features/turnos/presentation/`, `application/` — 51/51 verde) |
| 26 | `26-e2e-flujo-completo` | 25 | Batch 5 completo: T5.1–T5.3, flujo Agendar→Duplicar→Cancelar→Promover | ~380 | **T5.3** (`test/features/turnos/` completo) → gate final antes de `sdd-verify` |

\* LOC de `*_collection.dart` incluye el archivo `@HiveType` escrito a mano; el `.g.dart` generado por `build_runner` se anexa al mismo PR (es parte indivisible del mismo work unit) pero es candidato natural a `size:exception` si un reviewer lo excluye del conteo por ser código generado — dejar constancia en la descripción del PR.

### Diagrama de dependencias (extracto, cadena completa es lineal 01→26)

```text
main
 └── feature/agenda-turnos          ← tracker (draft, no-merge)
      └── 01-enums-excepciones
           └── 02-entidad-veterinario
                └── 03-entidad-lista-espera
                     └── 04-entidad-turno
                          └── 05-validador-solapamiento  (gate T1.8)
                               └── 06-collection-turno
                                    └── ... (07 → 25, lineal) ...
                                         └── 26-e2e-flujo-completo  (gate final)
                                              └── merge tracker → main
```

### Reglas de ejecución de la cadena

- Cada PR hijo corre `flutter test` acotado a su propio alcance (no el suite completo) antes de mergear contra su padre — salvo los PRs marcados con **Gate**, que corren el alcance del batch completo.
- Tras mergear un PR hijo contra su padre, la siguiente rama de la cadena se retargetea/rebasea para que GitHub muestre solo el diff de su propio slice (regla dura de la skill `chained-pr`).
- El PR tracker (`feature/agenda-turnos` → `main`) permanece en draft/no-merge hasta que el PR #26 (gate final E2E) esté mergeado contra su padre.
- Ningún PR individual de esta tabla supera 400 líneas estimadas; si la implementación real excede el estimado en >20%, ese PR se re-divide antes de abrir la revisión (no se solicita `size:exception` salvo para los `.g.dart` señalados).

---

## Riesgos para `sdd-apply`

- Los tres `.g.dart` generados (PRs 06–08) infuflan el diff medido por GitHub aunque no requieran revisión humana línea por línea — documentar esto en cada PR para que el reviewer no cuente ese código contra el presupuesto de 400.
- T3.1.1 depende de cómo `CreateTurnoUseCase` valida `mascotaId` (Esc.1.5): el diseño (04-design.md §6.1) no inyecta un repositorio de mascotas explícito — a resolver en la implementación (posible dependencia cruzada con `features/mascotas`, fuera del scope original de `turnos`). Esto cae en el PR 15.
- El matching de "candidata compatible" en `GetPromotableListaEsperaEntriesUseCase` (T3.5.3, PR 19) se basa en una asunción de diseño no cerrada (04-design.md §10, Riesgo #3) — si el test unitario revela un comportamiento distinto al esperado por el usuario, puede requerir volver a `sdd-design`.
- La cadena es estrictamente lineal (26 PRs en serie) — cualquier retrabajo en un PR temprano (ej. PR 04, `Turno`) obliga a rebasear los 22 PRs posteriores. Si el equipo prioriza velocidad sobre presupuesto estricto, una alternativa es relajar el límite a `size:exception` para 3-4 PRs puntuales (los marcados ~300-350 LOC que rozan el límite) y reducir la cadena a ~15 PRs.
