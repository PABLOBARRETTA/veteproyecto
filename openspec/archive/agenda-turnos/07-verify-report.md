# 07-verify-report.md — Verificación completa: Agenda y Gestión de Turnos

**Change:** agenda-turnos
**Fase:** Verify
**Alcance:** Batch 1 → Batch 5 + enmienda §31 (REQ-006 Esc.6.2) — sub-ramas 01 a 26 + amendment post-verify.
**Fecha:** 2026-11-07
**Modo:** Strict TDD (`flutter test`)
**Basado en:** [03-spec.md](./03-spec.md) + [04-design.md](./04-design.md) + [05-tasks.md](./05-tasks.md) + [06-apply-progress.md](./06-apply-progress.md) (incluye §31)

---

## Verification Report

**Change**: agenda-turnos
**Version**: spec 2026-09-03 (REQ-001..REQ-009)
**Mode**: Strict TDD

### Completeness
| Metric | Value |
|--------|-------|
| Tasks total | 69 |
| Tasks complete | 69 |
| Tasks incomplete | 0 |

> Trazabilidad: 69 tareas `[x]`. La enmienda §31 de `06-apply-progress.md` agregó T5.4–T5.6 para cerrar el gap spec→tasks que el verify anterior detectó en REQ-006 Esc.6.2.

### Build & Tests Execution
**Build / Type-check**: ✅ Passed — `flutter analyze` sin errores (3 warnings + 3 infos, todos preexistentes y ajenos a la enmienda).

```text
flutter analyze
Analyzing veteproyecto...
  3 warnings, 3 infos, 0 errors
flutter : 6 issues found. (ran in 8.9s)
```

**Tests**: ✅ 217 passed / ❌ 0 failed / ⚠️ 0 skipped (suite del change)

```text
flutter test test/features/turnos/ --reporter compact
01:58 +217: All tests passed!

flutter test test/features/turnos/ --coverage --reporter compact
01:47 +217: All tests passed!   # coverage/lcov.info generado
```

**Regresión (módulos preexistentes)**:
```text
flutter test test/core/database/ --reporter compact     → +6: All tests passed!   (incluye hive_database_turnos_test.dart)
flutter test test/features/consultas/ --reporter compact → +74: All tests passed!
flutter test test/features/mascotas/ --reporter compact  → +33 -9: Some tests failed. (9 fallas preexistentes, ver WARNING #5)
```

**Coverage**: 90.45% incluyendo `.g.dart`; **95.66% excluyendo generados** / sin threshold configurado → ✅ Above (sin threshold)

### Spec Compliance Matrix
| Requirement | Scenario | Test | Result |
|-------------|----------|------|--------|
| REQ-001 | Esc.1.1 Creación exitosa sin conflictos | `create_turno_usecase_test.dart > crea el turno en estado Pendiente y lo persiste con id único` / `... > el turno queda recuperable vía getTurnosByRangoFecha` | ✅ COMPLIANT |
| REQ-001 | Esc.1.2 Rechazo por solapamiento estricto | `create_turno_usecase_test.dart > lanza TurnoOverlapException y NO persiste si hay intersección real` | ✅ COMPLIANT |
| REQ-001 | Esc.1.3 Turnos contiguos no solapan | `create_turno_usecase_test.dart > crea el turno cuando fin_A == inicio_B (ambos coexisten)` | ✅ COMPLIANT |
| REQ-001 | Esc.1.4 Veterinario inexistente | `create_turno_usecase_test.dart > lanza VeterinarioNotFoundException y NO persiste ningún turno` | ✅ COMPLIANT |
| REQ-001 | Esc.1.5 Mascota inexistente | `create_turno_usecase_test.dart > valida la mascota antes de comprobar solapamientos` | ✅ COMPLIANT |
| REQ-002 | Esc.2.1 Reprogramación exitosa | `reschedule_turno_usecase_test.dart > actualiza fechaHoraInicio/fechaHoraFin y queda recuperable en el nuevo rango` | ✅ COMPLIANT |
| REQ-002 | Esc.2.2 Rechazo por solapamiento contra otro turno | `reschedule_turno_usecase_test.dart > lanza TurnoOverlapException y conserva el horario original` | ✅ COMPLIANT |
| REQ-002 | Esc.2.3 Auto-exclusión del propio turno | `reschedule_turno_usecase_test.dart > reprogramar sin cambiar de franja no se auto-rechaza por solapamiento` / `... > un horario que se superpone únicamente consigo mismo no se auto-rechaza` | ✅ COMPLIANT |
| REQ-003 | Esc.3.1 Cancelación desde Pendiente | `cancel_turno_usecase_test.dart > Esc.3.1 ... > cambia el estado a Cancelado y persiste` | ✅ COMPLIANT |
| REQ-003 | Esc.3.2 Cancelación desde Confirmado | `cancel_turno_usecase_test.dart > Esc.3.2 ... > cambia el estado a Cancelado y persiste` | ✅ COMPLIANT |
| REQ-003 | Esc.3.3 Rechazo desde estado terminal | `cancel_turno_usecase_test.dart > lanza InvalidTurnoTransitionException si el turno está Atendido y conserva su estado` | ✅ COMPLIANT |
| REQ-003 | Esc.3.4 Cancelación NO auto-confirma lista de espera | `cancel_turno_usecase_test.dart > consulta candidatos del veterinario liberado y arma la propuesta` + `promote_lista_espera_entry_usecase_test.dart > sin invocar el caso de uso, nada cambia...` + E2E paso 4 | ✅ COMPLIANT |
| REQ-004 | Esc.4.1 Pendiente → Confirmado | `turno_estado_test.dart > canTransitionTo cubre las 25 combinaciones de la tabla de transiciones` | ✅ COMPLIANT |
| REQ-004 | Esc.4.2 Confirmado → Atendido | `turno_estado_test.dart > canTransitionTo cubre las 25 combinaciones de la tabla de transiciones` | ✅ COMPLIANT |
| REQ-004 | Esc.4.3 Pendiente → Atendido (salto inválido) | `turno_estado_test.dart > canTransitionTo cubre las 25 combinaciones de la tabla de transiciones` | ✅ COMPLIANT |
| REQ-004 | Esc.4.4 Salida desde estado terminal | `turno_estado_test.dart > estados terminales (Cancelado/Atendido/Ausente) no permiten ninguna transición saliente` | ✅ COMPLIANT |
| REQ-005 | Esc.5.1 Alta exitosa de entrada en lista de espera | `lista_espera_entry_test.dart > ListaEsperaEntry.create() inicia en esperando con fechaSolicitud=now` + `lista_espera_repository_impl_test.dart > crea una entry y la recupera convertida a entity` | ✅ COMPLIANT |
| REQ-006 | Esc.6.1 Propuesta generada tras cancelación | `cancel_turno_usecase_test.dart > consulta candidatos del veterinario liberado y arma la propuesta` + E2E paso 4 | ✅ COMPLIANT |
| REQ-006 | Esc.6.2 Propuesta generada tras marcar Ausente | `mark_turno_ausente_usecase_test.dart > genera la propuesta con el hueco liberado y los candidatos compatibles` / `... > NO crea un Turno nuevo ni marca promovida ninguna entry (ADR-2)` + `agenda_page_test.dart > Confirmado → Ausente persiste, muestra la propuesta y NO promueve automáticamente` | ✅ COMPLIANT |
| REQ-007 | Esc.7.1 Confirmación manual exitosa | `promote_lista_espera_entry_usecase_test.dart > crea un Turno Pendiente con los datos correctos y marca la entry promovida` + E2E paso 5 | ✅ COMPLIANT |
| REQ-007 | Esc.7.2 Rechazo si el hueco ya no está disponible | `promote_lista_espera_entry_usecase_test.dart > lanza TurnoOverlapException, no crea turno y la entry sigue esperando` + `lista_espera_panel_test.dart > TurnoOverlapException muestra error visible y mantiene la propuesta (Esc.7.2)` | ✅ COMPLIANT |
| REQ-008 | Esc.8.1 Turno contenido en el rango | `get_turnos_by_rango_fecha_usecase_test.dart > Esc.8.1 ... incluido` | ✅ COMPLIANT |
| REQ-008 | Esc.8.2 Turno fuera del rango | `get_turnos_by_rango_fecha_usecase_test.dart > Esc.8.2 ... excluido` | ✅ COMPLIANT |
| REQ-008 | Esc.8.3 Intersección parcial en borde de medianoche | `get_turnos_by_rango_fecha_usecase_test.dart > Esc.8.3 ... incluido` | ✅ COMPLIANT |
| REQ-008 | Esc.8.4 Rango sin turnos → lista vacía | `get_turnos_by_rango_fecha_usecase_test.dart > Esc.8.4 ... lista vacía, sin excepción` | ✅ COMPLIANT |
| REQ-009 | Esc.9.1 Default 0 equivale a solapamiento estricto | `validate_turno_overlap_usecase_test.dart > contiguos (fin_A == inicio_B) con bufferMinutes=0 devuelve false` | ✅ COMPLIANT |
| REQ-009 | Esc.9.2 bufferMinutes=15 detecta conflicto | `validate_turno_overlap_usecase_test.dart > contiguos con bufferMinutes=15 devuelve true` | ✅ COMPLIANT |

**Compliance summary**: **27/27 escenarios compliant (100%)** — el gap `UNTESTED` de REQ-006 Esc.6.2 quedó cerrado con test unitario + test de widget que pasan en ejecución real.

### Correctness (Static Evidence)
| Requirement | Status | Notes |
|------------|--------|-------|
| REQ-001 Creación de turno | ✅ Implemented | `CreateTurnoUseCase` valida veterinario + mascota, solapamiento estricto y persiste `Pendiente`. |
| REQ-002 Reprogramación | ✅ Implemented | Excluye el propio turno de la comparación y conserva el horario si falla. |
| REQ-003 Cancelación | ✅ Implemented | Transición vía `canTransitionTo`, persiste `cancelado` y genera `CancelTurnoResult` con propuesta. |
| REQ-004 Transiciones de estado | ✅ Implemented | Tabla completa en `TurnoEstadoExtension.canTransitionTo`; estados terminales sin salida. |
| REQ-005 Alta de lista de espera | ⚠️ PARTIAL | Entidad/DAO/repositorio cubiertos; **no existe campo de rango horario preferido** (el escenario 5.1 no lo exige). |
| REQ-006 Propuesta de promoción | ✅ Implemented | Dos disparadores: cancelación (`CancelTurnoUseCase`) y marcado `Ausente` (`MarkTurnoAusenteUseCase`); ambos solo proponen. |
| REQ-007 Promoción manual | ✅ Implemented | `PromoteListaEsperaEntryUseCase` crea turno `Pendiente`, marca entry `promovida`; UI exige confirmación explícita. |
| REQ-008 Consulta por rango | ✅ Implemented | `TurnosDao.getByRangoFecha` + wrapper devuelven intersección `[inicio, fin)`; borde de medianoche cubierto. |
| REQ-009 bufferMinutes | ✅ Implemented | `ValidateTurnoOverlapUseCase.call(..., {bufferMinutes = 0})`. |

### Coherence (Design)
| Decision | Followed? | Notes |
|----------|-----------|-------|
| ADR-1 solapamiento estricto `[inicio, fin)` + buffer default 0 | ✅ Yes | Implementado en el validador puro y usado por repositorio/use cases. |
| ADR-2 promoción 100% manual | ✅ Yes | `promocionPropuestaProvider` + diálogo de confirmación; `MarkTurnoAusenteUseCase` solo publica la propuesta (test verifica 0 promociones automáticas). |
| ADR-3 typeId 4/5/6 + adapters + cajas tipadas | ✅ Yes | Verificado en código y `hive_database_turnos_test.dart` (6/6). |
| ADR-4 excepciones tipadas, NO `Either` | ✅ Yes | Excepciones de dominio usadas por los use cases. |
| ADR-5 tercera caja `lista_espera` (`typeId: 6`) | ✅ Yes | `listaEsperaBox` tipada y registrada. |
| Design §6.1 `CreateTurnoUseCase` valida `vet.activo` | ⚠️ No | No se lanza `VeterinarioInactivoException`; solo se valida existencia. Sin escenario de spec que lo exija. |
| Design §6.1/§6.2 firma con `bufferMinutes` | ⚠️ No | `CreateTurnoUseCase.call` y `RescheduleTurnoUseCase.call` no exponen el parámetro; el validador sí lo soporta (REQ-009 OK). |
| Design §6.3 `CancelTurnoResult` + `PromocionPropuesta` | ✅ Yes | Implementación idéntica al bloque de diseño. |
| Design §6.4 `PromoteListaEsperaEntryUseCase` | ✅ Yes | Re-chequeo defensivo de solapamiento + `marcarPromovida`. |
| Design §6.5 `PromocionPropuesta` no persistido | ✅ Yes | Solo en `StateProvider`. |
| Design §8.5 verificación defensiva en repositorio | ✅ Yes | `TurnosRepositoryImpl.create/update` revalidan solapamiento (auto-exclusión por id). |
| Amendment §31 `MarkTurnoAusenteUseCase` (espejo de `CancelTurnoUseCase`) | ✅ Yes | No especificado en 04-design.md (solo en spec REQ-006 Esc.6.2); implementación consistente con ADR-2 y REQ-004. |
| T4.3.1 “cambio de vista sin nueva consulta” | ⚠️ No | El family con rango distinto dispara nueva consulta; desviación documentada en §28.2, no rompe REQ-008. |
| T4.3.2 ubicación de grouping | ✅ Yes | `presentation/helpers/agenda_grouping.dart` (desviación de ubicación documentada en §26.2). |

### TDD Compliance
| Check | Result | Details |
|-------|--------|---------|
| TDD Evidence reported | ✅ | 23 tablas “Tabla de Evidencia TDD” en `06-apply-progress.md` (sub-ramas 01–26 + §31). |
| All tasks have tests | ✅ | 69/69 tareas con archivo de test asociado. |
| RED confirmed (tests exist) | ✅ | 35/35 archivos de test existen; §31 documenta RED por compilación (`isn't a type`) y por widget ausente (`Found 0 widgets...`). |
| GREEN confirmed (tests pass) | ✅ | 217/217 tests del change verdes en ejecución real de esta sesión. |
| Triangulation adequate | ✅ | 8 suites de use cases con 3–10 casos; casos únicos solo donde la spec tiene un único escenario (REQ-005). |
| Safety Net for modified files | ✅ | 2 archivos de producción preexistentes modificados (`agenda_page.dart`, `turnos_provider.dart`) con suite del módulo verde; archivos nuevos: N/A. |

**TDD Compliance**: 6/6 checks passed.

### Test Layer Distribution
| Layer | Tests | Files | Tools |
|-------|-------|-------|-------|
| Unit | 176 | 26 | `flutter test` (Dart puro + Hive real en DAOs/repos) |
| Integration (widget) | 40 | 8 | `flutter_test` (WidgetTester) |
| E2E | 1 | 1 | `flutter_test` + Hive real (`runAsync`, tempDir dentro del proyecto) |
| **Total** | **217** | **35** | |

### Changed File Coverage
| File | Line % | Branch % | Uncovered Lines | Rating |
|------|--------|----------|-----------------|--------|
| `lib/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart` | 100% | N/A | — | ✅ Excellent |
| `lib/features/turnos/application/models/mark_turno_ausente_result.dart` | 100% | N/A | — | ✅ Excellent |
| `lib/features/turnos/application/providers/turnos_provider.dart` | 100% | N/A | — | ✅ Excellent |
| `lib/features/turnos/presentation/pages/agenda_page.dart` | 89.0% | N/A | L27, L58-59, L80, L101-103, L117-119, L140-141, L175, L206, L277 | ⚠️ Acceptable |
| `lib/features/turnos/domain/exceptions/turno_exceptions.dart` | 52.4% | N/A | L17-18, L35-36, L44-45, L54-55, L63-64 | ⚠️ Low (`toString` sin cobertura) |
| `lib/features/turnos/domain/entities/turno_estado.dart` | 75.0% | N/A | L24, L26, L28, L30, L32, L34 | ⚠️ Low (getter `label`) |
| `lib/features/turnos/presentation/widgets/veterinario_dropdown.dart` | 83.3% | N/A | L24-25 | ⚠️ Acceptable |
| `lib/features/turnos/presentation/widgets/lista_espera_panel.dart` | 98.8% | N/A | L26, L97 | ✅ Excellent |
| `lib/features/turnos/presentation/pages/turno_form_page.dart` | 98.9% | N/A | L89 | ✅ Excellent |
| `*.g.dart` (3 archivos generados) | 45.2–51.2% | N/A | — | ➖ Generated (excluido de threshold) |

Los 27 archivos restantes del change tienen **100%** de cobertura de líneas.

**Average changed file coverage**: 90.45% (incluye generados) / **95.66% (excluye generados)**.

### Assertion Quality
| File | Line | Assertion | Issue | Severity |
|------|------|-----------|-------|----------|
| — | — | — | Sin tautologías, loops fantasma ni aserciones sin llamada a producción | — |

**Assertion quality**: ✅ All assertions verify real behavior.
- `isEmpty` en `mark_turno_ausente_usecase_test.dart` se usa con compañeros no vacíos en la misma suite (candidatos, propuesta no-null).
- El loop de estados inválidos itera una colección fija de 4 valores no vacía.
- Los fakes son stateful reales (no mocks); se asserta estado persistido, no solo llamadas.
- Único evento ruidoso preexistente: `turno_form_page_test.dart:437/442` dispara warnings de hit-test **intencionales** (tap sobre `IgnorePointer`); los tests pasan.

### Quality Metrics
**Linter**: ⚠️ 3 warnings + 3 infos, 0 errors (`flutter analyze`).
- Atribuible al change (preexistente, no a §31): `depend_on_referenced_packages` en `test/core/database/hive_database_turnos_test.dart:5` (info).
- Ajenos: `avoid_print` (`isar_database.dart:24`), `use_build_context_synchronously` (`mascota_detail_page.dart:82`), `unnecessary_dev_dependency` (`pubspec.yaml:93`), 2 `unused_local_variable` (`vete_image_picker_test.dart`).
**Type Checker**: ✅ 0 errores (misma corrida de `flutter analyze`).

### Issues Found

**CRITICAL**:
- None.

**WARNING**:
1. **REQ-005 parcial a nivel de requisito**: la descripción pide “veterinario y/o rango horario preferido”; `ListaEsperaEntry`/`ListaEsperaEntryCollection` no modelan rango horario preferido. El escenario 5.1 no lo exige, por eso la matrix lo marca COMPLIANT, pero el requisito queda parcialmente cubierto.
2. **Design §6.1 no respetado en `CreateTurnoUseCase`**: no se valida `vet.activo` ni se lanza `VeterinarioInactivoException`, aunque el bloque de diseño lo incluye. Ningún escenario de spec lo exige, pero es una desviación de coherencia.
3. **Design §6.1/§6.2: `bufferMinutes` ausente en las firmas de `CreateTurnoUseCase.call` y `RescheduleTurnoUseCase.call`**. El validador sí lo soporta (REQ-009), pero las firmas diseñadas no se replicaron.
4. **Cobertura <80% en dos archivos no generados**: `turno_exceptions.dart` 52.4% (solo `toString` sin cubrir) y `turno_estado.dart` 75.0% (getter `label`). Sin riesgo funcional; informativo según reglas Strict TDD.
5. **Suite de regresión `test/features/mascotas/` en rojo (33/42, 9 fallas)**: `_TypeError` preexistentes en `VeteAppBar.build` (`lib/core/ui/widgets/vete_app_bar.dart`), ajenas a `agenda-turnos`. No es una regresión del change, pero sigue siendo deuda técnica abierta.
6. **Formato de evidencia TDD**: las tablas de `06-apply-progress.md` no usan las columnas literales esperadas por `sdd-verify` (`TDD Cycle Evidence`, `TRIANGULATE`, `SAFETY NET`). El contenido RED/GREEN está, pero la auditoría automática no lo detecta.
7. **`MarkTurnoAusenteUseCase` no está especificado en `04-design.md`**: se agregó solo en la enmienda §31. El comportamiento es correcto y consistente con ADR-2/REQ-004, pero el documento de diseño no refleja el use case (drift spec→design).

**SUGGESTION**:
1. Extender el E2E (`turnos_flow_integration_test.dart`) con el tramo `Confirmado → Ausente → propuesta` para cubrir Esc.6.2 en la capa de integración real (hoy cubierto por unit + widget).
2. `PromoteListaEsperaEntryUseCase` no verifica `entry.estado == esperando` antes de promover; una segunda invocación sobre una entry ya `promovida` podría crear un turno duplicado. Agregar guard + test.
3. Declarar `path_provider_platform_interface` en `dev_dependencies` (o importar la API pública) para eliminar el info del test de wiring.
4. Pasar `warnIfMissed: false` en los taps intencionales de `turno_form_page_test.dart:437/442`.
5. Excluir `*.g.dart` de thresholds de cobertura (45–51% por ramas de serialización generadas).
6. Actualizar `04-design.md` §6 con `MarkTurnoAusenteUseCase` y las firmas reales (sin `bufferMinutes`) para evitar drift documento↔código.

### Verdict
**PASS WITH WARNINGS**
27/27 escenarios de spec compliant y 217/217 tests del change verdes en ejecución real; el único bloqueo previo (REQ-006 Esc.6.2) quedó cerrado con implementación + tests. Las warnings restantes son deuda preexistente o drift de documentos, sin violar ningún escenario de spec.

---

## Evidencia de comandos (resumen)

```text
flutter test test/features/turnos/ --reporter compact      → 217/217 passed
flutter test test/features/turnos/ --coverage              → 217/217 passed + coverage/lcov.info
flutter test test/core/database/ --reporter compact        → 6/6 passed
flutter test test/features/consultas/ --reporter compact   → 74/74 passed
flutter test test/features/mascotas/ --reporter compact    → 33 passed / 9 failed (preexistentes VeteAppBar)
flutter analyze                                            → 0 errors, 3 warnings, 3 infos
```

**Next recommended**: `sdd-archive` (sincronizar delta specs y cerrar el change).

**Status**: success
**Summary**: Verificación completa de `agenda-turnos` con tests reales: 217/217 verdes, 27/27 escenarios compliant, cobertura 95.66% (sin generados). Esc.6.2 cerrado; veredicto PASS WITH WARNINGS.
**Artifacts**: `openspec/changes/agenda-turnos/07-verify-report.md`
**Next**: sdd-archive
**Risks**: Warnings de deuda preexistente (REQ-005 sin rango horario, mascotas 9 fallas VeteAppBar, drift de design)
**Skill Resolution**: fallback-path — `sdd-verify` + `_shared/sdd-phase-common.md` + `references/report-format.md` + `strict-tdd-verify.md`
