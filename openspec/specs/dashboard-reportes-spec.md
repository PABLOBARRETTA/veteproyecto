# Especificación: Dashboard y Reportes v1

**Proyecto**: veteproyecto
**Change**: dashboard-reportes-v1
**Fecha**: 2026-11-16
**Artifact Store**: OpenSpec (hybrid)
**Basado en**: `02-specs.md` (delta) + `01-proposal.md`
**Archivado**: 2026-11-17

---

## 1. Resumen Ejecutivo

Esta especificación define la fuente de verdad del módulo **Dashboard y Reportes v1**: una vista gerencial de solo lectura con KPIs y cuatro gráficos agregados por período. El acceso se gobierna con el permiso `reportesVer` y la ruta `/reportes`. El detalle completo de escenarios Given-When-Then se conserva en `openspec/archive/dashboard-reportes-v1/02-specs.md`.

**Delta Scope**: capacidad NUEVA `dashboard-reportes` (`lib/features/reportes/**`) + modificación de `roles-permisos` (permiso `reportesVer`, navegación y ruta).

**Decisiones oficiales cerradas**:

1. Todo período se expresa como intervalo **semiabierto** `[inicio, fin)`: una fecha `f` pertenece si `inicio <= f < fin`.
2. Turnos se asignan al período por `fechaHoraInicio`, nunca por intersección de franja.
3. Los presets de período son "Mes actual", "Últimos 3 meses", "Últimos 6 meses", "Últimos 12 meses" y "Personalizado"; el personalizado se normaliza a días completos.
4. El dashboard es de solo lectura: nunca crea, modifica ni elimina datos.

---

## 2. Alcance

### In Scope

- KPIs del período: pacientes activos al cierre, pacientes nuevos, consultas, turnos atendidos/cancelados/ausentes y vacunas aplicadas.
- Gráficos: evolución mensual de consultas, turnos por estado, pacientes nuevos por mes y consultas por tipo de evento.
- Filtro de período (presets + rango personalizado) con recálculo.
- Estados de carga, vacío y error con acción "Reintentar".
- Permiso `reportesVer`, ruta `/reportes` y destino de navegación "Reportes".

### Out of Scope

- Ingresos, facturación o métricas monetarias.
- Exportación PDF/Excel y envío programado.
- Comparativas por veterinario, especie o cliente.
- Métricas de recordatorios.
- Reportes configurables o períodos favoritos persistidos.
- Métricas precalculadas persistidas (el cálculo es en memoria sobre datos vigentes).
- Historial exacto de reactivaciones de mascotas.

---

## 3. Semántica de Métricas (REQ-102)

| Métrica | Definición |
|---------|------------|
| Paciente activo al cierre | Mascota con `fechaAlta < fin` y (`fechaBaja == null` o `fechaBaja >= fin`) |
| Paciente nuevo | Mascota con `inicio <= fechaAlta < fin`, sin importar su estado actual |
| Consulta contabilizada | Consulta con `activa == true` y `inicio <= fechaConsulta < fin` |
| Vacuna aplicada | Consulta contabilizada con `tipoEvento == vacunacion` |
| Turno contabilizado | Turno con `inicio <= fechaHoraInicio < fin` |
| Turno atendido / cancelado / ausente | Turno contabilizado cuyo `estado` coincide |

Un turno que comienza antes del `inicio` NO DEBE contarse aunque se solape con el período.

---

## 4. Requisitos

### REQ-100: Acceso al dashboard

El sistema DEBE exponer la ruta `/reportes` y el destino de navegación "Reportes". El acceso DEBE exigir el permiso `reportesVer`; sin ese permiso, la ruta DEBE redirigir a `/sin-permisos` y el destino NO DEBE mostrarse. Escenarios: navegación permitida y deep link denegado.

### REQ-101: Filtro de período

El dashboard DEBE ofrecer los períodos predefinidos "Mes actual", "Últimos 3 meses", "Últimos 6 meses", "Últimos 12 meses" y "Personalizado". Todo cambio de período DEBE recalcular las métricas dependientes del período. El período personalizado DEBE normalizarse a días completos: inicio a las 00:00 del día inicial y fin exclusivo a las 00:00 del día siguiente al día final elegido. La fecha final NUNCA DEBE ser anterior a la inicial.

### REQ-102: Definiciones de métricas

Las métricas DEBEN calcularse según la tabla de la sección 3, sin interpretaciones alternativas.

### REQ-103: KPIs del período

El dashboard DEBE mostrar, para el período elegido, los siguientes KPIs con su valor numérico y una etiqueta legible: pacientes activos al cierre, pacientes nuevos, consultas realizadas, turnos atendidos, turnos cancelados, turnos ausentes y vacunas aplicadas. Cada KPI DEBE mostrarse con valor `0` cuando no haya registros, sin errores ni valores vacíos.

### REQ-104: Gráfico de evolución mensual de consultas

El sistema DEBE mostrar un gráfico de evolución con un punto por mes calendario comprendido en el período. Cada punto DEBE representar la cantidad de consultas contabilizadas en ese mes. Los meses sin consultas DEBEN aparecer con valor `0` para conservar la continuidad temporal.

### REQ-105: Gráfico de turnos por estado

El sistema DEBE mostrar la distribución de turnos contabilizados por estado (`pendiente`, `confirmado`, `cancelado`, `atendido`, `ausente`). Los estados sin turnos DEBEN mostrarse con `0` en la leyenda y no DEBEN generar porciones negativas ni errores.

### REQ-106: Gráfico de pacientes nuevos por mes

El sistema DEBE mostrar un gráfico de barras con un punto por mes calendario del período que represente la cantidad de pacientes nuevos (según REQ-102). Los meses sin altas DEBEN aparecer con valor `0`.

### REQ-107: Gráfico de consultas por tipo de evento

El sistema DEBE mostrar la distribución de consultas contabilizadas por `tipoEvento`: `consultaGeneral`, `vacunacion`, `cirugia` y `desparasitacion`. Los tipos sin consultas DEBEN mostrarse con `0`.

### REQ-108: Estados de carga, vacío y error

El dashboard DEBE mostrar un indicador de carga mientras calcula, un estado vacío cuando no haya actividad en el período y un estado de error con acción "Reintentar" si falla la lectura de datos. El estado vacío NO DEBE tratarse como error. El selector de período DEBE permanecer usable en los estados de vacío y error.

### REQ-109: Solo lectura y recálculo

El dashboard NO DEBE crear, modificar ni eliminar datos. Al volver a `/reportes` DEBE recalcularse con los datos vigentes. La acción de refresco manual DEBE volver a leer las fuentes y reflejar altas, bajas, consultas y turnos registrados después de la última carga.

---

## 5. Delta sobre `roles-permisos`

El change agrega el permiso `reportesVer` al enum `Permiso` y a la matriz:

| Módulo | Permiso | Administrador | Veterinario | Recepcionista |
|--------|---------|:-------------:|:-----------:|:-------------:|
| Reportes | `reportesVer` | Sí | Sí | No |

- **REQ-091 (mod.)**: matriz de permisos por rol con `reportesVer`. El Administrador y el Veterinario lo tienen; el Recepcionista no. Un rol desconocido persistido (tratado como `recepcionista`) NO lo obtiene.
- **REQ-092 (mod.)**: la navegación muestra "Reportes" solo con `reportesVer`. Orden: Mascotas, Clientes, Agenda, Recordatorios, Reportes y, solo Administrador, Usuarios.
- **REQ-093 (mod.)**: el mapa de rutas agrega `/reportes` → `reportesVer`, verificado antes de construir la página.

> **Nota de sincronización (resuelta 2026-11-17)**: esta delta quedó fusionada en `openspec/specs/roles-permisos-spec.md` cuando se archivó `usuarios-roles-v1`. La matriz oficial de 28 permisos, el destino "Reportes" y la ruta `/reportes` → `reportesVer` viven en esa spec. El detalle de esta delta se conserva en `openspec/archive/dashboard-reportes-v1/02-specs.md`.

---

## 6. Matriz de Trazabilidad

| Sección de la Propuesta | Requisito |
|---|---|
| Permiso `reportesVer` + entrada "Reportes" | REQ-100, REQ-091/092/093 (mod.) |
| Filtro de período (mes, 3/6/12, personalizado) | REQ-101 |
| Definiciones de "paciente nuevo", "vacuna aplicada", etc. | REQ-102 |
| KPIs del período | REQ-103 |
| Gráfico evolución mensual de consultas | REQ-104 |
| Gráfico turnos por estado | REQ-105 |
| Gráfico pacientes nuevos por mes | REQ-106 |
| Gráfico consultas por tipo de evento | REQ-107 |
| Estado vacío, error y carga | REQ-108 |
| Solo lectura y recálculo | REQ-109 |
| Fuera de alcance (ingresos, exportación) | Sección 2 |

---

## 7. Estado de Verificación y Deuda Heredada

Verificación del 2026-11-16 (`06-verify-report.md`): **PASS WITH WARNINGS**, 0 CRITICAL.

- `flutter test`: 1015/1015 verde; `test/features/reportes/`: 37/37; cobertura del feature 90.8%.
- `flutter analyze`: 0 errores (13 issues preexistentes ajenos al feature).
- 21/25 escenarios COMPLIANT, 4 PARTIAL (no bloqueantes):
  1. SnackBar de rango inválido sin test de widget (`periodo_selector.dart`).
  2. KPIs en cero: solo se asserta `kpi_consultas` en `0` a nivel widget.
  3. Pull-to-refresh (`RefreshIndicator.onRefresh`) no ejercitado por test.
  4. Invariante "sin efectos secundarios" sostenido solo por inspección estática.

---

## 8. Referencias

- Detalle completo de escenarios: `openspec/archive/dashboard-reportes-v1/02-specs.md`
- Diseño técnico y decisiones: `openspec/archive/dashboard-reportes-v1/03-design.md`
- Verificación: `openspec/archive/dashboard-reportes-v1/06-verify-report.md`
- Propuesta: `openspec/archive/dashboard-reportes-v1/01-proposal.md`
