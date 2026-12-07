# Proposal: Usuarios y Roles v1 — Autenticación y permisos por rol

## Intent

`veteproyect.md` (sección 7) exige inicio de sesión, tres roles (Administrador, Veterinario, Recepcionista), permisos por módulo y control de accesos. Hoy la app arranca sin autenticación y todos los módulos están abiertos. v1 agrega usuarios locales, sesión y una matriz de permisos que restringe navegación y rutas.

## Scope

### In Scope

- Alta/edición/baja de usuarios (solo Administrador): nombre, email único, rol, activo y contraseña.
- Login/logout con contraseña hasheada (salt + hash); sesión en memoria.
- Roles `administrador | veterinario | recepcionista` y matriz de permisos por módulo.
- Guardas de ruta en go_router y navegación filtrada por rol.
- Bootstrap del primer administrador si hay 0 usuarios (sin credenciales hardcodeadas).
- Tests de permisos, casos de uso, login y redirección.

### Out of Scope

- Recuperación de contraseña por email, 2FA y registro de actividad/auditoría.
- Vincular `Usuario` con la entidad existente `Veterinario` (turnos).
- Backend/nube, multiusuario concurrente y sincronización.

## Capabilities

### New Capabilities

- `autenticacion-usuarios`: login/logout, sesión activa, bootstrap del primer administrador y bloqueo de rutas sin sesión.
- `gestion-usuarios`: CRUD de usuarios con email único, activación/desactivación y cambio de contraseña.
- `roles-permisos`: definición de los tres roles y matriz de permisos por módulo, aplicada a navegación y rutas.

### Modified Capabilities

- None.

## Approach

Nuevo feature `lib/features/usuarios/` con el mismo layering del resto (`domain/entities`, `domain/usecases`, `domain/repositories`, `data/models`, `data/repositories`, `presentation`). `RolUsuario` enum + `MatrizPermisos` puro (rol → `Set<Permiso>`). `Usuario` (id, nombre, email único, rol, activo, salt, passwordHash). Repositorio Hive sobre caja `usuarios` (`UsuarioCollection` + adapter). Casos de uso `IniciarSesion`, `CrearUsuario`, `ActualizarUsuario`, `EliminarUsuario`, `ListarUsuarios`, `BootstrapAdmin`. Riverpod: `sesionProvider` (StateNotifier con `Usuario?`) y `usuariosProvider`. go_router: rutas `/login` y `/bootstrap` con `redirect` global según sesión+rol y `refreshListenable`; `HomeShell` filtra destinos por permisos. Hash con `crypto` (SHA-256 + salt + iteraciones).

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/usuarios/**` | New | Entidad, roles, permisos, casos de uso, repo Hive, páginas y providers |
| `lib/core/router/app_router.dart` | Modified | `/login`, `/bootstrap`, guardas por rol y nav filtrada |
| `lib/core/database/{app_database,database_connection,dev_seed}.dart` | Modified | Caja `usuarios`, adapter y bootstrap |
| `lib/main.dart` | Modified | Init de caja y sesión |
| `pubspec.yaml` | Modified | Dependencia `crypto` |
| `test/features/usuarios/**` | New | Permisos, auth, use cases y widget de login |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Redirect loops / rutas inaccesibles | Med | Tests del guard y matriz explícita |
| Hash débil para producción | Med | Salt + iteraciones; documentar upgrade a bcrypt |
| Matriz bloquea tareas reales | Med | Matriz explícita en specs y tests |
| Bootstrap admin reclamado por terceros | Low | Solo visible con 0 usuarios |

## Rollback Plan

Revertir commits por rebanada. La caja `usuarios` es aislada: borrarla no afecta mascotas, clientes, turnos, consultas ni recordatorios. Revertir `app_router.dart` quita las guardas y restaura el arranque en `/mascotas`.

## Dependencies

- `crypto` (nuevo), Hive, Riverpod, go_router, UUID y widgets Kanagawa.
- Patrón de repositorio/caja de `features/turnos` como referencia.

## Success Criteria

- [ ] Sin sesión, toda ruta redirige a `/login`; con 0 usuarios, a `/bootstrap`.
- [ ] Administrador gestiona usuarios; Veterinario y Recepcionista no ven esa sección.
- [ ] Cada rol solo accede a los módulos de la matriz.
- [ ] Las contraseñas nunca se guardan en texto plano.
- [ ] `flutter test` verde y `flutter analyze` sin warnings nuevos.
