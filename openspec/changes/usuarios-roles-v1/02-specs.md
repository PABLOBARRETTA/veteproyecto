# Especificación Delta: Usuarios y Roles v1

**Fecha**: 2026-11-15
**Proyecto**: veteproyecto
**Change**: usuarios-roles-v1
**Basado en**: `01-proposal.md`
**Tipo**: Capacidades nuevas (`autenticacion-usuarios`, `gestion-usuarios`, `roles-permisos`)
**Capacidades**: `autenticacion-usuarios` (nueva), `gestion-usuarios` (nueva), `roles-permisos` (nueva)

## Propósito

Definir autenticación local, gestión de usuarios y una matriz explícita de permisos por rol que gobierne navegación, rutas y acciones visibles. Describe QUÉ debe cumplir el sistema; el CÓMO queda para `03-design.md`.

## ADDED Requirements

### Capacidad: autenticacion-usuarios

#### REQ-060: Inicio de sesión

El sistema DEBE autenticar con email y contraseña. Con credenciales válidas DEBE iniciar sesión y redirigir al inicio permitido por el rol. Las contraseñas NUNCA DEBEN compararse en texto plano.

#### Escenario: Credenciales válidas
- DADO un usuario activo con email y contraseña correctos
- CUANDO presiono "Ingresar"
- ENTONCES se abre la sesión y navego a `/mascotas`

#### Escenario: Contraseña incorrecta
- DADO un email existente y contraseña incorrecta
- CUANDO presiono "Ingresar"
- ENTONCES veo "Credenciales inválidas" y no se abre sesión

#### Escenario: Usuario inactivo
- DADO un usuario con `activo=false` y contraseña correcta
- CUANDO presiono "Ingresar"
- ENTONCES veo "Usuario inactivo. Contactá al administrador" y no se abre sesión

#### REQ-061: Almacenamiento seguro de contraseñas

El sistema DEBE persistir solo `salt` aleatorio y hash derivado con iteraciones. NUNCA DEBE guardar, mostrar ni registrar la contraseña en claro.

#### Escenario: Alta de usuario
- DADO un alta con contraseña "Secreta123"
- CUANDO se persiste el usuario
- ENTONCES la caja contiene `salt` y `passwordHash`, y ningún campo con "Secreta123"

#### REQ-062: Sesión en memoria y cierre de sesión

La sesión DEBE vivir en memoria y perderse al cerrar la app. "Cerrar sesión" DEBE limpiarla y redirigir a `/login`.

#### Escenario: Logout
- DADO una sesión activa
- CUANDO toco "Cerrar sesión"
- ENTONCES vuelvo a `/login` y ninguna ruta privada queda accesible

#### Escenario: Reinicio de la app
- DADO un usuario logueado
- CUANDO se reinicia la aplicación
- ENTONCES debo autenticarme otra vez

#### REQ-063: Bootstrap del primer administrador

Con cero usuarios, el sistema DEBE redirigir a `/bootstrap` y permitir crear el primer Administrador. Con al menos un usuario, `/bootstrap` NO DEBE crear cuentas y debe redirigir a `/login`. No DEBEN existir credenciales hardcodeadas.

#### Escenario: Primer arranque
- DADO una base sin usuarios
- CUANDO abro la app
- ENTONCES veo el formulario de bootstrap y creo el Administrador inicial

#### Escenario: Bootstrap ya reclamado
- DADO una base con un usuario
- CUANDO navego a `/bootstrap`
- ENTONCES soy redirigido a `/login`

#### REQ-064: Protección de rutas

Sin sesión, toda ruta privada DEBE redirigir a `/login`. Con sesión, `/login` y `/bootstrap` DEBEN redirigir al inicio del rol. Si el rol no tiene el permiso de la ruta, DEBE mostrarse `/sin-permisos` sin ejecutar la acción.

#### Escenario: Deep link sin sesión
- DADO que no inicié sesión
- CUANDO abro `/usuarios`
- ENTONCES termino en `/login`

#### Escenario: Ruta prohibida para el rol
- DADO una sesión de Recepcionista
- CUANDO abro `/mascotas/abc/editar`
- ENTONCES veo `/sin-permisos` y no se abre el formulario

### Capacidad: gestion-usuarios

#### REQ-080: Gestión exclusiva del Administrador

Solo el rol Administrador DEBE listar, crear, editar, resetear contraseña y dar de baja usuarios. Veterinario y Recepcionista NO DEBEN ver la sección ni ejecutar estas operaciones.

#### Escenario: Administrador gestiona
- DADO una sesión de Administrador
- CUANDO abro `/usuarios`
- ENTONCES veo el listado y las acciones de alta, edición, reset y baja

#### Escenario: No administrador
- DADO una sesión de Veterinario o Recepcionista
- CUANDO intento abrir `/usuarios`
- ENTONCES soy redirigido a `/sin-permisos`

#### REQ-081: Identidad y unicidad

El email DEBE ser obligatorio, válido, normalizado a minúsculas y sin espacios, y ÚNICO entre usuarios. El nombre DEBE ser obligatorio. El rol DEBE ser uno de los tres roles válidos.

#### Escenario: Email duplicado
- DADO un usuario con `ana@vet.com`
- CUANDO creo otro con `ANA@vet.com`
- ENTONCES veo "El email ya está registrado" y no se guarda

#### REQ-082: Contraseña y reset

Toda alta DEBE exigir contraseña de al menos 8 caracteres. El Administrador DEBE poder resetear la contraseña de otro usuario sin conocer la anterior. La contraseña NUNCA DEBE mostrarse luego de guardada.

#### Escenario: Contraseña corta
- DADO un alta con contraseña de 5 caracteres
- CUANDO guardo
- ENTONCES veo "La contraseña debe tener al menos 8 caracteres"

#### Escenario: Reset por Administrador
- DADO un usuario existente
- CUANDO el Administrador define una nueva contraseña
- ENTONCES el usuario puede ingresar solo con la nueva

#### REQ-083: Reglas de integridad

El sistema NO DEBE permitir que un Administrador se dé de baja a sí mismo, se quite su propio rol ni deje la base sin al menos un Administrador activo.

#### Escenario: Último administrador
- DADO un único Administrador activo
- CUANDO intento desactivarlo o cambiarle el rol
- ENTONCES veo "Debe existir al menos un administrador activo" y no se aplica el cambio

#### Escenario: Autobaja
- DADO una sesión de Administrador
- CUANDO intento darme de baja
- ENTONCES la acción se rechaza

#### REQ-084: Baja lógica y listado

La baja DEBE ser lógica (`activo=false` + `fechaBaja`) y el usuario dado de baja NUNCA DEBE poder iniciar sesión. El listado DEBE mostrar nombre, email, rol y estado, y permitir buscar por nombre o email. NUNCA DEBE exponer hashes.

#### Escenario: Usuario dado de baja
- DADO un usuario con `activo=false`
- CUANDO intenta ingresar
- ENTONCES recibe "Usuario inactivo" y no accede

#### Escenario: Búsqueda
- DADO varios usuarios
- CUANDO escribo parte de un nombre o email
- ENTONCES la lista se filtra sin mostrar datos sensibles

### Capacidad: roles-permisos

#### REQ-090: Catálogo fijo de roles

El sistema DEBE soportar exactamente `administrador`, `veterinario` y `recepcionista`. NO DEBE permitir roles personalizados en v1. Un rol desconocido persistido DEBE tratarse como el de menor privilegio (`recepcionista`).

#### Escenario: Rol inválido persistido
- DADO un registro con rol corrupto
- CUANDO se carga
- ENTONCES se interpreta como Recepcionista y no obtiene permisos de Administrador

#### REQ-091: Matriz de permisos por rol

La siguiente matriz DEBE ser la única fuente de verdad. "Sí" habilita la acción; "No" la deniega en navegación, rutas y UI.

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
| Usuarios | `usuarios.ver` | Sí | No | No |
| Usuarios | `usuarios.crear` | Sí | No | No |
| Usuarios | `usuarios.editar` | Sí | No | No |
| Usuarios | `usuarios.resetPassword` | Sí | No | No |
| Usuarios | `usuarios.darDeBaja` | Sí | No | No |

Reglas derivadas:
- El Administrador DEBE tener todos los permisos del catálogo.
- El Veterinario DEBE tener todo el bloque clínico y operativo, y NO DEBE gestionar usuarios ni configurar recordatorios.
- El Recepcionista DEBE operar agenda, clientes, alta de mascotas y recordatorios, y NO DEBE editar/bajar mascotas, acceder a historia clínica ni gestionar usuarios.

#### Escenario: Recorrido por módulo
- DADO cada rol y cada permiso de la matriz
- CUANDO se evalúa `puede(rol, permiso)`
- ENTONCES el resultado coincide exactamente con la tabla de REQ-091

#### REQ-092: Navegación filtrada por rol

La barra de navegación DEBE mostrar solo destinos cuyo permiso `ver` esté habilitado: Mascotas, Clientes, Agenda, Recordatorios y, solo para Administrador, Usuarios.

#### Escenario: Navegación del Recepcionista
- DADO una sesión de Recepcionista
- CUANDO se renderiza la navegación
- ENTONCES no aparece el destino "Usuarios"

#### Escenario: Navegación del Administrador
- DADO una sesión de Administrador
- CUANDO se renderiza la navegación
- ENTONCES aparece el destino "Usuarios" junto al resto

#### REQ-093: Aplicación en rutas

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
| `/usuarios` | `usuarios.ver` |
| `/usuarios/nuevo` | `usuarios.crear` |
| `/usuarios/:id/editar` | `usuarios.editar` |
| `/sin-permisos` | sesión activa |

#### Escenario: Deep link permitido
- DADO una sesión de Veterinario
- CUANDO abro `/propietarios/abc/editar`
- ENTONCES se abre el formulario de cliente

#### Escenario: Deep link denegado
- DADO una sesión de Recepcionista
- CUANDO abro `/recordatorios/configuracion`
- ENTONCES veo `/sin-permisos`

#### REQ-094: Acción denegada y acciones ocultas

La UI DEBE ocultar o deshabilitar acciones sin permiso. Si una acción denegada se dispara igualmente, DEBE mostrar "No tiene permisos para esta operación" sin mutar datos.

#### Escenario: Menú de mascota del Recepcionista
- DADO el detalle de una mascota con sesión de Recepcionista
- CUANDO abro el menú de acciones
- ENTONCES no aparecen "Editar", "Dar de baja" ni "Reactivar"

#### Escenario: Tabs clínicas ocultas
- DADO el detalle de una mascota con sesión de Recepcionista
- CUANDO se renderiza la página
- ENTONCES solo veo la pestaña "Información", sin "Historia Clínica" ni "Vacunación"

#### REQ-095: Cambios de rol durante la sesión

La sesión DEBE reflejar el rol vigente del usuario autenticado. Si un Administrador modifica el rol del usuario logueado, la navegación y las rutas DEBEN re-evaluarse. Si el usuario es dado de baja, la sesión DEBE cerrarse.

#### Escenario: Cambio de rol propio
- DADO un Administrador logueado
- CUANDO otro Administrador lo cambia a Veterinario
- ENTONCES al refrescar deja de ver "Usuarios"

#### Escenario: Baja del usuario logueado
- DADO un usuario logueado
- CUANDO su cuenta se desactiva
- ENTONCES la próxima verificación lo envía a `/login`

## MODIFIED Requirements

Ninguno. La matriz restringe módulos existentes sin cambiar sus requisitos funcionales.

## REMOVED Requirements

Ninguno.

## Fuera de Alcance

- Recuperación de contraseña por email, 2FA, auditoría y registro de actividad.
- Roles personalizados o permisos por usuario individual.
- Persistencia de sesión ("recordarme") y expiración por token.
- Endurecimiento anti-manipulación de la base local (Hive no cifrado).
- Módulo de Reportes/Estadísticas: no implementado en v1; no se agrega a la matriz.
