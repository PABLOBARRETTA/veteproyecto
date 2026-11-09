# Especificación: Agenda y Gestión de Turnos

**Proyecto**: veteproyecto
**Change**: agenda-turnos
**Fecha**: 2026-09-03
**Artifact Store**: OpenSpec
**Basado en**: `02-proposal.md` (APROBADA)
**Archivado**: 2026-11-07

---

## 1. Resumen Ejecutivo

Esta especificación define el comportamiento observable del módulo de **Agenda y Gestión de Turnos**: creación, reprogramación y cancelación de turnos veterinarios; transiciones de estado (`TurnoEstado`); gestión de lista de espera con promoción manual; y consulta de agenda por rango de fechas. Todos los escenarios están redactados en formato **Given-When-Then** para traducirse 1:1 a tests unitarios bajo Strict TDD (`flutter test`).

**Delta Scope**: capacidades NUEVAS del módulo `lib/features/turnos/`. No modifica el comportamiento existente de `mascotas` ni `consultas`.

**Decisiones oficiales cerradas**:
1. Solapamiento **estricto**: `fin_A == inicio_B` NO es solapamiento (turnos contiguos permitidos). Validador con `bufferMinutes` configurable (default `0`).
2. Promoción de lista de espera **manual**: liberar un turno genera una propuesta visible; nunca se auto-confirma.
3. `typeId` de Hive: `veterinariosBox`=4, `turnosBox`=5, `listaEsperaBox`=6.

---

## 2. Alcance

### 2.1 In-scope
- Creación de turno (éxito y rechazos).
- Reprogramación de turno (éxito y rechazo por solapamiento, excluyendo el propio turno).
- Cancelación de turno (transición de estado + efecto sobre lista de espera).
- Transiciones válidas/inválidas de `TurnoEstado`.
- Alta de `ListaEsperaEntry`, generación de propuesta de promoción, confirmación manual.
- `getTurnosByRangoFecha(DateTime inicio, DateTime fin)`.
- `bufferMinutes` configurable (default `0`, extensible).

### 2.2 Out-of-scope
- Notificaciones/recordatorios.
- Creación automática de `Consulta` a partir de un `Turno` `Atendido`.
- Horarios laborales/disponibilidad configurable por veterinario.
- UI final de calendario (widgets visuales).
- Migración de `Consulta.veterinario` (string libre) hacia la entidad `Veterinario`.

---

## 3. Modelo de Estados: `TurnoEstado`

**Valores**: `Pendiente`, `Confirmado`, `Cancelado`, `Atendido`, `Ausente`.

| Desde \ Hacia | Pendiente | Confirmado | Cancelado | Atendido | Ausente |
|---|---|---|---|---|---|
| **Pendiente**   | —   | ✅ | ✅ | ❌ | ❌ |
| **Confirmado**  | ❌  | —  | ✅ | ✅ | ✅ |
| **Cancelado**   | ❌  | ❌ | —  | ❌ | ❌ |
| **Atendido**    | ❌  | ❌ | ❌ | —  | ❌ |
| **Ausente**     | ❌  | ❌ | ❌ | ❌ | —  |

**Reglas**:
- `Cancelado`, `Atendido` y `Ausente` son **estados terminales**: ninguna transición saliente es válida.
- Un turno solo puede marcarse `Atendido` o `Ausente` si estaba `Confirmado`.
- Un turno `Pendiente` puede pasar a `Confirmado` o `Cancelado`, no directamente a `Atendido`/`Ausente`.

---

## 4. Requisitos

| REQ | Título | Prioridad |
|-----|--------|-----------|
| REQ-001 | Creación de turno exitosa | Crítica |
| REQ-002 | Reprogramación de turno | Crítica |
| REQ-003 | Cancelación de turno | Alta |
| REQ-004 | Transiciones válidas/inválidas de `TurnoEstado` | Alta |
| REQ-005 | Lista de espera — alta de entrada | Alta |
| REQ-006 | Lista de espera — generación de propuesta de promoción | Crítica |
| REQ-007 | Lista de espera — confirmación manual de promoción | Crítica |
| REQ-008 | Consulta de agenda por rango de fechas | Crítica |
| REQ-009 | `bufferMinutes` configurable en el validador de solapamiento | Alta |

### REQ-001: Creación de turno exitosa
`CreateTurnoUseCase` crea un `Turno` en estado `Pendiente` cuando el veterinario y la mascota existen y no hay solapamiento de horarios. Escenarios: creación exitosa sin conflictos; rechazo por solapamiento estricto; turnos contiguos no solapan (`fin_A == inicio_B`); rechazo por veterinario inexistente; rechazo por mascota inexistente.

### REQ-002: Reprogramación de turno
`RescheduleTurnoUseCase` cambia `fechaHoraInicio`/`fechaHoraFin` validando solapamiento contra los DEMÁS turnos del mismo veterinario (auto-excluyendo el propio turno). Escenarios: reprogramación exitosa; rechazo por solapamiento contra otro turno; auto-exclusión del propio turno.

### REQ-003: Cancelación de turno
`CancelTurnoUseCase` transiciona a `Cancelado` (desde estado no terminal) y deja el hueco disponible para una futura propuesta de promoción, SIN auto-confirmar ninguna entrada. Escenarios: cancelación desde `Pendiente`; desde `Confirmado`; rechazo desde estado terminal; la cancelación NO auto-confirma lista de espera.

### REQ-004: Transiciones de `TurnoEstado`
El dominio rechaza cualquier transición no listada en la tabla de §3, independientemente del caso de uso. Escenarios: transiciones válidas `Pendiente → Confirmado` y `Confirmado → Atendido`; transición inválida `Pendiente → Atendido`; cualquier salida desde estado terminal rechazada.

### REQ-005: Lista de espera — alta de entrada
El sistema permite registrar una `ListaEsperaEntry` para una mascota sin turno asignado, asociada opcionalmente a un veterinario. Escenario: alta exitosa con id único y estado "pendiente de promoción".

### REQ-006: Lista de espera — generación de propuesta de promoción
Cuando un turno se libera (cancelación o marcado `Ausente`), el sistema hace visible una "propuesta" de promoción para las entradas compatibles, SIN confirmarla automáticamente. Escenarios: propuesta generada tras cancelación; propuesta generada tras marcar `Ausente`.

### REQ-007: Lista de espera — confirmación manual de promoción
`PromoteListaEsperaEntryUseCase` es la única vía para convertir una `ListaEsperaEntry` en un `Turno` real, disparada explícitamente por el operador. Escenarios: confirmación manual exitosa (crea turno `Pendiente` y marca la entry como promovida); rechazo si el hueco ya no está disponible.

### REQ-008: Consulta de agenda por rango de fechas
`getTurnosByRangoFecha(DateTime inicio, DateTime fin)` devuelve únicamente los turnos cuya franja horaria intersecta el rango `[inicio, fin]`. Escenarios: turno contenido en el rango; turno fuera del rango; intersección parcial en el borde de medianoche; rango sin turnos → lista vacía.

### REQ-009: `bufferMinutes` configurable
El validador de solapamiento (función pura) acepta `bufferMinutes` (default `0`) para que el comportamiento estricto sea el resultado del default, sin cambios de firma. Escenarios: default `0` equivale a solapamiento estricto; `bufferMinutes=15` detecta conflicto en turnos contiguos.

---

## 5. Matriz de Trazabilidad (Proposal → Spec)

| Sección de la Propuesta | Requisito |
|---|---|
| §3.1.5 Casos de uso Create/Reschedule/Cancel | REQ-001, REQ-002, REQ-003 |
| §3.1.3 Enum TurnoEstado | REQ-004 |
| §3.1.4 ListaEsperaEntry independiente | REQ-005, REQ-006, REQ-007 |
| §3.1.7 getTurnosByRangoFecha | REQ-008 |
| §3.1.6 Validador de solapamiento puro + defensivo | REQ-001 (1.2/1.3), REQ-002 (2.2/2.3), REQ-009 |
| Decisión oficial: Solapamiento Estricto | REQ-001 (1.3), REQ-009 |
| Decisión oficial: Promoción Manual | REQ-006, REQ-007 |

---

## Status Final

**Especificación completamente documentada**: 9 requisitos (REQ-001 a REQ-009), 27 escenarios Given-When-Then, todos verificados como COMPLIANT (ver `07-verify-report.md`).

**Archivos de referencia completa**: Ver `openspec/archive/agenda-turnos/03-spec.md` para el detalle completo de escenarios y criterios de aceptación.

---

## Notas de archivo
- **Deuda heredada**: REQ-005 no modela "rango horario preferido" (el escenario 5.1 no lo exige); `MarkTurnoAusenteUseCase` no figura en `04-design.md` (drift spec→design); firmas de `CreateTurnoUseCase`/`RescheduleTurnoUseCase` no exponen `bufferMinutes` (el validador sí). Ver `08-archive-report.md` para el detalle.
