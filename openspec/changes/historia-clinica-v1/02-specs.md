# Especificación Delta: Historia Clínica Digital y Vacunación v1

**Fecha**: 2026-11-12
**Proyecto**: veteproyecto
**Change**: historia-clinica-v1
**Basado en**: `01-proposal.md`
**Tipo**: Delta sobre `openspec/specs/historia-clinica-spec.md`
**Capacidades**: `historia-clinica` (modificada), `historia-clinica-digital` (nueva), `modulo-vacunacion` (nueva)

## Propósito

Consolidar el registro clínico por mascota y agregar el seguimiento de vacunación: qué se aplicó, cuándo vence la próxima dosis y qué pacientes requieren recordatorio. Describe QUÉ cambia; el CÓMO queda para `03-design.md`.

## MODIFIED Requirements

### REQ-001: Estructura de Datos de Consulta

El sistema DEBE implementar una entidad `Consulta` con todos los campos necesarios para registrar información clínica completa de una visita veterinaria.

**Campos Obligatorios**:

| Campo | Tipo | Default |
|-------|------|---------|
| `id` | String (UUID v4) | Auto-generado |
| `mascotaId` | String (FK Mascota) | Requerido |
| `fechaConsulta` | DateTime | Requerido |
| `tipoEvento` | TipoEvento | `consultaGeneral` |
| `motivo` | String | Requerido |
| `veterinario` | String | Requerido |
| `estado` | ConsultaEstado | `pendiente` |
| `adjuntos` | List\<String\> | `[]` |
| `activa` | bool | `true` |
| `fechaAlta` | DateTime | Auto (now) |

**Campos Opcionales**: `sintomas`, `diagnostico`, `tratamiento`, `observaciones` (String?), `proximaCita` (DateTime?), `fechaBaja` (DateTime?, null si activa), `loteVacuna` (String?), `nombreVacuna` (String?), `fechaVencimientoVacuna` (DateTime?), `protocoloAnestesia` (String?), `productoDesparasitante` (String?), `fechaVencimientoDesparasitacion` (DateTime?).

(Previously: no existía `nombreVacuna`; la vacuna se identificaba solo por `motivo`.)

#### Escenario: Vacuna con nombre propio
- DADO el formulario con tipo `vacunacion`
- CUANDO ingreso nombre de vacuna, lote y próxima dosis
- ENTONCES se persisten y el carnet muestra el nombre ingresado

#### Escenario: Nombre de vacuna ausente
- DADO una vacunación sin `nombreVacuna`
- CUANDO se muestra en el carnet o timeline
- ENTONCES se usa `motivo` como nombre visible

### REQ-021: Tipos de evento clínico

El sistema DEBE categorizar cada consulta como `consultaGeneral`, `vacunacion`, `cirugia` o `desparasitacion`, exponiendo campos condicionales según el tipo.

#### Escenario: Seleccionar tipo al crear
- DADO el formulario de nueva consulta
- CUANDO selecciono un tipo y guardo
- ENTONCES persiste ese tipo y el timeline lo muestra como badge

#### Escenario: Variante vacunación
- DADO el tipo `vacunacion`
- CUANDO se muestra el formulario
- ENTONCES aparecen `nombreVacuna`, `loteVacuna` y `fechaVencimientoVacuna`

#### Escenario: Tipo bloqueado en finalizada
- DADO una consulta `finalizada`
- CUANDO intento cambiar su tipo o campos clínicos
- ENTONCES el campo está bloqueado como el soft-lock existente

## ADDED Requirements

## Capacidad: historia-clinica-digital

### REQ-030: Registro clínico consolidado por mascota

El sistema DEBE exponer todos los eventos clínicos activos de una mascota en un único timeline ordenado por fecha descendente, sin mezclar eventos de otras mascotas.

#### Escenario: Timeline de la mascota
- DADO una mascota con consultas, vacunas y cirugías
- CUANDO abro su historia clínica
- ENTONCES veo solo sus eventos, del más reciente al más antiguo

### REQ-031: Retrocompatibilidad de la historia digital

El sistema DEBE cargar registros legacy sin `nombreVacuna` o sin `tipoEvento` sin pérdida de datos ni errores.

#### Escenario: Registro legacy de vacunación
- DADO un registro persistido sin `nombreVacuna`
- CUANDO se carga
- ENTONCES el campo queda nulo y el nombre visible cae a `motivo`

## Capacidad: modulo-vacunacion

### REQ-040: Carnet de vacunación por mascota

El sistema DEBE mostrar un carnet con las dosis aplicadas, las próximas a vencer y las vencidas de cada mascota, agrupadas por nombre de vacuna (última aplicación por vacuna).

#### Escenario: Carnet con estados mixtos
- DADO una mascota con una vacuna al día y otra vencida
- CUANDO abro la pestaña Vacunación
- ENTONCES veo cada vacuna en su grupo con su fecha y estado

#### Escenario: Sin vacunas
- DADO una mascota sin eventos de vacunación
- CUANDO abro el carnet
- ENTONCES veo un estado vacío con acceso a registrar una vacuna

### REQ-041: Estado de dosis

El sistema DEBE calcular el estado de cada dosis como `alDia`, `proxima`, `vencida` o `sinFecha`, usando la ventana de anticipación sanitaria configurada.

#### Escenario: Dosis vencida
- DADO una próxima dosis anterior a hoy
- CUANDO se calcula el estado
- ENTONCES es `vencida`

#### Escenario: Dosis próxima
- DADO una próxima dosis dentro de la ventana de anticipación
- CUANDO se calcula el estado
- ENTONCES es `proxima`

#### Escenario: Dosis al día
- DADO una próxima dosis fuera de la ventana
- CUANDO se calcula el estado
- ENTONCES es `alDia`

#### Escenario: Sin fecha
- DADO una vacunación sin próxima dosis
- CUANDO se calcula el estado
- ENTONCES es `sinFecha`

### REQ-042: Identidad de vacuna

El sistema DEBE identificar cada vacuna por `nombreVacuna` y, si falta, por `motivo`, comparando sin distinguir mayúsculas ni espacios extremos.

#### Escenario: Mismo nombre con distinto casing
- DADO dos aplicaciones "Rabia" y "rabia"
- CUANDO se agrupan
- ENTONCES forman una sola entrada del carnet

### REQ-043: Alerta de vacunación

El sistema DEBE alimentar `TipoAlerta.vacunacion` con la próxima dosis más reciente por mascota y vacuna, sin duplicar alertas ya enviadas.

#### Escenario: Recordatorio de vacuna
- DADO una vacuna cuya próxima dosis cae dentro de la ventana
- CUANDO se calculan las alertas
- ENTONCES aparece una alerta de vacunación con el nombre de la vacuna

#### Escenario: Sin duplicados
- DADO una alerta ya registrada como enviada
- CUANDO se recalculan las alertas
- ENTONCES la misma dosis no se repite

### REQ-044: Validaciones de vacunación

El sistema DEBE validar que la próxima dosis sea posterior a la fecha de aplicación, que el lote no supere 100 caracteres y que el nombre de vacuna no supere 100 caracteres.

#### Escenario: Próxima dosis inválida
- DADO una próxima dosis anterior o igual a la fecha de aplicación
- CUANDO intento guardar
- ENTONCES veo un error y no se persiste

#### Escenario: Lote demasiado largo
- DADO un lote de más de 100 caracteres
- CUANDO intento guardar
- ENTONCES veo el error de longitud máxima

### REQ-045: Integración en detalle y timeline

El sistema DEBE mostrar el estado de vacunación en el detalle de la mascota y en el timeline clínico, con acceso directo al carnet.

#### Escenario: Pestaña Vacunación
- DADO el detalle de una mascota
- CUANDO abro sus pestañas
- ENTONCES veo "Vacunación" junto a "Información" e "Historia Clínica"

#### Escenario: Badge en timeline
- DADO un evento de vacunación
- CUANDO se muestra en el timeline
- ENTONCES muestra el badge de vacunación y su estado de dosis

## REMOVED Requirements

Ninguno.

## Fuera de Alcance

- Catálogo y stock de vacunas, protocolos por especie.
- PDF del carnet (cubierto por `historia-clinica-v2`).
- Firma digital, sync cloud, usuarios y roles.
