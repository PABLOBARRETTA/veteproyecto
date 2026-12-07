# Verification Report

**Change**: usuarios-roles-v1
**Version**: 2026-11-15 (02-specs.md)
**Mode**: Standard (Strict TDD no configurado; no hay runner de TDD dedicado)
**Re-verificación**: 2026-11-17 — cierre de los dos gaps funcionales pendientes (control de logout en UI para REQ-062 y fallback con mensaje para REQ-094), más el caso literal de REQ-093 y el tracking de tareas.

## Completeness

| Metric | Value |
|--------|-------|
| Tasks total | 44 |
| Tasks complete | 44 |
| Tasks incomplete | 0 |

Notas de tracking: Slice 1 (1.1–1.8) y Cierre (8.1–8.3) estaban implementados y verificados pero desmarcados; sus checkboxes se marcaron en esta pasada. No queda ninguna tarea sin cerrar.

## Build & Tests Execution

**Build**: ✅ Pasa (type-check vía `flutter analyze`; no se ejecutó `flutter build`, según `AGENTS.md`)

```text
flutter analyze lib\features\usuarios lib\core\router lib\core\ui lib\main.dart \
  lib\features\mascotas\presentation\pages\mascota_detail_page.dart \
  lib\features\mascotas\presentation\pages\propietario_detail_page.dart \
  lib\features\recordatorios\presentation\pages\recordatorios_page.dart
Analyzing 7 items...
5 issues found — todos `info` / `use_super_parameters` en usuario_exceptions.dart
0 warnings, 0 errors en el alcance del change
```

Analyze completo del proyecto (contexto, no bloqueante):
```text
flutter analyze
10 issues found: 7 info, 3 warning, 0 error
- warning unnecessary_dev_dependency (pubspec.yaml:103, hive) — preexistente; el único
  cambio de pubspec en el working tree es fl_chart, del change dashboard-reportes-v1.
- warning unused_local_variable ×2 (vete_image_picker_test.dart:256,277) — preexistente, fuera de alcance.
- info avoid_print (isar_database.dart:28) y depend_on_referenced_packages
  (test/core/database/hive_database_turnos_test.dart:5) — preexistentes, fuera de alcance.
```

**Tests**: ✅ 1023 passed / ❌ 0 failed / ⚠️ 0 skipped

```text
flutter test --reporter compact
04:46 +1023: All tests passed!
```

Subconjunto enfocado (REQ-060..095 + módulos afectados):
```text
flutter test --reporter compact test/features/usuarios test/core/router/app_router_test.dart \
  test/features/mascotas/presentation/pages/mascota_detail_page_test.dart \
  test/features/mascotas/presentation/pages/propietario_detail_page_test.dart \
  test/features/recordatorios/presentation/pages/recordatorios_page_test.dart
00:57 +175: All tests passed!
```

**Coverage**: ➖ Not available (no se corrió con `--coverage` ni hay umbral configurado).

## Resolución de los hallazgos del reporte anterior

| Hallazgo | Estado | Evidencia de ejecución |
|----------|--------|------------------------|
| REQ-062 sin control de logout en UI | ✅ Resuelto | `HomeShell` muestra un `IconButton` con tooltip "Cerrar sesión" que invoca `ref.read(sesionProvider.notifier).logout()` (`app_router.dart:342-346`). Test integrado: `usuarios_router_test.dart > Cerrar sesión desde HomeShell vuelve a /login y bloquea rutas privadas (REQ-062)` — state sin usuario, redirect a `/login` y `/usuarios` bloqueado. |
| REQ-094 sin fallback con mensaje | ✅ Resuelto | `ejecutarConPermiso` (`lib/core/ui/permisos_ui.dart`) re-lee el permiso al disparar, muestra "No tiene permisos para esta operación" y no ejecuta la acción. Cableado en `MascotaDetailPage` y `PropietarioDetailPage`. Test: `mascota_detail_page_test.dart > Acción denegada disparada igualmente: muestra mensaje y no muta (REQ-094)` — SnackBar visible, `DeleteMascotaUseCase` no invocado y sin diálogo de confirmación. |
| REQ-093 caso literal `/propietarios/abc/editar` | ✅ Resuelto | `usuarios_router_test.dart > rol con permiso → null` incluye el literal de la spec con sesión de Veterinario. |
| Tracking incompleto | ✅ Resuelto | `04-tasks.md`: 44/44 checkboxes marcados (Slice 1 y Cierre incluidos). |
| REQ-082 mojibake en mensajes de dominio | ✅ Resuelto (verificación previa) | `crear_usuario_usecase.dart:42,49` y `actualizar_usuario_usecase.dart:53,84` con UTF-8 correcto; asserts con el texto literal. |
| REQ-095 sin mecanismo ni test | ✅ Resuelto (verificación previa) | `SesionNotifier.revalidarSesion()` + hook en `AppLifecycleState.resumed`; 5 tests verdes. |
| REQ-062 "Reinicio de la app" sin test | ✅ Resuelto (verificación previa) | `sesion_notifier_test.dart > reiniciar la app pierde la sesión en memoria (REQ-062)`. |

## Spec Compliance Matrix

| Requirement | Scenario | Test | Result |
|-------------|----------|------|--------|
| REQ-060 | Credenciales válidas | `login_page_test.dart > credenciales válidas abren sesión y navegan a /mascotas` + `iniciar_sesion_usecase_test.dart > con credenciales válidas devuelve el usuario` | ✅ COMPLIANT |
| REQ-060 | Contraseña incorrecta | `login_page_test.dart > contraseña incorrecta muestra "Credenciales inválidas"` + `iniciar_sesion_usecase_test.dart > contraseña incorrecta lanza CredencialesInvalidasException` | ✅ COMPLIANT |
| REQ-060 | Usuario inactivo | `login_page_test.dart > usuario inactivo muestra el mensaje de contacto` + `iniciar_sesion_usecase_test.dart > usuario inactivo con contraseña correcta lanza UsuarioInactivoException` | ✅ COMPLIANT |
| REQ-061 | Alta de usuario (solo salt/hash) | `password_hasher_test.dart > el hash nunca contiene la contraseña en claro` + `bootstrap_admin_usecase_test.dart > persiste salt y hash, nunca la contraseña en claro` + `crear_usuario_usecase_test.dart > crea usuario con email normalizado y hash` + `usuario_collection_test.dart > round-trip conserva todos los campos` | ✅ COMPLIANT |
| REQ-062 | Logout | `sesion_notifier_test.dart > logout limpia el usuario y conserva hayUsuarios` + `usuarios_router_test.dart > sin sesión → login` + `usuarios_router_test.dart > Cerrar sesión desde HomeShell vuelve a /login y bloquea rutas privadas (REQ-062)` | ✅ COMPLIANT |
| REQ-062 | Reinicio de la app | `sesion_notifier_test.dart > reiniciar la app pierde la sesión en memoria (REQ-062)` | ✅ COMPLIANT |
| REQ-063 | Primer arranque | `usuarios_router_test.dart > sin usuarios redirige a bootstrap` + `bootstrap_page_test.dart > crea el primer Administrador y navega a /mascotas` | ✅ COMPLIANT |
| REQ-063 | Bootstrap ya reclamado | `bootstrap_admin_usecase_test.dart > rechaza el bootstrap si ya existe al menos un usuario` + `bootstrap_page_test.dart > con usuarios existentes no muestra el formulario` + `usuarios_router_test.dart > sin sesión → login (/bootstrap)` | ✅ COMPLIANT |
| REQ-064 | Deep link sin sesión | `usuarios_router_test.dart > sin sesión → login (/usuarios)` + `sin sesión redirige a login` | ✅ COMPLIANT |
| REQ-064 | Ruta prohibida para el rol | `usuarios_router_test.dart > rol sin permiso → /sin-permisos` (`/mascotas/1/editar`) | ✅ COMPLIANT |
| REQ-080 | Administrador gestiona | `usuarios_page_test.dart > Admin lista/crea/edita/da de baja` | ✅ COMPLIANT |
| REQ-080 | No administrador | `usuarios_page_test.dart > no-Admin cae en /sin-permisos al abrir gestión de usuarios` | ✅ COMPLIANT |
| REQ-081 | Email duplicado | `crear_usuario_usecase_test.dart > rechaza email duplicado ignorando mayúsculas` + `actualizar_usuario_usecase_test.dart > rechaza email duplicado de otro usuario` | ✅ COMPLIANT |
| REQ-082 | Contraseña corta | `crear_usuario_usecase_test.dart > rechaza contraseña corta` + `actualizar_usuario_usecase_test.dart > rechaza contraseña corta` (afirman el texto exacto de la spec) | ✅ COMPLIANT |
| REQ-082 | Reset por Administrador | `usuarios_page_test.dart > Admin edita usuario y resetea contraseña` + `actualizar_usuario_usecase_test.dart > resetea contraseña con nueva salt/hash` | ✅ COMPLIANT |
| REQ-083 | Último administrador | `actualizar_usuario_usecase_test.dart > no permite degradar o desactivar al último administrador activo` + `dar_de_baja_usuario_usecase_test.dart > rechaza bajar al ultimo administrador activo` | ✅ COMPLIANT |
| REQ-083 | Autobaja | `dar_de_baja_usuario_usecase_test.dart > rechaza autobaja` | ✅ COMPLIANT |
| REQ-084 | Usuario dado de baja | `iniciar_sesion_usecase_test.dart > usuario inactivo con contraseña correcta lanza UsuarioInactivoException` + `usuarios_dao_test.dart > darDeBaja marca activo=false y fechaBaja` | ✅ COMPLIANT |
| REQ-084 | Búsqueda | `listar_usuarios_usecase_test.dart > filtra por nombre / email` + `usuarios_page_test.dart > Admin lista usuarios, busca...` | ✅ COMPLIANT |
| REQ-090 | Rol inválido persistido | `usuario_collection_test.dart > rol desconocido cae a recepcionista (mínimo privilegio)` + `rol_usuario_test.dart > catálogo fijo de tres roles` | ✅ COMPLIANT |
| REQ-091 | Recorrido por módulo | `matriz_permisos_test.dart > matriz exhaustiva contra REQ-091` (28 permisos: `reportesVer` proviene del delta archivado de `dashboard-reportes-v1`) | ✅ COMPLIANT |
| REQ-092 | Navegación del Recepcionista | `usuarios_router_test.dart > recepcionista no ve destino Usuarios en nav` | ✅ COMPLIANT |
| REQ-092 | Navegación del Administrador | `usuarios_router_test.dart > admin ve destino Usuarios en nav` | ✅ COMPLIANT |
| REQ-093 | Deep link permitido | `usuarios_router_test.dart > rol con permiso → null` (`/propietarios/abc/editar` literal de la spec y `/mascotas/1/editar`) | ✅ COMPLIANT |
| REQ-093 | Deep link denegado | `usuarios_router_test.dart > rol sin permiso → /sin-permisos` (`/recordatorios/configuracion`) | ✅ COMPLIANT |
| REQ-094 | Menú de mascota del Recepcionista | `mascota_detail_page_test.dart > Recepcionista: sin acciones de edición/baja/reactivar` | ✅ COMPLIANT |
| REQ-094 | Tabs clínicas ocultas | `mascota_detail_page_test.dart > Recepcionista: ... sin tabs clínicas` | ✅ COMPLIANT |
| REQ-094 | Acción denegada disparada igualmente | `mascota_detail_page_test.dart > Acción denegada disparada igualmente: muestra mensaje y no muta (REQ-094)` | ✅ COMPLIANT |
| REQ-095 | Cambio de rol propio | `sesion_notifier_test.dart > revalidarSesion refleja el cambio de rol` + `usuarios_router_test.dart > cambio de rol del usuario logueado re-evalúa la navegación` | ✅ COMPLIANT |
| REQ-095 | Baja del usuario logueado | `sesion_notifier_test.dart > revalidarSesion cierra la sesión si el usuario fue dado de baja` + `usuarios_router_test.dart > baja del usuario logueado redirige a /login` | ✅ COMPLIANT |

**Compliance summary**: 30/30 escenarios compliant, 0 partial, 0 untested. (Anterior: 27/29 compliant, 2 partial.)

## Correctness (Static Evidence)

| Requirement | Status | Notes |
|------------|--------|-------|
| REQ-060 Inicio de sesión | ✅ Implemented | `IniciarSesionUseCase` normaliza email, verifica hash y bloquea inactivos. |
| REQ-061 Almacenamiento seguro | ✅ Implemented | `PasswordHasher` con salt 16B `Random.secure()` + SHA-256 × 20.000; entidad sin password en claro. |
| REQ-062 Sesión en memoria / logout | ✅ Implemented | Sesión en memoria, test de reinicio verde y `logout()` invocado desde el control "Cerrar sesión" de `HomeShell`. |
| REQ-063 Bootstrap | ✅ Implemented | Fuerza rol `administrador`, exige ≥8 y bloquea si `hayUsuarios`. |
| REQ-064 Protección de rutas | ✅ Implemented | `resolverRedireccion` aplica reglas 1–4 y `permisoDeRuta`. |
| REQ-080 Gestión exclusiva Admin | ✅ Implemented | Rutas `/usuarios*` exigen `usuarios.*`; tests de no-Admin a `/sin-permisos`. |
| REQ-081 Identidad/unicidad | ✅ Implemented | Normalización `trim().toLowerCase()` y chequeo de duplicado en use cases. |
| REQ-082 Contraseña y reset | ✅ Implemented | Reset correcto; mensajes de dominio en UTF-8 y coincidentes con la spec. |
| REQ-083 Integridad | ✅ Implemented | Autobaja y último Admin activo rechazados en use cases. |
| REQ-084 Baja lógica / listado | ✅ Implemented | `activo=false` + `fechaBaja`; listado no expone salt/hash. |
| REQ-090 Catálogo de roles | ✅ Implemented | Enum fijo de 3; rol persistido desconocido → `recepcionista`. |
| REQ-091 Matriz de permisos | ✅ Implemented | `MatrizPermisos` como fuente única; Admin = `Permiso.values`. |
| REQ-092 Navegación filtrada | ✅ Implemented | `HomeShell` deriva destinos de la matriz. |
| REQ-093 Aplicación en rutas | ✅ Implemented | `permisoDeRuta` con patrones específicos primero; guard antes de construir página. |
| REQ-094 Acciones ocultas y denegadas | ✅ Implemented | Ocultamiento en UI + `ejecutarConPermiso` con re-lectura del permiso, SnackBar y sin mutación. |
| REQ-095 Cambios de rol en sesión | ✅ Implemented | `revalidarSesion()` + hook en `AppLifecycleState.resumed`; refleja rol, cierra sesión ante baja. |

## Coherence (Design)

| Decision | Followed? | Notes |
|----------|-----------|-------|
| Router como provider + `refreshListenable` | ✅ Yes | `appRouterProvider` con `GoRouterRefreshStream(sesionProvider.notifier.stream)`; el logout y `revalidarSesion()` notifican al router. |
| Matriz estática en dominio | ✅ Yes | `MatrizPermisos` puro y testeado exhaustivamente. |
| Sesión en memoria, `hayUsuarios` síncrono | ✅ Yes | `SesionNotifier` recibe `hayUsuarios` desde el repositorio al construirse. |
| SHA-256 iterado + salt 16B | ✅ Yes | 20.000 iteraciones por defecto; comparación en tiempo constante. |
| Baja lógica (`activo` + `fechaBaja`) | ✅ Yes | `UsuariosDao.darDeBaja` y `ActualizarUsuarioUseCase`. |
| Rol persistido como `String` | ✅ Yes | `UsuarioCollection.rol` string con fallback mínimo privilegio. |
| Unicidad de email en caso de uso | ✅ Yes | Chequeo vía `getByEmail` normalizado. |
| Destinos de nav derivados de permisos | ✅ Yes | `HomeShell._visible` consulta la matriz. |
| Enforcement en router + UI (no en use cases existentes) | ✅ Yes | Guardas en router, ocultamiento en UI y defensa adicional con mensaje en el disparo de acciones. |
| Control de sesión en el shell | ✅ Yes (aditivo) | `HomeShell` expone "Cerrar sesión" sin duplicar la lógica: delega en `SesionNotifier.logout()`. |
| Enum de permisos | ✅ Yes (delta documentado) | 28 permisos: `reportesVer` proviene del delta de `roles-permisos` de `dashboard-reportes-v1`, ya archivado y registrado en `openspec/specs/dashboard-reportes-spec.md`. |
| Revalidación en `AppLifecycleState.resumed` | ✅ Yes (aditivo) | No figuraba en `03-design.md`; se agregó para cumplir REQ-095. No rompe ningún requisito. |

## Issues Found

**CRITICAL**
- None.

**WARNING**
- None.

**SUGGESTION**
- `flutter analyze` sobre los archivos del change devuelve 5 lints `info` (`use_super_parameters`) en `usuario_exceptions.dart`; son preexistentes y no contradicen el cierre 8.1 (0 warnings, 0 errors).
- El analyze completo reporta 3 warnings y 2 infos preexistentes fuera del alcance de este change (`pubspec.yaml`, `vete_image_picker_test.dart`, `isar_database.dart`, `hive_database_turnos_test.dart`).
- La revalidación en `AppLifecycleState.resumed` es un mecanismo aditivo no documentado en `03-design.md`; conviene registrarla al archivar el change.

## Verdict

**PASS**

30/30 escenarios compliant con test verde, 44/44 tareas completas, 1023 tests verdes y 0 warnings/errores en el alcance del change. Los tres hallazgos del reporte anterior más los dos gaps funcionales (logout en UI y fallback de REQ-094) están resueltos con evidencia de ejecución; no queda ningún bloqueante ni warning dentro de este change.
