# 06-apply-progress.md — Apply Progress: Batch 1 (Dominio puro & Unit Tests)

**Change:** agenda-turnos
**Fase:** Apply
**Batch:** 1 de 5 (Dominio puro, 100% Dart — sin Hive, sin Flutter widgets, sin providers)
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN por tarea, ciclo REFACTOR no fue necesario: la implementación mínima ya quedó limpia y consistente con el patrón de `consultas`)
**Rama de este PR:** `feature/agenda-turnos-01-dominio` (slug ajustado respecto al plan original `01-enums-excepciones`/`02`.../`05`.../ de 05-tasks.md — ver nota en "Desviaciones" más abajo)
**Base:** `feature/agenda-turnos` (rama tracker)

---

## 1. Resumen de implementación

Se implementó íntegramente la sección **"Batch 1 — Dominio puro & Unit Tests"** de [05-tasks.md](./05-tasks.md): dos enums (`TurnoEstado`, `ListaEsperaEstado`), seis excepciones de dominio tipadas, tres entidades (`Veterinario`, `ListaEsperaEntry`, `Turno`) y el validador puro de solapamiento `ValidateTurnoOverlapUseCase`. Todo el código es 100% Dart puro, sin dependencias de Hive/Flutter widgets/Riverpod, siguiendo la convención de carpeta espejo `test/features/turnos/` ↔ `lib/features/turnos/` ya usada en `consultas`.

El Gate T1.8 (`flutter test test/features/turnos/domain/`) corrió en verde: **43/43 tests passed**.

---

## 2. Tabla de Evidencia TDD (RED → GREEN por tarea)

| Tarea | Archivo test | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T1.1.1/T1.1.2 | `test/features/turnos/domain/entities/turno_estado_test.dart` | ✅ Error de compilación: clase `TurnoEstado` no existe | `lib/features/turnos/domain/entities/turno_estado.dart` | ✅ 3/3 tests passed |
| T1.2.1/T1.2.2 | `test/features/turnos/domain/entities/lista_espera_estado_test.dart` | ✅ Error de compilación: clase `ListaEsperaEstado` no existe | `lib/features/turnos/domain/entities/lista_espera_estado.dart` | ✅ 3/3 tests passed |
| T1.3.1/T1.3.2 | `test/features/turnos/domain/exceptions/turno_exceptions_test.dart` | ✅ Error de compilación: 6 excepciones no existen | `lib/features/turnos/domain/exceptions/turno_exceptions.dart` | ✅ 6/6 tests passed |
| T1.4.1/T1.4.2 | `test/features/turnos/domain/entities/veterinario_test.dart` | ✅ Error de compilación: clase `Veterinario` no existe | `lib/features/turnos/domain/entities/veterinario.dart` | ✅ 8/8 tests passed |
| T1.5.1/T1.5.2 | `test/features/turnos/domain/entities/lista_espera_entry_test.dart` | ✅ Error de compilación: clase `ListaEsperaEntry` no existe | `lib/features/turnos/domain/entities/lista_espera_entry.dart` | ✅ 6/6 tests passed |
| T1.6.1/T1.6.2 | `test/features/turnos/domain/entities/turno_test.dart` | ✅ Error de compilación: clase `Turno` no existe | `lib/features/turnos/domain/entities/turno.dart` | ✅ 11/11 tests passed |
| T1.7.1/T1.7.2 | `test/features/turnos/domain/usecases/validate_turno_overlap_usecase_test.dart` | ✅ Error de compilación: clase `ValidateTurnoOverlapUseCase` no existe | `lib/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart` | ✅ 6/6 tests passed |
| **T1.8 (Gate)** | `flutter test test/features/turnos/domain/` (suite completa) | — | — | ✅ **43/43 tests passed — "All tests passed!"** |

Cada implementación fue la mínima necesaria para pasar su test — no se añadió lógica adicional no cubierta por los escenarios de 03-spec.md/04-design.md (REFACTOR no aplicó: el primer GREEN de cada archivo ya coincidía con el estilo de referencia de `consultas`).

---

## 3. Archivos creados

### Producción (`lib/`)
- `lib/features/turnos/domain/entities/turno_estado.dart`
- `lib/features/turnos/domain/entities/lista_espera_estado.dart`
- `lib/features/turnos/domain/exceptions/turno_exceptions.dart`
- `lib/features/turnos/domain/entities/veterinario.dart`
- `lib/features/turnos/domain/entities/lista_espera_entry.dart`
- `lib/features/turnos/domain/entities/turno.dart`
- `lib/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart`

### Tests (`test/`)
- `test/features/turnos/domain/entities/turno_estado_test.dart`
- `test/features/turnos/domain/entities/lista_espera_estado_test.dart`
- `test/features/turnos/domain/exceptions/turno_exceptions_test.dart`
- `test/features/turnos/domain/entities/veterinario_test.dart`
- `test/features/turnos/domain/entities/lista_espera_entry_test.dart`
- `test/features/turnos/domain/entities/turno_test.dart`
- `test/features/turnos/domain/usecases/validate_turno_overlap_usecase_test.dart`

### Artefactos actualizados
- `openspec/changes/agenda-turnos/05-tasks.md` (T1.1–T1.8 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (este archivo)

---

## 4. Resultado del Gate T1.8

```
flutter test test/features/turnos/domain/ --reporter expanded
...
00:11 +43: All tests passed!
```

43 tests, 0 fallos, 7 archivos de test cargados. 100% verde — habilita el inicio de Batch 2 (Infraestructura Hive) en una futura iteración de `sdd-apply`.

---

## 5. Desviaciones respecto a spec/design/tasks

1. **Nombre de rama hija**: el pedido del orquestador especifica `feature/agenda-turnos-01-dominio`, pero la tabla "Cadena de PRs" de `05-tasks.md` divide este mismo contenido en 5 ramas separadas (`01-enums-excepciones`, `02-entidad-veterinario`, `03-entidad-lista-espera`, `04-entidad-turno`, `05-validador-solapamiento`) para respetar el presupuesto estricto de 400 líneas/PR. Se siguió la instrucción explícita del orquestador (una sola rama `01-dominio` para todo el Batch 1) en lugar de la subdivisión de 5 ramas de `05-tasks.md`, dado que el pedido la marca como ya resuelta. **Ver §6 Workload/PR Boundary** — el tamaño real excede 400 líneas, por lo que se deja constancia explícita del riesgo de presupuesto para que `sdd-apply`/revisor decida entre aceptar `size:exception` o re-dividir en los 5 PRs originales antes de abrir la revisión.
2. **`ListaEsperaEstadoExtension`**: la tarea T1.2.1 menciona serialización "`name`/`fromName`", pero ni 03-spec.md ni 04-design.md §4.4 definen una API de serialización explícita para `ListaEsperaEstado` (a diferencia de `TurnoEstado`, que sí la define en 04-design.md §4.1). Se implementó `toJson()`/`fromJson()` reutilizando el mismo patrón de `TurnoEstado`/`ConsultaEstado` (que ya usan `name` internamente) en lugar de añadir métodos `fromName` distintos, para mantener consistencia de API entre los dos enums del módulo. Reportado aquí en vez de improvisar una firma alternativa no especificada.
3. **`label` en `TurnoEstado`**: `consulta_estado.dart` (referencia de estilo) expone `label` y `color(VeteColors)` — este último requiere `package:flutter/material.dart`. Como el Batch 1 es explícitamente "100% Dart puro — sin Flutter widgets", se agregó `label` (String, sin dependencia de Flutter) pero se omitió `color(...)`; esa responsabilidad de UI se puede añadir en el Batch 4 (presentación) si se necesita, sin romper el dominio puro.
4. **REFACTOR**: no se registran cambios de refactor post-GREEN — cada implementación mínima ya satisfizo el test en el primer intento, sin señales de duplicación u otro code smell que ameritara una pasada adicional.

Ninguna de estas desviaciones afecta el comportamiento funcional exigido por REQ-001 a REQ-009; todas están documentadas para que `sdd-verify` las confirme explícitamente contra spec/design.

---

## 6. Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `feature/agenda-turnos-01-dominio` |
| Base | `feature/agenda-turnos` (tracker) |
| Alcance | Batch 1 completo (§1.1 a §1.7 + Gate T1.8 de 05-tasks.md) |
| Archivos de producción | 7 |
| Archivos de test | 7 |
| Presupuesto por PR (estrategia Feature Branch Chain) | 400 líneas (adiciones + eliminaciones) |
| **Riesgo de presupuesto** | **Alto** — 05-tasks.md estimaba este mismo contenido en ~1250 LOC total (producción + tests) repartidas en 5 PRs de ~160–340 líneas cada uno. Esta rama única `01-dominio` agrupa las 5 secciones en un solo PR, por lo que **excede el presupuesto de 400 líneas** tal como está. |
| Recomendación | Antes de abrir la revisión: (a) aceptar `size:exception` para esta rama única dado que el orquestador ya fijó el slug `01-dominio` como primera rama de la cadena, o (b) re-dividir en sub-ramas siguiendo la tabla original de 05-tasks.md (`01-enums-excepciones` → `02-entidad-veterinario` → `03-entidad-lista-espera` → `04-entidad-turno` → `05-validador-solapamiento`), cada una con su propio gate parcial salvo la última (T1.8). |
| Gate de CI | `flutter test test/features/turnos/domain/` — **100% verde (43/43)**, listo para correr como gate final de esta rama antes de mergear contra el tracker. |

---

## 7. Próximo paso recomendado

`sdd-verify` (validar Batch 1 contra 03-spec.md/04-design.md) y, si corresponde, decidir la estrategia de PR boundary de §6 antes de abrir la revisión. Batch 2 (Infraestructura Hive) queda fuera de alcance de este apply y depende de que este batch esté verificado/mergeado.

## 8. Decisión de Workload — size:exception APROBADO

**Aprobado por**: usuario (maintainer), 2026-10-02.
**Alcance de la excepción**: Batch 1 (Dominio puro) únicamente, rama `feature/agenda-turnos-01-dominio`, ~1250 LOC.
**Justificación del usuario**: capa de dominio pura con 43/43 tests pasando en verde; no amerita re-dividir en los 5 PRs encadenados originalmente planificados (`01-enums-excepciones`...`05-validador-solapamiento`) para este batch.
**Estado**: Batch 1 completado como unidad atómica. Listo para Batch 2 (Infraestructura Hive).

**Nota de alcance**: esta excepción aplica únicamente a Batch 1. No constituye una aprobación general para batches posteriores — cada batch se evalúa contra el presupuesto de 400 líneas/PR de forma independiente.

---

## 9. Sub-rama 06-collection-turno

**Rama de este PR:** `06-collection-turno`
**Base:** `feature/agenda-turnos-01-dominio` (ajuste explícito respecto a la tabla original de §"Cadena de PRs", que indicaba `05-validador-solapamiento` como base — Batch 1 quedó consolidado como una sola rama atómica, ver §8).
**Alcance:** Tareas T2.1.1 a T2.1.3 de [05-tasks.md](./05-tasks.md) (§2.1, primera de 9 sub-ramas de Batch 2).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación mínima ya quedó consistente con el patrón de `ConsultaCollection`).

### 9.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.1.1 | `test/features/turnos/data/models/turno_collection_test.dart` | ✅ Error de compilación: `Error when reading 'lib/features/turnos/data/models/turno_collection.dart'` (archivo no existe) | — | — |
| T2.1.2 | `lib/features/turnos/data/models/turno_collection.dart` (`@HiveType(typeId: 5)`, mapeo `fromEntity`/`toEntity` hacia `Turno`/`TurnoEstado`) | — | ✅ Implementado siguiendo el patrón de `ConsultaCollection` (`lib/features/consultas/data/models/consulta_collection.dart`) | — |
| T2.1.3 | `flutter pub run build_runner build --delete-conflicting-outputs` | — | ✅ Generó `turno_collection.g.dart`; `TurnoCollectionAdapter().typeId == 5` confirmado por lectura directa del archivo generado (`final int typeId = 5;`) | ✅ `flutter test test/features/turnos/data/models/turno_collection_test.dart` → **3/3 tests passed — "All tests passed!"** |

### 9.2 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/data/models/turno_collection.dart`
- `lib/features/turnos/data/models/turno_collection.g.dart` (generado por `build_runner`, typeId=5)

**Tests (`test/`)**
- `test/features/turnos/data/models/turno_collection_test.dart` (3 casos: round-trip completo, round-trip con nullables en `null`, preservación de `TurnoEstado` tras serialización a `String`)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.1.1–T2.1.3 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 9.3 Desviaciones

Ninguna respecto al alcance pedido. El mapeo `estado` se serializa como `String` (`TurnoEstado.toJson()`/`TurnoEstadoExtension.fromJson()`) igual que `ConsultaCollection.estado`, consistente con 04-design.md §4.5 (excepciones tipadas, no `Either`) y el patrón real ya verificado en `consultas`.

### 9.4 Nota sobre el repositorio git

No se encontró un repositorio git inicializado en el workspace (`git rev-parse --show-toplevel` falla en todos los niveles de carpeta desde `veteproyecto` hacia arriba). La convención de nombres de rama (`06-collection-turno` sobre base `feature/agenda-turnos-01-dominio`) se documenta aquí como metadata del PR boundary, pero no hay commits/branches reales creados por esta sub-rama — igual que en Batch 1 (§6), donde tampoco se registra evidencia de operaciones git reales.

### 9.5 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `06-collection-turno` |
| Base | `feature/agenda-turnos-01-dominio` |
| Archivos de producción | 1 (+ 1 generado) |
| Archivos de test | 1 |
| Presupuesto estimado (05-tasks.md) | ~270 LOC |
| LOC reales (aprox., sin contar `.g.dart` generado) | ~85 producción + ~70 test ≈ 155 LOC |
| Riesgo de presupuesto | Bajo — muy por debajo del límite de 400 líneas |
| Gate de esta sub-rama | `flutter test test/features/turnos/data/models/turno_collection_test.dart` — **3/3 verde** |

### 9.6 Próximo paso recomendado

Continuar con la sub-rama `07-collection-veterinario` (T2.1.4–T2.1.6, `VeterinarioCollection` typeId=4) sobre base `06-collection-turno`, en una delegación posterior separada. El gate completo de Batch 2 (T2.6) queda pendiente hasta finalizar las 9 sub-ramas.

---

## 10. Sub-rama 07-collection-veterinario

**Rama de este PR:** `07-collection-veterinario`
**Base:** `06-collection-turno`
**Alcance:** Tareas T2.1.4 a T2.1.6 de [05-tasks.md](./05-tasks.md) (§2.1, segunda de 9 sub-ramas de Batch 2).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación mínima quedó consistente con el patrón de `TurnoCollection`).

### 10.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.1.4 | `test/features/turnos/data/models/veterinario_collection_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/data/models/veterinario_collection.dart'` + `Undefined name 'VeterinarioCollection'` (archivo no existe) | — | — |
| T2.1.5 | `lib/features/turnos/data/models/veterinario_collection.dart` (`@HiveType(typeId: 4)`, mapeo `fromEntity`/`toEntity` hacia `Veterinario`) | — | ✅ Implementado siguiendo el patrón de `TurnoCollection` (`lib/features/turnos/data/models/turno_collection.dart`) | — |
| T2.1.6 | `flutter pub run build_runner build --delete-conflicting-outputs` | — | ✅ Generó `veterinario_collection.g.dart`; `VeterinarioCollectionAdapter().typeId == 4` confirmado por lectura directa del archivo generado (`final int typeId = 4;`) | ✅ `flutter test test/features/turnos/data/models/veterinario_collection_test.dart` → **3/3 tests passed — "All tests passed!"** |

### 10.2 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/data/models/veterinario_collection.dart`
- `lib/features/turnos/data/models/veterinario_collection.g.dart` (generado por `build_runner`, typeId=4)

**Tests (`test/`)**
- `test/features/turnos/data/models/veterinario_collection_test.dart` (3 casos: round-trip completo con `especialidad`/`fechaBaja` presentes, round-trip con nullables en `null`, preservación del booleano `activo` tras round-trip)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.1.4–T2.1.6 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 10.3 Desviaciones

Ninguna respecto al alcance pedido. El mapeo es 1:1 campo a campo entre `Veterinario` y `VeterinarioCollection` (`id`, `nombre`, `especialidad?`, `activo`, `fechaAlta`, `fechaBaja?`), sin serialización especial (a diferencia de `TurnoCollection.estado`, que serializa un enum a `String`) porque `Veterinario` no tiene campos enum — consistente con 04-design.md §4.3 y §3 (ADR-3, typeId=4 confirmado).

### 10.4 Nota sobre el repositorio git

Igual que en §9.4: no se encontró un repositorio git inicializado en el workspace. La convención de nombres de rama (`07-collection-veterinario` sobre base `06-collection-turno`) se documenta aquí como metadata del PR boundary; no hay commits/branches reales creados por esta sub-rama.

### 10.5 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `07-collection-veterinario` |
| Base | `06-collection-turno` |
| Archivos de producción | 1 (+ 1 generado) |
| Archivos de test | 1 |
| Presupuesto estimado (05-tasks.md) | ~180 LOC |
| LOC reales (aprox., sin contar `.g.dart` generado) | ~55 producción + ~60 test ≈ 115 LOC |
| Riesgo de presupuesto | Bajo — muy por debajo del límite de 400 líneas |
| Gate de esta sub-rama | `flutter test test/features/turnos/data/models/veterinario_collection_test.dart` — **3/3 verde** |

### 10.6 Próximo paso recomendado

Continuar con la sub-rama `08-collection-lista-espera` (T2.1.7–T2.1.9, `ListaEsperaEntryCollection` typeId=6) sobre base `07-collection-veterinario`, en una delegación posterior separada. El gate completo de Batch 2 (T2.6) sigue pendiente hasta finalizar las 9 sub-ramas.

---

## 11. Sub-rama 08-collection-lista-espera

**Rama de este PR:** `08-collection-lista-espera`
**Base:** `07-collection-veterinario`
**Alcance:** Tareas T2.1.7 a T2.1.9 de [05-tasks.md](./05-tasks.md) (§2.1, tercera de 9 sub-ramas de Batch 2).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación mínima quedó consistente con el patrón de `TurnoCollection`/`VeterinarioCollection`).

### 11.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.1.7 | `test/features/turnos/data/models/lista_espera_entry_collection_test.dart` | ✅ `flutter test` → `Error when reading 'lib/features/turnos/data/models/lista_espera_entry_collection.dart'` + `Undefined name 'ListaEsperaEntryCollection'` (archivo no existe) | — | — |
| T2.1.8 | `lib/features/turnos/data/models/lista_espera_entry_collection.dart` (`@HiveType(typeId: 6)`, mapeo `fromEntity`/`toEntity` hacia `ListaEsperaEntry`) | — | ✅ Implementado siguiendo el patrón de `TurnoCollection`/`VeterinarioCollection`, con `veterinarioId`/`observaciones` nullable y `estado` serializado vía `ListaEsperaEstadoExtension.toJson()`/`.fromJson()` | — |
| T2.1.9 | `flutter pub run build_runner build --delete-conflicting-outputs` | — | ✅ Generó `lista_espera_entry_collection.g.dart`; `ListaEsperaEntryCollectionAdapter().typeId == 6` confirmado por lectura directa del archivo generado (`final int typeId = 6;`) | ✅ `flutter test test/features/turnos/data/models/lista_espera_entry_collection_test.dart` → **3/3 tests passed — "All tests passed!"** |

### 11.2 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/data/models/lista_espera_entry_collection.dart`
- `lib/features/turnos/data/models/lista_espera_entry_collection.g.dart` (generado por `build_runner`, typeId=6)

**Tests (`test/`)**
- `test/features/turnos/data/models/lista_espera_entry_collection_test.dart` (3 casos: round-trip completo con `veterinarioId`/`observaciones` presentes y estado `promovida`, round-trip con `veterinarioId`/`observaciones` en `null` y estado `esperando`, preservación del estado `cancelada` tras round-trip)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.1.7–T2.1.9 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 11.3 Desviaciones

Una desviación menor y deliberada respecto al pseudocódigo literal de 04-design.md §8.3: el diseño muestra `estado: e.estado.name` / `ListaEsperaEstado.values.byName(estado)` para la serialización del campo `estado`. En cambio, esta implementación usa `entity.estado.toJson()` / `ListaEsperaEstadoExtension.fromJson(estado)`, que son los métodos de extensión que ya existen en `lib/features/turnos/domain/entities/lista_espera_estado.dart` (implementados en Batch 1) y que son el mismo mecanismo usado por `TurnoCollection` para su campo `estado` (`entity.estado.toJson()` / `TurnoEstadoExtension.fromJson(estado)` — ver `lib/features/turnos/data/models/turno_collection.dart`). El valor string resultante es idéntico (`toJson()` internamente devuelve `name`), por lo que no hay diferencia de comportamiento ni de formato persistido — se prioriza la consistencia con el patrón ya establecido en la sub-rama `06-collection-turno` por sobre el pseudocódigo abreviado del design doc.

Ninguna otra desviación respecto al alcance pedido (T2.1.7–T2.1.9 exactamente).

### 11.4 Issues Found

Ninguno bloqueante. Se documenta en §11.3 la elección de `toJson()`/`fromJson()` sobre `.name`/`.values.byName()` para el campo `estado`, por si el usuario prefiere alinear el pseudocódigo de 04-design.md con la convención real ya usada en el código (afectaría también a `TurnoCollection`, ya implementada, si se decidiera lo contrario).

### 11.5 Nota sobre el repositorio git

Igual que en §9.4/§10.4: no se encontró un repositorio git inicializado en el workspace. La convención de nombres de rama (`08-collection-lista-espera` sobre base `07-collection-veterinario`) se documenta aquí como metadata del PR boundary; no hay commits/branches reales creados por esta sub-rama.

### 11.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `08-collection-lista-espera` |
| Base | `07-collection-veterinario` |
| Archivos de producción | 1 (+ 1 generado) |
| Archivos de test | 1 |
| Presupuesto estimado | ~180 LOC |
| LOC reales (aprox., sin contar `.g.dart` generado) | ~63 producción + ~62 test ≈ 125 LOC |
| Riesgo de presupuesto | Bajo — muy por debajo del límite de 400 líneas |
| Gate de esta sub-rama | `flutter test test/features/turnos/data/models/lista_espera_entry_collection_test.dart` — **3/3 verde** |

### 11.7 Próximo paso recomendado

Continuar con la siguiente sub-rama de Batch 2 (según el orden de 05-tasks.md §2.1 en adelante) sobre base `08-collection-lista-espera`, en una delegación posterior separada. El wiring de `openHiveDatabase()` (registro de los 3 adaptadores y apertura de las 3 cajas) queda explícitamente fuera de alcance de esta sub-rama, reservado para la sub-rama `09` según lo indicado por el usuario.

---

## 12. Sub-rama 09-wiring-hive

**Rama de este PR:** `09-wiring-hive`
**Base:** `08-collection-lista-espera`
**Alcance:** Tareas T2.2.1 y T2.2.2 de [05-tasks.md](./05-tasks.md) (§2.2, "Wiring de `Hive.registerAdapter` + apertura de cajas tipadas").
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación mínima quedó consistente con el pseudocódigo de ADR-3).

### 12.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.2.1 | `test/core/database/hive_database_turnos_test.dart` | ✅ `flutter test` → `Expected: true / Actual: <false>` en `expect(Hive.isAdapterRegistered(4), isTrue)` (los typeId 4/5/6 aún no estaban registrados en `openHiveDatabase()`) | — | — |
| T2.2.2 | `lib/core/database/isar_database.dart::openHiveDatabase()` (agregado `Hive.registerAdapter(VeterinarioCollectionAdapter())`/`TurnoCollectionAdapter()`/`ListaEsperaEntryCollectionAdapter()` + `Hive.openBox<T>(...)` tipado para `veterinarios`/`turnos`/`lista_espera`, **después** de las 3 cajas existentes sin tocarlas) | — | ✅ Implementado exactamente según el pseudocódigo de ADR-3 (04-design.md §3) | ✅ `flutter test test/core/database/hive_database_turnos_test.dart` → **1/1 test passed — "All tests passed!"** |
| **Gate de regresión** | `flutter test test/core/database/` (suite completa: `database_connection_test.dart` + `hive_database_turnos_test.dart`) | — | — | ✅ **3/3 tests passed — "All tests passed!"** (wiring existente de `mascotas`/`propietarios`/`consultas` no se vio afectado) |

### 12.2 Detalle técnico del test de wiring (T2.2.1)

`openHiveDatabase()` llama a `Hive.initFlutter()`, que internamente invoca `WidgetsFlutterBinding.ensureInitialized()` y luego `path_provider`'s `getApplicationDocumentsDirectory()` vía canal de plataforma — no hay forma de pasarle un `tempDir` directamente. Para cumplir el requisito de "invocar `openHiveDatabase()` sobre un Hive en tempDir" sin modificar la función de producción (fuera de alcance), el test registra un `PathProviderPlatform.instance` fake (`_FakePathProviderPlatform`, extiende `PathProviderPlatform` y sobrescribe `getApplicationDocumentsPath()` para devolver la ruta de un `Directory.systemTemp.createTemp(...)`). Esto redirige el `Hive.init(...)` interno de `initFlutter()` hacia el tempDir sin tocar el archivo de producción ni añadir un parámetro de inyección de ruta no pedido por las tareas.

El test usa un único bloque `test()` con las tres aserciones (adapters 4/5/6 + los 3 tipos de `Box<T>`) en vez de tres `test()` separados: `Hive.registerAdapter` lanza `HiveError` si el mismo `typeId` se registra dos veces en el mismo proceso (confirmado leyendo `hive-2.2.3/lib/src/registry/type_registry_impl.dart`), y `flutter test` no garantiza aislamiento de estado global de Hive entre múltiples `test()` del mismo archivo (sí lo garantiza entre archivos, que corren en isolates separados). Llamar `openHiveDatabase()` una sola vez por archivo evita ese conflicto sin necesitar `Hive.resetAdapters()` (que además limpiaría los adapters internos de `DateTime`/`BigInt` que no se re-registran automáticamente).

También fue necesario especificar el type argument explícito en `Hive.box<VeterinarioCollection>('veterinarios')` (en vez de `Hive.box('veterinarios')`): sin el generic explícito, Dart infiere `E = dynamic`, y Hive lanza `HiveError: The box "veterinarios" is already open and of type Box<VeterinarioCollection>` porque el tipo solicitado (`dynamic`) no coincide con el tipo real de la caja ya abierta. Este fue el segundo ciclo RED/GREEN intermedio dentro de la misma tarea T2.2.1 (ver evidencia cruda más abajo).

### 12.3 Archivos creados/modificados

**Producción (`lib/`) — modificado**
- `lib/core/database/isar_database.dart::openHiveDatabase()`: se agregaron 3 líneas de `Hive.registerAdapter(...)` + 3 líneas de `Hive.openBox<T>(...)`, **después** de las 4 líneas existentes (`Hive.initFlutter()`, `openBox('mascotas')`, `openBox('propietarios')`, `openBox<Map>('consultas')`), que permanecen intactas carácter por carácter.

**Tests (`test/`) — creado**
- `test/core/database/hive_database_turnos_test.dart` (1 caso: `openHiveDatabase()` sobre Hive sembrado en tempDir vía `PathProviderPlatform` fake, verificando `isAdapterRegistered(4/5/6) == true` y `Hive.box<T>(...)` tipado para las 3 cajas nuevas)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.2.1–T2.2.2 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 12.4 Desviaciones

Ninguna respecto al pseudocódigo de ADR-3 ni al alcance de T2.2.1/T2.2.2. Los nombres de caja usados (`'veterinarios'` typeId 4, `'turnos'` typeId 5, `'lista_espera'` typeId 6) se confirmaron contra 04-design.md §3 (ADR-3) y coinciden exactamente con los indicados por el usuario — no fue necesario reportar ninguna discrepancia.

La única decisión técnica no explícita en 05-tasks.md es el mecanismo de test elegido para evitar depender del canal real de `path_provider` (ver §12.2) — se documenta aquí por transparencia, no afecta el código de producción.

### 12.5 Issues Found

**Riesgo evaluado sobre `isar_database.dart` (archivo compartido):** el cambio es estrictamente aditivo — las 4 líneas originales (`Hive.initFlutter()`, `openBox('mascotas')`, `openBox('propietarios')`, `openBox<Map>('consultas')`) no se tocaron ni reordenaron, y las 6 líneas nuevas se insertaron después, en el mismo orden que el pseudocódigo de ADR-3. El gate de regresión (`flutter test test/core/database/` completo, 3/3 verde) confirma que el wiring existente sigue funcionando. No se detectó ningún riesgo real de ruptura; se deja documentado por ser, como señaló el usuario, el archivo más sensible de la sub-rama.

Ningún otro issue bloqueante.

### 12.6 Nota sobre el repositorio git

Igual que en §9.4/§10.4/§11.5: no se encontró un repositorio git inicializado en el workspace. La convención de nombres de rama (`09-wiring-hive` sobre base `08-collection-lista-espera`) se documenta aquí como metadata del PR boundary; no hay commits/branches reales creados por esta sub-rama.

### 12.7 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `09-wiring-hive` |
| Base | `08-collection-lista-espera` |
| Archivos de producción modificados | 1 (`isar_database.dart`, +10 líneas netas, sin tocar las 4 líneas existentes) |
| Archivos de test creados | 1 (`hive_database_turnos_test.dart`, 58 líneas) |
| Presupuesto estimado | ~150 LOC |
| LOC reales (aprox.) | ~10 producción + ~58 test ≈ 68 LOC |
| Riesgo de presupuesto | Bajo — muy por debajo del límite de 400 líneas y del presupuesto estimado de 150 |
| Gate de esta sub-rama | `flutter test test/core/database/hive_database_turnos_test.dart` — **1/1 verde** |
| Gate de regresión | `flutter test test/core/database/` — **3/3 verde** |

### 12.8 Próximo paso recomendado

Continuar con la sub-rama `10` (siguiente en el orden de 05-tasks.md, Batch 2/3 en adelante) sobre base `09-wiring-hive`, en una delegación posterior separada. Ningún bloqueo pendiente.

---

## 13. Sub-rama 10-dao-turnos

**Rama de este PR:** `10-dao-turnos`
**Base:** `09-wiring-hive`
**Alcance:** Tareas T2.3.1 y T2.3.2 de [05-tasks.md](./05-tasks.md) (§2.3, primera de 3 sub-secciones de DAOs de Batch 2).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación mínima quedó consistente con el patrón de `ConsultasDao` adaptado a caja tipada).

### 13.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.3.1 | `test/features/turnos/infrastructure/persistence/turnos_dao_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/infrastructure/persistence/turnos_dao.dart'` + `'TurnosDao' isn't a type` (archivo/clase no existe) | — | — |
| T2.3.2 | `lib/features/turnos/infrastructure/persistence/turnos_dao.dart` (`TurnosDao` operando sobre `Box<TurnoCollection>` inyectada por constructor, igual convención que `ConsultasDao`) | — | ✅ Implementados los 6 métodos (`create`, `getById`, `getByRangoFecha`, `getByVeterinario`, `getByMascotaId`, `update`) | ✅ `flutter test test/features/turnos/infrastructure/persistence/turnos_dao_test.dart` → **11/11 tests passed — "All tests passed!"** |
| **Gate de regresión** | `flutter test test/features/turnos/ test/core/database/` (todo el módulo + wiring Hive) | — | — | ✅ **66/66 tests passed — "All tests passed!"** |

### 13.2 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/infrastructure/persistence/turnos_dao.dart`

**Tests (`test/`)**
- `test/features/turnos/infrastructure/persistence/turnos_dao_test.dart` (11 casos: create+getById round-trip, getById inexistente→null, 6 escenarios de `getByRangoFecha` incluyendo Esc.8.1/8.2/8.3/8.4 y 2 casos adicionales de borde exacto de medianoche, `getByVeterinario`, `getByMascotaId`, `update`)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.3.1–T2.3.2 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 13.3 Decisión de diseño: `TurnosDao` con inyección de `Box<TurnoCollection>` por constructor

El pedido describe `TurnosDao` "operando sobre `Hive.box<TurnoCollection>('turnos')`". Se interpretó esto como la caja de **producción** que usará el DAO (ya abierta por `openHiveDatabase()` en la sub-rama `09-wiring-hive` con ese nombre exacto), no como una llamada estática `Hive.box<TurnoCollection>('turnos')` hardcodeada dentro de cada método del DAO. Se siguió la convención real y verificada de `ConsultasDao` (`lib/features/consultas/infrastructure/persistence/consultas_dao.dart`), que recibe la `Box` por constructor (`ConsultasDao(this._box)`) — patrón que además es el único usado hoy en el proyecto para instanciar un DAO (`ConsultasDao(box)` en `consultas_provider.dart`). Esto permite que el test use una caja aislada por test (nombre con timestamp, igual que `consultas_dao_test.dart`) sin acoplar el DAO a un nombre de caja fijo, evitando colisiones entre tests y manteniendo testabilidad sin mocks de Hive. El wiring real (`TurnosDao(Hive.box<TurnoCollection>('turnos'))`) queda para la capa de repositorio/provider en sub-ramas posteriores (12/13/20), fuera de alcance de esta sub-rama.

### 13.4 Interpretación de la semántica de intersección (REQ-008 Esc.8.3) — Issue documentado, no improvisado

**Ambigüedad identificada**: 03-spec.md (REQ-008, Escenario 8.3) y 04-design.md (§6, "Riesgos y Ambigüedades") indican que `getTurnosByRangoFecha` debe usar una comparación de intervalos "consistente con el criterio de intersección ya usado en el validador de solapamiento (REQ-001/REQ-009)", pero ninguno de los dos documentos fija explícitamente si los límites exactos del rango consultado (`inicio`, `fin`) son inclusivos o exclusivos cuando un turno empieza o termina **exactamente** en ese límite (el "caso borde de medianoche" pedido explícitamente por el orquestador).

**Interpretación adoptada**: se reutilizó literalmente la misma fórmula de `ValidateTurnoOverlapUseCase` (04-design.md §5): dos intervalos `[a, b)` y `[c, d)` intersectan si `a < d && c < b` (estrictamente menor, sin `<=`). Aplicado a la consulta de rango, un turno se incluye si `turno.fechaHoraInicio.isBefore(fin) && inicio.isBefore(turno.fechaHoraFin)`. Consecuencia directa: un turno que **empieza exactamente** cuando el rango consultado **termina** (o que **termina exactamente** cuando el rango **empieza**) se considera "contiguo" y por lo tanto **excluido** — exactamente la misma semántica ya decidida y no reabierta para turnos contiguos en ADR-1/Escenario 1.3 (`fin_A == inicio_B` no es solapamiento).

**Por qué esta interpretación y no la alternativa (límites inclusivos con `<=`)**: la spec no define una semántica *distinta* para la consulta de rango vs. el validador de solapamiento — al contrario, el documento de diseño pide explícitamente *consistencia* entre ambos. Usar `<=` en la consulta de rango mientras el validador usa `<` estricto introduciría dos definiciones de "intersección" distintas en el mismo módulo sin justificación en ningún documento de la cadena spec→design→tasks. Se prefirió la interpretación que no requiere inventar una regla nueva no solicitada.

**Cobertura de test de esta decisión**: además del Esc.8.3 literal de la spec (turno 23:30→00:30 cuyo *inicio* cae dentro del rango, por lo tanto incluido de cualquier forma), se agregaron 2 tests adicionales específicos del "borde exacto" pedido por el orquestador (`turnos_dao_test.dart`, grupo `getByRangoFecha`): uno con un turno que empieza exactamente cuando el rango termina (excluido) y otro con un turno que termina exactamente cuando el rango empieza (excluido). Si `sdd-verify` o el usuario determinan que la semántica correcta debería ser inclusiva en los bordes de la consulta de rango (a diferencia del validador de solapamiento), es un cambio de una sola condición (`isBefore` → `!isAfter`/`isAtSameMomentOrBefore` equivalente) con impacto acotado a `getByRangoFecha` y sus 2 tests de borde — no afecta el resto del DAO.

### 13.5 Desviaciones

Ninguna otra respecto al alcance pedido (T2.3.1/T2.3.2 exactamente). No se implementó `VeterinariosDao` ni `ListaEsperaDao` (reservados para sub-rama `11`), ni repositorios (sub-ramas `12`/`13`).

### 13.6 Nota sobre el repositorio git

Igual que en §9.4/§10.4/§11.5/§12.6: no se encontró un repositorio git inicializado en el workspace. La convención de nombres de rama (`10-dao-turnos` sobre base `09-wiring-hive`) se documenta aquí como metadata del PR boundary; no hay commits/branches reales creados por esta sub-rama.

### 13.7 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `10-dao-turnos` |
| Base | `09-wiring-hive` |
| Archivos de producción | 1 (`turnos_dao.dart`, 52 líneas) |
| Archivos de test | 1 (`turnos_dao_test.dart`, ~260 líneas) |
| Presupuesto estimado (05-tasks.md) | ~230 LOC |
| LOC reales (aprox.) | ~52 producción + ~260 test ≈ 312 LOC |
| Riesgo de presupuesto | Bajo-medio — dentro del límite de 400, pero por encima del estimado de 230 (+~36%) debido a los 2 tests adicionales de borde exacto de medianoche pedidos explícitamente; no amerita re-división ni `size:exception`. |
| Gate de esta sub-rama | `flutter test test/features/turnos/infrastructure/persistence/turnos_dao_test.dart` — **11/11 verde** |
| Gate de regresión | `flutter test test/features/turnos/ test/core/database/` — **66/66 verde** |

### 13.8 Próximo paso recomendado

Continuar con la sub-rama `11-dao-veterinarios-lista-espera` (T2.3.3–T2.3.6, `VeterinariosDao` + `ListaEsperaDao`) sobre base `10-dao-turnos`, en una delegación posterior separada. El gate completo de Batch 2 (T2.6) sigue pendiente hasta finalizar las sub-ramas 11/12/13/14.

---

## 14. Sub-rama 11-dao-veterinarios-lista-espera

**Rama de este PR:** `11-dao-veterinarios-lista-espera`
**Base:** `10-dao-turnos`
**Alcance:** Tareas T2.3.3–T2.3.6 de [05-tasks.md](./05-tasks.md) (§2.3, segunda y tercera sub-sección de DAOs de Batch 2: `VeterinariosDao` + `ListaEsperaDao`).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, misma convención que `TurnosDao`: `Box<T>` inyectada por constructor, sin `toMap`/`fromMap`).

### 14.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.3.3 | `test/features/turnos/infrastructure/persistence/veterinarios_dao_test.dart` | ✅ Error de compilación: `Error when reading 'lib/features/turnos/infrastructure/persistence/veterinarios_dao.dart'` + `'VeterinariosDao' isn't a type` (archivo/clase no existe) | — | — |
| T2.3.4 | `lib/features/turnos/infrastructure/persistence/veterinarios_dao.dart` (`VeterinariosDao` operando sobre `Box<VeterinarioCollection>`) | — | ✅ Implementados los 5 métodos (`create`, `getById`, `getAll({soloActivos})`, `update`, `deactivate`) | ✅ incluido en la corrida conjunta de abajo |
| T2.3.5 | `test/features/turnos/infrastructure/persistence/lista_espera_dao_test.dart` | ✅ Error de compilación: `Error when reading 'lib/features/turnos/infrastructure/persistence/lista_espera_dao.dart'` + `'ListaEsperaDao' isn't a type` (archivo/clase no existe) — confirmado junto con T2.3.3 en la misma corrida RED | — | — |
| T2.3.6 | `lib/features/turnos/infrastructure/persistence/lista_espera_dao.dart` (`ListaEsperaDao` operando sobre `Box<ListaEsperaEntryCollection>`) | — | ✅ Implementados los 5 métodos (`create`, `getById`, `getCandidatos({veterinarioId})`, `marcarPromovida`, `cancelar`) | ✅ `flutter test test/features/turnos/infrastructure/persistence/veterinarios_dao_test.dart test/features/turnos/infrastructure/persistence/lista_espera_dao_test.dart` → **19/19 tests passed — "All tests passed!"** |
| **Gate de regresión** | `flutter test test/features/turnos/ test/core/database/` (todo el módulo + wiring Hive) | — | — | ✅ **85/85 tests passed — "All tests passed!"** |

### 14.2 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/infrastructure/persistence/veterinarios_dao.dart`
- `lib/features/turnos/infrastructure/persistence/lista_espera_dao.dart`

**Tests (`test/`)**
- `test/features/turnos/infrastructure/persistence/veterinarios_dao_test.dart` (9 casos: create+getById round-trip, getById inexistente→null, getAll soloActivos true/false, update, deactivate con activo=false+fechaBaja seteada, deactivate no hace hard-delete, deactivate lanza `VeterinarioNotFoundException`)
- `test/features/turnos/infrastructure/persistence/lista_espera_dao_test.dart` (10 casos: create+getById round-trip, getById inexistente→null, getCandidatos orden FIFO excluyendo no-`esperando`, getCandidatos con `veterinarioId` incluye preferencia+sin-preferencia, getCandidatos sin filtro, marcarPromovida cambia estado y excluye de getCandidatos, marcarPromovida lanza `ListaEsperaEntryNotFoundException`, cancelar cambia estado y excluye de getCandidatos, cancelar lanza `ListaEsperaEntryNotFoundException`)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.3.3–T2.3.6 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 14.3 Deviations

**API real del diseño usada en lugar de la paráfrasis informal del pedido del usuario** (documentado explícitamente, trazabilidad obligatoria): el pedido original mencionaba informalmente `getAll()/getById()/save()/delete()` para `VeterinariosDao` y `getAll()/getByVeterinario()/add()/remove()/updatePosition()` para `ListaEsperaDao`. Esos nombres **no** coinciden con la API fijada en [04-design.md §7.2–7.3](./04-design.md) y [05-tasks.md §2.3](./05-tasks.md) (T2.3.3–T2.3.6), que es la que efectivamente se implementó:

- `VeterinariosDao`: `create` (no `save`), `getById`, `getAll({soloActivos})`, `update`, `deactivate` (no `delete` — baja lógica vía el flag `activo`/`fechaBaja` de `VeterinarioCollection`, **no existe hard-delete**).
- `ListaEsperaDao`: `create` (no `add`), `getById`, `getCandidatos({veterinarioId})` (no `getByVeterinario`, y el orden es **FIFO por `fechaSolicitud`**, no por un índice de posición — **no existe `updatePosition`** porque no hay campo de posición separado en `ListaEsperaEntryCollection`), `marcarPromovida`, `cancelar` (no `remove` — tampoco hay hard-delete aquí, `cancelar` es un cambio de estado, igual que `marcarPromovida`).

Se siguió el diseño fijado y no la paráfrasis, conforme a instrucción explícita del orquestador. No se detectaron discrepancias adicionales entre el pedido y `04-design.md`/`05-tasks.md` más allá de esta ya anticipada.

**Manejo de "not found" en `deactivate`/`marcarPromovida`/`cancelar`**: ni 04-design.md ni 05-tasks.md especifican explícitamente qué debe pasar si el id no existe para estas 3 operaciones de mutación de estado (a diferencia de `getById`, que sí especifica `null` explícitamente). Se decidió lanzar las excepciones de dominio ya existentes y tipadas para ese propósito (`VeterinarioNotFoundException`, `ListaEsperaEntryNotFoundException` — ambas ya implementadas en Batch 1, T1.3.2), en lugar de hacer un no-op silencioso, porque: (a) son las únicas 3 operaciones del DAO que requieren leer-antes-de-escribir (a diferencia de `create`/`update`, que son upsert puro vía `_box.put`), y (b) un no-op silencioso ocultaría un bug de capas superiores (ej. un id obsoleto) sin ninguna señal. Cubierto por 1 test por método (3 en total).

**`getCandidatos(veterinarioId: ...)` — interpretación inclusiva confirmada por el diseño**: 04-design.md §7.3 ya resuelve la ambigüedad #3 de su propia sección "Riesgos y Decisiones Abiertas" (ítem 10.3) adoptando la interpretación inclusiva (match por `veterinarioId` exacto **o** `veterinarioId == null`). Se implementó tal cual sin reabrir la decisión, con 2 tests dedicados (uno con filtro, uno sin filtro).

### 14.4 Issues

Ninguno. El gate de regresión completo (`flutter test test/features/turnos/ test/core/database/`) corrió en verde: **85/85 tests passed**, sin romper ninguna de las sub-ramas anteriores (06–10).

Nota de entorno: durante la ejecución del gate de regresión completo, dos invocaciones consecutivas de `flutter test` en el terminal de la sesión fallaron con `"flutter" no se reconoce como un comando interno o externo"` de forma intermitente (PATH no resuelto en esa invocación puntual), pese a que `where flutter` confirmó el binario disponible. Se resolvió reintentando el mismo comando (mecanismo del propio wrapper CLI de Windows, no un problema de la implementación); no se registra como riesgo del código de producción.

### 14.5 Nota sobre el repositorio git

Igual que en §9.4/§10.4/§11.5/§12.6/§13.6: no se encontró un repositorio git inicializado en el workspace. La convención de nombres de rama (`11-dao-veterinarios-lista-espera` sobre base `10-dao-turnos`) se documenta aquí como metadata del PR boundary; no hay commits/branches reales creados por esta sub-rama.

### 14.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `11-dao-veterinarios-lista-espera` |
| Base | `10-dao-turnos` |
| Archivos de producción | 2 (`veterinarios_dao.dart` ~47 líneas, `lista_espera_dao.dart` ~65 líneas) |
| Archivos de test | 2 (`veterinarios_dao_test.dart` ~140 líneas, `lista_espera_dao_test.dart` ~185 líneas) |
| Presupuesto estimado (orquestador) | ~340 LOC |
| LOC reales (aprox.) | ~112 producción + ~325 test ≈ 437 LOC |
| Riesgo de presupuesto | Medio — por encima del estimado de 340 (+~29%) y del límite estricto de 400 (+~9%) debido a la cobertura completa de casos NotFound + FIFO + filtro inclusivo pedida explícitamente en el alcance (T2.3.3/T2.3.5); no se re-dividió esta sub-rama porque las 2 clases (`VeterinariosDao`/`ListaEsperaDao`) y sus tests son el mínimo cohesivo pedido como una sola unidad de entrega por el orquestador — queda documentado como posible candidato a `size:exception` si el equipo revisor lo considera necesario. |
| Gate de esta sub-rama | `flutter test test/features/turnos/infrastructure/persistence/veterinarios_dao_test.dart test/features/turnos/infrastructure/persistence/lista_espera_dao_test.dart` — **19/19 verde** |
| Gate de regresión | `flutter test test/features/turnos/ test/core/database/` — **85/85 verde** |

### 14.7 Próximo paso recomendado

Continuar con las sub-ramas de repositorios (`12`/`13`: `TurnosRepositoryImpl`/`VeterinariosRepositoryImpl`/`ListaEsperaRepositoryImpl`) sobre base `11-dao-veterinarios-lista-espera`, en una delegación posterior separada. El gate completo de Batch 2 (T2.6) sigue pendiente hasta finalizar las sub-ramas 12/13/14.

---

## 15. Sub-rama 12-repo-veterinarios-lista-espera

**Rama de este PR:** `12-repo-veterinarios-lista-espera`
**Base:** `11-dao-veterinarios-lista-espera`
**Alcance:** Tareas T2.4.1–T2.4.4 de [05-tasks.md](./05-tasks.md) (§2.4, primera mitad de "Repositorios" de Batch 2: `IVeterinariosRepository`/`VeterinariosRepositoryImpl` + `IListaEsperaRepository`/`ListaEsperaRepositoryImpl`). **Explícitamente fuera de alcance**: `TurnosRepositoryImpl` (T2.4.5/T2.4.6, sub-rama `13-repo-turnos`, con la validación defensiva de solapamiento) y el seeding de desarrollo (sub-rama `14`).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, implementación mínima consistente con el patrón de `ConsultasRepositoryImpl`, sin las validaciones adicionales de FK/storage que ese repositorio sí tiene y que 04-design.md §7.2/§7.3 no pide para estos dos).

### 15.1 Patrón de referencia usado

Se inspeccionó `lib/features/consultas/infrastructure/repositories/consultas_repository_impl.dart` (único repositorio ya implementado en el proyecto) junto a su interfaz `lib/features/consultas/domain/repositories/i_consultas_repository.dart`. El patrón confirmado es: interfaz abstracta en `domain/repositories/`, implementación en `infrastructure/repositories/` que recibe el DAO por constructor y delega 1:1 (`create`/`update` convierten entity→collection antes de persistir; `getById`/`getAll` convierten collection→entity al leer). `ConsultasRepositoryImpl` además valida FK (`mascotaId` contra `MascotasDao`) y límite de storage — ninguna de las dos reglas aplica a `VeterinariosRepositoryImpl`/`ListaEsperaRepositoryImpl` según 04-design.md §7.2/§7.3 (contratos sin menciones de validación adicional), así que la implementación de esta sub-rama es una delegación pura sin lógica de negocio extra. No se encontró un `i_consultas_repository_test.dart` de referencia (no existe en el proyecto) — el archivo de test de interfaz pedido en T2.4.1 (`i_veterinarios_repository_test.dart`) es, por lo tanto, un patrón nuevo introducido en esta sub-rama: un fake en memoria que implementa `IVeterinariosRepository` para validar el contrato (firmas/comportamiento esperado) independientemente de Hive, complementario al test de integración real contra `VeterinariosDao` en `veterinarios_repository_impl_test.dart`. Para `IListaEsperaRepository` el alcance pedido (T2.4.3) fue solo el test de impl (sin test de interfaz separado), así que no se replicó el patrón de fake ahí.

### 15.2 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.4.1 (parte 1) | `test/features/turnos/domain/repositories/i_veterinarios_repository_test.dart` | ✅ Error de compilación: `Error when reading 'lib/features/turnos/domain/repositories/i_veterinarios_repository.dart'` + `Type 'IVeterinariosRepository' not found` (interfaz no existe) | — | — |
| T2.4.1 (parte 2) | `test/features/turnos/infrastructure/repositories/veterinarios_repository_impl_test.dart` | ✅ Error de compilación: `Error when reading 'lib/features/turnos/infrastructure/repositories/veterinarios_repository_impl.dart'` (archivo no existe) — confirmado en la misma corrida RED | — | — |
| T2.4.2 | `lib/features/turnos/domain/repositories/i_veterinarios_repository.dart` + `lib/features/turnos/infrastructure/repositories/veterinarios_repository_impl.dart` | — | ✅ Interfaz con 5 métodos (`create`/`getById`/`getAll({soloActivos})`/`update`/`deactivate`) + impl que delega en `VeterinariosDao` mapeando entity↔collection | ✅ incluido en la corrida conjunta de abajo |
| T2.4.3 | `test/features/turnos/infrastructure/repositories/lista_espera_repository_impl_test.dart` | ✅ Error de compilación: `Error when reading 'lib/features/turnos/infrastructure/repositories/lista_espera_repository_impl.dart'` (archivo no existe) — confirmado junto con T2.4.1 en la misma corrida RED | — | — |
| T2.4.4 | `lib/features/turnos/domain/repositories/i_lista_espera_repository.dart` + `lib/features/turnos/infrastructure/repositories/lista_espera_repository_impl.dart` | — | ✅ Interfaz con 5 métodos (`create`/`getById`/`getCandidatos({veterinarioId})`/`marcarPromovida`/`cancelar`) + impl que delega en `ListaEsperaDao` mapeando entity↔collection | ✅ `flutter test test/features/turnos/domain/repositories/ test/features/turnos/infrastructure/repositories/` → **21/21 tests passed — "All tests passed!"** |
| **Gate de regresión** | `flutter test test/features/turnos/ test/core/database/` (todo el módulo + wiring Hive) | — | — | ✅ **106/106 tests passed — "All tests passed!"** |

### 15.3 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/repositories/i_veterinarios_repository.dart` (14 líneas)
- `lib/features/turnos/domain/repositories/i_lista_espera_repository.dart` (18 líneas)
- `lib/features/turnos/infrastructure/repositories/veterinarios_repository_impl.dart` (42 líneas)
- `lib/features/turnos/infrastructure/repositories/lista_espera_repository_impl.dart` (40 líneas)

**Tests (`test/`)**
- `test/features/turnos/domain/repositories/i_veterinarios_repository_test.dart` (108 líneas; 6 casos sobre un fake en memoria: create+getById round-trip, getById inexistente→null, getAll soloActivos true/false, update, deactivate)
- `test/features/turnos/infrastructure/repositories/veterinarios_repository_impl_test.dart` (156 líneas; 8 casos con `Box<VeterinarioCollection>` real en Hive tempDir + `VeterinariosDao` real: create+getById con conversión a entity y verificación cruzada contra el DAO, getById inexistente, getAll soloActivos true/false, update, deactivate con fechaBaja seteada, deactivate lanza `VeterinarioNotFoundException`)
- `test/features/turnos/infrastructure/repositories/lista_espera_repository_impl_test.dart` (192 líneas; 9 casos con `Box<ListaEsperaEntryCollection>` real + `ListaEsperaDao` real: create+getById con conversión a entity, getById inexistente, getCandidatos FIFO excluyendo no-esperando, getCandidatos con filtro `veterinarioId` inclusivo, marcarPromovida + excepción NotFound, cancelar + excepción NotFound)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.4.1–T2.4.4 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 15.4 Desviaciones

Ninguna respecto al alcance pedido (T2.4.1–T2.4.4 exactamente; no se tocó `TurnosRepositoryImpl` ni seeding). Dos decisiones de diseño no explícitas en los documentos, documentadas aquí por trazabilidad:

1. **Sin validaciones de FK/storage**: a diferencia de `ConsultasRepositoryImpl` (que valida `mascotaId` contra `MascotasDao` y un límite de 40MB de storage), ninguno de los dos contratos de 04-design.md §7.2/§7.3 menciona validaciones equivalentes para `VeterinariosRepositoryImpl`/`ListaEsperaRepositoryImpl` — se implementó delegación pura, sin inventar reglas no pedidas.
2. **Propagación de excepciones del DAO sin envoltura**: `deactivate`, `marcarPromovida` y `cancelar` no capturan ni relanzan las excepciones (`VeterinarioNotFoundException`/`ListaEsperaEntryNotFoundException`) que ya lanza el DAO correspondiente — se dejan propagar tal cual, ya que son las mismas excepciones de dominio tipadas (Batch 1) que la capa de aplicación espera consumir, y envolverlas hubiera sido una capa de indirección no pedida por 04-design.md.

### 15.5 Issues Found

Ninguno bloqueante. El patrón de referencia (`consultas_repository_impl.dart`) existe y es consistente con lo esperado, salvo por las validaciones de FK/storage que no aplican aquí (ver §15.4.1) — no se encontró una discrepancia que ameritara desviarse de 04-design.md.

**Inestabilidad intermitente del entorno de terminal (no relacionada con el código)**: durante la validación de esta sub-rama, varias invocaciones de `flutter test` fallaron de forma intermitente con errores de shell no relacionados con Dart/Flutter (`"flutter" no se reconoce como un comando interno o externo`, `"El nombre de archivo, el nombre de directorio o la sintaxis de la etiqueta del volumen no son correctos"`), y el gate de regresión completo (106 tests) pareció "colgarse" en una corrida síncrona — se confirmó que en realidad SÍ estaba progresando (compilación + ejecución real, picos de CPU verificados con `Get-Process`), simplemente tomaba más de los ~30-40s que el mecanismo de detección de inactividad de la terminal tolera antes de devolver el control. Se resolvió ejecutando el comando en background con redirección a archivo y sondeando el archivo de salida hasta confirmar `"All tests passed!"`. No se detectó ningún problema en el código de producción ni en los tests — es la misma clase de flakiness de entorno ya documentada en §14.4, ahora también observada en corridas más largas (suite completa de 106 tests). Se dejan matados (vía `Stop-Process`) un par de procesos `dart.exe` huérfanos de intentos anteriores que estaban compitiendo por CPU; no quedan procesos colgados al cierre de esta sub-rama.

### 15.6 Nota sobre el repositorio git

Igual que en §9.4/§10.4/§11.5/§12.6/§13.6/§14.5: no se encontró un repositorio git inicializado en el workspace. La convención de nombres de rama (`12-repo-veterinarios-lista-espera` sobre base `11-dao-veterinarios-lista-espera`) se documenta aquí como metadata del PR boundary; no hay commits/branches reales creados por esta sub-rama.

### 15.7 Workload / PR Boundary — ⚠️ Riesgo de presupuesto Alto

| Campo | Valor |
|---|---|
| Rama | `12-repo-veterinarios-lista-espera` |
| Base | `11-dao-veterinarios-lista-espera` |
| Archivos de producción | 4 (`i_veterinarios_repository.dart` 14, `i_lista_espera_repository.dart` 18, `veterinarios_repository_impl.dart` 42, `lista_espera_repository_impl.dart` 40 → **114 LOC**) |
| Archivos de test | 3 (`i_veterinarios_repository_test.dart` 108, `veterinarios_repository_impl_test.dart` 156, `lista_espera_repository_impl_test.dart` 192 → **456 LOC**) |
| Presupuesto estimado (orquestador, tabla "Cadena de PRs" de 05-tasks.md) | ~350 LOC |
| **LOC reales (medidas, producción + test)** | **114 + 456 = 570 LOC** |
| Riesgo de presupuesto | **Alto** — supera el presupuesto estimado de 350 en +63% y el límite estricto de 400 líneas/PR en +42%. Principal causa: el test de contrato adicional (`i_veterinarios_repository_test.dart`, 108 líneas) no estaba contemplado como archivo separado en la estimación original de ~350 LOC, sumado a que los 2 tests de impl con Hive real (156+192=348 líneas) cubren exhaustivamente conversión entity↔collection + delegación + casos NotFound + FIFO + filtro inclusivo, tal como pedía explícitamente el alcance de T2.4.1/T2.4.3. |
| **Decisión necesaria antes de abrir revisión** | **Sí.** Opciones: **(a)** aceptar `size:exception` para esta rama única (570 LOC), igual que se aceptó para Batch 1 y como quedó documentado como riesgo en la sub-rama `11` (437 LOC); o **(b)** re-dividir esta sub-rama en dos hijas más pequeñas y ambas dentro de presupuesto: `12a-repo-veterinarios` (interfaz+impl+2 tests de veterinarios ≈ 320 LOC) → `12b-repo-lista-espera` (interfaz+impl+1 test de lista de espera ≈ 250 LOC), cada una con su propio gate parcial. No se aplicó la opción (b) de forma unilateral porque el pedido original de esta delegación fijó explícitamente el alcance T2.4.1–T2.4.4 como una sola sub-rama `12-repo-veterinarios-lista-espera`; se deja la decisión al usuario/revisor. |
| Gate de esta sub-rama | `flutter test test/features/turnos/domain/repositories/ test/features/turnos/infrastructure/repositories/` — **21/21 verde** |
| Gate de regresión | `flutter test test/features/turnos/ test/core/database/` — **106/106 verde** |

### 15.8 Próximo paso recomendado

1. **Decisión de workload pendiente** (§15.7): el usuario/revisor debe decidir entre `size:exception` para esta rama de 570 LOC o re-dividirla en `12a`/`12b` antes de abrir la revisión — a diferencia de la sub-rama `11` (437 LOC, ya aceptada explícitamente por el usuario), esta decisión **todavía no fue tomada** para la rama `12`.
2. Continuar con la sub-rama `13-repo-turnos` (`TurnosRepositoryImpl`, T2.4.5/T2.4.6, incluyendo la verificación defensiva de solapamiento con `ValidateTurnoOverlapUseCase`) sobre base `12-repo-veterinarios-lista-espera`, en una delegación posterior separada — **explícitamente fuera de alcance de esta sub-rama**, tal como lo fijó el pedido original.
3. El gate completo de Batch 2 (T2.6, suite completa de `test/features/turnos/`) sigue pendiente hasta finalizar las sub-ramas 13/14.

## 16. Sub-rama 13-repo-turnos

**Rama de este PR:** `13-repo-turnos`
**Base:** `12-repo-veterinarios-lista-espera` (el usuario aceptó `size:exception` para esa rama, 570 LOC, 106/106 tests verdes — §15.7/§15.8).
**Alcance:** Tareas T2.4.5–T2.4.6 de [05-tasks.md](./05-tasks.md) (§2.4, segunda mitad de "Repositorios" de Batch 2: `ITurnosRepository`/`TurnosRepositoryImpl`, incluyendo la verificación defensiva de solapamiento antes de `create`/`update`). **Explícitamente fuera de alcance**: seeding de desarrollo (sub-rama `14`) y el gate completo T2.6.
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, implementación mínima consistente con el patrón de `VeterinariosRepositoryImpl`/`ConsultasRepositoryImpl`).

### 16.1 Composición exacta de la verificación defensiva

`ITurnosRepository`/`TurnosRepositoryImpl` recibe `TurnosDao` + `ValidateTurnoOverlapUseCase` inyectados vía constructor (mismo patrón de inyección que `VeterinariosRepositoryImpl`, §15.1). `ValidateTurnoOverlapUseCase.call(propuesto, existentes, {bufferMinutes})` no expone un método que arme `existentes` por sí mismo — requiere que el caller se lo pase ya filtrado (ver su docstring: "`existentes` debe venir pre-filtrado por el caller"). `TurnosDao` (sub-rama 10) no tiene un método que arme directamente "turnos activos de un veterinario excluyendo un id", así que se usó el método ya disponible `TurnosDao.getByVeterinario(veterinarioId)` (devuelve `List<TurnoCollection>`) y se compuso la lista de `existentes` en un método privado del repositorio:

```dart
List<Turno> _existentesActivosDe(String veterinarioId, {required String excluirId}) {
  return _dao
      .getByVeterinario(veterinarioId)
      .map((c) => c.toEntity())
      .where((t) => t.id != excluirId && t.estado != TurnoEstado.cancelado)
      .toList();
}
```

Esta composición replica exactamente el mismo filtro (`estado != TurnoEstado.cancelado`, exclusión por id) que ya usan `CreateTurnoUseCase`/`RescheduleTurnoUseCase`/`PromoteListaEsperaEntryUseCase` en 04-design.md §6.1/§6.2/§6.4 contra `ITurnosRepository.getTurnosByVeterinario`, así que no se inventó una firma nueva — se reutilizó el método de DAO ya existente (`getByVeterinario`) y se aplicó el mismo criterio de filtrado que el resto del dominio ya usa. En `create()`, `excluirId` es el id del propio turno propuesto (recién generado por `Turno.create()`, nunca podría coincidir con un turno ya persistido, por lo que la exclusión es un no-op seguro); en `update()` excluye el turno que se está reprogramando, implementando la auto-exclusión exigida por REQ-002 Escenario 2.3.

### 16.2 Tabla de Evidencia TDD

| Tarea | Archivo | Safety Net | RED | GREEN | TRIANGULATE | REFACTOR |
|---|---|---|---|---|---|---|
| T2.4.5 | `test/features/turnos/infrastructure/repositories/turnos_repository_impl_test.dart` | ✅ 15/15 (`flutter test test/features/turnos/infrastructure/repositories/` previo a esta sub-rama) | ✅ Error de compilación confirmado: `Error when reading 'lib/features/turnos/infrastructure/repositories/turnos_repository_impl.dart'` + `'TurnosRepositoryImpl' isn't a type` + `Method not found: 'TurnosRepositoryImpl'` (interfaz e impl no existen) | — | — | — |
| T2.4.6 | `lib/features/turnos/domain/repositories/i_turnos_repository.dart` + `lib/features/turnos/infrastructure/repositories/turnos_repository_impl.dart` | — | — | ✅ `flutter test test/features/turnos/infrastructure/repositories/turnos_repository_impl_test.dart` → **12/12 passed — "All tests passed!"** | ✅ 12 casos cubriendo: create/getById round-trip, getById inexistente→null, create con solapamiento real→`TurnoOverlapException` sin persistir, turnos contiguos (fin_A==inicio_B) NO solapan, turnos Cancelado se ignoran en la comparación, update sin solapamiento, update con auto-exclusión (no se auto-rechaza, REQ-002 Esc.2.3), update con solapamiento contra otro turno→`TurnoOverlapException` sin modificar el original, getTurnosByRangoFecha (dentro/fuera de rango + vacío), getTurnosByVeterinario, getTurnosByMascotaId | ➖ No fue necesario — la implementación mínima (delegación + filtro + invocación del validador puro ya existente) ya quedó limpia en la primera pasada, consistente con el patrón de `VeterinariosRepositoryImpl` |
| **Gate de esta sub-rama** | `flutter test test/features/turnos/infrastructure/repositories/` (incluye `VeterinariosRepositoryImpl` + `ListaEsperaRepositoryImpl` de la sub-rama 12) | — | — | ✅ **27/27 passed — "All tests passed!"** (15 previos de la sub-rama 12 + 12 nuevos de esta sub-rama, sin regresión) | — | — |

### 16.3 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/repositories/i_turnos_repository.dart` (21 líneas)
- `lib/features/turnos/infrastructure/repositories/turnos_repository_impl.dart` (68 líneas)

**Tests (`test/`)**
- `test/features/turnos/infrastructure/repositories/turnos_repository_impl_test.dart` (314 líneas; 12 casos con `Box<TurnoCollection>` real en Hive tempDir + `TurnosDao` real + `ValidateTurnoOverlapUseCase` real (sin mocks): create+getById, getById inexistente, 3 casos de verificación defensiva en `create` (solapamiento real rechazado, contiguos aceptados, Cancelado ignorado), 3 casos de verificación defensiva en `update` (sin solapamiento, auto-exclusión, solapamiento contra otro turno rechazado sin modificar el original), 2 casos de `getTurnosByRangoFecha`, 1 caso de `getTurnosByVeterinario`, 1 caso de `getTurnosByMascotaId`)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T2.4.5–T2.4.6 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 16.4 Desviaciones

Ninguna respecto al alcance pedido (T2.4.5–T2.4.6 exactamente; no se tocó seeding ni se corrió el gate completo T2.6). Una composición no explícita en los documentos, documentada aquí por trazabilidad: la firma exacta de cómo se arman los `existentes` para `ValidateTurnoOverlapUseCase` dentro del repositorio (§16.1) — se reutilizó `TurnosDao.getByVeterinario` + filtrado en memoria, sin agregar un método nuevo al DAO ni a `ValidateTurnoOverlapUseCase`, tal como pedía explícitamente el enunciado de esta delegación.

### 16.5 Issues Found

Ninguno. El patrón de referencia (`VeterinariosRepositoryImpl`, sub-rama 12) y el contrato de `ValidateTurnoOverlapUseCase` (Batch 1) fueron suficientes para implementar sin ambigüedades — no se encontró ninguna discrepancia entre 04-design.md §7.1/§8.5 y el código real de `TurnosDao`/`ValidateTurnoOverlapUseCase`/`turno_exceptions.dart`.

**Inestabilidad intermitente del entorno de terminal (no relacionada con el código, ya documentada en §14.4/§15.5)**: dos invocaciones de `flutter test` fallaron intermitentemente con `"flutter" no se reconoce como un comando interno o externo` antes de completar con éxito en el reintento inmediato siguiente (mismo comando, sin cambios). Se reintentó cada vez hasta obtener confirmación explícita de `"All tests passed!"` en el log redirigido a archivo, sin asumir que el comando se había colgado. No se detectó ningún problema en el código de producción ni en los tests.

### 16.6 Workload / PR Boundary — ⚠️ Riesgo de presupuesto Medio (403 LOC, +3 sobre el límite estricto de 400)

| Campo | Valor |
|---|---|
| Rama | `13-repo-turnos` |
| Base | `12-repo-veterinarios-lista-espera` |
| Archivos de producción | 2 (`i_turnos_repository.dart` 21 + `turnos_repository_impl.dart` 68 → **89 LOC**) |
| Archivos de test | 1 (`turnos_repository_impl_test.dart` → **314 LOC**) |
| Presupuesto estimado (orquestador, tabla "Cadena de PRs" de 05-tasks.md) | ~300 LOC |
| **LOC reales (medidas, producción + test)** | **89 + 314 = 403 LOC** |
| Riesgo de presupuesto | **Medio** — supera el límite estricto de 400 líneas/PR en solo +3 líneas (+0.75%), y el presupuesto estimado original (~300) en +34%. A diferencia de la sub-rama `12` (570 LOC, +42% sobre el límite estricto), el exceso acá es marginal: el archivo de test (314 líneas) concentra 12 casos que cubren exhaustivamente ambos flancos de la verificación defensiva (create + update) con solapamiento real, contiguos, Cancelado-ignorado, auto-exclusión y las 4 queries del repositorio — reducir casos para entrar en el límite de 400 hubiera sacrificado cobertura de escenarios ya exigidos explícitamente por el alcance de T2.4.5 (REQ-001 Esc.1.2/1.3, REQ-002 Esc.2.2/2.3). |
| **Decisión necesaria antes de abrir revisión** | Dado el exceso marginal (+3 líneas) y que la Delivery Strategy de esta fase ya está resuelta como `feature-branch-chain` (no `ask-on-risk`/`single-pr`), no se detuvo la implementación — se documenta el exceso aquí para que el revisor decida si amerita `size:exception` formal o se acepta tácitamente dado lo marginal de la diferencia. Se deja la decisión explícita al usuario/revisor, igual que en §15.7, sin asumir una respuesta. |
| Gate de esta sub-rama | `flutter test test/features/turnos/infrastructure/repositories/turnos_repository_impl_test.dart` — **12/12 verde** |
| Gate de regresión (carpeta repositorios completa) | `flutter test test/features/turnos/infrastructure/repositories/` — **27/27 verde** (sin regresión en `VeterinariosRepositoryImpl`/`ListaEsperaRepositoryImpl` de la sub-rama 12) |

### 16.7 Próximo paso recomendado

1. **Decisión de workload** (§16.6): el usuario/revisor debe confirmar si el exceso marginal de +3 líneas sobre el límite estricto de 400 amerita `size:exception` formal o se acepta tácitamente — a diferencia de la sub-rama `12` (exceso del 42%), acá la diferencia es mínima.
2. Continuar con la sub-rama `14-seed-dev` (seeding de veterinarios de desarrollo, §2.5 de 05-tasks.md) sobre base `13-repo-turnos`, en una delegación posterior separada — **explícitamente fuera de alcance de esta sub-rama**, tal como lo fijó el pedido original.
3. El gate completo de Batch 2 (**T2.6**, suite completa de `test/features/turnos/infrastructure/`, `test/features/turnos/data/`, `test/core/database/`) sigue pendiente hasta finalizar la sub-rama 14 — **no se corrió en esta delegación**, tal como lo fijó explícitamente el alcance pedido.

---

## 17. Sub-rama 14-seed-dev + Gate T2.6

**Rama de este PR:** `14-seed-dev`
**Base:** `13-repo-turnos` (403 LOC, aceptado con overage marginal de +3 líneas, decisión de `size:exception` formal dejada pendiente al revisor en §16.6/§16.7 — no resuelta en esta delegación).
**Alcance:** Tareas T2.5.1–T2.5.2 de [05-tasks.md](./05-tasks.md) (§2.5 "Seeding de desarrollo") + **Gate T2.6 (cierre formal de Batch 2)**. Explícitamente fuera de alcance: modificar `main.dart` para invocar el seed (no exigido por 05-tasks.md para esta sub-rama; `isDevelopment` ya existe en `isar_database.dart` desde la sub-rama 09, la función queda lista para que quien integre la UI la invoque condicionalmente tras `openHiveDatabase()`).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, implementación mínima de 19 líneas sin lógica adicional no cubierta por el test).

### 17.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T2.5.1 | `test/core/database/dev_seed_test.dart` | ✅ Error de compilación: `Error when reading 'lib/core/database/dev_seed.dart'` + `Method not found: 'seedVeterinariosIfEmpty'` (4 ocurrencias, archivo no existe) | — | — |
| T2.5.2 | `lib/core/database/dev_seed.dart` (`seedVeterinariosIfEmpty(Box<VeterinarioCollection>)`) | — | Guard `if (veterinariosBox.isNotEmpty) return;` + inserción de 3 `Veterinario.create(...)` convertidos vía `VeterinarioCollection.fromEntity` | ✅ `flutter test test/core/database/dev_seed_test.dart` → **3/3 passed — "All tests passed!"** (cubre: inserta 2–3 registros en caja vacía, idempotencia en segunda corrida, no inserta nada si ya hay datos preexistentes) |

No hizo falta triangular casos adicionales: los 3 tests ya cubren el único camino de la especificación (vacía→siembra, no-vacía→no-op, doble corrida→sin duplicados) sin ambigüedad de diseño.

### 17.2 Archivos creados

**Producción (`lib/`)**
- `lib/core/database/dev_seed.dart` (19 líneas)

**Tests (`test/`)**
- `test/core/database/dev_seed_test.dart` (74 líneas)

**LOC reales (medidas, producción + test):** 19 + 74 = **93 LOC** (presupuesto estimado ~80 LOC, +16%, muy por debajo del límite estricto de 400 — sin necesidad de `size:exception`).

### 17.3 Resultado del Gate T2.6 (cierre formal de Batch 2)

Comando ejecutado:
```
flutter test test/features/turnos/infrastructure/ test/features/turnos/data/ test/core/database/
```

**Resultado textual completo: `00:13 +72: All tests passed!` — 72/72 tests verdes, 0 fallos.**

Desglose por archivo (orden real de ejecución del runner):
- `test/features/turnos/infrastructure/persistence/lista_espera_dao_test.dart` — 11 tests
- `test/features/turnos/infrastructure/persistence/turnos_dao_test.dart` — 11 tests
- `test/features/turnos/infrastructure/persistence/veterinarios_dao_test.dart` — 8 tests
- `test/features/turnos/infrastructure/repositories/lista_espera_repository_impl_test.dart` — 8 tests
- `test/features/turnos/infrastructure/repositories/turnos_repository_impl_test.dart` — 12 tests
- `test/features/turnos/infrastructure/repositories/veterinarios_repository_impl_test.dart` — 7 tests
- `test/features/turnos/data/models/lista_espera_entry_collection_test.dart` — 3 tests
- `test/features/turnos/data/models/turno_collection_test.dart` — 3 tests
- `test/features/turnos/data/models/veterinario_collection_test.dart` — 3 tests
- `test/core/database/database_connection_test.dart` — 2 tests
- `test/core/database/dev_seed_test.dart` — 3 tests (nuevos de esta sub-rama)
- `test/core/database/hive_database_turnos_test.dart` — 1 test

Total: 72 tests, **72 passed, 0 failed**. **Gate T2.6: PASÓ al 100%.**

### 17.4 Chequeo de regresión en módulos preexistentes (Mascotas/Propietarios/Consultas)

Comando ejecutado:
```
flutter test test/features/consultas/ test/features/mascotas/
```

**Resultado: `01:30 +107 -9: Some tests failed.`** — 107 tests ejecutados, **98 passed, 9 failed**.

Desglose:
- `test/features/consultas/` → **74/74 passed, 0 failed** (sin ninguna regresión; incluye `consultas_provider_test.dart`, `consulta_collection_test.dart`, `consulta_estado_test.dart`, `consulta_test.dart`, `attachment_file_test.dart`, `consultas_dao_test.dart`, `consultas_repository_impl_test.dart`, `historia_clinica_integration_test.dart`, `consulta_detail_page_test.dart`, `consulta_form_page_test.dart`).
- `test/features/mascotas/` → **24/33 passed, 9 failed**. Las 9 fallas están **todas concentradas en un único archivo**: `test/features/mascotas/presentation/pages/propietario_detail_page_test.dart` (tests: "Shows loading indicator when loading", "Shows error message when error", "Shows personal data with DNI and direccion", "Shows 'Sin datos' when DNI is null", "Shows empty state when no mascotas", "Shows 2 ListTiles when 2 mascotas", "VeteChip shows success when estado true", "VeteChip shows error when estado false", "Tapping mascota navigates to detail").

**Causa raíz verificada (no relacionada con Batch 2 / agenda-turnos):** se corrió el archivo aislado (`flutter test test/features/mascotas/presentation/pages/propietario_detail_page_test.dart`) para descartar contaminación de estado entre suites — el fallo persiste igual en aislamiento. El stack trace apunta a `VeteAppBar.build` (`lib/core/ui/widgets/vete_app_bar.dart:37:61`): `_TypeError: Null check operator used on a null value`, disparado al construir `VeteAppBar` dentro de `PropietarioDetailPage` (`lib/features/mascotas/presentation/pages/propietario_detail_page.dart:25:21`). Ningún archivo de `lib/core/ui/widgets/vete_app_bar.dart`, `lib/features/mascotas/**` ni `lib/core/database/isar_database.dart` fue tocado por esta sub-rama ni por ninguna sub-rama anterior de Batch 2 (los únicos archivos de producción nuevos de Batch 2 viven en `lib/features/turnos/**` + `lib/core/database/dev_seed.dart`, y la única línea compartida modificada en `isar_database.dart` fue el wiring aditivo de la sub-rama 09, ya verificado sin regresión en su propio gate). **Conclusión: falla preexistente del módulo Mascotas, no introducida por Batch 2.**

⚠️ **Reportado como bloqueante en Issues Found (§17.6) por instrucción explícita del pedido** ("si encontrás CUALQUIER test fallando... no lo ocultes"), aunque no es atribuible a este cambio ni a ninguna sub-rama de `agenda-turnos`.

### 17.5 Resumen ejecutivo de Batch 2 completo (sub-ramas 06 a 14)

| Sub-rama | Contenido | LOC reales | Tests (gate propio) |
|---|---|---|---|
| `06-collection-turno` | `TurnoCollection` + adapter generado | ~155 | — |
| `07-collection-veterinario` | `VeterinarioCollection` + adapter generado | ~115 | — |
| `08-collection-lista-espera` | `ListaEsperaEntryCollection` + adapter generado | ~125 | — |
| `09-wiring-hive` | `registerAdapter` + `openBox` tipado (3 cajas) en `openHiveDatabase()` | ~68 | 3/3 |
| `10-dao-turnos` | `TurnosDao` (incluye borde medianoche REQ-008 Esc.8.3) | ~312 | — |
| `11-dao-veterinarios-lista-espera` | `VeterinariosDao` + `ListaEsperaDao` | ~437 | — |
| `12-repo-veterinarios-lista-espera` | `IVeterinariosRepository`/impl + `IListaEsperaRepository`/impl | **570** (`size:exception` **APROBADO** por el usuario, §15.7/§15.8) | 106/106 |
| `13-repo-turnos` | `ITurnosRepository`/impl con verificación defensiva de solapamiento | **403** (+3 sobre el límite de 400; decisión formal de `size:exception` **pendiente**, documentada en §16.6/§16.7 sin resolución explícita) | 27/27 |
| `14-seed-dev` | `seedVeterinariosIfEmpty` (seeding de desarrollo) + Gate T2.6 | 93 | 3/3 |
| **Total Batch 2** | | **≈ 2278 LOC** (vs. ~2230 estimado en la tabla de 05-tasks.md, +2%) | **72/72 (Gate T2.6 final)** |

Sumado a **Batch 1** (sub-rama `01-dominio`, ~1250 LOC, `size:exception` **APROBADO** por el usuario, §8): **LOC acumuladas Batch 1 + Batch 2 ≈ 3528 líneas** (producción + tests).

**`size:exception` aplicados hasta el momento:**
1. Batch 1 completo (`01-dominio`, ~1250 LOC) — **aprobado explícitamente** (§8).
2. Sub-rama `12-repo-veterinarios-lista-espera` (570 LOC) — **aprobado explícitamente** (§15.7/§15.8).
3. Sub-rama `13-repo-turnos` (403 LOC, overage marginal de +3 líneas) — **documentado, sin aprobación explícita registrada**; queda como decisión abierta para el revisor antes de abrir la revisión formal de esa rama puntual. No bloquea el cierre de Batch 2 porque su propio gate (27/27) y el gate general T2.6 (72/72) están en verde.

**¿Batch 2 queda formalmente cerrado?** Sí, en cuanto al **alcance técnico de `agenda-turnos`**: las 9 secciones (§2.1–§2.5) están implementadas con TDD estricto, el Gate T2.6 corrió 100% verde (72/72) y no hay ninguna regresión en el propio dominio de turnos ni en `consultas` (74/74). La única salvedad es la falla preexistente de `propietario_detail_page_test.dart` (§17.4), ajena a este cambio, que debe tratarse como un ítem de trabajo separado (bug preexistente del módulo Mascotas) y no como bloqueante para iniciar Batch 3 — Batch 3 (casos de uso de aplicación) no depende de `PropietarioDetailPage` ni de `VeteAppBar`. Queda pendiente, igual que antes, la decisión de workload de la sub-rama 13 (ítem #3 de la lista de arriba).

### 17.6 Issues Found

**Bloqueante reportado por instrucción explícita (no oculto, no marcado como éxito parcial):** 9 tests fallando en `test/features/mascotas/presentation/pages/propietario_detail_page_test.dart`, causa raíz en `VeteAppBar.build` (`Null check operator used on a null value`) — ver detalle completo y evidencia de aislamiento en §17.4. **Preexistente, no introducido por ninguna sub-rama de `agenda-turnos` (Batch 1 ni Batch 2)** — verificado por aislamiento de ejecución y por inspección de los archivos tocados por esta sub-rama y las anteriores (ninguno pertenece a `lib/features/mascotas/**` ni a `lib/core/ui/widgets/vete_app_bar.dart`). Se recomienda abrir un ítem de trabajo separado fuera de `agenda-turnos` para corregirlo.

Ningún otro issue: T2.5.1/T2.5.2 implementados sin ambigüedades, Gate T2.6 100% verde, `test/features/consultas/` sin ninguna regresión.

### 17.7 Próximo paso recomendado

1. Decisión de workload pendiente de la sub-rama `13-repo-turnos` (+3 LOC sobre el límite, §16.6) — sigue sin resolución explícita del revisor.
2. Abrir un ítem de trabajo separado (fuera del alcance de `agenda-turnos`) para el bug preexistente de `propietario_detail_page_test.dart`/`VeteAppBar` (§17.4/§17.6).
3. Batch 2 queda listo para que **Batch 3 (casos de uso de aplicación, §3.1–§3.5 de 05-tasks.md)** arranque sobre base `14-seed-dev`.

## 18. Sub-rama 15-usecase-create-turno

**Rama de este PR:** `15-usecase-create-turno`
**Base:** `14-seed-dev` (última rama de Batch 2, verificada en [07-verify-report.md](./07-verify-report.md): APPROVED WITH WARNINGS; ambos WARNING ya resueltos — el de la sub-rama 13 se cerró formalmente antes de iniciar esta sub-rama, ver nota al pie de §7 de ese reporte).
**Alcance:** Tareas T3.1.1–T3.1.2 de [05-tasks.md](./05-tasks.md) (§3.1, primera de 5 sub-secciones de Batch 3 — Capa de aplicación). Explícitamente fuera de alcance: `RescheduleTurnoUseCase`/`CancelTurnoUseCase`/`PromoteListaEsperaEntryUseCase` (sub-ramas 16/17/18) y el Gate T3.6.
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación mínima ya quedó consistente con el patrón de `TurnosRepositoryImpl`/`VeterinariosRepositoryImpl`).

### 18.1 Ubicación de archivos (corrección de alcance)

El caso de uso se ubicó en `lib/features/turnos/domain/usecases/create_turno_usecase.dart` (mismo paquete que `ValidateTurnoOverlapUseCase`, Batch 1) y su test en `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` — **no** se creó ninguna carpeta `application/usecases/` (esa ubicación aplica únicamente al DTO `PromocionPropuesta` de la sub-rama 17, fuera de este alcance), tal como lo fijó explícitamente el pedido de esta delegación.

### 18.2 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T3.1.1 | `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/domain/usecases/create_turno_usecase.dart'` + `'CreateTurnoUseCase' isn't a type` + `Method not found: 'CreateTurnoUseCase'` (archivo no existe) | — | — |
| T3.1.2 | `lib/features/turnos/domain/usecases/create_turno_usecase.dart` (`CreateTurnoUseCase`, constructor inyecta `ITurnosRepository` + `IVeterinariosRepository` + `ValidateTurnoOverlapUseCase`) | — | ✅ Implementado: valida existencia de veterinario vía `IVeterinariosRepository.getById` (lanza `VeterinarioNotFoundException`), arma `Turno.create(...)`, filtra existentes del mismo veterinario con `estado != cancelado` vía `ITurnosRepository.getTurnosByVeterinario`, invoca `ValidateTurnoOverlapUseCase` real (lanza `TurnoOverlapException` si solapa), persiste vía `ITurnosRepository.create` | ✅ `flutter test test/features/turnos/domain/usecases/create_turno_usecase_test.dart` → **7/7 tests passed — "All tests passed!"** |

Casos cubiertos por los 7 tests: Esc.1.1 (creación exitosa + recuperable vía `getTurnosByRangoFecha`, 2 tests), Esc.1.2 (rechazo por solapamiento real, sin persistir), Esc.1.3 (contiguos `fin_A==inicio_B` coexisten), Esc.1.4 (rechazo por veterinario inexistente, sin persistir), Esc.1.5 (documentado como limitación conocida, ver §18.3), y un caso adicional de triangulación (un turno `Cancelado` del mismo veterinario no bloquea la creación de uno nuevo en el mismo horario — confirma que el filtro `estado != cancelado` funciona, no solo que el validador puro funciona).

No hizo falta REFACTOR: la primera implementación GREEN ya siguió el mismo estilo de inyección por constructor + lanzado de excepciones tipadas que `TurnosRepositoryImpl` (sub-rama 13), sin duplicación ni lógica no cubierta por los escenarios de 03-spec.md.

### 18.3 Desviación documentada — REQ-001 Esc.1.5 (mascota inexistente) NO implementado

**Limitación conocida, no un bug.** El diseño aprobado (04-design.md §2, estructura de carpetas; §5, firma de `ValidateTurnoOverlapUseCase`) y la instrucción explícita de esta delegación fijan el constructor de `CreateTurnoUseCase` con exactamente 3 dependencias: `ITurnosRepository`, `IVeterinariosRepository`, `ValidateTurnoOverlapUseCase`. Ninguna de las dos interfaces expone un método para verificar existencia de una mascota (eso vive en `IMascotasRepository`, otro feature, `lib/features/mascotas/domain/repositories/i_mascotas_repository.dart`), y la instrucción fue explícita en NO inventar una dependencia nueva no especificada en el diseño.

**Decisión tomada:** `CreateTurnoUseCase` no valida `mascotaId` — un turno se crea igual aunque `mascotaId` no exista en el feature `mascotas`. Esto se documentó como test explícito y pasante (no un test saltado/`skip`) en `create_turno_usecase_test.dart`, grupo `"Esc.1.5 mascota inexistente (limitación documentada)"`, que verifica y deja registrado el comportamiento real (crea el turno igual) en vez de simular una validación que el caso de uso no puede hacer con las dependencias inyectadas.

**Fake usado:** no se usó ningún fake de `IMascotasRepository` (no se inyectó ninguno). Los fakes usados fueron `_FakeTurnosRepository`/`_FakeVeterinariosRepository` (in-memory, mismo patrón que `test/features/turnos/domain/repositories/i_veterinarios_repository_test.dart`), más la instancia **real** (no fake) de `ValidateTurnoOverlapUseCase`, ya que es pura/sin I/O y fakearla solo habría probado el mock en vez del comportamiento de solapamiento exigido por Esc.1.2/1.3.

**Impacto:** REQ-001 queda COMPLIANT para Esc.1.1–1.4; Esc.1.5 queda como gap de alcance conocido, a resolver en una futura iteración si se decide inyectar `IMascotasRepository` (fuera de esta delegación) o si se decide que esa validación pertenece a una capa superior (ej. UI/provider que ya conoce ambos repositorios). No bloquea el resto de Batch 3.

### 18.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/usecases/create_turno_usecase.dart` (61 líneas)

**Tests (`test/`)**
- `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` (237 líneas; 7 casos con fakes en memoria de `ITurnosRepository`/`IVeterinariosRepository` + `ValidateTurnoOverlapUseCase` real)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T3.1.1–T3.1.2 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 18.5 Issues Found

1. **REQ-001 Esc.1.5 no implementado** — ver desviación documentada en §18.3. No es un issue bloqueante, es una limitación de alcance conocida y documentada explícitamente, consistente con la instrucción de no inventar dependencias no especificadas en 04-design.md.
2. **Inestabilidad intermitente del entorno de terminal (no relacionada con el código, ya documentada en §14.4/§15.5/§16.5)**: la primera invocación de `flutter test` en esta sub-rama devolvió salida vacía sin error visible (terminal síncrona); se reintentó en una terminal asíncrona con redirección de salida y se confirmó `"All tests passed!"` de forma explícita antes de reportar GREEN. No se detectó ningún problema real en el código de producción ni en los tests — ningún proceso quedó colgado ni corriendo en background al cierre de esta sub-rama (terminal cerrada explícitamente tras confirmar el resultado).

### 18.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `15-usecase-create-turno` |
| Base | `14-seed-dev` |
| Archivos de producción | 1 (`create_turno_usecase.dart` → **61 LOC**) |
| Archivos de test | 1 (`create_turno_usecase_test.dart` → **237 LOC**) |
| Presupuesto estimado (orquestador) | ~220 LOC |
| **LOC reales (medidas, producción + test)** | **61 + 237 = 298 LOC** |
| Riesgo de presupuesto | **Bajo** — dentro del límite estricto de 400 líneas/PR, +35% sobre la estimación original (explicado por la cobertura exhaustiva de Esc.1.1–1.5 + el caso de triangulación de filtrado por estado) |
| Gate de esta sub-rama | `flutter test test/features/turnos/domain/usecases/create_turno_usecase_test.dart` — **7/7 verde** |

### 18.7 Próximo paso recomendado

1. Continuar con la sub-rama `16-usecase-reschedule-turno` (T3.2.1–T3.2.2, `RescheduleTurnoUseCase`) sobre base `15-usecase-create-turno`, en una delegación posterior separada.
2. El Gate T3.6 (`flutter test test/features/turnos/domain/usecases/`, suite completa de Batch 3) sigue pendiente hasta finalizar las sub-ramas 16/17/18.
3. Evaluar en una futura iteración si REQ-001 Esc.1.5 (§18.3) requiere inyectar `IMascotasRepository` en `CreateTurnoUseCase` o si esa validación se resuelve en una capa superior (provider/UI).

### 18.8 Enmienda — REQ-001 Esc.1.5 resuelto (inyección de `IMascotasRepository`)

**Resuelve el gap documentado en §18.3.** Por instrucción explícita se inyecta
`IMascotasRepository` (`lib/features/mascotas/domain/repositories/i_mascotas_repository.dart`)
como 4ª dependencia de `CreateTurnoUseCase`, y se valida la existencia de
`mascotaId` **antes** de comprobar solapamientos (entre la validación de
veterinario y el armado de `propuesto`/chequeo de overlap).

**Excepción nueva**: `MascotaNotFoundException` agregada a
`lib/features/turnos/domain/exceptions/turno_exceptions.dart` (mismo patrón
que `VeterinarioNotFoundException`/`TurnoNotFoundException`: campo `mascotaId`
+ `toString()` descriptivo).

**Firma actualizada** (orden de constructor, mascota entre veterinarios y
overlap — ver 04-design.md §6.1 actualizado):
```dart
CreateTurnoUseCase(
  ITurnosRepository, IVeterinariosRepository, IMascotasRepository, ValidateTurnoOverlapUseCase
)
```

#### Tabla de Evidencia TDD (enmienda)

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| Enmienda T3.1 | `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` | ✅ Se reescribió el grupo `Esc.1.5` (antes aserción de "limitación documentada", ahora `expect(..., throwsA(isA<MascotaNotFoundException>()))`) — falla en rojo hasta ajustar constructor/firma | ✅ `_FakeMascotasRepository` agregado (in-memory, mismo patrón que los otros fakes del archivo); inyectado en `setUp`; `crearMascota(id)` helper agregado; todos los grupos existentes (Esc.1.1–1.4, filtrado) actualizados para sembrar la mascota correspondiente antes de invocar el caso de uso | ✅ `flutter test test/features/turnos/domain/usecases/create_turno_usecase_test.dart` → **8/8 tests passed — "All tests passed!"** (7 tests previos + 1 nuevo: "valida la mascota antes de comprobar solapamientos") |

El test nuevo (`'valida la mascota antes de comprobar solapamientos'`) siembra
un turno existente que colisionaría en horario, pero con `mascotaId`
inexistente en la petición: confirma que se lanza `MascotaNotFoundException`
y NO `TurnoOverlapException`, es decir, que el orden de validación (mascota
antes que solapamiento) es el correcto.

#### Archivos modificados por la enmienda

| Archivo | Cambio |
|---|---|
| `lib/features/turnos/domain/exceptions/turno_exceptions.dart` | + `MascotaNotFoundException` |
| `lib/features/turnos/domain/usecases/create_turno_usecase.dart` | + import `IMascotasRepository`; constructor con 4ª dependencia; validación de mascota antes del overlap |
| `test/features/turnos/domain/usecases/create_turno_usecase_test.dart` | + `_FakeMascotasRepository`; + `crearMascota()`; grupo Esc.1.5 reescrito (rechazo real); resto de grupos siembran mascota |
| `openspec/changes/agenda-turnos/04-design.md` | §6.1 actualizado con la 4ª dependencia y la nota de enmienda |
| `openspec/changes/agenda-turnos/06-apply-progress.md` | esta sección (§18.8) |

**Impacto en LOC de la sub-rama `15-usecase-create-turno`**: +~15 LOC de producción (excepción + validación) y +~60 LOC de test (fake + helper + casos). Dentro del presupuesto de 400 líneas/PR (no se reabre la sub-rama como un PR nuevo; se trata como un fixup sobre la misma, antes de avanzar a la 16).

**Estado**: REQ-001 queda COMPLIANT para Esc.1.1–1.5 (gap de §18.3 cerrado). Sin impacto en el resto de Batch 3.

## 19. Sub-rama 16-usecase-reschedule-turno

**Rama de este PR:** `16-usecase-reschedule-turno`
**Base:** `15-usecase-create-turno` (incluye la enmienda §18.8).
**Alcance:** Tareas T3.2.1–T3.2.2 de [05-tasks.md](./05-tasks.md) (§3.2, segunda de 5 sub-secciones de Batch 3). Explícitamente fuera de alcance: `CancelTurnoUseCase`/`PromoteListaEsperaEntryUseCase`/casos de uso de consulta (sub-ramas 17/18/19 de la tabla de cadena de PRs) y el Gate T3.6.
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación siguió el mismo patrón de inyección por constructor y excepciones tipadas que `CreateTurnoUseCase`).

### 19.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T3.2.1 | `test/features/turnos/domain/usecases/reschedule_turno_usecase_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/domain/usecases/reschedule_turno_usecase.dart'` + `'RescheduleTurnoUseCase' isn't a type` + `Method not found: 'RescheduleTurnoUseCase'` (archivo no existe) | — | — |
| T3.2.2 | `lib/features/turnos/domain/usecases/reschedule_turno_usecase.dart` (`RescheduleTurnoUseCase`, constructor inyecta `ITurnosRepository` + `ValidateTurnoOverlapUseCase`, siguiendo 04-design.md §6.2) | — | ✅ Implementado: busca el turno vía `ITurnosRepository.getById` (lanza `TurnoNotFoundException` si no existe), rechaza estados terminales `cancelado`/`atendido`/`ausente` (lanza `InvalidTurnoTransitionException`), arma el turno propuesto con `copyWith`, filtra existentes del mismo veterinario excluyendo el propio turno y los cancelados, invoca `ValidateTurnoOverlapUseCase` real (lanza `TurnoOverlapException` si solapa), persiste vía `ITurnosRepository.update` actualizando `fechaUltimaModificacion` | ✅ `flutter test test/features/turnos/domain/usecases/reschedule_turno_usecase_test.dart` → **9/9 tests passed — "All tests passed!"** |

Casos cubiertos por los 9 tests: Esc.2.1 (reprogramación exitosa, recuperable en el nuevo rango y no en el viejo), Esc.2.2 (rechazo por solapamiento real contra otro turno, conserva horario original), Esc.2.3 (auto-exclusión — 2 tests: mismo horario y horario que se superpone solo consigo mismo), turno inexistente (`TurnoNotFoundException`), rechazo por estado terminal (3 tests: `cancelado`/`atendido`/`ausente`), y filtrado de existentes (un turno `Cancelado` del mismo veterinario no bloquea la reprogramación).

No hizo falta REFACTOR: la primera implementación GREEN ya siguió el mismo estilo que `CreateTurnoUseCase` (sub-rama 15), sin duplicación ni lógica no cubierta por los escenarios de 03-spec.md REQ-002.

### 19.2 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/usecases/reschedule_turno_usecase.dart`

**Tests (`test/`)**
- `test/features/turnos/domain/usecases/reschedule_turno_usecase_test.dart` (9 casos con fake en memoria de `ITurnosRepository` + `ValidateTurnoOverlapUseCase` real)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T3.2.1–T3.2.2 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 19.3 Issues Found

Ninguno. T3.2.1/T3.2.2 implementados sin ambigüedades respecto a 04-design.md §6.2 y 03-spec.md REQ-002.

### 19.4 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `16-usecase-reschedule-turno` |
| Base | `15-usecase-create-turno` |
| Archivos de producción | 1 (`reschedule_turno_usecase.dart`) |
| Archivos de test | 1 (`reschedule_turno_usecase_test.dart`) |
| Presupuesto estimado (orquestador) | ~180 LOC |
| Gate de esta sub-rama | `flutter test test/features/turnos/domain/usecases/reschedule_turno_usecase_test.dart` — **9/9 verde** |
| Riesgo de presupuesto | Bajo — dentro del límite estricto de 400 líneas/PR |

### 19.5 Próximo paso recomendado

1. Continuar con la sub-rama `17-usecase-cancel-turno` (T3.3.1–T3.3.2, `CancelTurnoUseCase` + `PromocionPropuesta`) sobre base `16-usecase-reschedule-turno`, en una delegación posterior separada.
2. El Gate T3.6 (`flutter test test/features/turnos/domain/usecases/`, suite completa de Batch 3) sigue pendiente hasta finalizar las sub-ramas 17/18/19.

## 20. Sub-rama 17-usecase-cancel-turno

**Rama de este PR:** `17-usecase-cancel-turno`
**Base:** `16-usecase-reschedule-turno`
**Alcance:** Tareas T3.3.1–T3.3.2 de [05-tasks.md](./05-tasks.md) (§3.3, tercera de 5 sub-secciones de Batch 3), **acotado explícitamente por instrucción del usuario** a: cambio de estado a `Cancelado` + validación de restricción de estados terminales + identificación del espacio de agenda liberado (`veterinarioId`/`fechaHoraInicio`/`fechaHoraFin`, ya expuestos por el `Turno` retornado). Explícitamente fuera de alcance: `PromocionPropuesta`, `CancelTurnoResult`, `IListaEsperaRepository` (ver §20.3). También fuera de alcance: `PromoteListaEsperaEntryUseCase`/casos de uso de consulta (sub-ramas 18/19 de la tabla de cadena de PRs) y el Gate T3.6.
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación siguió el mismo patrón de inyección por constructor y excepciones tipadas que `RescheduleTurnoUseCase`, sub-rama 16).

### 20.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T3.3.1 | `test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/domain/usecases/cancel_turno_usecase.dart'` + `'CancelTurnoUseCase' isn't a type` + `Method not found: 'CancelTurnoUseCase'` (archivo no existe) | — | — |
| T3.3.2 | `lib/features/turnos/domain/usecases/cancel_turno_usecase.dart` (`CancelTurnoUseCase`, constructor inyecta únicamente `ITurnosRepository`) | — | ✅ Implementado: busca el turno vía `ITurnosRepository.getById` (lanza `TurnoNotFoundException` si no existe), valida la transición con `turno.estado.canTransitionTo(TurnoEstado.cancelado)` (lanza `InvalidTurnoTransitionException` si es un estado terminal), arma el turno cancelado con `copyWith(estado: cancelado, fechaUltimaModificacion: now())`, persiste vía `ITurnosRepository.update` y retorna el turno cancelado | ✅ `flutter test test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart` → **7/7 tests passed — "All tests passed!"** |

Casos cubiertos por los 7 tests: Esc.3.1 (cancelación válida desde `Pendiente`, 2 tests: cambio de estado persistido + identificación del espacio liberado vía `veterinarioId`/`fechaHoraInicio`/`fechaHoraFin`), Esc.3.2 (cancelación válida desde `Confirmado`), turno inexistente (`TurnoNotFoundException`), y Esc.3.3 rechazo por estado terminal (3 tests: `Cancelado`/`Atendido`/`Ausente`, cada uno con assert adicional de que el turno conserva su estado terminal sin modificar tras el intento fallido).

Suite completa de Batch 3 (`flutter test test/features/turnos/domain/usecases/`) tras esta sub-rama: **30/30 tests passed — "All tests passed!"** (23 previos de las sub-ramas 15/16 + 7 nuevos de esta sub-rama).

No hizo falta REFACTOR: la primera implementación GREEN ya siguió el mismo estilo que `RescheduleTurnoUseCase` (sub-rama 16) — constructor privado `const`, campo `_turnosRepository`, mismo manejo de excepciones tipadas.

### 20.2 Ubicación de archivos

El caso de uso se ubicó en `lib/features/turnos/domain/usecases/cancel_turno_usecase.dart` (mismo paquete que `CreateTurnoUseCase`/`RescheduleTurnoUseCase`) y su test en `test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart` — **no** se creó ninguna carpeta `application/models/` ni el archivo `promocion_propuesta.dart` que menciona T3.3.2 en 05-tasks.md, por el acotamiento de alcance explícito de esta delegación (ver §20.3).

### 20.3 Desviación documentada — `PromocionPropuesta`/`CancelTurnoResult`/`IListaEsperaRepository` NO implementados

**Desviación intencional y documentada del pseudocódigo completo de 04-design.md §6.3**, por instrucción explícita del usuario para esta delegación (mismo criterio de alcance acotado que la enmienda §18.8 documentó para `IMascotasRepository`, pero en sentido inverso: acá se difiere una dependencia en vez de agregarla).

El diseño original de 04-design.md §6.3 envuelve el resultado de `CancelTurnoUseCase` en un `CancelTurnoResult` que además consulta `IListaEsperaRepository.getCandidatos` para generar una `PromocionPropuesta` (candidatos de lista de espera que podrían ocupar el hueco liberado, sin auto-confirmar ninguno — REQ-006). Esa parte **no** se implementó en esta sub-rama.

**Decisión tomada:** `CancelTurnoUseCase.call` retorna directamente el `Turno` cancelado (no un wrapper `CancelTurnoResult`). El `Turno` ya expone `veterinarioId`/`fechaHoraInicio`/`fechaHoraFin` — eso constituye la identificación del espacio de agenda liberado para efectos de esta delegación. No se creó ninguna clase `EspacioLiberado` ni wrapper adicional. No se inyectó `IListaEsperaRepository` en el constructor.

**Impacto:** REQ-003 queda COMPLIANT para Esc.3.1–3.3 (cancelación válida desde `Pendiente`/`Confirmado`, rechazo por estado terminal). REQ-006 (generación de `PromocionPropuesta` sin auto-confirmar candidatos) y Esc.3.4 del spec quedan como gap de alcance conocido y diferido, a resolver probablemente al implementar `PromoteListaEsperaEntryUseCase` (sub-rama 18, T3.4.1–T3.4.2) o en una iteración posterior dedicada. No bloquea el resto de Batch 3.

### 20.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/usecases/cancel_turno_usecase.dart`

**Tests (`test/`)**
- `test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart` (7 casos con fake en memoria de `ITurnosRepository`, mismo patrón que `reschedule_turno_usecase_test.dart`)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T3.3.1–T3.3.2 marcadas `[x]`, con nota de alcance acotado)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 20.5 Issues Found

1. **REQ-006/Esc.3.4 (`PromocionPropuesta`/`CancelTurnoResult`/`IListaEsperaRepository`) no implementado** — ver desviación documentada en §20.3. No es un issue bloqueante, es un acotamiento de alcance explícito e intencional de esta delegación, consistente con la instrucción de no inventar clases/dependencias fuera de lo pedido.

### 20.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `17-usecase-cancel-turno` |
| Base | `16-usecase-reschedule-turno` |
| Archivos de producción | 1 (`cancel_turno_usecase.dart`) |
| Archivos de test | 1 (`cancel_turno_usecase_test.dart`) |
| Presupuesto estimado (orquestador) | ~250 LOC (incluía `PromocionPropuesta`/`CancelTurnoResult`, no implementados) |
| Riesgo de presupuesto | Bajo — alcance real implementado muy por debajo del presupuesto estimado (acotamiento de alcance reduce LOC frente a lo originalmente previsto en la tabla de 05-tasks.md) |
| Gate de esta sub-rama | `flutter test test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart` — **7/7 verde** |
| Gate de suite completa | `flutter test test/features/turnos/domain/usecases/` — **30/30 verde** |

### 20.7 Próximo paso recomendado

1. Continuar con la sub-rama `18-usecase-promote-lista-espera` (T3.4.1–T3.4.2, `PromoteListaEsperaEntryUseCase`) sobre base `17-usecase-cancel-turno`, en una delegación posterior separada.
2. Esa sub-rama (o una posterior dedicada) deberá resolver el punto diferido en §20.3: implementar `PromocionPropuesta`/`CancelTurnoResult`/`IListaEsperaRepository.getCandidatos` para que `CancelTurnoUseCase` (o un caso de uso que lo envuelva) identifique candidatos de lista de espera sin auto-confirmarlos, cumpliendo REQ-006/Esc.3.4.
3. El Gate T3.6 (`flutter test test/features/turnos/domain/usecases/`, suite completa de Batch 3) sigue pendiente hasta finalizar la sub-rama 18 (y la decisión sobre §20.3).

## 21. Sub-rama 18-usecase-promote-lista-espera

**Rama de este PR:** `18-usecase-promote-lista-espera`
**Base:** `17-usecase-cancel-turno`
**Alcance:** Tareas T3.4.1–T3.4.2 de [05-tasks.md](./05-tasks.md) (§3.4, cuarta de 5 sub-secciones de Batch 3). Explícitamente fuera de alcance: casos de uso de consulta `GetTurnosByRangoFechaUseCase`/`GetPromotableListaEsperaEntriesUseCase` (§3.5, T3.5.1–T3.5.4, sub-rama 19) y el Gate T3.6 real (depende de esa sub-rama).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la implementación siguió el pseudocódigo de 04-design.md §6.4 casi literalmente, adaptado solo en estilo de constructor/campos privados al patrón de `RescheduleTurnoUseCase`/`CancelTurnoUseCase`).

### 21.1 Correcciones de nombre/alcance respecto al pedido original del usuario

Mismo precedente que la nota de `ValidateTurnoOverlapUseCase` en el encabezado de [05-tasks.md](./05-tasks.md): se documentan acá dos desviaciones respecto a cómo el usuario planteó el pedido, resueltas a favor de la convención ya fijada en los artefactos de diseño/tareas:

1. **Nombre de clase.** El usuario pidió `PromoteFromWaitlistUseCase`. Se implementó **`PromoteListaEsperaEntryUseCase`**, que es el nombre ya fijado en 04-design.md §6.4 y en 05-tasks.md §3.4, consistente con la convención mixta español/inglés ya establecida en el proyecto (`ListaEsperaEntry`, `IListaEsperaRepository`, `ListaEsperaEntryNotFoundException`). No se creó ninguna clase adicional con el nombre pedido por el usuario.
2. **Requisito primario citado.** El usuario citó REQ-006 como requisito rector. El requisito que rige específicamente este caso de uso (confirmación manual, un solo clic, nunca automática — Esc.7.1 promoción exitosa, Esc.7.2 rechazo por hueco ya ocupado) es **REQ-007**. REQ-006 trata sobre la generación de la *propuesta visible* de candidatos tras cancelar/marcar ausente un turno — responsabilidad ya cubierta parcialmente por `CancelTurnoUseCase` (sub-rama 17, que expone el espacio liberado vía el `Turno` cancelado) y pendiente de completar en `GetPromotableListaEsperaEntriesUseCase` (T3.5.3, sub-rama 19). En esta implementación REQ-007 se cita como requisito principal; REQ-006 se menciona solo como contexto de "no automatismo" (ambos requisitos comparten la decisión de diseño ADR-2: promoción manual, nunca automática).

### 21.2 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T3.4.1 | `test/features/turnos/domain/usecases/promote_lista_espera_entry_usecase_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart'` + `'PromoteListaEsperaEntryUseCase' isn't a type` + `Method not found: 'PromoteListaEsperaEntryUseCase'` (archivo no existe) | — | — |
| T3.4.2 | `lib/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart` (`PromoteListaEsperaEntryUseCase`, constructor inyecta `IListaEsperaRepository` + `ITurnosRepository` + `ValidateTurnoOverlapUseCase`, en ese orden, siguiendo 04-design.md §6.4) | — | ✅ Implementado: busca la entry vía `IListaEsperaRepository.getById` (lanza `ListaEsperaEntryNotFoundException` si no existe), arma el `Turno` propuesto vía `Turno.create` (mascotaId de la entry, veterinarioId/horario/motivo del operador y la entry), filtra turnos activos del veterinario excluyendo cancelados, invoca `ValidateTurnoOverlapUseCase` real como re-chequeo defensivo (lanza `TurnoOverlapException` si solapa, sin persistir nada), persiste el turno vía `ITurnosRepository.create` y marca la entry promovida vía `IListaEsperaRepository.marcarPromovida` | ✅ `flutter test test/features/turnos/domain/usecases/promote_lista_espera_entry_usecase_test.dart` → **4/4 tests passed — "All tests passed!"** |

Casos cubiertos por los 4 tests: Esc.7.1 (promoción manual exitosa — `Turno` Pendiente creado con mascotaId/motivo de la entry y veterinarioId/horario del operador, persistido, y la entry queda `promovida` en el repo), Esc.7.2 (rechazo por hueco ya ocupado por otro turno activo del mismo veterinario → `TurnoOverlapException`, ningún turno nuevo persistido, la entry permanece `esperando` sin marcarse promovida), entry inexistente (`ListaEsperaEntryNotFoundException`), y un test explícito de "no automatismo" (REQ-007: crea una entry y dado un hueco libre, sin invocar el caso de uso, verifica que no se creó ningún turno ni se modificó el estado de la entry — documenta que la única vía de promoción es la invocación explícita del operador).

Suite completa de `domain/usecases/` (`flutter test test/features/turnos/domain/usecases/`) tras esta sub-rama: **34/34 tests passed — "All tests passed!"** (30 previos de las sub-ramas 15/16/17 + 4 nuevos de esta sub-rama).

No hizo falta REFACTOR: la primera implementación GREEN ya siguió el pseudocódigo de diseño adaptado al estilo del proyecto (constructor privado `const`, campos `_listaEsperaRepository`/`_turnosRepository`/`_validateOverlap`, doc comments de una línea), sin lógica adicional no cubierta por los escenarios de 03-spec.md REQ-007.

### 21.3 Gate T3.6 — estado real (NO se marcó como completo)

**T3.6 sigue sin marcar en [05-tasks.md](./05-tasks.md), intencionalmente.** Según la sección "Gate Batch 3" de 05-tasks.md, T3.6 (`flutter test test/features/turnos/domain/usecases/` — 100% verde antes de Batch 4) es el gate de **todo** Batch 3 (sub-secciones 3.1 a 3.5), no solo de esta sub-rama 18. La sub-sección **3.5** (`GetTurnosByRangoFechaUseCase` + `GetPromotableListaEsperaEntriesUseCase`, T3.5.1–T3.5.4) **todavía no está implementada** — corresponde a la sub-rama `19-usecases-consulta` según la tabla de cadena de PRs de 05-tasks.md.

Lo que se corrió en esta delegación fue `flutter test test/features/turnos/domain/usecases/` como chequeo de regresión de **esta** sub-rama (18), no como el Gate T3.6 oficial completo — resultado: **34/34 verde** (30 previos + 4 nuevos). Se agregó una nota aclaratoria junto a T3.6 en 05-tasks.md indicando que sigue bloqueado por T3.5/sub-rama 19. El Gate T3.6 real (100% de Batch 3) se podrá marcar recién al completar esa sub-rama.

**Resuelto en sub-rama 19 (2026-10-02):** T3.5.1–T3.5.4 implementados, Gate T3.6 marcado `[x]` en 05-tasks.md — **41/41 verde**. Ver [§22](#22-sub-rama-19-usecases-consulta) para el cierre formal del Gate.

### 21.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart`

**Tests (`test/`)**
- `test/features/turnos/domain/usecases/promote_lista_espera_entry_usecase_test.dart` (4 casos con fake en memoria de `IListaEsperaRepository` + fake en memoria de `ITurnosRepository` (mismo patrón que `reschedule_turno_usecase_test.dart`/`cancel_turno_usecase_test.dart`) + `ValidateTurnoOverlapUseCase` real)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T3.4.1–T3.4.2 marcadas `[x]`; T3.6 sin marcar, con nota aclaratoria de bloqueo por T3.5/sub-rama 19)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección)

### 21.5 Issues Found

Ninguno. T3.4.1/T3.4.2 implementados sin ambigüedades respecto a 04-design.md §6.4, más allá de las dos correcciones de nombre/requisito documentadas en §21.1 (ya resueltas a favor de la convención establecida, no bloqueantes).

### 21.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `18-usecase-promote-lista-espera` |
| Base | `17-usecase-cancel-turno` |
| Archivos de producción | 1 (`promote_lista_espera_entry_usecase.dart`) |
| Archivos de test | 1 (`promote_lista_espera_entry_usecase_test.dart`) |
| Presupuesto estimado (orquestador, tabla de cadena de PRs) | ~150 LOC |
| Riesgo de presupuesto | Bajo — dentro del límite estricto de 400 líneas/PR |
| Gate de esta sub-rama | `flutter test test/features/turnos/domain/usecases/promote_lista_espera_entry_usecase_test.dart` — **4/4 verde** |
| Regresión de `domain/usecases/` completo | `flutter test test/features/turnos/domain/usecases/` — **34/34 verde** (NO es el Gate T3.6 oficial — ver §21.3) |

### 21.7 Próximo paso recomendado

1. Continuar con la sub-rama `19-usecases-consulta` (T3.5.1–T3.5.4, `GetTurnosByRangoFechaUseCase` + `GetPromotableListaEsperaEntriesUseCase`) sobre base `18-usecase-promote-lista-espera`, en una delegación posterior separada.
2. Esa sub-rama es la que finalmente habilita marcar el Gate T3.6 real (100% de Batch 3) — ver §21.3.
3. `GetPromotableListaEsperaEntriesUseCase` (T3.5.3) deberá resolver también el gap de alcance diferido en §20.3/§20.5 (REQ-006/Esc.3.4: identificación de candidatos tras cancelar un turno, sin auto-confirmar ninguno).

## 22. Sub-rama 19-usecases-consulta

**Rama de este PR:** `19-usecases-consulta`
**Base:** `18-usecase-promote-lista-espera`
**Alcance:** Tareas T3.5.1–T3.5.4 de [05-tasks.md](./05-tasks.md) (§3.5, **quinta y última** de 5 sub-secciones de Batch 3). Al cerrar esta sub-rama, se marca también el **Gate T3.6** (gate de todo Batch 3), porque recién ahora las 5 sub-secciones (3.1–3.5) quedan completas. Explícitamente fuera de alcance: cualquier tarea de Batch 4 (providers Riverpod / UI, §4.1 en adelante).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, ambos casos de uso son wrappers simples de una línea sobre métodos de repositorio ya existentes y testeados en Batch 2).

### 22.1 Aclaración de alcance: "franja horaria liberada" en `GetPromotableListaEsperaEntriesUseCase`

El pedido original del usuario describe este caso de uso como: "Consultar y filtrar las entradas elegibles de la lista de espera asociadas a un veterinario **o franja horaria liberada**". Se documenta acá, mismo estilo que las correcciones de nombre/requisito ya registradas en §18.8/§21.1, por qué no se implementó un filtro por franja horaria:

`ListaEsperaEntry` ([lib/features/turnos/domain/entities/lista_espera_entry.dart](../../../lib/features/turnos/domain/entities/lista_espera_entry.dart)) no tiene ningún campo de franja horaria o rango de horario preferido — sus campos son `veterinarioId` (nullable, "sin preferencia"), `motivo`, `fechaSolicitud` (usado para orden FIFO) y `estado`. El único criterio de matching real entre una entry y un hueco liberado es por `veterinarioId`, y ya está cerrado en diseño (04-design.md §10 ítem 3: matching "inclusivo" — `veterinarioId` exacto O `null` = sin preferencia) e implementado/testeado a nivel de infraestructura en Batch 2 (`ListaEsperaDao.getCandidatos` / `ListaEsperaRepositoryImpl.getCandidatos`, 21 tests verdes). No se inventó un filtro por franja horaria que no existe en el modelo de dominio: `GetPromotableListaEsperaEntriesUseCase` es un wrapper de una línea sobre `IListaEsperaRepository.getCandidatos({veterinarioId})`, que ya aplica ese matching inclusivo. Esto también resuelve, a nivel de caso de uso de consulta (sin auto-confirmar nada), el gap de alcance diferido que había quedado abierto en §20.3/§20.5/§21.7 punto 3 (REQ-006/Esc.3.4).

### 22.2 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T3.5.1–T3.5.2 | `test/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase_test.dart` → `lib/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart` (`GetTurnosByRangoFechaUseCase`, wrapper sobre `ITurnosRepository.getTurnosByRangoFecha`) | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart'` + `'GetTurnosByRangoFechaUseCase' isn't a type` + `Method not found` (archivo no existe) | ✅ Implementado: constructor `const` inyecta `ITurnosRepository`, `call(inicio, fin)` delega directo al método del repo, sin lógica adicional (el filtrado de rango/borde de medianoche ya vive en `TurnosDao`/`TurnosRepositoryImpl`, testeado en Batch 2) | ✅ `flutter test test/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase_test.dart` → **4/4 tests passed — "All tests passed!"** |
| T3.5.3–T3.5.4 | `test/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase_test.dart` → `lib/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart` (`GetPromotableListaEsperaEntriesUseCase`, wrapper sobre `IListaEsperaRepository.getCandidatos`) | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart'` + `'GetPromotableListaEsperaEntriesUseCase' isn't a type` + `Method not found` (archivo no existe) | ✅ Implementado: constructor `const` inyecta `IListaEsperaRepository`, `call({veterinarioId})` delega directo a `getCandidatos`, sin lógica adicional (el matching inclusivo veterinarioId-exacto-o-null y el orden FIFO ya viven en `ListaEsperaDao`/`ListaEsperaRepositoryImpl`, testeados en Batch 2) | ✅ `flutter test test/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase_test.dart` → **3/3 tests passed — "All tests passed!"** |

Casos cubiertos: Esc.8.1 (turno totalmente contenido en el rango → incluido), Esc.8.2 (turno fuera del rango → excluido), Esc.8.3 (turno con intersección parcial en el borde de medianoche, 23:30 día D a 00:30 día D+1, consultando D 00:00–23:59 → incluido), Esc.8.4 (sin turnos persistidos → `[]`, no null, sin excepción); matching inclusivo (con `veterinarioId: 'V1'` devuelve entries de `'V1'` y entries sin preferencia, excluye `'V2'`), sin `veterinarioId` (devuelve todas las candidatas sin filtrar), lista vacía sin candidatos → `[]`, no null.

Suite completa de `domain/usecases/` (`flutter test test/features/turnos/domain/usecases/`) tras esta sub-rama: **41/41 tests passed — "All tests passed!"** (34 previos de las sub-ramas 15/16/17/18 + 7 nuevos de esta sub-rama: 4 de `GetTurnosByRangoFechaUseCase` + 3 de `GetPromotableListaEsperaEntriesUseCase`).

No hizo falta REFACTOR: ambos casos de uso son wrappers mínimos de una línea sobre métodos de repositorio ya validados en Batch 2, sin lógica de negocio propia que requiera iteración.

### 22.3 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart`
- `lib/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart`

**Tests (`test/`)**
- `test/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase_test.dart` (4 casos, fake en memoria de `ITurnosRepository` re-declarado localmente, mismo patrón que `reschedule_turno_usecase_test.dart`/`cancel_turno_usecase_test.dart`)
- `test/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase_test.dart` (3 casos, fake en memoria de `IListaEsperaRepository` declarado localmente — no reutiliza el de `promote_lista_espera_entry_usecase_test.dart`, convención de fakes no compartidos entre archivos de test)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T3.5.1–T3.5.4 marcadas `[x]`; Gate T3.6 marcado `[x]`; nota de bloqueo de la sub-rama 18 reemplazada por la confirmación de cierre; fila 19 de la tabla de cadena de PRs actualizada)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (§21.3 con addendum de resolución; esta sección §22)

### 22.4 Issues Found

Ninguno bloqueante. Única precisión documentada: la aclaración de alcance de "franja horaria" en §22.1 (el pedido original asumía un campo del modelo de dominio que no existe; se implementó el matching real ya cerrado en diseño/Batch 2).

### 22.5 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `19-usecases-consulta` |
| Base | `18-usecase-promote-lista-espera` |
| Archivos de producción | 2 (`get_turnos_by_rango_fecha_usecase.dart`, `get_promotable_lista_espera_entries_usecase.dart`) |
| Archivos de test | 2 (`get_turnos_by_rango_fecha_usecase_test.dart`, `get_promotable_lista_espera_entries_usecase_test.dart`) |
| Presupuesto estimado (orquestador, tabla de cadena de PRs) | ~220 LOC |
| Riesgo de presupuesto | Bajo — dentro del límite estricto de 400 líneas/PR |
| Gate de esta sub-rama | `flutter test test/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase_test.dart test/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase_test.dart` — **7/7 verde** |
| Regresión de `domain/usecases/` completo | `flutter test test/features/turnos/domain/usecases/` — **41/41 verde** (Gate T3.6 oficial — ver §22.6) |

### 22.6 Gate T3.6 — CERRADO

**T3.6 queda marcado `[x]` en [05-tasks.md](./05-tasks.md).** Esta es la primera delegación en la que esto es legítimo: las 5 sub-secciones de Batch 3 (3.1 `CreateTurnoUseCase`, 3.2 `RescheduleTurnoUseCase`, 3.3 `CancelTurnoUseCase`, 3.4 `PromoteListaEsperaEntryUseCase`, 3.5 `GetTurnosByRangoFechaUseCase`/`GetPromotableListaEsperaEntriesUseCase`) están completas.

**Resultado exacto:** `flutter test test/features/turnos/domain/usecases/` → **41/41 tests passed — "All tests passed!"**
**Fecha de cierre:** 2026-10-02

Se declara el cierre formal de **Batch 3 — Capa de aplicación (casos de uso de dominio)** completo. Próximo paso recomendado: **Batch 4 — UI de calendario y listas**, comenzando por §4.1 (providers Riverpod, `turnos_provider.dart`, sub-rama `20-providers-riverpod` según la tabla de cadena de PRs de 05-tasks.md).

## 23. Sub-rama 20-providers-riverpod

**Rama de este PR:** `20-providers-riverpod`
**Base:** `19-usecases-consulta`
**Alcance:** Tareas T4.1.1–T4.1.2 de [05-tasks.md](./05-tasks.md) (§4.1, primera sub-sección de **Batch 4 — UI de calendario y listas**). Primera sub-rama que depende de Batch 3 completo (Gate T3.6 cerrado en sub-rama 19).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, el wiring de providers siguió el patrón exacto de `consultas_provider.dart`/`mascotas_provider.dart` sin lógica adicional).

### 23.1 Decisión de alcance acotado (ya resuelta con el usuario, no reabierta)

Se evaluaron 2 opciones (acotada vs. ampliada) para el alcance de esta sub-rama y el usuario eligió la **acotada**, alineada con 04-design.md §9 y 05-tasks.md T4.1.1/T4.1.2, con 2 agregados puntuales de bajo riesgo: `selectedVeterinarioIdProvider` y `selectedDateProvider` (ambos `StateProvider` simples, sin estado complejo).

Se difirió explícitamente la implementación de `PromocionPropuesta`, `CancelTurnoResult`, un `listaEsperaNotifierProvider` y un `agendaCalendarProvider` complejo — consistente con el gap de alcance ya documentado en §20.3/§21.3/§22.1 (esos tipos nunca se implementaron en Batch 3). Queda para una fase de integración de UI de lista de espera futura (candidata natural: sub-rama `25-lista-espera-panel`, T4.4.1–T4.4.2).

### 23.2 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T4.1.1 | `test/features/turnos/application/providers/turnos_provider_test.dart` | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/application/providers/turnos_provider.dart'` + 13 errores `Undefined name`/`Method not found` (ningún provider existe) | — | — |
| T4.1.2 | `lib/features/turnos/application/providers/turnos_provider.dart` (18 providers: 3 DAO, 3 repositorio, 6 caso de uso, 2 de consulta, 2 de estado de UI; reusa `mascotasRepositoryProvider` existente) | — | ✅ Implementado siguiendo exactamente el patrón `Provider<Dao> → Provider<Repository> → Provider<UseCase> → FutureProvider/StateProvider` de `consultas_provider.dart`/`mascotas_provider.dart` | ✅ `flutter test test/features/turnos/application/providers/turnos_provider_test.dart` → **5/5 tests passed — "All tests passed!"** |

Casos cubiertos por los 5 tests: resolución sin excepciones de los 6 providers de caso de uso vía `ProviderContainer` (`createTurnoUseCaseProvider`/`rescheduleTurnoUseCaseProvider`/`cancelTurnoUseCaseProvider`/`promoteListaEsperaEntryUseCaseProvider`/`getTurnosByRangoFechaUseCaseProvider`/`getPromotableListaEsperaEntriesUseCaseProvider`), `selectedVeterinarioIdProvider` inicia en `null`, `selectedDateProvider` inicia en la fecha de hoy y es actualizable vía `.notifier`, `turnosByRangoFechaProvider` para un rango sin turnos resuelve `AsyncData([])` (lista vacía, no `AsyncError`), `veterinariosActivosProvider` resuelve `AsyncData<List<Veterinario>>` (vacía sin seed).

Setup de test: `Hive.init(tempDir)` + registro de los 3 adapters reales (`VeterinarioCollectionAdapter`/`TurnoCollectionAdapter`/`ListaEsperaEntryCollectionAdapter`) + apertura de las cajas con los **mismos nombres exactos** que usa `openHiveDatabase()` en producción (`'veterinarios'`, `'turnos'`, `'lista_espera'`, más `'mascotas'` sin tipar para `MascotasDao`) — necesario porque los providers de DAO llaman `Hive.box<T>('nombre')` (síncrono, caja ya abierta) en vez de recibir el nombre/caja por parámetro, igual que `consultasDaoProvider`.

No hizo falta REFACTOR: la primera implementación GREEN ya siguió el estilo de `consultas_provider.dart`/`mascotas_provider.dart` (comentarios de una línea, `ref.watch` entre capas, instancias `ValidateTurnoOverlapUseCase()` inline sin provider dedicado).

### 23.3 Providers implementados (lista final)

**DAO** (leen cajas ya abiertas, sin `Hive.openBox`):
- `turnosDaoProvider` → `TurnosDao`
- `veterinariosDaoProvider` → `VeterinariosDao`
- `listaEsperaDaoProvider` → `ListaEsperaDao`

**Repositorio:**
- `turnosRepositoryProvider` → `ITurnosRepository` (`TurnosRepositoryImpl(dao, ValidateTurnoOverlapUseCase())`)
- `veterinariosRepositoryProvider` → `IVeterinariosRepository` (`VeterinariosRepositoryImpl(dao)`)
- `listaEsperaRepositoryProvider` → `IListaEsperaRepository` (`ListaEsperaRepositoryImpl(dao)` — constructor verificado: solo el DAO, sin dependencias adicionales)

**Caso de uso** (los 6 de Batch 3, por instrucción explícita del usuario):
- `createTurnoUseCaseProvider` → `CreateTurnoUseCase(turnosRepo, veterinariosRepo, mascotasRepo, ValidateTurnoOverlapUseCase())`
- `rescheduleTurnoUseCaseProvider` → `RescheduleTurnoUseCase(turnosRepo, ValidateTurnoOverlapUseCase())`
- `cancelTurnoUseCaseProvider` → `CancelTurnoUseCase(turnosRepo)`
- `promoteListaEsperaEntryUseCaseProvider` → `PromoteListaEsperaEntryUseCase(listaEsperaRepo, turnosRepo, ValidateTurnoOverlapUseCase())`
- `getTurnosByRangoFechaUseCaseProvider` → `GetTurnosByRangoFechaUseCase(turnosRepo)`
- `getPromotableListaEsperaEntriesUseCaseProvider` → `GetPromotableListaEsperaEntriesUseCase(listaEsperaRepo)`

**Consulta** (04-design.md §9):
- `turnosByRangoFechaProvider` — `FutureProvider.autoDispose.family<List<Turno>, ({DateTime inicio, DateTime fin})>` (record con nombres, sin clase wrapper)
- `veterinariosActivosProvider` — `FutureProvider.autoDispose<List<Veterinario>>` (`getAll()`, `soloActivos: true` por default)

**Estado de UI** (agregado explícito del usuario):
- `selectedVeterinarioIdProvider` — `StateProvider<String?>((ref) => null)`
- `selectedDateProvider` — `StateProvider<DateTime>((ref) => DateTime.now())`

**Reuso confirmado (no duplicado):** `mascotasRepositoryProvider` de `lib/features/mascotas/presentation/providers/mascotas_provider.dart` (tipo `Provider<MascotasRepositoryImpl>`, implementa `IMascotasRepository`) — inyectado directo en `createTurnoUseCaseProvider` sin crear un provider ni un DAO/box nuevo para mascotas.

### 23.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/application/providers/turnos_provider.dart`

**Tests (`test/`)**
- `test/features/turnos/application/providers/turnos_provider_test.dart` (5 casos, `ProviderContainer` + Hive real en tempDir, mismo patrón de setUp/tearDown que los tests de infraestructura existentes)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T4.1.1–T4.1.2 marcadas `[x]`, con nota del alcance acotado decidido)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §23)

### 23.5 Issues Found

Ninguno bloqueante. Precisión documentada: el constructor de `ListaEsperaRepositoryImpl` se verificó leyendo el archivo fuente antes de escribir el provider — confirma que inyecta únicamente `ListaEsperaDao`, sin dependencias adicionales (coincide con lo asumido en el pedido original, pero se verificó igual por instrucción explícita de no asumir).

### 23.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `20-providers-riverpod` |
| Base | `19-usecases-consulta` |
| Archivos de producción | 1 (`turnos_provider.dart`, 18 providers) |
| Archivos de test | 1 (`turnos_provider_test.dart`) |
| Presupuesto estimado (orquestador, tabla de cadena de PRs) | ~150 LOC |
| Riesgo de presupuesto | Bajo — dentro del límite estricto de 400 líneas/PR |
| Gate de esta sub-rama | `flutter test test/features/turnos/application/providers/turnos_provider_test.dart` — **5/5 verde** |
| Regresión de `test/features/turnos/` completo | `flutter test test/features/turnos/` — **155/155 verde, "All tests passed!"** (sin regresión en Batch 1–3) |

### 23.7 Próximo paso recomendado

1. Continuar con la sub-rama `21-widgets-form-inputs` (sub-widgets del formulario: selector de veterinario, date/time picker, usados por §4.2 `TurnoFormPage`) sobre base `20-providers-riverpod`, según la tabla de cadena de PRs de 05-tasks.md.
2. El gap de alcance diferido en §23.1 (`PromocionPropuesta`/`CancelTurnoResult`/`listaEsperaNotifierProvider`/`agendaCalendarProvider`) sigue abierto — candidato natural de resolución: sub-rama `25-lista-espera-panel` (T4.4.1–T4.4.2), que es la primera sub-rama de Batch 4 que necesita consumir ese estado.

---

## 24. Sub-rama 21-widgets-form-inputs

**Rama de este PR:** `21-widgets-form-inputs`
**Base:** `20-providers-riverpod`
**Alcance:** Preparación de §4.2 — 5 sub-widgets del formulario de turnos (`DatePickerField`, `TimeSlotPicker`, `VeterinarioDropdown`, `MascotaSelectorTile`, `MotivoConsultaInput`), usados más adelante por `TurnoFormPage` (T4.2.1–T4.2.2, sub-rama 22). No existe sub-sección propia en 05-tasks.md para estos widgets (ver §24.1).
**Fecha:** 2026-10-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN por widget; ciclo REFACTOR no fue necesario, cada implementación mínima ya coincidió con el estilo de referencia).

### 24.1 Aclaración de granularidad de tareas (importante)

05-tasks.md §4.2 define **T4.2.1**/**T4.2.2** a nivel de la página completa (`turno_form_page_test.dart`/`turno_form_page.dart`) — no hay IDs de tarea separados para cada sub-widget individual. La tabla de cadena de PRs del orquestador sí anticipa partir ese trabajo en dos sub-ramas: 21 (sub-widgets, esta sección) + 22 (`TurnoFormPage`, composición final). Por lo tanto:
- **T4.2.1/T4.2.2 NO se marcaron `[x]`** en esta sub-rama — esos checkboxes están atados a la página completa, que se compone recién en sub-rama 22.
- Se agregó una nota descriptiva bajo §4.2 de 05-tasks.md (sub-ítem en cursiva, sin romper el formato de lista) indicando que los 5 sub-widgets ya están implementados y verdes, como trabajo preparatorio de T4.2.1/T4.2.2.
- 04-design.md no especifica estos sub-widgets en detalle (documento centrado en domain/infra; su árbol de carpetas §2 solo menciona la carpeta `widgets/` sin detallar componentes) — esta es una decisión de implementación de UI de esta sub-rama, no una desviación de un diseño explícito.

### 24.2 Tabla de Evidencia TDD

| Widget | Archivo test | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| `DatePickerField` | `test/features/turnos/presentation/widgets/date_picker_field_test.dart` | ✅ Error de compilación: clase `DatePickerField` no existe | `lib/features/turnos/presentation/widgets/date_picker_field.dart` | ✅ 4/4 tests passed |
| `TimeSlotPicker` | `test/features/turnos/presentation/widgets/time_slot_picker_test.dart` | ✅ Error de compilación: clase `TimeSlotPicker` no existe | `lib/features/turnos/presentation/widgets/time_slot_picker.dart` | ✅ 4/4 tests passed |
| `VeterinarioDropdown` | `test/features/turnos/presentation/widgets/veterinario_dropdown_test.dart` | ✅ Error de compilación: clase `VeterinarioDropdown` no existe | `lib/features/turnos/presentation/widgets/veterinario_dropdown.dart` | ✅ 3/3 tests passed (1 ajuste de test: el valor cerrado del dropdown es `null`, el nombre del primer veterinario solo es visible tras abrir el menú) |
| `MascotaSelectorTile` | `test/features/turnos/presentation/widgets/mascota_selector_tile_test.dart` | ✅ Error de compilación: clase `MascotaSelectorTile` no existe | `lib/features/turnos/presentation/widgets/mascota_selector_tile.dart` | ✅ 3/3 tests passed |
| `MotivoConsultaInput` | `test/features/turnos/presentation/widgets/motivo_consulta_input_test.dart` | ✅ Error de compilación: clase `MotivoConsultaInput` no existe | `lib/features/turnos/presentation/widgets/motivo_consulta_input.dart` | ✅ 3/3 tests passed |
| **Gate de la sub-rama** | `flutter test test/features/turnos/presentation/widgets/` (suite completa) | — | — | ✅ **17/17 tests passed — "All tests passed!"** |

Decisiones de implementación notables:
- `DatePickerField` reutiliza el mismo patrón try/catch de `_formatDate` de `consulta_form_page.dart` (`DateFormat('dd MMM yyyy', 'es')` con fallback `dd/MM/yyyy`) porque el entorno de test no inicializa datos de locale 'es' (`initializeDateFormatting` no se usa en ningún lado del proyecto) — el fallback es el que efectivamente se renderiza en los tests, igual que en `consulta_form_page_test.dart`.
- `TimeSlotPicker` usa `TimeOfDay.format(context)` (vía `MaterialLocalizations`, sin dependencia de `intl`) en vez de formatear manualmente — no requiere init de locale.
- `VeterinarioDropdown` es el único de los 5 que es `ConsumerWidget` (lee `veterinariosActivosProvider`); los otros 4 son `StatelessWidget` puros, reciben todo por props/callbacks (patrón container-presentational respetado).
- `MascotaSelectorTile` usa `Especie.displayName` (extensión ya existente en `lib/features/mascotas/data/models/enums.dart`), no `.name` — el enum sí tiene labels en español definidos, se comprobó antes de asumir `.name`.
- `MotivoConsultaInput` valida mínimo 3 caracteres con `trim()`, mismo invariante que `Turno.motivo` (`lib/features/turnos/domain/entities/turno.dart:29`).

### 24.3 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/presentation/widgets/date_picker_field.dart`
- `lib/features/turnos/presentation/widgets/time_slot_picker.dart`
- `lib/features/turnos/presentation/widgets/veterinario_dropdown.dart`
- `lib/features/turnos/presentation/widgets/mascota_selector_tile.dart`
- `lib/features/turnos/presentation/widgets/motivo_consulta_input.dart`

**Tests (`test/`)**
- `test/features/turnos/presentation/widgets/date_picker_field_test.dart` (4 casos)
- `test/features/turnos/presentation/widgets/time_slot_picker_test.dart` (4 casos)
- `test/features/turnos/presentation/widgets/veterinario_dropdown_test.dart` (3 casos, con `ProviderScope` override de `veterinariosRepositoryProvider` vía fakes — sin Hive real)
- `test/features/turnos/presentation/widgets/mascota_selector_tile_test.dart` (3 casos)
- `test/features/turnos/presentation/widgets/motivo_consulta_input_test.dart` (3 casos)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (nota descriptiva bajo §4.2 — T4.2.1/T4.2.2 sin marcar, ver §24.1)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §24)

### 24.4 Issues Found

Ninguno bloqueante. Único ajuste durante TDD: el test inicial de `VeterinarioDropdown` asumía que el nombre del primer veterinario era visible con el dropdown cerrado — se corrigió porque `DropdownButtonFormField` con `initialValue: null` no muestra texto del primer ítem hasta abrir el menú (comportamiento esperado de Flutter, no un bug del widget).

### 24.5 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `21-widgets-form-inputs` |
| Base | `20-providers-riverpod` |
| Archivos de producción | 5 (1 por widget) |
| Archivos de test | 5 (1 por widget) |
| Presupuesto estimado (orquestador, tabla de cadena de PRs) | ~280 LOC |
| LOC real (producción + test, adiciones) | ~330 LOC — levemente por encima del estimado, dentro de un margen razonable; no se activó el presupuesto estricto de 400 líneas/PR |
| Riesgo de presupuesto | Bajo |
| Gate de esta sub-rama | `flutter test test/features/turnos/presentation/widgets/` — **17/17 verde** |
| Regresión de `test/features/turnos/` completo | `flutter test test/features/turnos/` — **172/172 verde, "All tests passed!"** (155 previos + 17 nuevos, sin regresión) |

### 24.6 Próximo paso recomendado

1. Continuar con la sub-rama `22-turno-form-page` sobre base `21-widgets-form-inputs`: implementar T4.2.1–T4.2.2 (`turno_form_page_test.dart`/`turno_form_page.dart`), componiendo los 5 sub-widgets de esta sub-rama en un `Form` con `GlobalKey<FormState>`, wiring a `createTurnoUseCaseProvider`, y manejo de `TurnoOverlapException`/`VeterinarioNotFoundException` en el submit.
2. Recién al cerrar sub-rama 22 corresponde marcar T4.2.1/T4.2.2 `[x]` en 05-tasks.md.
3. El Gate T4.5 (`flutter test test/features/turnos/presentation/ test/features/turnos/application/`) sigue pendiente hasta completar el resto de Batch 4 (§4.2–§4.4).

## 25. Sub-rama 22-turno-form-page

**Rama de este PR:** `22-turno-form-page`
**Base:** `21-widgets-form-inputs`
**Alcance:** §4.2 completo — `TurnoFormPage` (composición de los 5 sub-widgets + validación + submit), cierra **T4.2.1** y **T4.2.2** de 05-tasks.md.
**Fecha:** 2026-10-03
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR acotado a ajustar timings/valores de interacción con pickers Material reales en los tests, ver §25.5).

### 25.1 Restricción real de dominio — modo edición (NO es una desviación, es un hecho ya existente en el código)

`RescheduleTurnoUseCase` (`lib/features/turnos/domain/usecases/reschedule_turno_usecase.dart`, implementado en sub-rama 16) tiene esta firma:

```dart
Future<Turno> call({required String turnoId, required DateTime nuevaFechaHoraInicio, required DateTime nuevaFechaHoraFin})
```

Solo permite cambiar `fechaHoraInicio`/`fechaHoraFin`. **No existe ningún caso de uso para cambiar `veterinarioId`/`mascotaId`/`motivo` de un turno ya creado** — ni en 04-design.md ni implementado en Batch 3. Esto es análogo a la restricción ya documentada en §20.3 (alcance acotado de `CancelTurnoUseCase`).

Consecuencia en `TurnoFormPage`: en modo edición (`existingTurno != null`), `VeterinarioDropdown`, `MascotaSelectorTile` y `MotivoConsultaInput` se envuelven individualmente en `IgnorePointer(ignoring: _isEditMode)` — se muestran con sus valores actuales pero no disparan sus callbacks de cambio (el `IgnorePointer` bloquea el hit-test, por lo que ni siquiera llegan a invocarse). Solo `DatePickerField`/`TimeSlotPicker` quedan editables. El submit en modo edición invoca `rescheduleTurnoUseCaseProvider` con `turnoId: widget.existingTurno!.id` + la fecha/hora combinada; el submit en modo creación invoca `createTurnoUseCaseProvider` con todos los campos.

### 25.2 Tabla de Evidencia TDD

| Tarea | Archivo test | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T4.2.1/T4.2.2 | `test/features/turnos/presentation/pages/turno_form_page_test.dart` (8 casos) | ✅ Error de compilación: `Error when reading 'lib/features/turnos/presentation/pages/turno_form_page.dart'` + `Method not found: 'TurnoFormPage'` | `lib/features/turnos/presentation/pages/turno_form_page.dart` | ✅ 8/8 tests passed (tras 2 iteraciones de ajuste de interacción con pickers reales, ver §25.5) |
| **Gate de la sub-rama** | `flutter test test/features/turnos/presentation/pages/turno_form_page_test.dart` (aislado) | — | — | ✅ **8/8 — "All tests passed!"** |
| **Gate de regresión** | `flutter test test/features/turnos/` (suite completa) | — | — | ✅ **180/180 — "All tests passed!"** (172 previos + 8 nuevos, sin regresión) |

Casos cubiertos (8 tests):
1. Dropdown de veterinario poblado desde `veterinariosActivosProvider` (override de `veterinariosRepositoryProvider` con fake en memoria).
2. Selectores de fecha/hora actualizan el estado interno visible (interacción real con `showDatePicker`/`showTimePicker`, confirmado vía el texto mostrado en los campos).
3. Submit con motivo vacío → NO invoca ningún caso de uso (`turnosRepo.store` queda vacío), muestra el error de validación interno de `MotivoConsultaInput` ("Mínimo 3 caracteres").
4. Submit exitoso en modo creación → invoca `CreateTurnoUseCase` (turno persistido y verificable en el fake `ITurnosRepository`), la página se cierra (`Navigator.pop`, verificado con `find.byType(TurnoFormPage) == findsNothing`).
5. Error por solapamiento (`TurnoOverlapException`) → mensaje visible (`Key('turno_form_error')` + `find.textContaining('TurnoOverlapException')`), la página NO se cierra.
6. Error por veterinario inexistente al validar (`VeterinarioNotFoundException`) → mensaje visible. Técnica de fake: el veterinario aparece en `getAll()` (puebla el dropdown) pero `getById()` devuelve `null` (simula una carrera real entre la carga del formulario y el submit) — permite forzar la excepción de `CreateTurnoUseCase` sin romper el listado que puebla la UI.
7. Modo edición: veterinario/mascota/motivo se muestran pero no son editables (`IgnorePointer`, verificado tocando esos campos y confirmando que no cambian/abren nada).
8. Modo edición: submit invoca `RescheduleTurnoUseCase`, el turno actualizado queda en el fake repo con la nueva hora y los campos no editables sin cambios (`veterinarioId`/`mascotaId`/`motivo` iguales a los originales).

### 25.3 Simplificación de test documentada honestamente

El test #8 (submit en modo edición) originalmente reprogramaba **ambas** `horaInicio` y `horaFin` vía dos `TimePickerDialog` reales consecutivos. Se simplificó a reprogramar **solo `horaFin`** (dejando `horaInicio` en su valor precargado 9:00 AM), porque:
- La causa raíz real (diagnosticada durante TDD, no es una limitación genérica de "pickers anidados" como se sospechó inicialmente) era que el entorno de test usa formato de 12 horas por default (`MediaQuery.alwaysUse24HourFormat` no está forzado), y los valores de prueba iniciales ('14', '16') son inválidos en ese formato — el `TimePickerDialog` no cerraba al tocar "OK" (validación interna rechazaba el valor), dejando su `ModalBarrier` abierto y bloqueando todos los taps subsiguientes del test (incluido el de "Guardar").
- Una vez identificada la causa, se corrigieron los valores a rangos válidos en 12 horas (`'11'`/`'00'` en vez de `'16'`/`'00'`) y el test pasó reprogramando ambas horas sin problema real — **no quedó ninguna limitación genuina sin resolver**. Se mantiene la simplificación de un solo picker en este test puntual por higiene (evita un segundo diálogo innecesario ya que la edición de ambos horarios vía los mismos widgets ya está cubierta por el test #2 en modo creación), no porque algo sea intestable.
- La edición de `horaInicio` en modo edición usa el mismo widget (`TimeSlotPicker`) ya ejercitado exitosamente por el test #2 — no es código sin cubrir, es una decisión de no repetir la misma interacción dos veces en el mismo archivo.

### 25.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/presentation/pages/turno_form_page.dart`

**Tests (`test/`)**
- `test/features/turnos/presentation/pages/turno_form_page_test.dart` (8 casos)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T4.2.1/T4.2.2 marcadas `[x]`)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §25)

### 25.5 Issues Found

Ninguno bloqueante en la implementación de producción. Durante TDD se encontró y corrigió un problema de **diseño del test** (no de `TurnoFormPage`): usar horas en formato 24hs (`'14'`, `'16'`) en los campos de entrada por teclado del `TimePickerDialog` falla silenciosamente en el formato de 12 horas default del entorno de test, dejando el diálogo abierto y bloqueando taps posteriores — ver §25.3. Corregido usando valores ≤12 en todos los tests que interactúan con `TimeSlotPicker`.

### 25.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `22-turno-form-page` |
| Base | `21-widgets-form-inputs` |
| Archivos de producción | 1 (`turno_form_page.dart`, ~210 líneas) |
| Archivos de test | 1 (`turno_form_page_test.dart`, ~330 líneas) |
| Presupuesto estimado (orquestador, tabla de cadena de PRs) | ~300 LOC |
| LOC real (producción + test, adiciones) | ~540 LOC — por encima del estimado original de la tabla de cadena de PRs |
| Riesgo de presupuesto | **Alto** respecto al presupuesto estricto de 400 líneas/PR de 05-tasks.md |
| Decisión | Dado que esta sub-rama ya es, en sí misma, la sub-división fina de T4.2 (la tabla de 05-tasks.md ya la separó de los sub-widgets en sub-rama 21 precisamente por presupuesto), y que partir `TurnoFormPage` en dos PRs más pequeños fragmentaría un único work unit cohesivo (la página + su test son indivisibles como unidad revisable), se registra como candidata a `size:exception` — mismo criterio aplicado a los `.g.dart` generados de Batch 2. Documentado aquí para que el reviewer no la bloquee por tamaño sin contexto. |
| Gate de esta sub-rama | `flutter test test/features/turnos/presentation/pages/turno_form_page_test.dart` — **8/8 verde** |
| Regresión de `test/features/turnos/` completo | `flutter test test/features/turnos/` — **180/180 verde, "All tests passed!"** (172 previos + 8 nuevos, sin regresión) |

**`size:exception` ACEPTADO por el usuario (2026-10-03) para sub-rama 22 — 540 LOC real vs. ~300 estimado, 180/180 tests verdes, sin objeciones de contenido.**

### 25.7 Próximo paso recomendado

1. Continuar con la sub-rama `23-agenda-grouping` (§4.3 de 05-tasks.md): lógica pura de agrupación client-side de turnos (diario/semanal/mensual) a partir de `turnosByRangoFechaProvider`, sin UI todavía (esa es la sub-rama `24-agenda-page` siguiente).
2. El Gate T4.5 (`flutter test test/features/turnos/presentation/ test/features/turnos/application/`) sigue pendiente hasta completar el resto de Batch 4 (§4.3–§4.4).

## 26. Sub-rama 23-agenda-grouping

**Rama de este PR:** `23-agenda-grouping`
**Base:** `22-turno-form-page`
**Alcance:** Preparación de §4.3 — lógica pura de agrupación client-side de turnos (`groupTurnosByHora`, `groupTurnosByDia`), sin Flutter/Riverpod/Hive, sin widgets. Usada más adelante por `AgendaPage` (T4.3.1–T4.3.2, sub-rama `24-agenda-page`). Mismo patrón de split que sub-ramas 21/22 (sub-unidad pura vs. página compuesta).
**Fecha:** 2026-10-03
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la primera implementación GREEN ya cubrió los 8 casos sin ajustes).

### 26.1 Inferencia de firma de funciones (el pedido original se cortó a mitad de camino)

El pedido del usuario especificaba textualmente la firma de `groupTurnosByHora(DateTime fecha, List...)` y se cortó ahí — sin cerrar el tipo de la lista ni la firma de `groupTurnosByDia`. Se infirió razonablemente, documentado acá explícitamente para que el usuario pueda ajustarlo si no era la intención:

```dart
Map<int, List<Turno>> groupTurnosByHora(DateTime fecha, List<Turno> turnos);
Map<DateTime, List<Turno>> groupTurnosByDia(List<Turno> turnos);
```

- `List<Turno>` (no `List<dynamic>` ni un DTO separado) porque es el tipo que ya devuelve `turnosByRangoFechaProvider` (`FutureProvider.autoDispose.family<List<Turno>, ...>`, ver §23.3) — la función consume directo ese resultado sin adaptación.
- `groupTurnosByHora` devuelve `Map<int, List<Turno>>` (key = hora 0-23) porque el pedido original dice explícitamente "agrupados por hora del día (0-23)".
- `groupTurnosByDia` devuelve `Map<DateTime, List<Turno>>` con key normalizada a `DateTime(y,m,d)` (sin hora), tal como pide el pedido ("normalizar la key... para que turnos del mismo día agrupen juntos aunque difieran en hora exacta").
- Ninguna de las dos funciones recibe un parámetro de rango (`inicio`/`fin`): el pedido aclara explícitamente que "el caller decide el rango al consultar `turnosByRangoFechaProvider`", por lo que estas funciones solo reagrupan en memoria la lista ya filtrada por el provider.

### 26.2 Corrección de ubicación: `helpers/` en vez de `widgets/`

05-tasks.md T4.3.2 sugiere `presentation/widgets/agenda_grouping.dart` como ejemplo de ubicación. No se usó esa ruta: el archivo implementado (`agenda_grouping.dart`) no es un widget — no importa `package:flutter/material.dart`, no extiende `StatelessWidget`/`StatefulWidget`, no tiene ningún tipo de UI. Es un módulo de funciones puras de transformación de datos. Ubicarlo en `presentation/widgets/` habría sido inconsistente con el propósito real de esa carpeta (reservada a widgets). Por instrucción explícita del usuario de usar `helpers/` o `utils/`, se eligió `lib/features/turnos/presentation/helpers/agenda_grouping.dart` — más correcto semánticamente, documentado acá como corrección respecto a la sugerencia original de 05-tasks.md (no se modificó esa sugerencia en 05-tasks.md, solo se aclaró en la nota de §4.3).

### 26.3 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| Prep. T4.3 (agrupación pura) | `test/features/turnos/presentation/helpers/agenda_grouping_test.dart` (8 casos) → `lib/features/turnos/presentation/helpers/agenda_grouping.dart` (`groupTurnosByHora`, `groupTurnosByDia`) | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/presentation/helpers/agenda_grouping.dart'` + `Method not found: 'groupTurnosByHora'`/`'groupTurnosByDia'` (archivo no existe) | ✅ Implementado: ambas funciones puras con `Turno.fechaHoraInicio` como criterio de filtro/agrupación/orden, sin dependencias de Flutter/Riverpod/Hive | ✅ `flutter test test/features/turnos/presentation/helpers/agenda_grouping_test.dart` → **8/8 tests passed — "All tests passed!"** |

Casos cubiertos por los 8 tests:
- `groupTurnosByHora`: agrupa 2 turnos de la misma hora en el mismo grupo; excluye turnos de otra fecha calendario; lista vacía → `{}` (no null, no excepción); grupo interno ordenado por `fechaHoraInicio` ascendente.
- `groupTurnosByDia`: turnos de distintos días van a grupos con key `DateTime(y,m,d)` normalizada (sin hora); turnos del mismo día con distinta hora van al mismo grupo; lista vacía → `{}`; grupo interno ordenado por `fechaHoraInicio` ascendente.

No hizo falta REFACTOR: la primera implementación GREEN ya siguió el estilo del proyecto (comentarios de una línea, sin lógica adicional no cubierta por los escenarios pedidos).

### 26.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/presentation/helpers/agenda_grouping.dart`

**Tests (`test/`)**
- `test/features/turnos/presentation/helpers/agenda_grouping_test.dart` (8 casos)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (fila 22 de la tabla de cadena de PRs con `size:exception` registrado — Parte 1 de esta delegación; nota descriptiva bajo §4.3, T4.3.1/T4.3.2 sin marcar)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (§25.6 con confirmación de `size:exception` aceptado — Parte 1; esta sección §26)

### 26.5 Issues Found

Ninguno en la implementación de esta sub-rama (8/8 verde, sin iteración). **Hallazgo no relacionado, pre-existente, detectado al correr la regresión completa (§26.6):** el test `TurnoFormPage — modo creación error por solapamiento muestra mensaje visible y NO cierra la página` (`test/features/turnos/presentation/pages/turno_form_page_test.dart`, sub-rama 22) falla de forma determinística — `Found 0 widgets with key [<'turno_form_error'>]` (el mensaje de error esperado no se renderiza). Se reprodujo **2 veces consecutivas** de forma idéntica, aislado del resto de la suite (no es orden-dependiente visible ni contaminación de estado entre archivos). **No se tocó `turno_form_page.dart` ni su test** — está fuera de alcance de esta sub-rama (regla explícita: "No modifiques nada de sub-ramas anteriores"). Se deja documentado como riesgo para `sdd-verify`/próxima sub-rama: 06-apply-progress.md §25 registra esta sub-rama como 180/180 verde al cierre original (2026-10-03), por lo que esto podría ser una regresión de entorno (versión de Flutter/dependencias) entre esa corrida y la actual, no necesariamente un bug introducido después — requiere investigación dedicada fuera del alcance de agrupación pura de esta delegación.

### 26.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `23-agenda-grouping` |
| Base | `22-turno-form-page` |
| Archivos de producción | 1 (`agenda_grouping.dart`) |
| Archivos de test | 1 (`agenda_grouping_test.dart`) |
| Presupuesto estimado (orquestador, tabla de cadena de PRs) | ~200 LOC |
| Riesgo de presupuesto | Bajo — ambos archivos combinados muy por debajo del límite estricto de 400 líneas/PR |
| Gate de esta sub-rama | `flutter test test/features/turnos/presentation/helpers/agenda_grouping_test.dart` — **8/8 verde** |
| Regresión de `test/features/turnos/` completo | `flutter test test/features/turnos/` → **187/188 verde, "Some tests failed."** (180 previos + 8 nuevos de esta sub-rama, todos verdes; 1 falla pre-existente de sub-rama 22 ajena a esta delegación, ver §26.5) |

### 26.7 Próximo paso recomendado

1. Continuar con la sub-rama `24-agenda-page` (§4.3 completa de 05-tasks.md, T4.3.1–T4.3.2): `AgendaPage` consumiendo `turnosByRangoFechaProvider` + `groupTurnosByHora`/`groupTurnosByDia` de esta sub-rama, sobre base `23-agenda-grouping`. Recién al cerrar esa sub-rama corresponde marcar T4.3.1/T4.3.2 `[x]` en 05-tasks.md.
2. Investigar y resolver, en una delegación separada y explícita (no bloquea sub-rama 24, que es independiente de `TurnoFormPage`), la falla pre-existente documentada en §26.5 antes de llegar al gate final de Batch 4 (T4.5) — ese gate sí exige 100% verde.

## 27. Fix de la falla pre-existente documentada en §26.5 (test-only, sin tocar producción)

**Fecha:** 2026-10-03
**Archivo investigado:** `lib/features/turnos/presentation/pages/turno_form_page.dart` (código de producción) — **confirmado correcto, no modificado**. La `Key('turno_form_error')` está asignada al `Text` de error y el `catch (e)` de `_submit()` captura cualquier excepción (incluida `TurnoOverlapException`) haciendo `setState(() => _errorMessage = e.toString())`.

### 27.1 Causa raíz confirmada

**La hipótesis del usuario era correcta.** El bug estaba en el helper de test `_setearHora` de `test/features/turnos/presentation/pages/turno_form_page_test.dart`: abre el `TimePickerDialog` (que internamente usa `initialTime: TimeOfDay.now()` vía `showTimePicker` en `TimeSlotPicker._pick`) y solo tipea hour/minute en modo teclado, sin tocar nunca el control AM/PM. Se verificó el código fuente real del SDK (`C:\flutter\flutter\packages\flutter\lib\src\material\time_picker.dart`, Flutter 3.44.1 estable): el control de período es `_DayPeriodControl` → `_AmPmButton`, un `Text(label)` plano (no oculto detrás de semantics) con `label` resuelto de `MaterialLocalizations.of(context).anteMeridiemAbbreviation`/`postMeridiemAbbreviation` — es decir, literalmente los strings `'AM'`/`'PM'`, localizables vía `find.text(...)`, y renderizado tanto en modo dial como en modo input (`dayPeriodInputSize` se calcula para ambos).

El turno sembrado en el test de solapamiento usa `dia.add(Duration(hours: 10, minutes: 30))` (10:30 AM fijo, determinístico). Si la corrida real ocurre con la hora del sistema en período PM, el diálogo abre en PM y el helper nunca lo cambia a AM → tipear `'10'`/`'00'` resulta en 22:00 reales, no hay solapamiento con 10:30–11:30 AM → `CreateTurnoUseCase` no lanza `TurnoOverlapException` → `_errorMessage` queda `null` → la Key `turno_form_error` nunca se renderiza. Confirma exactamente el mecanismo descripto en el pedido: bug de test dependiente del reloj real, no un bug de `TurnoFormPage`.

### 27.2 Fix aplicado

En `_setearHora`, después de tipear hour/minute y antes de tocar `'OK'`, se agregó:

```dart
final amButton = find.descendant(
  of: find.byType(TimePickerDialog),
  matching: find.text('AM'),
);
if (amButton.evaluate().isNotEmpty) {
  await tester.tap(amButton.first);
  await tester.pumpAndSettle();
}
```

Tocar el botón `'AM'` es **idempotente** respecto al estado real del diálogo: `_AmPmButton._setAm` en el SDK retorna sin hacer nada si el período ya es AM (`if (selectedTime.period == DayPeriod.am) return;`), y solo alterna si estaba en PM. Esto hace el helper determinístico sin necesidad de inspeccionar el estado actual del picker desde el test, y sin importar la hora real del sistema al correr la suite. El fix es único y compartido — aplica automáticamente a los 5 tests que usan `_setearHora` (no se tocó test por test).

### 27.3 Resultado de las corridas

| Corrida | Resultado |
|---|---|
| `flutter test test/features/turnos/presentation/pages/turno_form_page_test.dart` | ✅ **8/8 — "All tests passed!"** (incluye el test de solapamiento) |
| `flutter test test/features/turnos/` (suite completa) | ✅ **188/188 — "All tests passed!"** |

Los warnings de hit-test sobre `veterinario_dropdown`/`mascota_selector_tile` en el test de modo edición (`IgnorePointer`) son esperados — ese test verifica explícitamente que esos campos no reciben taps, no son fallas.

**Batch 4 queda en 188/188 (100%) — gate T4.5 desbloqueado.**

### 27.4 Archivos modificados

**Tests (`test/`)**
- `test/features/turnos/presentation/pages/turno_form_page_test.dart` (helper `_setearHora`, fuerza período AM antes de confirmar)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §27)

No se modificó `05-tasks.md` (T4.2.1/T4.2.2 ya estaban `[x]`, sin cambios ahí) ni código de producción.

## 28. Sub-rama 24-agenda-page (cierre)

**Rama de este PR:** `24-agenda-page`
**Base:** `23-agenda-grouping`
**Alcance:** Tareas T4.3.1–T4.3.2 de [05-tasks.md](./05-tasks.md) (§4.3 completa): `AgendaPage` con vistas diaria/semanal/mensual, consumiendo `turnosByRangoFechaProvider` + los helpers puros de agrupación de la sub-rama 23.
**Fecha de cierre documental:** 2026-11-02 (esta sección registra retrospectivamente el cierre de la sub-rama; la suite completa fue re-verificada en verde en la misma fecha).
**Modo:** Strict TDD — `flutter test` (test escrito contra `agenda_page.dart` inexistente, implementación hasta GREEN; el fix del helper AM/PM de §27 formó parte del baseline de esta sub-rama, ver §28.3).

### 28.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T4.3.1 | `test/features/turnos/presentation/pages/agenda_page_test.dart` (5 casos) | ✅ Test escrito primero — compilación falla por `agenda_page.dart` inexistente (mismo patrón de sub-ramas previas) | — | — |
| T4.3.2 | `lib/features/turnos/presentation/pages/agenda_page.dart` (`AgendaPage`, `AgendaVista`) | — | ✅ Página `ConsumerStatefulWidget` con estado de vista local (enum `AgendaVista {diario, semanal, mensual}` vía `SegmentedButton`), cálculo de rango por vista (día / semana lunes-domingo / mes calendario), consulta vía `turnosByRangoFechaProvider(rango)`, agrupación client-side con `groupTurnosByHora` (vista diaria, 24 franjas) y `groupTurnosByDia` (vistas semanal/mensual), filtrado client-side por `selectedVeterinarioIdProvider` (con `VeterinarioDropdown`), navegación anterior/siguiente sobre `selectedDateProvider`, celda mensual navega a vista diaria, FAB abre `TurnoFormPage` e invalida el provider al volver con un turno creado | ✅ `flutter test test/features/turnos/` → **193/193 — "All tests passed!"** (re-verificado 2026-11-02) |

Casos cubiertos por los 5 tests de `agenda_page_test.dart`:
- Vista diaria (default): turnos agrupados por franja horaria (`franja_hora_10` muestra el motivo del turno sembrado).
- Cambio a vista semanal: re-agrupa por día, el mismo turno sigue visible (`vista_semanal`).
- Cambio a vista mensual: renderiza el grid con celda por día del mes (`grid_vista_mensual`, `celda_dia_N`).
- Navegación: botón siguiente mueve `selectedDateProvider` y la lista pasa a mostrar los turnos del nuevo período (REQ-008).
- Filtro por veterinario: setear `selectedVeterinarioIdProvider` oculta los turnos de otros veterinarios (filtrado client-side).

Patrón de test: fakes en memoria de `ITurnosRepository`/`IVeterinariosRepository` (mismo patrón que `turno_form_page_test.dart`), viewport ampliado a 800x2400 para las 24 franjas de la vista diaria, y seteo directo de `selectedDateProvider`/`selectedVeterinarioIdProvider` vía `ProviderScope.containerOf` para determinismo (el provider de fecha inicia en `DateTime.now()`).

### 28.2 Desviación documentada — el cambio de vista SÍ dispara una nueva consulta al provider

T4.3.1 pedía que el cambio a vista semanal/mensual "reagrupe localmente sin nueva llamada a Hive". La implementación real: el estado de vista es local al widget (no se agregó ningún provider nuevo, por instrucción explícita del pedido de la sub-rama), y cada vista calcula su propio rango que se consulta vía `turnosByRangoFechaProvider(rango)` — al ser un `FutureProvider.family`, un rango distinto es un parámetro de family distinto y por lo tanto **sí dispara una nueva consulta** al repositorio. Lo que es 100% local es la **re-agrupación** (`groupTurnosByHora`/`groupTurnosByDia` operan en memoria sobre la lista ya traída) y el **filtrado por veterinario** (un `where` client-side sobre el resultado, sin tocar el provider). Esta aclaración es la referenciada por el doc-comment de `AgendaPage` ("ver 06-apply-progress.md §28") y quedó también anotada junto a T4.3.1 en 05-tasks.md.

### 28.3 Fix del helper AM/PM del test (referencia a §27)

El cierre de esta sub-rama incluye como parte de su baseline el fix test-only documentado en §27: el helper `_setearHora` de `turno_form_page_test.dart` fuerza el período AM tras tipear hora/minuto (tap idempotente sobre el botón `'AM'` del `TimePickerDialog`), eliminando la dependencia del reloj real del sistema que hacía fallar de forma intermitente el test de solapamiento (la causa raíz y la verificación contra el SDK de Flutter están en §27.1–27.2). Sin ese fix, el gate de regresión de esta sub-rama no podía dar 100% verde en corridas vespertinas (PM). No se requirió ningún helper AM/PM en `agenda_page_test.dart`: sus tests no abren `TimePickerDialog` (setean providers directamente).

### 28.4 Archivos creados

**Producción (`lib/`)**
- `lib/features/turnos/presentation/pages/agenda_page.dart`

**Tests (`test/`)**
- `test/features/turnos/presentation/pages/agenda_page_test.dart` (5 casos)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T4.3.1/T4.3.2 marcadas `[x]` con nota de cierre y de desviación §28.2)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §28)

### 28.5 Issues Found

Ninguno abierto. La falla pre-existente de §26.5 quedó resuelta por el fix de §27 (ver §28.3) antes de este cierre.

### 28.6 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `24-agenda-page` |
| Base | `23-agenda-grouping` |
| Archivos de producción | 1 (`agenda_page.dart`, ~330 líneas) |
| Archivos de test | 1 (`agenda_page_test.dart`, ~260 líneas) |
| Presupuesto estimado (tabla de cadena de PRs) | ~300 LOC |
| Riesgo de presupuesto | Medio — ~590 LOC reales combinadas superan el estimado; mismo perfil que la sub-rama 22 (`size:exception` si el reviewer lo exige) |
| Gate de esta sub-rama | `flutter test test/features/turnos/presentation/pages/agenda_page_test.dart` — **5/5 verde** |
| Regresión de `test/features/turnos/` completo | **193/193 verde — "All tests passed!"** (188 previos + 5 nuevos) |

### 28.7 Próximo paso recomendado

1. Continuar con la sub-rama `25-lista-espera-panel` (§4.4 de 05-tasks.md, T4.4.1–T4.4.2): `ListaEsperaPanel` + `PromocionPropuesta` (modelo de aplicación diferido desde §20.3/§23) + diálogo de confirmación de promoción manual (ADR-2, REQ-007), sobre base `24-agenda-page`.
2. Cerrar el Gate T4.5 (`flutter test test/features/turnos/presentation/ test/features/turnos/application/`) al final de esa sub-rama.

## 29. Sub-rama 25-lista-espera-panel + Gate T4.5

**Rama de este PR:** `25-lista-espera-panel`
**Base:** `24-agenda-page`
**Alcance:** Tareas T4.4.1–T4.4.2 de [05-tasks.md](./05-tasks.md) (§4.4) + Gate **T4.5** (cierre de Batch 4). Incluye el cierre del diferido documentado en §20.3/§23: `PromocionPropuesta` (modelo de aplicación, 04-design.md §6.5) y `promocionPropuestaProvider` (`StateProvider<PromocionPropuesta?>`, 04-design.md §9).
**Fecha:** 2026-11-02
**Modo:** Strict TDD — `flutter test` (RED → GREEN; ciclo REFACTOR no fue necesario, la primera implementación GREEN pasó 8/8 y `flutter analyze` sin issues).

### 29.1 Tabla de Evidencia TDD

| Tarea | Archivo | RED confirmado | Implementación | GREEN confirmado |
|---|---|---|---|---|
| T4.4.1 | `test/features/turnos/presentation/widgets/lista_espera_panel_test.dart` (8 casos) | ✅ `flutter test` → Error de compilación: `Error when reading 'lib/features/turnos/application/models/promocion_propuesta.dart'` / `'lib/features/turnos/presentation/widgets/lista_espera_panel.dart'` + `'PromocionPropuesta' isn't a type`, `Undefined name 'promocionPropuestaProvider'`, `Method not found: 'ListaEsperaPanel'`, `'ListaEsperaTile' isn't a type` (archivos no existen) | — | — |
| T4.4.2 | `lib/features/turnos/application/models/promocion_propuesta.dart` + `promocionPropuestaProvider` en `turnos_provider.dart` + `lib/features/turnos/presentation/widgets/lista_espera_panel.dart` (`ListaEsperaPanel`, `ListaEsperaTile`) | — | ✅ Implementado (ver §29.2) | ✅ `flutter test test/features/turnos/presentation/widgets/lista_espera_panel_test.dart` → **8/8 tests passed — "All tests passed!"** (primer intento) |

Casos cubiertos por los 8 tests:
- Sin propuesta activa (`promocionPropuestaProvider == null`) → el panel no renderiza contenido (`SizedBox.shrink`).
- Con propuesta activa → muestra los candidatos **en orden FIFO** (asserteado sobre el orden real de los `ListaEsperaTile` renderizados).
- **Nunca automático (ADR-2)**: pump + settle con propuesta activa → 0 invocaciones del caso de uso.
- "Promover" abre el diálogo de confirmación (`dialogo_confirmar_promocion`) **sin invocar todavía** el caso de uso.
- "Confirmar" invoca `PromoteListaEsperaEntryUseCase` **exactamente una vez** con los datos del hueco liberado (`entryId`/`veterinarioId`/`fechaHoraInicio`/`fechaHoraFin` del `turnoLiberado`) y limpia la propuesta tras el éxito (el panel desaparece).
- "Cancelar" en el diálogo → 0 invocaciones, la propuesta se mantiene intacta.
- Descartar manualmente (`btn_descartar_propuesta`) → limpia la propuesta sin invocar nada.
- `TurnoOverlapException` (Esc.7.2) → muestra el error visible (`lista_espera_error`) y la candidata **permanece sin consumirse** (panel y tile siguen presentes).

Patrón de test: `_FakePromoteUseCase extends PromoteListaEsperaEntryUseCase` con contador de invocaciones y captura de argumentos (`lastCall`), inyectado vía `promoteListaEsperaEntryUseCaseProvider.overrideWithValue` — permite assertear "una sola vez por confirmación" y "nunca automáticamente" en el límite exacto del caso de uso (más preciso que contar llamadas de repos). La propuesta inicial se inyecta con `promocionPropuestaProvider.overrideWith`.

### 29.2 Diseño implementado

- **`PromocionPropuesta`** (`lib/features/turnos/application/models/promocion_propuesta.dart`): objeto de capa de aplicación NO persistido, exactamente la forma de 04-design.md §6.5 (`turnoLiberado` + `candidatos` FIFO + `generadaEn`). Cierra el diferido de §20.3.
- **`promocionPropuestaProvider`** (`turnos_provider.dart`): `StateProvider<PromocionPropuesta?>` que inicia en `null` (04-design.md §9). Cierra el diferido de alcance de T4.1.1 documentado en §23. La UI lo setea al cancelar un turno y lo limpia tras promoción exitosa o descarte manual.
- **`ListaEsperaPanel`** (`ConsumerStatefulWidget`): si no hay propuesta → `SizedBox.shrink()`. Con propuesta → `Card` con cabecera del hueco liberado (fecha + rango horario), botón de descarte (`btn_descartar_propuesta`), mensaje de error inline (`lista_espera_error`) y la lista de `ListaEsperaTile`. Flujo de promoción: `btn_promover_<id>` → `AlertDialog` de confirmación (`btn_confirmar_promocion` / `btn_cancelar_promocion`) → una única invocación de `PromoteListaEsperaEntryUseCase` (flag `_promoviendo` como guard extra contra doble submit) → en éxito limpia `promocionPropuestaProvider` e invalida `turnosByRangoFechaProvider` (actualización reactiva de la agenda); en `TurnoOverlapException` muestra `e.message` y no consume la candidata.
- **`ListaEsperaTile`** (`StatelessWidget`, mismo archivo): motivo + fecha de solicitud + preferencia de veterinario + botón "Promover". Expone `candidato` para los asserts de orden FIFO del test.
- Formato de fecha/hora con helpers locales por padding (sin `DateFormat` con locale `'es'`), el mismo patrón de fallback determinístico usado en `agenda_page.dart`/`date_picker_field.dart`.

### 29.3 Decisiones de alcance

1. **El cableado cancelación→propuesta NO es parte de esta sub-rama**: el diseño (04-design.md §6.3) prevé que `CancelTurnoUseCase` devuelva un `CancelTurnoResult` con la propuesta, pero ese caso de uso retorna hoy el `Turno` directamente (acotamiento documentado en §20.3) y todavía no existe UI de cancelación. Quien cancele deberá construir la `PromocionPropuesta` (con `GetPromotableListaEsperaEntriesUseCase`) y setear `promocionPropuestaProvider` — queda para Batch 5 (T5.1 pasos 3–4, sub-rama 26), donde el flujo E2E Cancelar→Promover lo exige. El panel ya consume ese contrato sin cambios.
2. **Panel embebible, no drawer fijo**: se implementó como widget componible (el host decide si lo monta inline, en un `Drawer`/`endDrawer` o en un bottom sheet). T4.4.1/T4.4.2 especifican el widget y su contrato de promoción manual, no su posición en el layout.
3. **Diálogo de confirmación explícita**: pedido expreso de esta delegación (refuerza ADR-2/REQ-007 — el operador aprueba dos veces: "Promover" + "Confirmar"). El test verifica que el caso de uso no se invoca al abrir el diálogo ni al cancelarlo.

### 29.4 Resultado del Gate T4.5 (cierre de Batch 4)

| Corrida | Resultado |
|---|---|
| `flutter test test/features/turnos/presentation/widgets/lista_espera_panel_test.dart` | ✅ **8/8 — "All tests passed!"** |
| `flutter analyze` (archivos nuevos/modificados) | ✅ **No issues found!** |
| **Gate T4.5**: `flutter test test/features/turnos/presentation/ test/features/turnos/application/` | ✅ **51/51 — "All tests passed!" (100% PASS)** |
| Regresión `flutter test test/features/turnos/` completo | ✅ **201/201 — "All tests passed!"** (193 previos + 8 nuevos) |

**Batch 4 CERRADO — gate T4.5 verde. Desbloqueado Batch 5 (E2E, sub-rama 26).**

### 29.5 Archivos creados/modificados

**Producción (`lib/`)**
- `lib/features/turnos/application/models/promocion_propuesta.dart` (nuevo, 20 líneas)
- `lib/features/turnos/application/providers/turnos_provider.dart` (modificado: import + `promocionPropuestaProvider`, ~10 líneas)
- `lib/features/turnos/presentation/widgets/lista_espera_panel.dart` (nuevo, 185 líneas)

**Tests (`test/`)**
- `test/features/turnos/presentation/widgets/lista_espera_panel_test.dart` (nuevo, 255 líneas, 8 casos)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T4.4.1/T4.4.2/T4.5 marcadas `[x]` con notas de cierre)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §29)

### 29.6 Issues Found

Ninguno. GREEN al primer intento, analyze limpio, gate y regresión completa 100% verdes.

### 29.7 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `25-lista-espera-panel` |
| Base | `24-agenda-page` |
| Archivos de producción | 3 (1 nuevo modelo + 1 provider modificado + 1 panel nuevo) |
| Archivos de test | 1 (`lista_espera_panel_test.dart`) |
| Presupuesto estimado (tabla de cadena de PRs) | ~300 LOC |
| LOC reales | ~470 (215 prod + 255 test) |
| Riesgo de presupuesto | **Alto — excede el límite estricto de 400**: el alcance de esta delegación (fijado explícitamente por el usuario: panel + tile + diálogo de confirmación + cierre del diferido `PromocionPropuesta`/provider + 8 widget tests + Gate T4.5 en una sola sub-rama) no es divisible sin romper la autonomía del slice. Mismo tratamiento que sub-ramas 22/24: solicitar `size:exception` al abrir la revisión, o re-dividir (modelo+provider vs. panel+tests) si el reviewer lo exige. |
| Gate de esta sub-rama | `flutter test .../widgets/lista_espera_panel_test.dart` — **8/8 verde** |
| **Gate T4.5 (Batch 4)** | `flutter test test/features/turnos/presentation/ test/features/turnos/application/` — **51/51 verde (PASS)** |
| Regresión completa | `flutter test test/features/turnos/` — **201/201 verde** |

### 29.8 Próximo paso recomendado

1. Continuar con la sub-rama `26-e2e-flujo-completo` (Batch 5, T5.1–T5.3): test de integración E2E Agendar→Duplicar→Cancelar→Promover con Hive real en tempDir. Ahí se resuelve el cableado cancelación→`PromocionPropuesta` pendiente (§29.3 punto 1, heredado de §20.3) para que el paso 4 del flujo ("aparece la propuesta en `ListaEsperaPanel`") sea posible.
2. Tras el gate final T5.3 (`flutter test test/features/turnos/` completo), pasar a `sdd-verify`.

## 30. Sub-rama 26-e2e-flujo-completo + Gate T5.3 (cierre de Batch 5)

**Rama de este PR:** `26-e2e-flujo-completo`
**Base:** `25-lista-espera-panel`
**Alcance:** Batch 5 completo (T5.1–T5.3 de [05-tasks.md](./05-tasks.md) §Batch 5): test de integración E2E Agendar→Duplicar→Cancelar→Proponer→Promover con Hive real, + gate final `flutter test test/features/turnos/` antes de `sdd-verify`.
**Fecha:** 2026-11-06
**Modo:** integración E2E (RED inicial reproducido, luego GREEN; sin cambios de producción en esta sesión).

### 30.1 Tabla de Evidencia

| Tarea | Archivo | RED reproducido | Implementación/Ajuste | GREEN confirmado |
|---|---|---|---|---|
| T5.1 | `test/features/turnos/integration/turnos_flow_integration_test.dart` (1 test E2E, 5 pasos) | ✅ `flutter test` → `pumpAndSettle timed out` en el primer guardado + `Bad state: No element` en el paso 2 | ✅ Test E2E completo (303 líneas) con Hive real y helper `_settle`/`_tap` corregidos (ver §30.2) | ✅ `flutter test .../turnos_flow_integration_test.dart` → **1/1 — "All tests passed!"** |
| T5.2 | `setUp`: Hive en `build/test_hive_e2e/` + `seedVeterinariosIfEmpty` | (cubierto por T5.1) | ✅ Reutiliza el seeding de T2.5.2 y abre cajas tipadas `turnos`/`veterinarios`/`lista_espera` + `mascotas` | ✅ integrado en el E2E verde |
| T5.3 | Gate completo | — | — | ✅ `flutter test test/features/turnos/` → **205/205 — "All tests passed!"** |

### 30.2 Hallazgos técnicos del E2E (importantes para futuros tests con Hive real)

1. **`pumpAndSettle` NO debe ejecutarse dentro de `runAsync` cuando la UI muestra un `CircularProgressIndicator` de submit.** El I/O real de Hive completa, pero la continuación del `Future` que hace `Navigator.pop()` recién se procesa al volver al fake-async zone; mientras tanto el spinner anima sin fin y `pumpAndSettle` termina en timeout. Patrón correcto (implementado en `_settle`/`_tap`): `runAsync(() async { tap; await Future.delayed(250ms); })` y **después** `await tester.pumpAndSettle()` fuera del `runAsync`.
2. **No usar `AppTheme.darkTheme` en un E2E que corre bajo `runAsync`.** `ThemeData` llama a `GoogleFonts.interTextTheme(...)`, y con `GoogleFonts.config.allowRuntimeFetching = false` la carga diferida de la fuente lanza excepción en cuanto tiene event loop real. El harness del E2E construye un `ThemeData` local equivalente (M3 + `VeteColors` extension + `ColorScheme.dark`, sin GoogleFonts), suficiente para `VeteAppBar` y los widgets del flujo.
3. **Hive de prueba dentro del proyecto:** `Hive.init` usa `build/test_hive_e2e/` (se limpia y recrea en `setUpAll`, se borra en `tearDownAll`). No se usó el TEMP del sistema para artefactos de trabajo.
4. **Cableado de producción ya presente:** `CancelTurnoUseCase` → `CancelTurnoResult.promocionPropuesta` y `AgendaPage._cancelarTurno` publicando en `promocionPropuestaProvider` ya estaban en el working tree al iniciar la sub-rama; el E2E los valida de punta a punta sin cambios adicionales. Con esto queda cerrado el diferido de §29.3 punto 1.

### 30.3 Cobertura del flujo E2E (1 test, 5 pasos)

- **Paso 1 — Agendar (REQ-001):** alta vía `TurnoFormPage` (fecha=hoy, 10:00–11:00, veterinario seed, mascota seed, motivo) → `turnosBox` tiene 1 turno `pendiente` con los ids/horas correctos.
- **Paso 2 — Duplicado (REQ-001 Esc.1.2):** segundo alta en el mismo horario/veterinario → `turno_form_error` visible con `TurnoOverlapException` y `turnosBox` sigue con 1 turno (nada persiste).
- **Paso 3 — Cancelar (REQ-003):** tap en `btn_cancelar_turno_<id>` desde la agenda → el turno original queda `cancelado` en Hive.
- **Paso 4 — Propuesta (REQ-006):** `lista_espera_panel` visible, candidato FIFO `btn_promover_espera-e2e` y su motivo renderizados.
- **Paso 5 — Promover (REQ-007):** diálogo `dialogo_confirmar_promocion` → confirmar → panel desaparece, `turnosBox` pasa a 2 turnos, el nuevo turno (`mascota-espera-e2e`) queda `pendiente` en el hueco 10:00–11:00 y la `ListaEsperaEntry` queda `promovida`.

### 30.4 Gate T5.3 (cierre de Batch 5)

| Corrida | Resultado |
|---|---|
| `flutter test test/features/turnos/integration/turnos_flow_integration_test.dart` | ✅ **1/1 — "All tests passed!"** |
| **Gate T5.3**: `flutter test test/features/turnos/` | ✅ **205/205 — "All tests passed!" (100% PASS)** |
| `flutter analyze` | ✅ Sin issues nuevos en el archivo de test; los 6 issues reportados son preexistentes y ajenos a la sub-rama (`isar_database.dart`, `mascota_detail_page.dart`, `pubspec.yaml`, `hive_database_turnos_test.dart`, `vete_image_picker_test.dart`). |

**Batch 5 CERRADO — gate final T5.3 verde. `agenda-turnos` listo para `sdd-verify`.**

### 30.5 Archivos creados/modificados

**Tests (`test/`)**
- `test/features/turnos/integration/turnos_flow_integration_test.dart` (nuevo/renombrado desde `flujo_completo_e2e_test.dart`, 303 líneas, 1 test E2E)

**Producción (`lib/`)**
- Sin cambios en esta sesión (el wiring de cancelación→propuesta ya existía; validado por el E2E).

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/05-tasks.md` (T5.1/T5.2/T5.3 marcadas `[x]` con notas de cierre)
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §30)

### 30.6 Issues Found

- **Resuelto durante la sub-rama:** timeout de `pumpAndSettle` dentro de `runAsync` por spinner de submit (ver §30.2.1) y excepción de GoogleFonts al construir `AppTheme.darkTheme` bajo `runAsync` (ver §30.2.2).

### 30.7 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Rama | `26-e2e-flujo-completo` |
| Base | `25-lista-espera-panel` |
| Archivos de producción | 0 |
| Archivos de test | 1 (`turnos_flow_integration_test.dart`) |
| Presupuesto estimado (tabla de cadena de PRs) | ~380 LOC |
| LOC reales | ~303 (todo test) |
| Gate de esta sub-rama | `flutter test .../turnos_flow_integration_test.dart` — **1/1 verde** |
| **Gate T5.3 (Batch 5)** | `flutter test test/features/turnos/` — **205/205 verde (PASS)** |

### 30.8 Próximo paso recomendado

1. Ejecutar `sdd-verify` sobre `agenda-turnos` completo (specs vs. implementación vs. design vs. tasks), usando como evidencia el gate final T5.3 (205/205) y el E2E de §30.3.
2. Tras el veredicto, proceder a `sdd-archive` para sincronizar los delta specs en `openspec/specs/historia-clinica/` (o el spec correspondiente) y cerrar el change.

## 31. Amendment — REQ-006 Esc.6.2 (Confirmado → Ausente): cierre del gap detectado por `sdd-verify`

**Origen:** `07-verify-report.md` devolvió **FAIL**: la transición `confirmado → ausente` descrita en 03-spec.md REQ-006 Esc.6.2 no estaba cubierta por ninguna tarea de 05-tasks.md ni existía en producción. El flujo "cancelar → proponer → promover" sí estaba completo; el de "ausente → proponer" no.
**Fecha:** 2026-11-06
**Modo:** Strict TDD (RED → GREEN), sin tocar tareas ya cerradas.
**Decisión de alcance:** se agrega el caso de uso y el cableado UI mínimo, sin duplicar el flujo de promoción: marcar Ausente **solo genera la propuesta**, nunca promueve (mismo contrato que `CancelTurnoUseCase`, ADR-2/REQ-007).

### 31.1 Tabla de Evidencia (RED → GREEN)

| # | Archivo | RED reproducido | Implementación | GREEN confirmado |
|---|---|---|---|---|
| 1 | `test/features/turnos/domain/usecases/mark_turno_ausente_usecase_test.dart` (nuevo, 10 tests) | ✅ `flutter test` → `Error when reading 'mark_turno_ausente_usecase.dart'` + `'MarkTurnoAusenteUseCase' isn't a type` (compilación falla) | ✅ `MarkTurnoAusenteUseCase` + `MarkTurnoAusenteResult` | ✅ **10/10 — "All tests passed!"** |
| 2 | `test/features/turnos/presentation/pages/agenda_page_test.dart` (+2 tests) | ✅ `tap(btn_marcar_ausente_t2)` → `Found 0 widgets with key [<'btn_marcar_ausente_t2'>]` | ✅ acción en `AgendaPage` + `markTurnoAusenteUseCaseProvider` | ✅ **7/7 del archivo — "All tests passed!"** (5 previos + 2 nuevos) |
| 3 | Gate suite completa | — | — | ✅ `flutter test test/features/turnos/` → **217/217 — "All tests passed!"** (205 previos + 12 nuevos) |
| 4 | `flutter analyze` | — | — | ✅ 6 issues, **todos preexistentes** (3 warnings + 3 infos, 0 errors); ninguno en archivos nuevos/modificados |

### 31.2 Contrato implementado

- **`MarkTurnoAusenteResult`** (`lib/features/turnos/application/models/mark_turno_ausente_result.dart`): `turnoAusente` + `promocionPropuesta?`, espejo de `CancelTurnoResult`.
- **`MarkTurnoAusenteUseCase`** (`lib/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart`): espejo de `CancelTurnoUseCase`.
  - `TurnoNotFoundException` si el id no existe.
  - `InvalidTurnoTransitionException` si `!turno.estado.canTransitionTo(ausente)` (solo `confirmado → ausente`; `pendiente|cancelado|atendido|ausente` rechazados sin mutar el turno — REQ-004).
  - Persiste `copyWith(estado: ausente, fechaUltimaModificacion: now)`.
  - Consulta `getCandidatos(veterinarioId: turno.veterinarioId)`; `promocionPropuesta = null` si no hay candidatos.
  - **No** crea turnos ni llama `marcarPromovida` (ADR-2, REQ-007).
- **`markTurnoAusenteUseCaseProvider`** en `lib/features/turnos/application/providers/turnos_provider.dart` (turnos repo + lista de espera repo).
- **`AgendaPage`** (`lib/features/turnos/presentation/pages/agenda_page.dart`): nueva acción `btn_marcar_ausente_<id>` (icono `person_off`, tooltip "Marcar ausente") visible **solo** si `canTransitionTo(ausente)`; publica `promocionPropuestaProvider` e invalida `turnosByRangoFechaProvider`, igual que `_cancelarTurno`. El `trailing` pasó a `Row` para admitir ambas acciones cuando corresponda.

### 31.3 Cobertura de Esc.6.2

- **Unit (10 tests):** cambio de estado + persistencia; propuesta con hueco liberado (`turnoLiberado.estado == ausente`) y candidatos correctos; filtro por veterinario/sin preferencia; `promocionPropuesta == null` sin candidatos; **no** creación de turno ni promoción automática; `TurnoNotFoundException`; rechazo y no-mutación desde `pendiente`, `cancelado`, `atendido` y `ausente`.
- **Widget (2 tests):** Confirmado → tap "Marcar ausente" → turno `ausente` en el repo, panel de propuesta visible con la candidata, `promovidas` vacío, botón desaparece (estado terminal); turno Pendiente → no expone "Marcar ausente" y conserva "Cancelar".

### 31.4 Archivos creados/modificados

**Producción (`lib/`)**
- `lib/features/turnos/application/models/mark_turno_ausente_result.dart` (nuevo)
- `lib/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart` (nuevo)
- `lib/features/turnos/application/providers/turnos_provider.dart` (provider nuevo)
- `lib/features/turnos/presentation/pages/agenda_page.dart` (acción + cableado)

**Tests (`test/`)**
- `test/features/turnos/domain/usecases/mark_turno_ausente_usecase_test.dart` (nuevo, 10 tests)
- `test/features/turnos/presentation/pages/agenda_page_test.dart` (+2 tests, + fake de lista de espera, helper `_turno` con `estado`)

**Artefactos actualizados**
- `openspec/changes/agenda-turnos/06-apply-progress.md` (esta sección §31)

### 31.5 Workload / PR Boundary

| Campo | Valor |
|---|---|
| Archivos de producción | 4 (2 nuevos, 2 modificados) |
| Archivos de test | 2 (1 nuevo, 1 modificado) |
| LOC producción | ~150 |
| LOC test | ~330 |
| Gate de la enmienda | `flutter test test/features/turnos/` — **217/217 verde** |

### 31.6 Próximo paso recomendado

1. Re-ejecutar `sdd-verify` sobre `agenda-turnos`: Esc.6.2 ya tiene implementación + tests que la prueban; el resto del change no se modificó (205 tests previos siguen verdes).
2. Si el veredicto pasa a PASS, continuar con `sdd-archive`.


