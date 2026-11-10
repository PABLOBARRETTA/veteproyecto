# Especificación: Gestión de Turnos

**Proyecto**: veteproyecto
**Change**: gestion-turnos
**Fecha**: 2026-11-09
**Artifact Store**: OpenSpec
**Basado en**: `02-proposal.md` (APROBADA)
**Archivado**: 2026-11-10
**Tipo**: Capacidad nueva (spec completa)

---

## Propósito

Completar el ciclo de vida de turnos desde la UI: agenda accesible, detalle, confirmación, atención y derivación manual a consulta. Los requisitos describen QUÉ debe hacer el sistema; el diseño técnico queda para `sdd-design`.

## Requisitos

### REQ-001: Acceso a la agenda

El sistema DEBE exponer la Agenda como destino de navegación y resolver la ruta `/agenda`.

#### Escenario: Navegar a Agenda

- DADO que estoy en la barra de navegación inferior
- CUANDO toco el destino "Agenda"
- ENTONCES navego a `/agenda` y veo la `AgendaPage`

#### Escenario: Ruta directa

- DADO que abro `/agenda`
- ENTONCES el sistema renderiza la agenda sin error

### REQ-002: Detalle de turno

El sistema DEBE permitir abrir el detalle de un turno y mostrar sus datos completos.

#### Escenario: Abrir detalle desde card

- DADO la agenda con turnos visibles
- CUANDO toco una card de turno
- ENTONCES navego a `/agenda/:id` con el turno seleccionado

#### Escenario: Datos del detalle

- DADO un turno existente
- ENTONCES veo mascota, veterinario, estado, horario, motivo, observaciones y auditoría (`fechaAlta`, `fechaUltimaModificacion`)

#### Escenario: Turno inexistente

- DADO `/agenda/:id` con un id sin registro
- ENTONCES veo "Turno no encontrado"
- Y puedo volver a la agenda

### REQ-003: Confirmar turno

El sistema DEBE confirmar un turno `pendiente` y persistir la transición.

#### Escenario: Confirmar

- DADO un turno `pendiente` en el detalle
- CUANDO ejecuto "Confirmar"
- ENTONCES el estado pasa a `confirmado` con `fechaUltimaModificacion` actualizada
- Y el detalle y la agenda reflejan el cambio

#### Escenario: Confirmación no disponible

- DADO un turno en estado distinto de `pendiente`
- ENTONCES la acción "Confirmar" no se ofrece

#### Escenario: Transición inválida

- DADO un turno que no admite `confirmado`
- CUANDO se intenta confirmar
- ENTONCES veo un mensaje de error y el turno no cambia

### REQ-004: Marcar atendido

El sistema DEBE marcar `atendido` un turno `confirmado` y ofrecer la derivación manual a consulta.

#### Escenario: Marcar atendido

- DADO un turno `confirmado` en el detalle
- CUANDO ejecuto "Marcar atendido"
- ENTONCES el estado pasa a `atendido`
- Y se me ofrece abrir una consulta para la mascota

#### Escenario: Derivación manual

- DADO que marqué el turno `atendido`
- CUANDO acepto abrir la consulta
- ENTONCES navego a `/consultas/nueva` con `extra: mascotaId`
- Y NO se crea ninguna `Consulta` automáticamente

#### Escenario: Rechazar derivación

- DADO la oferta de derivación
- CUANDO la descarto
- ENTONCES no se navega ni se crea consulta

#### Escenario: Atender no disponible

- DADO un turno no `confirmado`
- ENTONCES la acción "Marcar atendido" no se ofrece

### REQ-005: Acciones por estado en el detalle

El sistema DEBE ofrecer solo las acciones válidas para el estado del turno.

#### Escenario: Acciones por estado

- DADO el detalle de un turno
- ENTONCES `pendiente` ofrece Confirmar y Cancelar
- Y `confirmado` ofrece Marcar atendido, Marcar ausente, Cancelar y Reprogramar
- Y los estados terminales (`cancelado`, `atendido`, `ausente`) no ofrecen acciones

#### Escenario: Reprogramar

- DADO un turno reprogramable
- CUANDO ejecuto "Reprogramar"
- ENTONCES abro el formulario en modo edición con fecha y hora precargadas

### REQ-006: Cards de agenda enriquecidas

El sistema DEBE enriquecer las cards de agenda y navegar al detalle al tocarlas.

#### Escenario: Contenido de card

- DADO un turno en la agenda
- ENTONCES la card muestra chip de estado y nombres de mascota y veterinario

#### Escenario: Tap a detalle

- DADO una card de turno
- CUANDO la toco
- ENTONCES navego al detalle del turno

### REQ-007: Observaciones en el formulario

El sistema DEBE permitir registrar observaciones al crear un turno.

#### Escenario: Alta con observaciones

- DADO el formulario de alta de turno
- CUANDO completo los campos y guardo con observaciones
- ENTONCES el turno persiste con esas observaciones

#### Escenario: Sin observaciones

- DADO el formulario con observaciones vacías
- CUANDO guardo
- ENTONCES el turno se crea con observaciones nulas

### REQ-008: Consistencia tras mutaciones

El sistema DEBE reflejar los cambios de estado sin recarga manual.

#### Escenario: Invalidación

- DADO que confirmo, atiendo, cancelo, marco ausente o reprogramo un turno
- CUANDO la operación finaliza con éxito
- ENTONCES la agenda y el detalle afectados se actualizan automáticamente

## Fuera de Alcance

- CRUD de veterinarios.
- Cambiar veterinario, mascota o motivo de un turno existente.
- Notificaciones, horarios laborales, filtro por estado en agenda.
- Creación automática de `Consulta` desde un turno `atendido`.
- Migración de `Consulta.veterinario`.

---

## Matriz de Trazabilidad (Proposal → Spec)

| Sección de la Propuesta | Requisito |
|---|---|
| Ruta `/agenda` + destino "Agenda" en NavigationBar | REQ-001 |
| `TurnoDetailPage` con datos completos y auditoría | REQ-002 |
| `ConfirmTurnoUseCase` + provider | REQ-003 |
| `MarkTurnoAtendidoUseCase` + derivación manual a `/consultas/nueva` | REQ-004 |
| Acciones por estado (REQ-004 del dominio `agenda-turnos`) | REQ-005 |
| Cards enriquecidas (chip estado + nombres) y tap→detalle | REQ-006 |
| Campo `observaciones` en `TurnoFormPage` | REQ-007 |
| Invalidación de providers tras mutación | REQ-008 |

---

## Status Final

**Especificación completamente documentada**: 8 requisitos (REQ-001 a REQ-008), 19 escenarios Given-When-Then, 18 verificados como COMPLIANT y 1 PARTIAL (REQ-008 "Invalidación" — reprogramar sin test de refresh; ver `07-verify-report.md`).

**Veredicto de verificación**: PASS WITH WARNINGS — 0 CRITICAL, 265/265 tests en verde, analyze limpio en archivos del change.

**Archivos de referencia completa**: Ver `openspec/archive/gestion-turnos/03-spec.md` para el detalle completo de escenarios y criterios de aceptación.

---

## Notas de archivo

- **Deuda heredada (no bloqueante)**: REQ-008 PARTIAL (reprogramar → guardar → agenda sin test de invalidación); tarea 5.2 abierta por 5 issues preexistentes project-wide fuera del change; `app_router.dart` 61.8% cobertura (rutas no-agenda fuera de target). Ver `08-archive-report.md`.
- **Relación con `agenda-turnos-spec.md`**: este change NO modifica requisitos del dominio; las transiciones ya eran válidas allí (REQ-004 de agenda-turnos) y aquí se completan con casos de uso y UI.
