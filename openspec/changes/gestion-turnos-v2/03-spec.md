# Especificación: Gestión de Turnos v2 — Recordatorios y Alertas Sanitarias

**Fecha**: 2026-11-11
**Proyecto**: veteproyecto
**Change**: gestion-turnos-v2
**Basado en**: `02-proposal.md`
**Tipo**: Capacidades nuevas (`recordatorios-turnos`, `alertas-sanitarias`) + delta sobre `historia-clinica-spec.md`

## Propósito

Avisar al propietario de turnos próximos y vencimientos sanitarios sin backend ni scheduler. El sistema calcula alertas localmente al abrir la app y las expone en una bandeja in-app; el envío por WhatsApp se resuelve con un deep link (`wa.me`) que el usuario confirma con un tap. Describe QUÉ debe hacer el sistema; el CÓMO queda para `04-design.md`.

## Enfoque local (restricciones del dominio)

- No hay ejecución en segundo plano: las alertas se recalculan al iniciar la app y tras mutaciones relevantes.
- "Enviar por WhatsApp" SOLO abre la app externa con un mensaje prellenado; el sistema NO DEBE afirmar que el mensaje fue entregado.
- Toda detección, configuración y registro de envíos se persiste localmente (Hive).

---

## Capacidad nueva: `recordatorios-turnos`

### REQ-001: Detección local de turnos próximos

El sistema DEBE detectar turnos en estado `pendiente` o `confirmado` cuya `fechaHoraInicio` sea futura y esté dentro de la ventana de anticipación configurada. DEBE excluir estados terminales (`cancelado`, `atendido`, `ausente`), turnos vencidos y mascotas/propietarios dados de baja.

#### Escenario: Turno dentro de la ventana
- DADO un turno `pendiente` que comienza en 30 h y una ventana de 48 h
- CUANDO se abren o recalculan las alertas
- ENTONCES el turno aparece en la bandeja

#### Escenario: Turno fuera de la ventana
- DADO un turno que comienza en 72 h y una ventana de 48 h
- CUANDO se recalculan las alertas
- ENTONCES el turno no aparece

#### Escenario: Turno no elegible
- DADO un turno terminal, vencido o de una mascota dada de baja
- CUANDO se recalculan las alertas
- ENTONCES no genera recordatorio

### REQ-002: Ventana de anticipación configurable

El sistema DEBE permitir configurar la anticipación de cada tipo de alerta y persistirla localmente. Por defecto: turnos 48 h y alertas sanitarias 30 días. Un valor inválido (cero, negativo o mayor al máximo permitido) NO DEBE aplicarse; se conserva el último válido.

#### Escenario: Cambiar anticipación
- DADO una configuración de turnos de 48 h
- CUANDO la cambio a 24 h y un turno está a 30 h
- ENTONCES ese turno deja de generar alerta

#### Escenario: Valor inválido
- DADO la pantalla de configuración
- CUANDO ingreso un valor inválido
- ENTONCES se rechaza y se mantiene el valor anterior

### REQ-003: Bandeja unificada de alertas in-app

El sistema DEBE exponer la ruta `/recordatorios` con una lista unificada de turnos y alertas sanitarias, ordenada por urgencia (fecha del evento ascendente). Cada ítem DEBE mostrar tipo, mascota, propietario, fecha y motivo. DEBE incluir filtro por tipo (todas, turnos, sanitarias), estado vacío y un badge con la cantidad de alertas pendientes en la navegación.

#### Escenario: Navegar a la bandeja
- DADO la navegación principal
- CUANDO toco "Recordatorios"
- ENTONCES navego a `/recordatorios` y veo las alertas pendientes

#### Escenario: Badge y filtro
- DADO 3 turnos y 2 alertas sanitarias pendientes
- ENTONCES el badge muestra 5
- Y al filtrar "Turnos" veo solo los 3 turnos

#### Escenario: Sin alertas
- DADO que no hay alertas pendientes
- ENTONCES veo un estado vacío y el badge no se muestra

### REQ-004: Envío por WhatsApp mediante deep link

El sistema DEBE ofrecer "Enviar por WhatsApp" por alerta y construir `https://wa.me/{telefono}?text={mensaje}` con destinatario `Propietario.telefono` y mensaje prellenado según el tipo. Si el lanzamiento externo tiene éxito, la alerta DEBE marcarse como gestionada; si falla, DEBE permanecer pendiente y mostrarse un error. El sistema NO DEBE enviar mensajes de forma automática.

#### Escenario: Abrir WhatsApp
- DADO una alerta con teléfono válido
- CUANDO ejecuto "Enviar por WhatsApp"
- ENTONCES se abre la app externa con teléfono y texto prellenados
- Y la alerta queda gestionada al volver

#### Escenario: Fallo de apertura
- DADO que el deep link no puede abrirse
- CUANDO ejecuto la acción
- ENTONCES veo un error y la alerta sigue pendiente

### REQ-005: Normalización y validación del teléfono (regla AR)

El sistema DEBE normalizar el teléfono a un número enrutable de WhatsApp antes de habilitar el envío. La normalización DEBE aplicarse a teléfonos de Argentina; los teléfonos no-AR que ya estén en formato E.164 válido DEBEN conservarse intactos. Sin teléfono válido, la acción DEBE deshabilitarse indicando el motivo y NUNCA DEBE construirse un deep link parcial.

Para Argentina, la salida normalizada DEBE ser `549` + 10 dígitos y cumplir `^549\d{10}$`. El algoritmo DEBE aplicar, en este orden:
1. Quitar todos los caracteres no dígitos.
2. Quitar el prefijo internacional `00` si está presente.
3. Quitar el código de país `54` si está presente.
4. Quitar el `9` de móvil si está presente.
5. Quitar el `0` troncal si está presente.
6. Quitar el `15` de móvil si, al hacerlo, quedan exactamente 10 dígitos.
7. Anteponer `549`.

#### Escenario: Teléfono móvil con formato internacional
- DADO un teléfono `+54 9 11 1234-5678`
- CUANDO se construye el deep link
- ENTONCES se usa `5491112345678`

#### Escenario: Teléfono móvil con formato local
- DADO un teléfono `011 15 1234-5678`
- CUANDO se construye el deep link
- ENTONCES se usa `5491112345678`

#### Escenario: Teléfono del interior con 0 troncal y 15
- DADO un teléfono `0221 15 123-4567`
- CUANDO se construye el deep link
- ENTONCES se usa `5492211234567`

#### Escenario: Teléfono inválido
- DADO un propietario sin teléfono, con caracteres no numéricos o cuya normalización no deje exactamente 10 dígitos
- ENTONCES "Enviar por WhatsApp" está deshabilitado con el motivo visible
- Y no se construye ningún deep link `wa.me`

### REQ-006: Registro local y anti-duplicados

El sistema DEBE persistir localmente cada alerta gestionada usando una clave de negocio (origen + entidad + fecha del evento), de modo que no vuelva a aparecer como pendiente. Si un turno se reprograma a una nueva fecha, DEBE generarse una nueva alerta. El reenvío manual explícito DEBE permitirse sin duplicar el registro.

#### Escenario: Alertas ya gestionadas
- DADO un recordatorio enviado
- CUANDO reabro la app
- ENTONCES no aparece como pendiente ni suma al badge

#### Escenario: Reprogramación
- DADO un turno ya recordado
- CUANDO se reprograma a otra fecha dentro de la ventana
- ENTONCES se genera una nueva alerta pendiente

#### Escenario: Reenvío manual
- DADO una alerta ya gestionada
- CUANDO ejecuto reenviar y confirmo
- ENTONCES se abre WhatsApp sin crear un registro duplicado

### REQ-007: Acción manual desde el detalle de turno

El sistema DEBE ofrecer "Recordar por WhatsApp" en el detalle de turnos `pendiente` o `confirmado`, aun fuera de la ventana, reutilizando mensaje, validación y registro.

#### Escenario: Recordar fuera de ventana
- DADO un turno `confirmado` que comienza en 5 días
- CUANDO ejecuto "Recordar por WhatsApp" desde el detalle
- ENTONCES se abre WhatsApp con el mensaje del turno

---

## Capacidad nueva: `alertas-sanitarias`

### REQ-008: Alerta de vencimiento de vacunación

El sistema DEBE calcular por mascota la fecha de vencimiento vigente como la mayor `fechaVencimientoVacuna` entre consultas activas de tipo `vacunacion`, y generar alerta cuando entre en la ventana configurada. Una revacunación con vencimiento posterior DEBE reemplazar la alerta previa.

#### Escenario: Vacuna por vencer
- DADO una mascota con vencimiento dentro de la ventana
- CUANDO se recalculan las alertas
- ENTONCES veo una alerta de vacunación

#### Escenario: Vacuna vencida
- DADO un vencimiento anterior a hoy
- ENTONCES la alerta se muestra como vencida

#### Escenario: Revacunación
- DADO una alerta vigente y una nueva consulta de vacunación con vencimiento posterior
- CUANDO se recalculan las alertas
- ENTONCES la alerta previa se reemplaza por la nueva fecha

#### Escenario: Sin fecha de vencimiento
- DADO una consulta de vacunación sin `fechaVencimientoVacuna`
- ENTONCES no genera alerta

### REQ-009: Alerta de refuerzo de desparasitación

El sistema DEBE generar alerta análoga usando la mayor `fechaVencimientoDesparasitacion` entre consultas activas de tipo `desparasitacion`.

#### Escenario: Refuerzo por vencer
- DADO una mascota con refuerzo dentro de la ventana
- CUANDO se recalculan las alertas
- ENTONCES veo una alerta de desparasitación

#### Escenario: Sin fecha de refuerzo
- DADO una consulta de desparasitación sin `fechaVencimientoDesparasitacion`
- ENTONCES no genera alerta

### REQ-010: Mensajes por tipo y destinatario

El sistema DEBE construir un mensaje prellenado por tipo (turno, vacuna, desparasitación) con datos verificables (mascota, fecha del evento) y destinatario = propietario de la mascota, aplicando la misma validación y registro de REQ-004/005/006.

#### Escenario: Mensaje de vacunación
- DADO una alerta de vacuna de "Luna"
- CUANDO abro WhatsApp
- ENTONCES el texto menciona a Luna y su fecha de vencimiento

---

## Delta: `historia-clinica` (modificada)

### REQ-011: Campo `fechaVencimientoDesparasitacion`

El sistema DEBE agregar a `Consulta` el campo opcional nullable `fechaVencimientoDesparasitacion` (default `null`), capturado solo para `tipoEvento = desparasitacion`. DEBE incluir `copyWith`, serialización Hive y DAO; los registros legacy DEBEN cargarse con `null` sin pérdida de datos. Si se informa, DEBE ser posterior a `fechaConsulta`.

#### Escenario: Alta con refuerzo
- DADO el formulario de consulta tipo `desparasitacion`
- CUANDO guardo con una fecha de refuerzo futura
- ENTONCES persiste el valor y alimenta la alerta

#### Escenario: Retrocompatibilidad
- DADO un registro persistido sin el campo
- CUANDO se carga
- ENTONCES `fechaVencimientoDesparasitacion` es `null` y la consulta sigue visible

#### Escenario: Validación
- DADO una fecha de refuerzo anterior o igual a `fechaConsulta`
- CUANDO guardo
- ENTONCES veo un error y no se persiste

#### Escenario: Tipo distinto
- DADO una consulta que no es `desparasitacion`
- ENTONCES el campo no se captura y permanece `null`

### REQ-012: Actualización reactiva de alertas

El sistema DEBE recalcular alertas y badge al crear, editar, eliminar o reprogramar turnos, al crear o editar consultas, al cambiar la configuración y al marcar una alerta como gestionada, sin recarga manual.

#### Escenario: Mutación propaga
- DADO la bandeja abierta
- CUANDO marco una alerta como gestionada
- ENTONCES la lista y el badge se actualizan sin reiniciar

---

## REMOVED Requirements

Ninguno. Todos los cambios son aditivos y retrocompatibles.

## Fuera de Alcance

- Backend, cron/scheduler y envío 100% desatendido (WhatsApp Business API).
- Push notifications nativas, email o SMS; envío masivo y plantillas aprobadas por Meta.
- Recordatorios post-turno, encuestas o reenganche.
- Historial de conversaciones o confirmación real de entrega del mensaje.

## Matriz de Trazabilidad (Proposal → Spec)

| Sección de la Propuesta | Requisito |
|---|---|
| Motor local de turnos próximos con ventana configurable | REQ-001, REQ-002 |
| Bandeja in-app con badge | REQ-003 |
| Envío por WhatsApp con deep link | REQ-004, REQ-010 |
| Normalización de teléfono | REQ-005 |
| Registro local y anti-duplicados | REQ-006 |
| Integración en detalle de turno | REQ-007 |
| Alerta de vacunación | REQ-008 |
| Alerta de desparasitación | REQ-009 |
| Campo `fechaVencimientoDesparasitacion` en `Consulta` | REQ-011 |
| Consistency tras mutaciones (patrón `gestion-turnos`) | REQ-012 |
