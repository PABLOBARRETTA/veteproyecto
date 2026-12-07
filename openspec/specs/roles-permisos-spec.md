# Especificación: Roles y Permisos v1

**Proyecto**: veteproyecto
**Change**: usuarios-roles-v1 (base) + dashboard-reportes-v1 (delta modificado)
**Fecha**: 2026-11-15 (base) · 2026-11-16 (delta)
**Artifact Store**: OpenSpec (hybrid)
**Basado en**: `02-specs.md` (delta base) + `01-proposal.md` + delta `roles-permisos` de `dashboard-reportes-v1`
**Archivado**: 2026-11-17

---

## 1. Resumen Ejecutivo

Fuente de verdad de los tres roles fijos y de la matriz de permisos que gobierna navegación, rutas y acciones visibles. `MatrizPermisos` en el dominio es la ÚNICA fuente de verdad; el Administrador deriva sus permisos de `Permiso.values`.

**Deltas fusionados**:

| Origen | Aporte |
|---|---|
| `usuarios-roles-v1` | Capacidad NUEVA: REQ-090..REQ-095, catálogo de roles, matriz base de 27 permisos, nav y mapa de rutas |
| `dashboard-reportes-v1` | REQ-091/092/093 MODIFICADOS: permiso `reportesVer` (catálogo 28), destino "Reportes" y ruta `/reportes` |

El detalle completo de escenarios Given-When-Then se conserva en `openspec/archive/usuarios-roles-v1/02-specs.md` y en la sección MODIFIED de `openspec/archive/dashboard-reportes-v1/02-specs.md`.

**Decisiones oficiales cerradas**:

1. Roles exactos: `administrador`, `veterinario`, `recepcionista`. Sin roles personalizados en v1.
2. Un rol desconocido persistido se interpreta como `recepcionista` (mínimo privilegio) y NO obtiene `reportesVer`.
3. La matriz se evalúa antes de construir la página; una acción denegada que se dispare igualmente muestra "No tiene permisos para esta operación" sin mutar datos.
4. La sesión refleja el rol vigente: un cambio de rol re-evalúa nav y rutas; la baja del usuario cierra la sesión.

---

## 2. Alcance

### In Scope

- Catálogo fijo de roles y matriz de 28 permisos por rol.
- Navegación filtrada: Mascotas, Clientes, Agenda, Recordatorios, Reportes (con `reportesVer`) y Usuarios (solo Administrador).
- Mapa de ruta → permiso, con patrones más específicos primero.
- Ocultamiento/deshabilitación de acciones sin permiso y defensa adicional en el disparo de acciones.
- Revalidación de la sesión ante cambios de rol o baja del usuario logueado.

### Out of Scope

- Permisos por usuario individual, jerarquías de roles ni delegación.
- Edición de la matriz desde la UI.
- Enforcement en los casos de uso existentes (v1 no tiene backend ni contexto de sesión allí).

---

## 3. Matriz de Permisos (REQ-091)

| Módulo | Permiso | Administrador | Veterinario | Recepcionista |
|--------|---------|:-------------:|:-----------:|:-------------:|
| Clientes | `clientes.ver` | Sí | Sí | Sí |
| Clientes | `clientes.crear` | Sí | Sí | Sí |
| Clientes | `clientes.editar` | Sí | Sí | Sí |
| Clientes | `clientes.darDeBaja` | Sí | No | No |
| Mascotas | `mascotas.ver` | Sí | Sí | Sí |
| Mascotas | `mascotas.crear` | Sí | Sí | Sí |
| Mascotas | `mascotas.editar` | Sí | Sí | No |
| Mascotas | `mascotas.darDeBaja` | Sí | Sí | No |
| Mascotas | `mascotas.reactivar` | Sí | Sí | No |
| Historia clínica | `historiaClinica.ver` | Sí | Sí | No |
| Historia clínica | `historiaClinica.crear` | Sí | Sí | No |
| Historia clínica | `historiaClinica.editar` | Sí | Sí | No |
| Historia clínica | `historiaClinica.exportar` | Sí | Sí | No |
| Turnos | `turnos.ver` | Sí | Sí | Sí |
| Turnos | `turnos.crear` | Sí | Sí | Sí |
| Turnos | `turnos.reprogramar` | Sí | Sí | Sí |
| Turnos | `turnos.cancelar` | Sí | Sí | Sí |
| Turnos | `turnos.cambiarEstado` | Sí | Sí | Sí |
| Turnos | `turnos.gestionarListaEspera` | Sí | Sí | Sí |
| Recordatorios | `recordatorios.ver` | Sí | Sí | Sí |
| Recordatorios | `recordatorios.enviar` | Sí | Sí | Sí |
| Recordatorios | `recordatorios.configurar` | Sí | No | No |
| Reportes | `reportesVer` | Sí | Sí | No |
| Usuarios | `usuarios.ver` | Sí | No | No |
| Usuarios | `usuarios.crear` | Sí | No | No |
| Usuarios | `usuarios.editar` | Sí | No | No |
| Usuarios | `usuarios.resetPassword` | Sí | No | No |
| Usuarios | `usuarios.darDeBaja` | Sí | No | No |

Reglas derivadas:

- El Administrador DEBE tener todos los permisos del catálogo (`Permiso.values`).
- El Veterinario DEBE tener todo el bloque clínico y operativo, más Reportes; NO DEBE gestionar usuarios ni configurar recordatorios.
- El Recepcionista DEBE operar agenda, clientes, alta de mascotas y recordatorios; NO DEBE editar/bajar mascotas, acceder a historia clínica, ver Reportes ni gestionar usuarios.
- Un rol desconocido persistido (tratado como `recepcionista`) NO DEBE obtener `reportesVer`.

---

## 4. Requisitos

### REQ-090: Catálogo fijo de roles

El sistema DEBE soportar exactamente `administrador`, `veterinario` y `recepcionista`. NO DEBE permitir roles personalizados en v1. Un rol desconocido persistido DEBE tratarse como el de menor privilegio (`recepcionista`).

### REQ-091: Matriz de permisos por rol

La tabla de la sección 3 DEBE ser la única fuente de verdad. "Sí" habilita la acción; "No" la deniega en navegación, rutas y UI. `puede(rol, permiso)` DEBE coincidir exactamente con la tabla para los tres roles.

### REQ-092: Navegación filtrada por rol

La barra de navegación DEBE mostrar solo destinos cuyo permiso `ver` esté habilitado. Orden vigente: Mascotas, Clientes, Agenda, Recordatorios, Reportes (solo con `reportesVer`) y Usuarios (solo Administrador). El Recepcionista NO DEBE ver "Usuarios" ni "Reportes".

### REQ-093: Aplicación en rutas

Cada ruta DEBE declarar el permiso que exige, además del permiso `ver` del módulo. La verificación DEBE ocurrir antes de construir la página.

| Ruta | Permiso |
|------|---------|
| `/mascotas`, `/mascotas/:id` | `mascotas.ver` |
| `/mascotas/nueva` | `mascotas.crear` |
| `/mascotas/:id/editar` | `mascotas.editar` |
| `/propietarios`, `/propietarios/:id` | `clientes.ver` |
| `/propietarios/nuevo` | `clientes.crear` |
| `/propietarios/:id/editar` | `clientes.editar` |
| `/agenda`, `/agenda/:id` | `turnos.ver` |
| `/recordatorios` | `recordatorios.ver` |
| `/recordatorios/configuracion` | `recordatorios.configurar` |
| `/consultas/nueva` | `historiaClinica.crear` |
| `/reportes` | `reportesVer` |
| `/usuarios` | `usuarios.ver` |
| `/usuarios/nuevo` | `usuarios.crear` |
| `/usuarios/:id/editar` | `usuarios.editar` |
| `/sin-permisos` | sesión activa |

### REQ-094: Acción denegada y acciones ocultas

La UI DEBE ocultar o deshabilitar acciones sin permiso. Si una acción denegada se dispara igualmente, DEBE mostrar "No tiene permisos para esta operación" sin mutar datos. Aplica a menú de mascota (Editar/Dar de baja/Reactivar), tabs clínicas, baja de propietario y configuración de recordatorios.

### REQ-095: Cambios de rol durante la sesión

La sesión DEBE reflejar el rol vigente del usuario autenticado. Si un Administrador modifica el rol del usuario logueado, la navegación y las rutas DEBEN re-evaluarse. Si el usuario es dado de baja, la sesión DEBE cerrarse.

Mecanismo vigente: `SesionNotifier.revalidarSesion()` re-lee el usuario persistido y se invoca en `AppLifecycleState.resumed`, además de refrescar el router vía `GoRouterRefreshStream`. Este hook es aditivo: no figuraba en `03-design.md` del change base y se documenta aquí al archivar.

---

## 5. Matriz de Trazabilidad

| Origen | Requisito |
|---|---|
| Roles fijos y rol corrupto | REQ-090 |
| Matriz de permisos (27 base + `reportesVer`) | REQ-091 |
| Navegación filtrada (base + "Reportes") | REQ-092 |
| Rutas (base + `/reportes`) | REQ-093 |
| Acciones ocultas y denegadas | REQ-094 |
| Revalidación de rol en sesión | REQ-095 |

---

## 6. Estado de Verificación y Deuda Heredada

Verificación final del 2026-11-17 (`06-verify-report.md`): **PASS**, 0 CRITICAL, 0 WARNING.

- `flutter test`: 1023/1023 verdes; 30/30 escenarios compliant (REQ-060..REQ-095), 44/44 tareas completas.
- `matriz_permisos_test.dart > matriz exhaustiva contra REQ-091`: 28 permisos × 3 roles, incluye `reportesVer` del delta de `dashboard-reportes-v1`.
- `AppLifecycleState.resumed` es un mecanismo aditivo documentado en la sección 4 (REQ-095).
- Deuda heredada de `dashboard-reportes-v1`: 4 gaps PARTIAL de cobertura UI y 13 issues preexistentes de `flutter analyze`, todos no bloqueantes.

---

## 7. Referencias

- Delta base: `openspec/archive/usuarios-roles-v1/02-specs.md`
- Delta modificado (Reportes): `openspec/archive/dashboard-reportes-v1/02-specs.md`
- Diseño base: `openspec/archive/usuarios-roles-v1/03-design.md`
- Verificación base: `openspec/archive/usuarios-roles-v1/06-verify-report.md`
- Cierre base: `openspec/archive/usuarios-roles-v1/07-archive-report.md`
- Especificación de Reportes: `openspec/specs/dashboard-reportes-spec.md`
