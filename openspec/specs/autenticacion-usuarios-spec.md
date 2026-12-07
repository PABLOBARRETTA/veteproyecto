# Especificación: Autenticación de Usuarios v1

**Proyecto**: veteproyecto
**Change**: usuarios-roles-v1
**Fecha**: 2026-11-15
**Artifact Store**: OpenSpec (hybrid)
**Basado en**: `02-specs.md` (delta) + `01-proposal.md`
**Archivado**: 2026-11-17

---

## 1. Resumen Ejecutivo

Fuente de verdad de la autenticación local: login con email y contraseña hasheada, sesión en memoria, logout, bootstrap del primer Administrador y protección de rutas. El detalle completo de escenarios Given-When-Then se conserva en `openspec/archive/usuarios-roles-v1/02-specs.md`.

**Delta Scope**: capacidad NUEVA `autenticacion-usuarios`. Sin requisitos modificados ni removidos.

**Decisiones oficiales cerradas**:

1. La contraseña NUNCA se guarda, muestra ni compara en texto plano: `salt` aleatorio de 16 bytes + SHA-256 iterado 20.000 veces.
2. La sesión vive en memoria: se pierde al cerrar la app y al hacer logout; no existe "recordarme" en v1.
3. Con cero usuarios la app obliga a `/bootstrap`; con al menos uno, `/bootstrap` redirige a `/login`. No hay credenciales hardcodeadas.
4. Sin sesión, toda ruta privada redirige a `/login`; con sesión, `/login` y `/bootstrap` redirigen al inicio del rol.

---

## 2. Alcance

### In Scope

- Login/logout y sesión en memoria con `hayUsuarios` leído sincrónicamente al construir el notifier.
- Bootstrap del primer Administrador (fuerza rol `administrador`, exige contraseña ≥ 8).
- Redirección global según sesión + rol y denegación de rutas sin el permiso correspondiente (`/sin-permisos`).
- Almacenamiento seguro: solo `salt` y `passwordHash` en la caja Hive `usuarios`.

### Out of Scope

- Recuperación de contraseña por email, 2FA, auditoría y registro de actividad.
- Persistencia de sesión, expiración por token y multiusuario concurrente.
- Backend/nube y endurecimiento anti-manipulación de la base local (Hive no cifrado).
- Vincular `Usuario` con la entidad existente `Veterinario`.

---

## 3. Requisitos

### REQ-060: Inicio de sesión

El sistema DEBE autenticar con email y contraseña. Con credenciales válidas DEBE iniciar sesión y redirigir al inicio permitido por el rol. Las contraseñas NUNCA DEBEN compararse en texto plano.

Escenarios: credenciales válidas → sesión abierta y navegación a `/mascotas`; contraseña incorrecta → "Credenciales inválidas" sin sesión; usuario inactivo → "Usuario inactivo. Contactá al administrador" sin sesión.

### REQ-061: Almacenamiento seguro de contraseñas

El sistema DEBE persistir solo `salt` aleatorio y hash derivado con iteraciones. NUNCA DEBE guardar, mostrar ni registrar la contraseña en claro. El alta "Secreta123" DEBE persistir `salt` y `passwordHash`, y ningún campo con el texto plano.

### REQ-062: Sesión en memoria y cierre de sesión

La sesión DEBE vivir en memoria y perderse al cerrar la app. "Cerrar sesión" DEBE limpiarla y redirigir a `/login`, sin dejar accesible ninguna ruta privada. El control de logout DEBE estar disponible en `HomeShell` y delegar en `SesionNotifier.logout()`.

### REQ-063: Bootstrap del primer administrador

Con cero usuarios, el sistema DEBE redirigir a `/bootstrap` y permitir crear el primer Administrador. Con al menos un usuario, `/bootstrap` NO DEBE crear cuentas y debe redirigir a `/login`. No DEBEN existir credenciales hardcodeadas.

### REQ-064: Protección de rutas

Sin sesión, toda ruta privada DEBE redirigir a `/login`. Con sesión, `/login` y `/bootstrap` DEBEN redirigir al inicio del rol. Si el rol no tiene el permiso de la ruta, DEBE mostrarse `/sin-permisos` sin ejecutar la acción. La verificación ocurre antes de construir la página.

---

## 4. Matriz de Trazabilidad

| Propuesta / Spec | Requisito |
|---|---|
| Login/logout con contraseña hasheada | REQ-060, REQ-061, REQ-062 |
| Bootstrap del primer administrador | REQ-063 |
| Guardas de ruta en go_router | REQ-064 |
| Sesión en memoria | REQ-062 |

---

## 5. Estado de Verificación y Deuda Heredada

Verificación final del 2026-11-17 (`06-verify-report.md`): **PASS**, 0 CRITICAL, 0 WARNING.

- `flutter analyze`: 0 warnings y 0 errores en el alcance del change (5 lints `info` `use_super_parameters` preexistentes en `usuario_exceptions.dart`).
- `flutter test`: 1023/1023 verdes; subconjunto enfocado 175/175.
- 30/30 escenarios compliant de `usuarios-roles-v1` (REQ-060..REQ-095), 44/44 tareas completas.
- Sugerencia heredada: revalidación de sesión en `AppLifecycleState.resumed` agregada durante el apply; no figuraba en `03-design.md` y quedó registrada en `roles-permisos-spec.md` (REQ-095).

---

## 6. Referencias

- Detalle completo de escenarios: `openspec/archive/usuarios-roles-v1/02-specs.md`
- Diseño técnico y decisiones: `openspec/archive/usuarios-roles-v1/03-design.md`
- Verificación: `openspec/archive/usuarios-roles-v1/06-verify-report.md`
- Cierre: `openspec/archive/usuarios-roles-v1/07-archive-report.md`
- Propuesta: `openspec/archive/usuarios-roles-v1/01-proposal.md`
