# Especificación Delta: Dashboard y Reportes v1

**Fecha**: 2026-11-16
**Proyecto**: veteproyecto
**Change**: dashboard-reportes-v1
**Basado en**: `01-proposal.md`
**Tipo**: Capacidad nueva (`dashboard-reportes`) + modificación de `roles-permisos`
**Capacidades**: `dashboard-reportes` (nueva), `roles-permisos` (modificada)

## Propósito

Definir una vista gerencial de solo lectura con métricas clave y gráficos agregados por período. La especificación fija QUÉ se muestra, cómo se calculan las métricas y qué roles acceden. El CÓMO técnico queda para `03-design.md`.

Convención central: todo período se expresa como intervalo semiabierto `[inicio, fin)`. Una fecha `f` pertenece al período si `inicio <= f < fin`. Esto evita dobles conteos en los bordes (por ejemplo, un turno a las 00:00 del día siguiente no pertenece al día anterior).

## ADDED Requirements

### Capacidad: dashboard-reportes

#### REQ-100: Acceso al dashboard

El sistema DEBE exponer la ruta `/reportes` y el destino de navegación "Reportes". El acceso DEBE exigir el permiso `reportesVer`; sin ese permiso, la ruta DEBE redirigir a `/sin-permisos` y el destino NO DEBE mostrarse.

#### Escenario: Navegación permitida
- DADO una sesión con `reportesVer`
- CUANDO toco el destino "Reportes"
- ENTONCES navego a `/reportes` y veo el dashboard

#### Escenario: Deep link denegado
- DADO una sesión sin `reportesVer`
- CUANDO abro `/reportes`
- ENTONCES veo `/sin-permisos` y no se cargan métricas

#### REQ-101: Filtro de período

El dashboard DEBE ofrecer los períodos predefinidos "Mes actual", "Últimos 3 meses", "Últimos 6 meses", "Últimos 12 meses" y "Personalizado". Todo cambio de período DEBE recalcular las métricas dependientes del período. El período personalizado DEBE normalizarse a días completos: inicio a las 00:00 del día inicial y fin exclusivo a las 00:00 del día siguiente al día final elegido. La fecha final NUNCA DEBE ser anterior a la inicial.

#### Escenario: Mes actual
- DADO que hoy es 16/11/2026
- CUANDO selecciono "Mes actual"
- ENTONCES el período es `[01/11/2026 00:00, 01/12/2026 00:00)`

#### Escenario: Últimos 6 meses
- DADO que hoy es 16/11/2026
- CUANDO selecciono "Últimos 6 meses"
- ENTONCES el período abarca desde el 01/06/2026 00:00 hasta el 01/12/2026 00:00 (exclusivo)

#### Escenario: Rango personalizado
- DADO que elijo del 01/09/2026 al 30/09/2026
- CUANDO confirmo el rango
- ENTONCES el período es `[01/09/2026 00:00, 01/10/2026 00:00)`

#### Escenario: Rango inválido
- DADO que la fecha final es anterior a la inicial
- CUANDO intento confirmar
- ENTONCES el sistema no aplica el rango y muestra un mensaje de validación

#### REQ-102: Definiciones de métricas

Las métricas DEBEN calcularse con estas definiciones, sin interpretaciones alternativas:

| Métrica | Definición |
|---------|------------|
| Paciente activo al cierre | Mascota con `fechaAlta < fin` y (`fechaBaja == null` o `fechaBaja >= fin`) |
| Paciente nuevo | Mascota con `inicio <= fechaAlta < fin`, sin importar su estado actual |
| Consulta contabilizada | Consulta con `activa == true` y `inicio <= fechaConsulta < fin` |
| Vacuna aplicada | Consulta contabilizada con `tipoEvento == vacunacion` |
| Turno contabilizado | Turno con `inicio <= fechaHoraInicio < fin` |
| Turno atendido / cancelado / ausente | Turno contabilizado cuyo `estado` coincide |

Los turnos se asignan al período por `fechaHoraInicio`, nunca por intersección de franja. Un turno que comienza antes del `inicio` NO DEBE contarse aunque se solape con el período.

#### Escenario: Turno que empieza antes del período
- DADO un turno de 23:30 a 00:30 y un período que empieza a las 00:00
- CUANDO calculo las métricas del período
- ENTONCES ese turno no se cuenta

#### Escenario: Consulta en el borde superior
- DADO una consulta con `fechaConsulta` exactamente igual a `fin`
- CUANDO calculo las métricas
- ENTONCES esa consulta no se cuenta

#### REQ-103: KPIs del período

El dashboard DEBE mostrar, para el período elegido, los siguientes KPIs con su valor numérico y una etiqueta legible:

- Pacientes activos al cierre del período.
- Pacientes nuevos.
- Consultas realizadas.
- Turnos atendidos.
- Turnos cancelados.
- Turnos ausentes.
- Vacunas aplicadas.

Cada KPI DEBE mostrarse con valor `0` cuando no haya registros, sin errores ni valores vacíos.

#### Escenario: KPIs con datos
- DADO un período con 5 consultas, 2 vacunas, 3 turnos atendidos y 1 cancelado
- CUANDO abro el dashboard
- ENTONCES veo esos valores en sus tarjetas de KPI

#### Escenario: KPIs en cero
- DADO un período sin registros
- CUANDO abro el dashboard
- ENTONCES todos los KPIs de actividad muestran `0`

#### REQ-104: Gráfico de evolución mensual de consultas

El sistema DEBE mostrar un gráfico de evolución con un punto por mes calendario comprendido en el período. Cada punto DEBE representar la cantidad de consultas contabilizadas en ese mes. Los meses sin consultas DEBEN aparecer con valor `0` para conservar la continuidad temporal.

#### Escenario: Serie mensual completa
- DADO un período de 3 meses con consultas solo en el mes del medio
- CUANDO se renderiza el gráfico
- ENTONCES veo 3 puntos: `0`, `N`, `0`

#### Escenario: Un solo mes
- DADO el período "Mes actual"
- CUANDO se renderiza el gráfico
- ENTONCES veo un único punto correspondiente al mes actual

#### REQ-105: Gráfico de turnos por estado

El sistema DEBE mostrar la distribución de turnos contabilizados por estado (`pendiente`, `confirmado`, `cancelado`, `atendido`, `ausente`). Los estados sin turnos DEBEN mostrarse con `0` en la leyenda y no DEBEN generar porciones negativas ni errores.

#### Escenario: Distribución por estado
- DADO 4 turnos: 2 atendidos, 1 cancelado y 1 ausente
- CUANDO se renderiza el gráfico
- ENTONCES atendido=`2`, cancelado=`1`, ausente=`1`, pendiente=`0`, confirmado=`0`

#### Escenario: Sin turnos
- DADO un período sin turnos
- CUANDO se renderiza el gráfico
- ENTONCES veo el estado vacío del gráfico, sin excepción

#### REQ-106: Gráfico de pacientes nuevos por mes

El sistema DEBE mostrar un gráfico de barras con un punto por mes calendario del período que represente la cantidad de pacientes nuevos (según REQ-102). Los meses sin altas DEBEN aparecer con valor `0`.

#### Escenario: Altas en dos meses
- DADO 3 mascotas nuevas: 2 en octubre y 1 en noviembre, con período de 2 meses
- CUANDO se renderiza el gráfico
- ENTONCES octubre=`2` y noviembre=`1`

#### REQ-107: Gráfico de consultas por tipo de evento

El sistema DEBE mostrar la distribución de consultas contabilizadas por `tipoEvento`: `consultaGeneral`, `vacunacion`, `cirugia` y `desparasitacion`. Los tipos sin consultas DEBEN mostrarse con `0`.

#### Escenario: Tipos de evento
- DADO 6 consultas: 3 generales, 2 vacunaciones y 1 cirugía
- CUANDO se renderiza el gráfico
- ENTONCES consulta general=`3`, vacunación=`2`, cirugía=`1`, desparasitación=`0`

#### REQ-108: Estados de carga, vacío y error

El dashboard DEBE mostrar un indicador de carga mientras calcula, un estado vacío cuando no haya actividad en el período y un estado de error con acción "Reintentar" si falla la lectura de datos. El estado vacío DEBE indicar que no hay actividad y NUNCA DEBE tratarse como error. El selector de período DEBE permanecer usable en los estados de vacío y error.

#### Escenario: Período sin actividad
- DADO un período sin consultas, turnos, altas ni vacunas
- CUANDO se carga el dashboard
- ENTONCES veo "No hay actividad en el período seleccionado" y puedo cambiar el período

#### Escenario: Error de lectura
- DADO un fallo al obtener datos
- CUANDO se carga el dashboard
- ENTONCES veo un mensaje de error y el botón "Reintentar"
- Y al tocarlo se reintenta el cálculo

#### REQ-109: Solo lectura y recálculo

El dashboard NO DEBE crear, modificar ni eliminar datos. Al volver a `/reportes` DEBE recalcularse con los datos vigentes. La acción de refresco manual DEBE volver a leer las fuentes y reflejar altas, bajas, consultas y turnos registrados después de la última carga.

#### Escenario: Refresco manual
- DADO el dashboard abierto
- CUANDO registro una consulta en otra pantalla y vuelvo a `/reportes`
- ENTONCES el KPI de consultas y el gráfico mensual reflejan la nueva consulta

#### Escenario: Sin efectos secundarios
- DADO cualquier período consultado
- CUANDO se renderiza el dashboard
- ENTONCES ninguna caja Hive ni entidad existente se modifica

## MODIFIED Requirements

### Capacidad: roles-permisos

#### REQ-091 (modificado): Matriz de permisos por rol

Se agrega el permiso `reportesVer`. El resto de la matriz definida en `usuarios-roles-v1` permanece sin cambios.

| Módulo | Permiso | Administrador | Veterinario | Recepcionista |
|--------|---------|:-------------:|:-----------:|:-------------:|
| Reportes | `reportesVer` | Sí | Sí | No |

Reglas derivadas:
- El Administrador DEBE ver Reportes (gestiona el negocio y ya accede a todos los módulos).
- El Veterinario DEBE ver Reportes porque ya accede a historia clínica y a la operación clínica; los reportes no exponen datos que no pueda ver en detalle.
- El Recepcionista NO DEBE ver Reportes: no tiene `historiaClinicaVer` y los reportes agregan información clínica que excede su alcance.
- Un rol desconocido persistido (tratado como `recepcionista`) NO DEBE obtener `reportesVer`.

#### Escenario: Matriz actualizada
- DADO cada rol del catálogo
- CUANDO se evalúa `puede(rol, reportesVer)`
- ENTONCES Administrador=`true`, Veterinario=`true`, Recepcionista=`false`

#### REQ-092 (modificado): Navegación filtrada por rol

La barra de navegación DEBE mostrar el destino "Reportes" solo si el rol tiene `reportesVer`. El orden de destinos queda: Mascotas, Clientes, Agenda, Recordatorios, Reportes y, solo Administrador, Usuarios.

#### Escenario: Navegación del Veterinario
- DADO una sesión de Veterinario
- CUANDO se renderiza la navegación
- ENTONCES aparece "Reportes" y no aparece "Usuarios"

#### Escenario: Navegación del Recepcionista
- DADO una sesión de Recepcionista
- CUANDO se renderiza la navegación
- ENTONCES no aparece "Reportes"

#### REQ-093 (modificado): Aplicación en rutas

Se agrega la ruta `/reportes` al mapa de permisos por ruta. La verificación DEBE ocurrir antes de construir la página, igual que el resto de las rutas.

| Ruta | Permiso |
|------|---------|
| `/reportes` | `reportesVer` |

#### Escenario: Deep link permitido
- DADO una sesión de Administrador o Veterinario
- CUANDO abro `/reportes`
- ENTONCES se abre el dashboard

#### Escenario: Deep link denegado
- DADO una sesión de Recepcionista
- CUANDO abro `/reportes`
- ENTONCES veo `/sin-permisos`

## REMOVED Requirements

Ninguno.

## Fuera de Alcance

- Ingresos, facturación o métricas monetarias: no existe precio/importe en `Turno` ni en `Consulta`.
- Exportación PDF/Excel y envío programado de reportes.
- Comparativas por veterinario, por especie o por cliente.
- Métricas de recordatorios.
- Reportes configurables por el usuario o guardado de períodos favoritos.
- Persistencia de métricas precalculadas: el cálculo es en memoria sobre datos vigentes.
- Historial exacto de reactivaciones de mascotas: "paciente activo al cierre" usa `fechaBaja` y no reconstruye períodos previos a una reactivación.

## Matriz de Trazabilidad (Proposal → Spec)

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
| Fuera de alcance (ingresos, exportación) | Sección Fuera de Alcance |
