# Tasks: Usuarios y Roles v1

**Change**: usuarios-roles-v1
**Basado en**: `01-proposal.md`, `02-specs.md`, `03-design.md`
**Estrategia**: rebanadas verticales / PRs encadenados

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 1200â€“1800 |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR 1 â†’ PR 2 â†’ PR 3 â†’ PR 4 â†’ PR 5 â†’ PR 6 â†’ PR 7 |
| Delivery strategy | ask-on-risk |
| Chain strategy | stacked-to-main |

```text
Decision needed before apply: Yes
Chained PRs recommended: Yes
Chain strategy: stacked-to-main
400-line budget risk: High
```

### Suggested Work Units

| Unit | Goal | Likely PR | Base / depends on |
|------|------|-----------|-------------------|
| 1 | Dominio puro: roles, permisos, entidad, hasher | PR 1 | master |
| 2 | Persistencia Hive: caja `usuarios`, DAO y repo | PR 2 | PR 1 mergeado |
| 3 | SesiÃ³n + login + bootstrap | PR 3 | PR 2 mergeado |
| 4 | Guardas de ruta y navegaciÃ³n por rol | PR 4 | PR 3 mergeado |
| 5 | Casos de uso de gestiÃ³n de usuarios | PR 5 | PR 4 mergeado |
| 6 | UI de gestiÃ³n de usuarios | PR 6 | PR 5 mergeado |
| 7 | Enforcement en mÃ³dulos existentes | PR 7 | PR 6 mergeado |

## Slice 1 â€” PR 1: Dominio puro

- [x] 1.1 Agregar `crypto: ^3.0.3` en `pubspec.yaml` y `flutter pub get`.
- [x] 1.2 Crear `domain/entities/rol_usuario.dart` (enum + `label`).
- [x] 1.3 Crear `domain/entities/permiso.dart` con los 27 permisos de REQ-091.
- [x] 1.4 Crear `domain/roles/matriz_permisos.dart`: `de(rol)` y `puede(rol, permiso)`; Admin = `Permiso.values`.
- [x] 1.5 Crear `domain/entities/usuario.dart` inmutable con `copyWith`.
- [x] 1.6 Crear `domain/services/password_hasher.dart`: salt 16B `Random.secure()`, SHA-256 iterado Ã—20.000, verificaciÃ³n.
- [x] 1.7 Crear `domain/exceptions/usuario_exceptions.dart` y `domain/repositories/i_usuarios_repository.dart`.
- [x] 1.8 Tests de matriz exhaustiva 27Ã—3 y hasher (determinismo, salts distintos, sin texto plano) â€” REQ-090/091/061.

**Verify**: `flutter test test/features/usuarios/domain`

## Slice 2 â€” PR 2: Persistencia Hive

- [x] 2.1 Crear `data/models/usuario_collection.dart` (`@HiveType(typeId: 7)`, rol como `String`, mapeos).
- [x] 2.2 Generar `usuario_collection.g.dart` con `dart run build_runner build --delete-conflicting-outputs`.
- [x] 2.3 En `lib/core/database/isar_database.dart` registrar el adapter y abrir `Box<UsuarioCollection>('usuarios')`.
- [x] 2.4 Crear `infrastructure/persistence/usuarios_dao.dart`: CRUD, `hayUsuarios` (sync, `box.isEmpty`), `contarActivosPorRol`.
- [x] 2.5 Crear `infrastructure/repositories/usuarios_repository_impl.dart`: entityâ†”collection, baja lÃ³gica con `fechaBaja`.
- [x] 2.6 Tests: round-trip, rol corruptoâ†’`recepcionista`, email normalizado, `hayUsuarios` y conteo â€” REQ-081/084/090.

**Verify**: `flutter test test/features/usuarios/data test/features/usuarios/infrastructure`

## Slice 3 â€” PR 3: AutenticaciÃ³n y sesiÃ³n

- [x] 3.1 Crear `iniciar_sesion_usecase.dart`: email normalizado, credenciales invÃ¡lidas, inexistente e inactivo â€” REQ-060/084.
- [x] 3.2 Crear `bootstrap_admin_usecase.dart`: solo con 0 usuarios, fuerza Administrador, password â‰¥8 â€” REQ-063.
- [x] 3.3 Crear `application/state/sesion_notifier.dart` (`SesionState` con `hayUsuarios` inicial sÃ­ncrono; login/logout/bootstrap).
- [x] 3.4 Crear `application/providers/usuarios_provider.dart`: DAO, repo, use cases, `sesionProvider`, `usuarioActualProvider`, `hayUsuariosProvider`, `permisosProvider`, `puedeProvider`.
- [x] 3.5 Crear `presentation/pages/login_page.dart` con "Credenciales invÃ¡lidas" y "Usuario inactivo...".
- [x] 3.6 Crear `presentation/pages/bootstrap_page.dart` visible solo sin usuarios.
- [x] 3.7 Tests de use cases, notifier (`ProviderContainer`) y widgets login/bootstrap â€” REQ-060/061/063.

**Verify**: `flutter test test/features/usuarios/domain/usecases test/features/usuarios/application test/features/usuarios/presentation/pages`

## Slice 4 â€” PR 4: Guardas de ruta y navegaciÃ³n

- [x] 4.1 Crear `lib/core/router/route_permissions.dart`: patrÃ³nâ†’`Permiso`, mÃ¡s especÃ­fico primero â€” REQ-093.
- [x] 4.2 En `app_router.dart` extraer `construirRutas()`, `resolverRedireccion()` (reglas 1-4) y `appRouterProvider` con `refreshListenable`.
- [x] 4.3 Agregar rutas `/login`, `/bootstrap`, `/sin-permisos` y crear `sin_permisos_page.dart` â€” REQ-064.
- [x] 4.4 `HomeShell`: destinos e Ã­ndice derivados de permisos y ruta; ocultar "Usuarios" a no-Admin â€” REQ-092.
- [x] 4.5 `main.dart`: `MyApp` a `ConsumerWidget` con `ref.watch(appRouterProvider)`.
- [x] 4.6 Crear `test/helpers/sesion_test_helpers.dart` con overrides por rol.
- [x] 4.7 Tests de router: bootstrap, login, deep links denegados, loginâ†’`/mascotas` y nav por rol â€” REQ-064/092/093.

**Verify**: `flutter test test/core/router test/features/usuarios/router`

## Slice 5 â€” PR 5: Casos de uso de gestiÃ³n

- [x] 5.1 Crear `listar_usuarios_usecase.dart` con bÃºsqueda nombre/email y sin hashes â€” REQ-084.
- [x] 5.2 Crear `crear_usuario_usecase.dart`: email Ãºnico/normalizado, password â‰¥8 y rol vÃ¡lido â€” REQ-081/082.
- [x] 5.3 Crear `actualizar_usuario_usecase.dart`: unicidad y no degradar al Ãºltimo Admin â€” REQ-081/083.
- [x] 5.4 Crear `dar_de_baja_usuario_usecase.dart`: autobaja y Ãºltimo Admin activo rechazados; baja lÃ³gica â€” REQ-083/084.
- [x] 5.5 Tests: email duplicado, password corta, autobaja, Ãºltimo Admin y bÃºsqueda.

**Verify**: `flutter test test/features/usuarios/domain/usecases`

## Slice 6 â€” PR 6: UI de gestiÃ³n de usuarios

- [x] 6.1 Crear `usuarios_page.dart`: listado (nombre, email, rol, estado), bÃºsqueda y estados vacÃ­os â€” REQ-080/084.
- [x] 6.2 Crear `usuario_form_page.dart`: alta/ediciÃ³n, selector de rol, activo y reset de contraseÃ±a â€” REQ-082.
- [x] 6.3 Declarar `/usuarios`, `/usuarios/nuevo`, `/usuarios/:id/editar` con permisos `usuarios.*` â€” REQ-093.
- [x] 6.4 Tests widget: Admin lista/crea/edita/resetea/baja; no-Admin cae en `/sin-permisos` â€” REQ-080/082.

**Verify**: `flutter test test/features/usuarios/presentation`

## Slice 7 - PR 7: Enforcement en módulos existentes

- [x] 7.1 `mascota_detail_page.dart`: ocultar Editar/Baja/Reactivar sin permiso y tabs clínicas sin `historiaClinica.ver` - REQ-094.
- [x] 7.2 `propietario_detail_page.dart`: ocultar "Dar de baja" sin `clientes.darDeBaja` (y editar/reactivar acotado por `clientes.editar`).
- [x] 7.3 `recordatorios_page.dart`: ocultar acceso a configuración sin `recordatorios.configurar`.
- [x] 7.4 Tests con sesión Recepcionista/Veterinario y regresión de Administrador (incluye actualización de tests existentes con overrides de sesión).

**Verify**: `flutter test test/features/mascotas/presentation test/features/recordatorios`


**Verify**: `flutter test test/features/mascotas/presentation test/features/recordatorios`

## Cierre

- [x] 8.1 `flutter analyze` sin warnings nuevos.
- [x] 8.2 `flutter test` en verde antes del Ãºltimo PR.
- [x] 8.3 Verificar REQ-060â€¦REQ-095 contra sus escenarios para `sdd-verify`.



