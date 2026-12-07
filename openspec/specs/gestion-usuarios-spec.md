# Especificación: Gestión de Usuarios v1

**Proyecto**: veteproyecto
**Change**: usuarios-roles-v1
**Fecha**: 2026-11-15
**Artifact Store**: OpenSpec (hybrid)
**Basado en**: `02-specs.md` (delta) + `01-proposal.md`
**Archivado**: 2026-11-17

---

## 1. Resumen Ejecutivo

Fuente de verdad de la administración de usuarios locales: alta, edición, reset de contraseña, baja lógica y búsqueda, con acceso exclusivo del Administrador. El detalle completo de escenarios Given-When-Then se conserva en `openspec/archive/usuarios-roles-v1/02-specs.md`.

**Delta Scope**: capacidad NUEVA `gestion-usuarios`. Sin requisitos modificados ni removidos.

**Decisiones oficiales cerradas**:

1. Solo el rol `administrador` accede a `/usuarios` y ejecuta estas operaciones; Veterinario y Recepcionista caen en `/sin-permisos`.
2. El email es obligatorio, válido, normalizado `trim().toLowerCase()` y único; la unicidad se valida en el caso de uso porque Hive no impone índices únicos.
3. La baja es lógica (`activo=false` + `fechaBaja`); el listado NUNCA expone `salt` ni `passwordHash`.
4. No se puede degradar o desactivar al último Administrador activo, ni darse de baja uno mismo.

---

## 2. Alcance

### In Scope

- Listado con nombre, email, rol y estado, con búsqueda por nombre o email.
- Alta y edición con selector de rol, activación y reset de contraseña por el Administrador.
- Validaciones: email duplicado, contraseña ≥ 8 caracteres, catálogo fijo de roles e integridad del último Administrador.
- Guardas de ruta `/usuarios`, `/usuarios/nuevo` y `/usuarios/:id/editar` por permisos `usuarios.*`.

### Out of Scope

- Roles personalizados o permisos por usuario individual.
- Recuperación de contraseña por email y 2FA.
- Registro de auditoría de cambios y exportación del listado.

---

## 3. Requisitos

### REQ-080: Gestión exclusiva del Administrador

Solo el rol Administrador DEBE listar, crear, editar, resetear contraseña y dar de baja usuarios. Veterinario y Recepcionista NO DEBEN ver la sección ni ejecutar estas operaciones.

Escenarios: Administrador abre `/usuarios` y ve listado y acciones; no-Admin que intenta abrir `/usuarios` es redirigido a `/sin-permisos`.

### REQ-081: Identidad y unicidad

El email DEBE ser obligatorio, válido, normalizado a minúsculas y sin espacios, y ÚNICO entre usuarios. El nombre DEBE ser obligatorio. El rol DEBE ser uno de los tres roles válidos. Crear `ANA@vet.com` con `ana@vet.com` existente DEBE mostrar "El email ya está registrado" y no guardar.

### REQ-082: Contraseña y reset

Toda alta DEBE exigir contraseña de al menos 8 caracteres; con 5 caracteres DEBE mostrarse "La contraseña debe tener al menos 8 caracteres". El Administrador DEBE poder resetear la contraseña de otro usuario sin conocer la anterior. La contraseña NUNCA DEBE mostrarse luego de guardada.

### REQ-083: Reglas de integridad

El sistema NO DEBE permitir que un Administrador se dé de baja a sí mismo, se quite su propio rol ni deje la base sin al menos un Administrador activo. El intento sobre el último Administrador DEBE mostrar "Debe existir al menos un administrador activo" y no aplicar el cambio.

### REQ-084: Baja lógica y listado

La baja DEBE ser lógica (`activo=false` + `fechaBaja`) y el usuario dado de baja NUNCA DEBE poder iniciar sesión. El listado DEBE mostrar nombre, email, rol y estado, permitir buscar por nombre o email y NUNCA DEBE exponer hashes.

---

## 4. Matriz de Trazabilidad

| Propuesta / Spec | Requisito |
|---|---|
| Alta/edición/baja de usuarios (solo Admin) | REQ-080, REQ-083, REQ-084 |
| Email único, rol, activo y contraseña | REQ-081, REQ-082 |
| Reset de contraseña | REQ-082 |
| Búsqueda y estados vacíos | REQ-084 |

---

## 5. Estado de Verificación y Deuda Heredada

Verificación final del 2026-11-17 (`06-verify-report.md`): **PASS**, 0 CRITICAL, 0 WARNING.

- `flutter test`: 1023/1023 verdes; 30/30 escenarios compliant (REQ-060..REQ-095), 44/44 tareas completas.
- `flutter analyze`: 0 warnings y 0 errores en el alcance del change.
- Se corrigió el mojibake de los mensajes de dominio de REQ-082 (`válido`, `contraseña`) en crear/actualizar use cases y sus asserts.

---

## 6. Referencias

- Detalle completo de escenarios: `openspec/archive/usuarios-roles-v1/02-specs.md`
- Diseño técnico y decisiones: `openspec/archive/usuarios-roles-v1/03-design.md`
- Verificación: `openspec/archive/usuarios-roles-v1/06-verify-report.md`
- Cierre: `openspec/archive/usuarios-roles-v1/07-archive-report.md`
- Propuesta: `openspec/archive/usuarios-roles-v1/01-proposal.md`
