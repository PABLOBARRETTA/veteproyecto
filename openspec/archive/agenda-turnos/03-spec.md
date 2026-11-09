
# Especificación: Agenda y Gestión de Turnos

**Proyecto**: veteproyecto
**Change**: agenda-turnos
**Fecha**: 2026-09-03
**Artifact Store**: OpenSpec
**Basado en**: [02-proposal.md](./02-proposal.md) (APROBADA)
**Fase Previa**: Exploración ([01-explore.md](./01-explore.md)) + Propuesta ([02-proposal.md](./02-proposal.md))

---

## 1. Resumen Ejecutivo

Esta especificación define el comportamiento observable del módulo de **Agenda y Gestión de Turnos**: creación, reprogramación y cancelación de turnos veterinarios; transiciones de estado (`TurnoEstado`); gestión de lista de espera con promoción manual; y consulta de agenda por rango de fechas. Todos los escenarios están redactados en formato **Given-When-Then** para traducirse 1:1 a tests unitarios bajo Strict TDD (`flutter test`).

**Delta Scope**: esta especificación describe capacidades NUEVAS del módulo `lib/features/turnos/`. No modifica el comportamiento existente de `mascotas` ni `consultas`.

**Decisiones oficiales ya cerradas** (no reabiertas aquí, formalizadas como criterios de aceptación):
1. Solapamiento **estricto**: `fin_A == inicio_B` NO es solapamiento (turnos contiguos permitidos). El validador debe aceptar un `bufferMinutes` configurable con default `0`.
2. Promoción de lista de espera es **manual**: liberar un turno genera una propuesta visible; nunca se auto-confirma.
3. `typeId` de Hive: 3 cajas nuevas confirmadas por el usuario — `veterinariosBox`=4, `turnosBox`=5, `listaEsperaBox`=6 (asignación exacta resuelta en `04-design.md` ADR-3/ADR-5).

---

## 2. Alcance de esta especificación

### 2.1 In-scope (cubierto por escenarios abajo)

- Creación de turno (éxito y rechazos).
- Reprogramación de turno (éxito y rechazo por solapamiento, excluyendo el propio turno).
- Cancelación de turno (transición de estado + efecto sobre lista de espera).
- Transiciones válidas/inválidas de `TurnoEstado`.
- Alta de `ListaEsperaEntry`, generación de propuesta de promoción, confirmación manual.
- `getTurnosByRangoFecha(DateTime inicio, DateTime fin)`.
- Criterio de aceptación de `bufferMinutes` (default `0`, extensible).

### 2.2 Out-of-scope (heredado de la propuesta, no se especifica aquí)

- Notificaciones/recordatorios.
- Creación automática de `Consulta` a partir de un `Turno` `Atendido`.
- Horarios laborales/disponibilidad configurable por veterinario.
- UI final de calendario (widgets visuales).
- Migración de `Consulta.veterinario` (string libre) hacia la entidad `Veterinario`.

---

## 3. Modelo de Estados: `TurnoEstado`

### 3.1 Valores del enum

`Pendiente`, `Confirmado`, `Cancelado`, `Atendido`, `Ausente`.

### 3.2 Tabla de transiciones válidas

| Desde \ Hacia | Pendiente | Confirmado | Cancelado | Atendido | Ausente |
|---|---|---|---|---|---|
| **Pendiente**   | —   | ✅ | ✅ | ❌ | ❌ |
| **Confirmado**  | ❌  | —  | ✅ | ✅ | ✅ |
| **Cancelado**   | ❌  | ❌ | —  | ❌ | ❌ |
| **Atendido**    | ❌  | ❌ | ❌ | —  | ❌ |
| **Ausente**     | ❌  | ❌ | ❌ | ❌ | —  |

**Reglas**:
- `Cancelado`, `Atendido` y `Ausente` son **estados terminales**: ninguna transición saliente es válida.
- Un turno solo puede marcarse `Atendido` o `Ausente` si estaba `Confirmado` (no directamente desde `Pendiente`).
- Un turno `Pendiente` puede pasar a `Confirmado` o `Cancelado`, pero no directamente a `Atendido`/`Ausente`.

---

## 4. Requisitos y Escenarios

### REQ-001: Creación de turno exitosa

- **Tipo**: Funcional
- **Prioridad**: Crítica
- **Descripción**: `CreateTurnoUseCase` debe crear un `Turno` en estado `Pendiente` cuando el veterinario y la mascota existen y no hay solapamiento de horarios.

**Escenario 1.1 — Creación exitosa sin conflictos**
```
Given un veterinario "V1" existente sin turnos activos en el rango 10:00–11:00 del día D
  And una mascota "M1" existente
When se invoca CreateTurnoUseCase con veterinarioId="V1", mascotaId="M1",
     fechaHoraInicio=D 10:00, fechaHoraFin=D 11:00
Then el turno se crea con estado inicial Pendiente
  And el turno persiste en turnosBox con un id único
  And el turno queda recuperable vía getTurnosByRangoFecha(D 00:00, D 23:59)
```

**Escenario 1.2 — Rechazo por solapamiento estricto (intersección real)**
```
Given un veterinario "V1" con un turno activo de 10:00 a 11:00 el día D
  And una mascota "M2" existente
When se invoca CreateTurnoUseCase con veterinarioId="V1", mascotaId="M2",
     fechaHoraInicio=D 10:30, fechaHoraFin=D 11:30
Then la operación falla con un error de solapamiento (ej. TurnoOverlapException)
  And NO se persiste ningún turno nuevo en turnosBox
```

**Escenario 1.3 — Caso límite: turnos contiguos NO son solapamiento**
```
Given un veterinario "V1" con un turno activo de 10:00 a 11:00 el día D (fin_A = 11:00)
  And una mascota "M2" existente
When se invoca CreateTurnoUseCase con veterinarioId="V1", mascotaId="M2",
     fechaHoraInicio=D 11:00, fechaHoraFin=D 12:00 (inicio_B = fin_A)
Then el turno se crea exitosamente (fin_A == inicio_B no constituye solapamiento)
  And ambos turnos ("V1" 10:00–11:00 y "V1" 11:00–12:00) coexisten en turnosBox
```

**Escenario 1.4 — Rechazo por veterinario inexistente**
```
Given ningún veterinario con id "V-NO-EXISTE" registrado en veterinariosBox
When se invoca CreateTurnoUseCase con veterinarioId="V-NO-EXISTE", mascotaId="M1",
     fechaHoraInicio=D 10:00, fechaHoraFin=D 11:00
Then la operación falla con un error de referencia inválida (ej. VeterinarioNotFoundException)
  And NO se persiste ningún turno en turnosBox
```

**Escenario 1.5 — Rechazo por mascota inexistente**
```
Given un veterinario "V1" existente
  And ninguna mascota con id "M-NO-EXISTE" registrada
When se invoca CreateTurnoUseCase con veterinarioId="V1", mascotaId="M-NO-EXISTE",
     fechaHoraInicio=D 10:00, fechaHoraFin=D 11:00
Then la operación falla con un error de referencia inválida (ej. MascotaNotFoundException)
  And NO se persiste ningún turno en turnosBox
```

---

### REQ-002: Reprogramación de turno

- **Tipo**: Funcional
- **Prioridad**: Crítica
- **Descripción**: `RescheduleTurnoUseCase` debe permitir cambiar `fechaHoraInicio`/`fechaHoraFin` de un turno existente, validando solapamiento contra los DEMÁS turnos del mismo veterinario (excluyendo el propio turno reprogramado de la comparación).

**Escenario 2.1 — Reprogramación exitosa**
```
Given un turno "T1" del veterinario "V1" de 10:00 a 11:00 el día D, estado Pendiente
  And ningún otro turno de "V1" en el rango 14:00–15:00 del día D
When se invoca RescheduleTurnoUseCase para "T1" con nuevo horario 14:00–15:00
Then "T1" se actualiza con fechaHoraInicio=14:00 y fechaHoraFin=15:00
  And getTurnosByRangoFecha(D 00:00, D 23:59) ya no devuelve a "T1" en 10:00–11:00
  And getTurnosByRangoFecha(D 00:00, D 23:59) devuelve a "T1" en 14:00–15:00
```

**Escenario 2.2 — Rechazo por solapamiento contra otro turno existente**
```
Given un turno "T1" del veterinario "V1" de 10:00 a 11:00 el día D
  And un turno "T2" del veterinario "V1" de 14:00 a 15:00 el día D
When se invoca RescheduleTurnoUseCase para "T1" con nuevo horario 14:30–15:30
Then la operación falla con un error de solapamiento (colisiona con "T2")
  And "T1" conserva su horario original 10:00–11:00 sin modificar
```

**Escenario 2.3 — Auto-exclusión: reprogramar sin cambiar de franja no debe auto-rechazarse**
```
Given un turno "T1" del veterinario "V1" de 10:00 a 11:00 el día D
  And ningún otro turno de "V1" en ese rango
When se invoca RescheduleTurnoUseCase para "T1" con el mismo horario 10:00–11:00
     (o un horario que se superpone únicamente consigo mismo, ej. 10:15–11:15 sin otros turnos)
Then la operación NO falla por "solapamiento contra sí mismo"
  And "T1" queda actualizado (o sin cambios si el horario es idéntico)
```

---

### REQ-003: Cancelación de turno

- **Tipo**: Funcional
- **Prioridad**: Alta
- **Descripción**: `CancelTurnoUseCase` transiciona un turno a `Cancelado` (desde un estado no terminal) y deja el hueco de horario disponible para una futura propuesta de promoción de lista de espera, SIN auto-confirmar ninguna entrada.

**Escenario 3.1 — Cancelación válida desde Pendiente**
```
Given un turno "T1" del veterinario "V1" en estado Pendiente
When se invoca CancelTurnoUseCase para "T1"
Then "T1" queda en estado Cancelado
  And la franja horaria de "T1" queda libre para futuras validaciones de solapamiento
```

**Escenario 3.2 — Cancelación válida desde Confirmado**
```
Given un turno "T1" del veterinario "V1" en estado Confirmado
When se invoca CancelTurnoUseCase para "T1"
Then "T1" queda en estado Cancelado
```

**Escenario 3.3 — Cancelación inválida desde estado terminal**
```
Given un turno "T1" en estado Atendido
When se invoca CancelTurnoUseCase para "T1"
Then la operación falla con un error de transición inválida (ej. InvalidTurnoTransitionException)
  And "T1" conserva su estado Atendido sin modificar
```

**Escenario 3.4 — Cancelación NO auto-confirma lista de espera**
```
Given un turno "T1" del veterinario "V1" de 10:00 a 11:00 el día D, estado Confirmado
  And una entrada "L1" en ListaEsperaEntry compatible con veterinario "V1" y ese rango horario
When se invoca CancelTurnoUseCase para "T1"
Then "T1" queda en estado Cancelado
  And "L1" NO se convierte automáticamente en un Turno confirmado
  And "L1" queda disponible como candidata para una propuesta de promoción manual
     (ej. visible vía un caso de uso de consulta tipo GetPromotableListaEsperaEntriesUseCase)
```

---

### REQ-004: Transiciones válidas/inválidas de `TurnoEstado`

- **Tipo**: Funcional
- **Prioridad**: Alta
- **Descripción**: El dominio debe rechazar cualquier transición no listada en la tabla de la sección 3.2, independientemente del caso de uso que la origine.

**Escenario 4.1 — Transición válida: Pendiente → Confirmado**
```
Given un turno en estado Pendiente
When se solicita la transición a Confirmado
Then la transición se acepta y el turno queda en estado Confirmado
```

**Escenario 4.2 — Transición válida: Confirmado → Atendido**
```
Given un turno en estado Confirmado
When se solicita la transición a Atendido
Then la transición se acepta y el turno queda en estado Atendido
```

**Escenario 4.3 — Transición inválida: Pendiente → Atendido (salto de estado)**
```
Given un turno en estado Pendiente
When se solicita la transición directa a Atendido
Then la transición se rechaza con un error de transición inválida
  And el turno conserva su estado Pendiente
```

**Escenario 4.4 — Transición inválida: cualquier salida desde un estado terminal**
```
Given un turno en estado Cancelado (o Atendido, o Ausente)
When se solicita cualquier transición hacia otro estado
Then la transición se rechaza con un error de transición inválida
  And el turno conserva su estado terminal original
```

---

### REQ-005: Lista de espera — alta de entrada

- **Tipo**: Funcional
- **Prioridad**: Alta
- **Descripción**: El sistema debe permitir registrar una `ListaEsperaEntry` para una mascota sin turno asignado, asociada opcionalmente a un veterinario y/o rango horario preferido.

**Escenario 5.1 — Alta exitosa de entrada en lista de espera**
```
Given una mascota "M1" existente
When se registra una ListaEsperaEntry para "M1" (con veterinarioId opcional="V1")
Then la entrada se persiste con un id único y estado "pendiente de promoción"
  And la entrada es recuperable en la consulta de lista de espera
```

---

### REQ-006: Lista de espera — generación de propuesta de promoción

- **Tipo**: Funcional
- **Prioridad**: Crítica
- **Descripción**: Cuando un turno se libera (cancelación o marcado como `Ausente`), el sistema debe hacer visible una "propuesta" de promoción para las entradas de `ListaEsperaEntry` compatibles, SIN confirmarla automáticamente.

**Escenario 6.1 — Propuesta generada tras cancelación**
```
Given un turno "T1" del veterinario "V1" de 10:00 a 11:00 el día D, estado Confirmado
  And una entrada "L1" en ListaEsperaEntry para el mismo veterinario "V1" sin turno asignado
When se cancela "T1" (CancelTurnoUseCase)
Then "L1" aparece como candidata promocionable para el hueco liberado
     (visible en una consulta de propuestas, ej. GetPromotableListaEsperaEntriesUseCase)
  And NO se crea ningún Turno nuevo automáticamente para "L1"
```

**Escenario 6.2 — Propuesta generada tras marcar Ausente**
```
Given un turno "T2" del veterinario "V1" de 09:00 a 09:30 el día D, estado Confirmado
  And una entrada "L2" en ListaEsperaEntry compatible
When "T2" se marca como Ausente
Then "L2" aparece como candidata promocionable para el hueco liberado
  And NO se crea ningún Turno nuevo automáticamente para "L2"
```

---

### REQ-007: Lista de espera — confirmación manual de promoción

- **Tipo**: Funcional
- **Prioridad**: Crítica
- **Descripción**: `PromoteListaEsperaEntryUseCase` debe ser la única vía para convertir una `ListaEsperaEntry` en un `Turno` real, disparada explícitamente por el operador (acción de un solo clic), nunca por un listener automático.

**Escenario 7.1 — Confirmación manual exitosa**
```
Given una entrada "L1" en ListaEsperaEntry marcada como candidata promocionable
     para el veterinario "V1" en el hueco horario 10:00–11:00 del día D
When el operador invoca PromoteListaEsperaEntryUseCase para "L1" confirmando ese hueco
Then se crea un nuevo Turno en estado Pendiente (o Confirmado, según definición de sdd-design)
     para la mascota de "L1", con veterinarioId="V1" y el horario 10:00–11:00
  And "L1" se marca como promovida/consumida (ya no aparece como candidata pendiente)
```

**Escenario 7.2 — Rechazo de promoción si el hueco ya no está disponible**
```
Given una entrada "L1" marcada como candidata promocionable para el hueco 10:00–11:00 de "V1"
  And ese hueco fue ocupado por otro turno antes de que el operador confirmara la promoción
When el operador invoca PromoteListaEsperaEntryUseCase para "L1" sobre ese mismo hueco
Then la operación falla con un error de solapamiento (el hueco ya no está libre)
  And "L1" permanece en estado "pendiente de promoción" sin consumirse
```

---

### REQ-008: Consulta de agenda por rango de fechas

- **Tipo**: Funcional
- **Prioridad**: Crítica
- **Descripción**: `getTurnosByRangoFecha(DateTime inicio, DateTime fin)` debe devolver únicamente los turnos cuya franja horaria intersecta el rango `[inicio, fin]` consultado.

**Escenario 8.1 — Turno incluido: totalmente contenido en el rango**
```
Given un turno "T1" de 10:00 a 11:00 el día D
When se invoca getTurnosByRangoFecha(D 00:00, D 23:59)
Then "T1" está incluido en el resultado
```

**Escenario 8.2 — Turno excluido: fuera del rango consultado**
```
Given un turno "T1" el día D
When se invoca getTurnosByRangoFecha(D+1 00:00, D+1 23:59)
Then "T1" NO está incluido en el resultado
```

**Escenario 8.3 — Turno incluido: intersección parcial con el borde del rango**
```
Given un turno "T1" de 23:30 (día D) a 00:30 (día D+1)
When se invoca getTurnosByRangoFecha(D 00:00, D 23:59)
Then "T1" está incluido en el resultado (su inicio intersecta el rango consultado)
```

**Escenario 8.4 — Rango vacío: ningún turno**
```
Given ningún turno persistido para el veterinario/rango consultado
When se invoca getTurnosByRangoFecha(D 00:00, D 23:59)
Then el resultado es una lista vacía (no null, no excepción)
```

---

### REQ-009: `bufferMinutes` configurable en el validador de solapamiento

- **Tipo**: Técnico / No-funcional
- **Prioridad**: Alta
- **Descripción**: El validador de solapamiento (función pura) debe aceptar un parámetro `bufferMinutes` (o equivalente) con valor por defecto `0`, de modo que el comportamiento actual (solapamiento estricto sin margen) sea el resultado de invocarlo con el default, sin requerir cambios de firma para soportar un margen mayor a futuro.

**Escenario 9.1 — Comportamiento por defecto equivale a solapamiento estricto**
```
Given dos turnos candidatos del mismo veterinario con fin_A == inicio_B
When se invoca el validador de solapamiento sin especificar bufferMinutes (usa el default 0)
Then el validador determina que NO hay solapamiento (equivalente al Escenario 1.3)
```

**Escenario 9.2 — Extensibilidad: buffer > 0 sí detecta conflicto en turnos contiguos**
```
Given dos turnos candidatos del mismo veterinario con fin_A == inicio_B
When se invoca el validador de solapamiento con bufferMinutes=15
Then el validador determina que SÍ hay conflicto
     (el margen de 15 minutos exige separación adicional entre fin_A e inicio_B)
```

**Nota de diseño (no vinculante para sdd-design más allá del contrato)**: esta especificación NO exige que `bufferMinutes > 0` se use en ningún flujo actual de la UI o casos de uso — solo exige que la firma del validador lo soporte sin romper compatibilidad. El Escenario 9.2 valida el contrato de la función pura, no un requisito de negocio activo.

---

## 5. Matriz de Trazabilidad (Proposal → Spec)

| Sección de la Propuesta (02-proposal.md) | Requisito de esta Spec |
|---|---|
| §3.1.5 Casos de uso Create/Reschedule/Cancel | REQ-001, REQ-002, REQ-003 |
| §3.1.3 Enum TurnoEstado | REQ-004 |
| §3.1.4 ListaEsperaEntry independiente | REQ-005, REQ-006, REQ-007 |
| §3.1.7 getTurnosByRangoFecha | REQ-008 |
| §3.1.6 Validador de solapamiento puro + defensivo | REQ-001 (1.2/1.3), REQ-002 (2.2/2.3), REQ-009 |
| Decisión oficial: Solapamiento Estricto | REQ-001 (1.3), REQ-009 |
| Decisión oficial: Promoción Manual | REQ-006, REQ-007 |

---

## 6. Riesgos y Ambigüedades para `sdd-design`

- **Estado inicial del turno promovido (REQ-007, Escenario 7.1)**: esta spec no define si el turno creado por `PromoteListaEsperaEntryUseCase` nace en `Pendiente` o `Confirmado`; queda a criterio de `sdd-design`, siempre que sea consistente con la tabla de transiciones (sección 3.2).
- **Definición exacta de "candidata compatible" para lista de espera (REQ-006)**: esta spec asume compatibilidad por `veterinarioId` (si la entrada lo especifica) y/o rango horario preferido, pero no define el algoritmo de matching exacto entre `ListaEsperaEntry` y el hueco liberado — a resolver en diseño.
- **Semántica de intersección en bordes (Escenario 8.3)**: se especifica que un turno que cruza la medianoche debe incluirse si su inicio o fin intersecta el rango; el diseño debe implementar la comparación de intervalos de forma consistente con el criterio de "intersección" ya usado en el validador de solapamiento (REQ-001/REQ-009).
- **Persistencia del estado "consumida" de una `ListaEsperaEntry` (Escenario 7.1)**: no se define si se marca con un campo booleano, un estado enum propio, o soft-delete; a resolver en diseño de la entidad.

---

## 7. Próximos Pasos

- `sdd-design` (en paralelo o inmediatamente después): firmas concretas de entidades, `TurnoEstado` como enum Dart, `ListaEsperaEntry`, repositorios, casos de uso, adaptadores Hive con `typeId` 4 y 5, y firma exacta del validador de solapamiento con `bufferMinutes`.
- `sdd-tasks`: descomposición en tareas de implementación Strict TDD, siguiendo la estructura de módulo definida en la propuesta (§4.6).
