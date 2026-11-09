# Especificación: Gestión de Propietarios

**Fecha**: 2026-11-09
**Proyecto**: veteproyecto
**Change**: gestion-propietarios
**Basado en**: `02-proposal.md`
**Tipo**: Capacidad nueva (spec completa)

## Propósito

Cerrar la paridad funcional de propietarios con mascotas: navegación al detalle, edición, baja/reactivación y listado con búsqueda, filtro de inactivos y paginación. Los requisitos describen QUÉ debe hacer el sistema; el diseño técnico queda para `sdd-design`.

## Requisitos

### REQ-001: Navegación lista → detalle

El sistema DEBE permitir abrir el detalle de un propietario desde el listado.

#### Escenario: Abrir detalle desde la lista

- DADO que estoy en `/propietarios` con propietarios visibles
- CUANDO toco una fila de propietario
- ENTONCES navego a `/propietarios/:id` con el propietario seleccionado

#### Escenario: Detalle inexistente

- DADO que navego a `/propietarios/:id` con un id sin registro
- ENTONCES veo el estado "Propietario no encontrado"
- Y puedo volver al listado

### REQ-002: Edición de propietario

El sistema DEBE permitir editar un propietario existente y persistir los cambios.

#### Escenario: Editar con datos precargados

- DADO un propietario existente y la acción "Editar"
- CUANDO abro el formulario de edición
- ENTONCES los campos se precargan con sus valores actuales
- CUANDO modifico campos válidos y guardo
- ENTONCES se actualiza el registro y veo los cambios en el detalle

#### Escenario: Validación en edición

- DADO el formulario de edición
- CUANDO envío nombre/apellido/teléfono vacíos o un DNI inválido
- ENTONCES veo el error de campo correspondiente
- Y no se persiste ningún cambio

#### Escenario: Limpiar campos opcionales

- DADO un propietario con DNI, email y dirección
- CUANDO vacío esos campos y guardo
- ENTONCES los campos opcionales quedan nulos en el registro

### REQ-003: Baja lógica

El sistema DEBE dar de baja un propietario sin borrar sus datos.

#### Escenario: Dar de baja

- DADO un propietario activo en detalle o lista
- CUANDO confirmo "Dar de baja"
- ENTONCES el registro queda `estado = false` con `fechaBaja`
- Y deja de mostrarse por defecto
- Y sus mascotas y datos históricos permanecen intactos

#### Escenario: Cancelar baja

- DADO el diálogo de confirmación de baja
- CUANDO cancelo
- ENTONCES el propietario permanece activo sin cambios

### REQ-004: Reactivación

El sistema DEBE permitir reactivar un propietario dado de baja.

#### Escenario: Reactivar

- DADO un propietario inactivo visible con el filtro de inactivos
- CUANDO ejecuto "Reactivar"
- ENTONCES el registro queda `estado = true` y `fechaBaja = null`
- Y vuelve a aparecer en el listado por defecto

### REQ-005: Búsqueda en el listado

El sistema DEBE filtrar por nombre, apellido o DNI de forma parcial, sin distinguir mayúsculas, con debounce de ~300 ms.

#### Escenario: Búsqueda por coincidencia

- DADO el listado de propietarios
- CUANDO escribo al menos 2 caracteres que coinciden con nombre, apellido o DNI
- ENTONCES el listado muestra solo las coincidencias tras el debounce

#### Escenario: Búsqueda sin resultados

- DADO el listado de propietarios
- CUANDO la búsqueda no coincide con ningún registro
- ENTONCES veo "No hay propietarios registrados"
- Y puedo limpiar la búsqueda para volver al listado completo

### REQ-006: Filtro de inactivos

El sistema DEBE ofrecer un control para incluir propietarios inactivos.

#### Escenario: Mostrar inactivos

- DADO el listado con el filtro de inactivos desactivado
- CUANDO activo "Incluir inactivos"
- ENTONCES se muestran activos e inactivos, marcando visualmente el estado

### REQ-007: Paginación

El sistema DEBE paginar el listado (tamaño por defecto 20) y exponer totales y navegación.

#### Escenario: Navegar páginas

- DADO un listado con más registros que el tamaño de página
- CUANDO avanzo o retrocedo de página
- ENTONCES veo el subconjunto correspondiente y el rango de ítems visible

#### Escenario: Página fuera de rango

- DADO una búsqueda o filtro que reduce los resultados
- CUANDO la página actual excede el total de páginas
- ENTONCES el sistema muestra una página válida dentro del rango

### REQ-008: Consistencia tras mutaciones

El sistema DEBE reflejar altas, ediciones, bajas y reactivaciones sin requerir recarga manual.

#### Escenario: Invalidación tras guardar

- DADO que creo, edito, doy de baja o reactivo un propietario
- CUANDO la operación finaliza con éxito
- ENTONCES el listado y el detalle afectados se actualizan automáticamente

## Fuera de Alcance

- Cambios de esquema o migración de datos.
- Unicidad/validación de DNI contra RENAPER.
- Roles, autenticación, export y geolocalización.
