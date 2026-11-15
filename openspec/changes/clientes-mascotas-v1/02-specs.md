# Especificación Delta: Clientes y Mascotas v1

**Fecha**: 2026-11-14
**Proyecto**: veteproyecto
**Change**: clientes-mascotas-v1
**Basado en**: `01-proposal.md`
**Tipo**: Delta sobre `openspec/specs/gestion-pacientes-mascotas-spec.md` y `openspec/specs/completar-campos-mascotas-propietarios-spec.md`
**Capacidades**: `historial-visitas-cliente` (nueva), `gestion-pacientes-mascotas` (modificada), `completar-campos-mascotas-propietarios` (modificada)

## Propósito

Cerrar la experiencia del módulo de Clientes: historial de visitas agregado por cliente, terminología visible "Cliente" y navegación cruzada Cliente↔Mascota↔Historia clínica. Describe QUÉ cambia; el CÓMO queda para `03-design.md`.

## ADDED Requirements

### Capacidad: historial-visitas-cliente

#### REQ-050: Agregación de visitas por cliente

El sistema DEBE construir el historial de un cliente combinando los turnos de todas sus mascotas (activas e inactivas) con las consultas clínicas activas, sin mezclar datos de otros clientes.

#### Escenario: Cliente con varias mascotas
- DADO un cliente con dos mascotas, una con turnos y otra con consultas
- CUANDO abro su ficha
- ENTONCES veo ambas fuentes en una única lista de visitas

#### Escenario: Mascota inactiva conserva historial
- DADO un cliente con una mascota dada de baja que tiene consultas
- CUANDO abro su ficha
- ENTONCES las visitas de esa mascota siguen apareciendo

#### Escenario: Consulta dada de baja
- DADO una consulta con `activa=false`
- CUANDO se construye el historial
- ENTONCES esa consulta no aparece

#### REQ-051: Orden cronológico y vínculo al detalle

El historial DEBE ordenarse por fecha descendente y cada visita DEBE mostrar fecha, mascota, tipo y estado. Cada visita DEBE permitir navegar a su turno/consulta de origen y a la mascota asociada.

#### Escenario: Orden descendente
- DADO visitas en fechas distintas
- CUANDO se muestran
- ENTONCES la más reciente aparece primero

#### Escenario: Navegación al origen
- DADO una visita de tipo turno o consulta
- CUANDO la toco
- ENTONCES se abre el detalle del turno o de la consulta correspondiente

#### Escenario: Navegación a la mascota
- DADO una visita asociada a una mascota
- CUANDO uso el acceso a la mascota
- ENTONCES se abre el detalle de esa mascota

#### REQ-052: Sin duplicados

El sistema DEBE deduplicar visitas por `(tipo, id)`, de modo que una misma fuente nunca aparezca dos veces.

#### Escenario: Fuente repetida
- DADO que la misma consulta se agrega dos veces al resultado
- CUANDO se construye el historial
- ENTONCES aparece una sola visita

#### REQ-053: Estados de carga, error y vacío

El historial DEBE exponer estados de carga, error con reintento y vacío sin romper el resto de la ficha.

#### Escenario: Cliente sin visitas
- DADO un cliente sin turnos ni consultas
- CUANDO abro su ficha
- ENTONCES veo "Sin visitas registradas"

#### Escenario: Error de carga
- DADO un fallo al leer turnos o consultas
- CUANDO se muestra el historial
- ENTONCES veo un mensaje de error con acción de reintento

## MODIFIED Requirements

### Capacidad: gestion-pacientes-mascotas

#### REQ-006: View Mascota Details (modificado)

La vista de detalle de mascota DEBE mostrar la sección del dueño rotulada "Cliente" y DEBE ofrecer navegación al perfil completo del cliente y a su historia clínica.

Se conservan los criterios de REQ-006 vigentes (datos completos, foto/placeholder, acciones Editar/Baja/Volver).
(Previously: la sección se rotulaba "Propietario" y no había enlace explícito al perfil del cliente.)

#### Escenario: Sección Cliente
- DADO el detalle de una mascota
- CUANDO se muestra la información del dueño
- ENTONCES el título dice "Cliente" y el botón abre el perfil del cliente

#### REQ-018: View Propietario Details from Mascota (modificado)

La sección de dueño dentro del detalle de mascota DEBE usar la etiqueta "Cliente" y DEBE conservar nombre completo, DNI, teléfono, email y el acceso "Ver perfil completo".

(Previously: etiquetas con "Propietario" y sin terminología unificada.)

#### Escenario: Perfil completo
- DADO el detalle de una mascota con cliente asociado
- CUANDO toco "Ver perfil completo"
- ENTONCES se abre `/propietarios/:id` sin cambiar la ruta existente

### Capacidad: completar-campos-mascotas-propietarios

#### REQ-006: PropietarioDetailPage (modificado)

La página de detalle del cliente DEBE titularse "Cliente", conservar datos personales y mascotas asociadas, y agregar una card "Historial de visitas" con el comportamiento de REQ-050 a REQ-053.

Se conservan los criterios AC-006.1 a AC-006.12 vigentes (loading, error, not found, datos personales, mascotas, estética Kanagawa).
(Previously: la página no incluía historial de visitas y usaba "Propietario" en títulos y mensajes.)

#### Escenario: Historial visible
- DADO un cliente con visitas
- CUANDO abro su ficha
- ENTONCES veo la card "Historial de visitas" con las visitas ordenadas

#### Escenario: Terminología unificada
- DADO navegación, listados y formularios de clientes
- CUANDO se muestran textos visibles
- ENTONCES dicen "Cliente(s)" y las rutas `/propietarios*` siguen funcionando

## REMOVED Requirements

Ninguno.

## Fuera de Alcance

- Autenticación/roles, nube, backups y reportes.
- Renombrar entidades, repositorios, tablas o rutas `propietario*`.
- Nuevos campos de cliente o mascota.
- Exportación de ficha o historial (cubierta por `historia-clinica-v2`).
