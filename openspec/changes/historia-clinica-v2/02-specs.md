# Especificación Delta: Historia Clínica v2 — Exportación de Ficha Clínica a PDF

**Fecha**: 2026-11-14
**Proyecto**: veteproyecto
**Change**: historia-clinica-v2
**Basado en**: `01-proposal.md`
**Tipo**: Delta sobre `openspec/specs/historia-clinica-spec.md`
**Depende de**: `historia-clinica-v1` (delta completo, aún no archivado)
**Capacidad**: `historia-clinica` (modificada)

## Propósito

Cerrar la exportación de la ficha clínica a PDF y saldar la deuda técnica asociada, sin repetir requisitos que ya cubre `historia-clinica-v1`. Describe QUÉ cambia; el CÓMO queda en `03-design.md`.

## Estado Base Verificado

| Área | Evidencia | Estado |
|------|-----------|--------|
| Eventos tipados y retrocompatibilidad | `tipo_evento.dart`, commit `7700dd3` | Cubierto por v1 (REQ-021/031). NO se repite acá |
| Timeline paginado y filtros | `historia_clinica_notifier.dart`, commit `f78e73a` | Implementado; se documenta en REQ-023/024 |
| Exportación a PDF | `historia_clinica_pdf_service.dart`, commit `00afe2f` | Implementado; se documenta en REQ-025 |
| Soft-lock DRY | `consulta_status_x.dart`, commit `7700dd3` | Implementado; se documenta en REQ-026 |
| Validación de PDF | `pdf_validation_service.dart` sin consumidores | Pendiente (REQ-027) |
| Fidelidad clínica del PDF | El PDF omite campos de vacunación y usa `enum.name` | Pendiente (REQ-028) |

> Los requisitos marcados como implementados cierran el delta que quedó sin archivar. No son trabajo nuevo; sus escenarios son la red de regresión.

## ADDED Requirements

### REQ-023: Timeline paginado

El sistema DEBE paginar el timeline de 20 eventos por página, exponer el rango visible y mantener siempre una página válida ante cambios de datos o filtros.

#### Escenario: Navegar páginas
- DADO una mascota con 150 atenciones
- CUANDO avanzo o retrocedo de página
- ENTONCES veo solo los 20 eventos de esa página y el rango "21-40 de 150"

#### Escenario: Página fuera de rango
- DADO filtros que reducen los resultados por debajo de la página actual
- CUANDO se recalculan los datos
- ENTONCES la página se ajusta a la última válida

#### Escenario: Volumen
- DADO 150 atenciones
- CUANDO scrolleo el timeline
- ENTONCES la UI permanece fluida, sin construir eventos fuera de página

### REQ-024: Filtros del timeline

El sistema DEBE filtrar por tipo de evento, veterinario (texto parcial, case-insensitive) y rango de fechas inclusivo por día. Los filtros DEBEN ser combinables y limpiables en conjunto.

#### Escenario: Filtros combinados
- DADO el timeline con eventos mixtos
- CUANDO aplico tipo `vacunacion` y parte de un veterinario
- ENTONCES solo veo vacunaciones de ese veterinario

#### Escenario: Rango de fechas
- DADO eventos en distintas fechas
- CUANDO defino desde/hasta
- ENTONCES veo los eventos dentro del rango, ambos extremos incluidos

#### Escenario: Sin resultados
- DADO filtros sin coincidencias
- ENTONCES veo el estado vacío y puedo limpiar todos los filtros

### REQ-025: Exportación de la ficha clínica a PDF

El sistema DEBE generar un PDF A4 con cabecera de clínica, datos de mascota y propietario, y los eventos filtrados del timeline (no solo la página visible), ordenados por fecha descendente. DEBE compartirlo o guardarlo con el selector del sistema.

#### Escenario: Exportar con filtros activos
- DADO el timeline con filtros aplicados
- CUANDO ejecuto "Exportar PDF"
- ENTONCES el PDF contiene exactamente los eventos filtrados y se abre el selector del sistema

#### Escenario: Error al exportar
- DADO una falla de generación o de compartir
- ENTONCES veo un snackbar de error y se conserva el estado de la pantalla (filtros, página y datos)

### REQ-026: Soft-lock DRY

La matriz de editabilidad DEBE definirse una sola vez en el dominio y ser consumida por el formulario y la persistencia, preservando el comportamiento actual.

#### Escenario: Fuente única
- DADO formulario y capa de datos
- CUANDO consultan si un campo es editable
- ENTONCES ambos consumen `ConsultaStatusX`

#### Escenario: Comportamiento preservado
- DADO los tests de soft-lock existentes
- CUANDO se ejecutan tras el refactor
- ENTONCES pasan sin cambios de expectativa

### REQ-027: Validación de PDF con fuente única

El sistema DEBE centralizar el límite de 2MB y el mensaje base de rechazo en una única pieza reutilizada por el selector de archivos y el formulario de consulta, sin duplicar el número mágico ni conservar código muerto.

#### Escenario: Rechazo en el selector
- DADO un PDF de más de 2MB
- CUANDO lo selecciono
- ENTONCES se rechaza con el mensaje base centralizado

#### Escenario: Rechazo al guardar
- DADO un adjunto PDF que excede 2MB
- CUANDO intento guardar
- ENTONCES se rechaza con el mismo límite y mensaje base

#### Escenario: Sin código muerto
- DADO el servicio de validación
- ENTONCES cada miembro público tiene consumidor o se elimina

### REQ-028: Fidelidad clínica del PDF

El PDF DEBE mostrar los campos clínicos incorporados por v1 (nombre de vacuna y vencimiento de desparasitación) y usar etiquetas legibles para tipo de evento y estado, no los identificadores del enum.

#### Escenario: Evento de vacunación
- DADO un evento con `nombreVacuna`, lote y próxima dosis
- CUANDO se exporta
- ENTONCES el PDF muestra el nombre de la vacuna y la próxima dosis

#### Escenario: Etiquetas legibles
- DADO cualquier evento
- CUANDO se exporta
- ENTONCES el PDF muestra "Vacunación" y "Finalizada", no `vacunacion` ni `finalizada`

## MODIFIED Requirements

Ninguno. `REQ-001`, `REQ-021` y la retrocompatibilidad ya están modificadas por `historia-clinica-v1`; repetirlas acá duplicaría el delta y rompería el archive.

## REMOVED Requirements

Ninguno.

## Fuera de Alcance

- Firma digital, email/WhatsApp, sincronización cloud y plantillas/branding.
- PDF del carnet de vacunación (v1 cubre el carnet en pantalla).
- Cambios al límite de storage agregado de 40MB.
