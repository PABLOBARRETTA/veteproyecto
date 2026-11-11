# Especificación Delta: Historia Clínica v2

**Fecha**: 2026-11-10
**Proyecto**: veteproyecto
**Change**: historia-clinica-v2
**Basado en**: `02-proposal.md`
**Tipo**: Delta sobre `openspec/specs/historia-clinica-spec.md`

## Propósito

Evoluciona la historia clínica: eventos tipados, exportación PDF, timeline paginado con filtros y deuda técnica. Describe QUÉ cambia; el CÓMO queda para `04-design.md`.

## MODIFIED Requirements

### REQ-001: Estructura de Datos de Consulta

El sistema DEBE implementar una entidad `Consulta` con los campos de una visita veterinaria, incluyendo el tipo de evento clínico.

**Campos Obligatorios**:

| Campo | Tipo | Default |
|-------|------|---------|
| `id` | String (UUID v4) | Auto-generado |
| `mascotaId` | String (FK Mascota) | Requerido |
| `fechaConsulta` | DateTime | Requerido |
| `tipoEvento` | TipoEvento | `consulta_general` |
| `motivo` | String | Requerido |
| `veterinario` | String | Requerido |
| `estado` | ConsultaEstado | `pendiente` |
| `adjuntos` | List\<String\> | `[]` |
| `activa` | bool | `true` |
| `fechaAlta` | DateTime | Auto (now) |

**Campos Opcionales**: `sintomas`, `diagnostico`, `tratamiento`, `observaciones` (String?), `proximaCita` (DateTime?), `fechaBaja` (DateTime?, null si activa).

(Previously: la entidad no incluía tipo de evento; toda atención se registraba como consulta genérica.)

## ADDED Requirements

### REQ-021: Tipos de evento clínico

El sistema DEBE categorizar cada consulta como `consulta_general`, `vacunacion`, `cirugia` o `desparasitacion`.

#### Escenario: Seleccionar tipo al crear
- DADO el formulario de nueva consulta
- CUANDO selecciono un tipo y guardo
- ENTONCES persiste ese tipo y el timeline lo muestra como badge

#### Escenario: Valor por defecto
- DADO el formulario sin elegir tipo
- CUANDO guardo
- ENTONCES la consulta queda como `consulta_general`

#### Escenario: Tipo bloqueado en finalizada
- DADO una consulta `finalizada`
- CUANDO intento cambiar su tipo
- ENTONCES el campo está bloqueado como el soft-lock existente

### REQ-022: Retrocompatibilidad

El sistema DEBE cargar registros sin `tipoEvento` como `consulta_general`, sin pérdida de datos.

#### Escenario: Registro legacy
- DADO un registro persistido sin tipo de evento
- CUANDO se carga
- ENTONCES se interpreta como `consulta_general`

### REQ-023: Timeline paginado

El sistema DEBE paginar el timeline (página por defecto 20) exponiendo rango y navegación, soportando >100 registros sin degradar la UI.

#### Escenario: Navegar páginas
- DADO más registros que el tamaño de página
- CUANDO avanzo o retrocedo
- ENTONCES veo el subconjunto y el rango visible

#### Escenario: Página fuera de rango
- DADO filtros que reducen resultados
- CUANDO la página actual excede el total
- ENTONCES se muestra una página válida

#### Escenario: Volumen
- DADO una mascota con 150 atenciones
- CUANDO scrolleo el timeline
- ENTONCES la UI permanece fluida

### REQ-024: Filtros en timeline

El sistema DEBE filtrar por tipo de evento, veterinario (texto parcial, case-insensitive) y rango de fechas; combinables y limpiables.

#### Escenario: Filtros combinados
- DADO el timeline con eventos mixtos
- CUANDO aplico tipo `vacunacion` y parte de un veterinario
- ENTONCES solo veo vacunaciones de ese veterinario

#### Escenario: Rango de fechas
- DADO el timeline
- CUANDO defino fecha desde/hasta
- ENTONCES solo veo eventos dentro del rango

#### Escenario: Sin resultados
- DADO filtros sin coincidencias
- ENTONCES veo estado vacío y puedo limpiar los filtros

### REQ-025: Exportación PDF

El sistema DEBE exportar la ficha e historia clínica visible a PDF imprimible: datos de mascota y propietario, y eventos por fecha DESC con tipo, estado, motivo, veterinario y campos clínicos.

#### Escenario: Exportar
- DADO registros visibles, con o sin filtros
- CUANDO ejecuto exportar PDF
- ENTONCES el PDF refleja los eventos visibles y puedo compartirlo/guardarlo

#### Escenario: Error de generación
- DADO una falla al generar o guardar
- ENTONCES veo un error sin perder el estado de la pantalla

### REQ-026: Soft-lock DRY

La matriz de editabilidad DEBE definirse una sola vez en el dominio, consumida por UI y persistencia, preservando el comportamiento actual y bloqueando `tipoEvento` en `finalizada`.

#### Escenario: Fuente única
- DADO formulario y capa de datos
- CUANDO consultan la editabilidad de un campo
- ENTONCES ambos consumen la misma regla central

#### Escenario: Comportamiento preservado
- DADO los tests actuales de soft-lock
- CUANDO se ejecutan tras el refactor
- ENTONCES pasan sin cambios de expectativa

### REQ-027: Limpieza de PdfValidationService

El sistema DEBE conservar la validación de PDF adjunto (límite 2MB, mismo mensaje) eliminando código muerto o duplicado.

#### Escenario: Validación preservada
- DADO un PDF adjunto
- CUANDO supera 2MB
- ENTONCES el rechazo y mensaje son idénticos

## REMOVED Requirements

Ninguno.

## Fuera de Alcance

- Entidades separadas por tipo de evento.
- Sincronización cloud, firma digital, backup del PDF.
- Cambios del límite de storage (40MB).
