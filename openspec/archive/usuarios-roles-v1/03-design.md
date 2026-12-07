# Design: Usuarios y Roles v1

**Change**: usuarios-roles-v1
**Basado en**: `01-proposal.md`, `02-specs.md`
**Depende de**: Hive (cajas abiertas), Riverpod, go_router 14, `crypto` (nueva)

## Technical Approach

Feature aislado `lib/features/usuarios/` con el layering existente. El dominio concentra `RolUsuario`, `Permiso`, `MatrizPermisos` puro y `PasswordHasher`. La persistencia usa una caja Hive nueva `usuarios` (`UsuarioCollection`, typeId 7). Riverpod expone `sesionProvider` (sesión en memoria) y providers derivados de permisos. `appRouter` deja de ser global y pasa a `appRouterProvider` con `redirect` global que combina sesión, bootstrap y `MatrizPermisos`. La UI existente solo agrega chequeos puntuales en detalle de mascota, detalle de cliente y recordatorios.

## Architecture Decisions

| Decisión | Alternativas | Elección / rationale |
|----------|--------------|----------------------|
| Router como provider | `appRouter` global con singleton mutable | `redirect` necesita leer sesión; `GoRouterRefreshStream(sesionProvider.notifier.stream)` re-ejecuta el guard sin recrear el router. Se extrae `construirRutas()` para tests de matching |
| Matriz estática en dominio | Permisos persistidos por usuario / tabla Hive | Roles fijos v1. Pura, exhaustivamente testeable y sin migración; permisos por usuario quedan para v2 |
| Sesión en memoria | Token/sesión persistida | Lo fija el proposal. `hayUsuarios` se lee sincrónicamente de la caja abierta al construir el notifier, habilitando el redirect inicial sin `FutureBuilder` |
| SHA-256 iterado + salt | `bcrypt`/Argon2 | `crypto` es liviano y multiplataforma (web incluida); 20.000 iteraciones + `Random.secure()`. Se documenta upgrade cuando exista backend |
| Baja lógica | Borrado físico | `activo=false` + `fechaBaja` conserva integridad y sigue el patrón de mascotas/clientes |
| Rol persistido como `String` | Adapter de enum | Evita un adapter más; valor desconocido cae a `recepcionista` (mínimo privilegio) |
| Email único por scan del DAO | Índice secundario | Volumen de usuarios mínimo; normalización `trim().toLowerCase()` y validación en el caso de uso |
| Unicidad de email en caso de uso | Restricción en Hive | Hive no impone índices únicos; la regla vive junto a las demás validaciones y se testea aislada |
| Destinos de nav derivados de permisos | Lista fija + `if` por rol | La matriz sigue siendo la única fuente; el índice seleccionado se deriva de la ruta actual, no de estado local |
| Enforcement en router + UI | Guard en cada use case existente | v1 no tiene backend ni contexto de sesión en los use cases actuales; se bloquea navegación, deep links y acciones. La verificación de dominio queda fuera de alcance |

## Data Flow

```
bootstrap (main) ──→ openHiveDatabase() ──→ caja 'usuarios'
                                   │
                     UsuariosDao.hayUsuarios() (sync)
                                   ▼
  LoginPage ──→ IniciarSesionUseCase ──→ PasswordHasher.verificar
                                   │
                                   ▼
                       SesionNotifier (StateNotifier)
                         │            │              │
          usuarioActualProvider   hayUsuarios    usuariosListProvider
                         │            │
                         ▼            ▼
              permisosProvider     appRouterProvider
                   │                   │ redirect(location, sesión)
                   ▼                   ▼
        UI (acciones/tabs)       /login | /bootstrap | /sin-permisos | ruta
```

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `pubspec.yaml` | Modify | Agregar `crypto: ^3.0.3` |
| `lib/core/database/isar_database.dart` | Modify | Registrar `UsuarioCollectionAdapter` y abrir `Box<UsuarioCollection>('usuarios')` |
| `lib/features/usuarios/domain/entities/rol_usuario.dart` | Create | Enum + labels |
| `lib/features/usuarios/domain/entities/permiso.dart` | Create | Enum de 27 permisos |
| `lib/features/usuarios/domain/entities/usuario.dart` | Create | Entidad inmutable + `copyWith` |
| `lib/features/usuarios/domain/roles/matriz_permisos.dart` | Create | `Map<RolUsuario, Set<Permiso>>` |
| `lib/features/usuarios/domain/services/password_hasher.dart` | Create | Salt, hash y verificación |
| `lib/features/usuarios/domain/exceptions/usuario_exceptions.dart` | Create | Credenciales, email duplicado, último admin, autobaja |
| `lib/features/usuarios/domain/repositories/i_usuarios_repository.dart` | Create | Contrato de persistencia |
| `lib/features/usuarios/domain/usecases/{iniciar_sesion,crear_usuario,actualizar_usuario,dar_de_baja_usuario,listar_usuarios,bootstrap_admin}_usecase.dart` | Create | Reglas de negocio |
| `lib/features/usuarios/data/models/usuario_collection.dart` | Create | `@HiveType(typeId: 7)` + mapeos |
| `lib/features/usuarios/data/models/usuario_collection.g.dart` | Generate | `build_runner` |
| `lib/features/usuarios/infrastructure/persistence/usuarios_dao.dart` | Create | CRUD + `hayUsuarios` + `contarActivosPorRol` |
| `lib/features/usuarios/infrastructure/repositories/usuarios_repository_impl.dart` | Create | Entity ↔ Collection |
| `lib/features/usuarios/application/state/sesion_notifier.dart` | Create | `SesionState`, login/logout/bootstrap |
| `lib/features/usuarios/application/providers/usuarios_provider.dart` | Create | DAO, repo, use cases, sesión, permisos y lista |
| `lib/features/usuarios/presentation/pages/{login,bootstrap,usuarios,usuario_form,sin_permisos}_page.dart` | Create | Flujo completo |
| `lib/core/router/route_permissions.dart` | Create | Patrón de ruta → `Permiso` |
| `lib/core/router/app_router.dart` | Modify | `appRouterProvider`, rutas nuevas y guard |
| `lib/main.dart` | Modify | `MyApp` a `ConsumerWidget` y `ref.watch(appRouterProvider)` |
| `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` | Modify | Ocultar acciones y tabs clínicas sin permiso |
| `lib/features/mascotas/presentation/pages/propietario_detail_page.dart` | Modify | Ocultar "Dar de baja" sin `clientes.darDeBaja` |
| `lib/features/recordatorios/presentation/pages/recordatorios_page.dart` | Modify | Ocultar acceso a configuración sin permiso |
| `test/helpers/sesion_test_helpers.dart` | Create | Overrides de sesión por rol |
| `test/features/usuarios/**` | Create | Matriz, hasher, DAO, repo, use cases, notifier, páginas y router |
| `test/core/router/app_router_test.dart` | Modify | `construirRutas()` + overrides de sesión |
| `test/features/mascotas/presentation/pages/{mascota_detail,propietario_detail}_page_test.dart` | Modify | Override de Administrador para conservar acciones/tabs |

## Interfaces / Contracts

```dart
enum RolUsuario { administrador, veterinario, recepcionista }

enum Permiso {
  clientesVer, clientesCrear, clientesEditar, clientesDarDeBaja,
  mascotasVer, mascotasCrear, mascotasEditar, mascotasDarDeBaja, mascotasReactivar,
  historiaClinicaVer, historiaClinicaCrear, historiaClinicaEditar, historiaClinicaExportar,
  turnosVer, turnosCrear, turnosReprogramar, turnosCancelar, turnosCambiarEstado,
  turnosGestionarListaEspera,
  recordatoriosVer, recordatoriosEnviar, recordatoriosConfigurar,
  usuariosVer, usuariosCrear, usuariosEditar, usuariosResetPassword, usuariosDarDeBaja,
}

abstract final class MatrizPermisos {
  static final Map<RolUsuario, Set<Permiso>> _matriz = {
    RolUsuario.administrador: Permiso.values.toSet(),
    RolUsuario.veterinario: {
      Permiso.clientesVer, Permiso.clientesCrear, Permiso.clientesEditar,
      Permiso.mascotasVer, Permiso.mascotasCrear, Permiso.mascotasEditar,
      Permiso.mascotasDarDeBaja, Permiso.mascotasReactivar,
      Permiso.historiaClinicaVer, Permiso.historiaClinicaCrear,
      Permiso.historiaClinicaEditar, Permiso.historiaClinicaExportar,
      Permiso.turnosVer, Permiso.turnosCrear, Permiso.turnosReprogramar,
      Permiso.turnosCancelar, Permiso.turnosCambiarEstado,
      Permiso.turnosGestionarListaEspera,
      Permiso.recordatoriosVer, Permiso.recordatoriosEnviar,
    },
    RolUsuario.recepcionista: {
      Permiso.clientesVer, Permiso.clientesCrear, Permiso.clientesEditar,
      Permiso.mascotasVer, Permiso.mascotasCrear,
      Permiso.turnosVer, Permiso.turnosCrear, Permiso.turnosReprogramar,
      Permiso.turnosCancelar, Permiso.turnosCambiarEstado,
      Permiso.turnosGestionarListaEspera,
      Permiso.recordatoriosVer, Permiso.recordatoriosEnviar,
    },
  };
  static Set<Permiso> de(RolUsuario rol) =>
      Set.unmodifiable(_matriz[rol] ?? const <Permiso>{});
  static bool puede(RolUsuario rol, Permiso permiso) => de(rol).contains(permiso);
}

class Usuario {
  final String id, nombre, email, salt, passwordHash;
  final RolUsuario rol;
  final bool activo;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;
}

class PasswordHasher {
  const PasswordHasher({this.iteraciones = 20000});
  final int iteraciones;
  String generarSalt();                       // 16 bytes Random.secure → base64Url
  String hashear(String password, String salt); // SHA-256(salt+password) × N
  bool verificar(String password, String salt, String hash); // comparación XOR
}

abstract class IUsuariosRepository {
  bool get hayUsuarios;
  Future<List<Usuario>> getAll();
  Future<Usuario?> getById(String id);
  Future<Usuario?> getByEmail(String emailNormalizado);
  Future<void> save(Usuario usuario);
  Future<void> darDeBaja(String id);
  Future<int> contarActivosPorRol(RolUsuario rol);
}
```

Providers clave:

```dart
final sesionProvider = StateNotifierProvider<SesionNotifier, SesionState>(...);
final usuarioActualProvider = Provider<Usuario?>((ref) => ref.watch(sesionProvider).usuario);
final hayUsuariosProvider = Provider<bool>((ref) => ref.watch(sesionProvider).hayUsuarios);
final permisosProvider = Provider<Set<Permiso>>((ref) {
  final u = ref.watch(usuarioActualProvider);
  return (u == null || !u.activo) ? const {} : MatrizPermisos.de(u.rol);
});
final puedeProvider = Provider.family<bool, Permiso>(
  (ref, permiso) => ref.watch(permisosProvider).contains(permiso),
);
```

Guard y refresh:

```dart
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = GoRouterRefreshStream(ref.read(sesionProvider.notifier).stream);
  final router = GoRouter(
    initialLocation: '/mascotas',
    refreshListenable: refresh,
    redirect: (_, state) => resolverRedireccion(
      location: state.matchedLocation,
      hayUsuarios: ref.read(hayUsuariosProvider),
      usuario: ref.read(usuarioActualProvider),
    ),
    routes: [...construirRutas()],
  );
  ref.onDispose(() { refresh.dispose(); router.dispose(); });
  return router;
});
```

Reglas de `resolverRedireccion`:
1. Sin usuarios: `/bootstrap` permitido; el resto → `/bootstrap`.
2. Sin sesión: `/login` permitido; `/bootstrap` → `/login`; el resto → `/login`.
3. Con sesión: `/login` y `/bootstrap` → `/mascotas`.
4. `permisoDeRuta(location)` (patrones más específicos primero) y `!MatrizPermisos.puede(rol, permiso)` → `/sin-permisos`.

`UsuariosDao.hayUsuarios` usa `box.isEmpty` (sincrónico porque `openHiveDatabase()` ya corrió antes de `runApp`). `SesionNotifier` recibe ese booleano como estado inicial para que el primer redirect no dependa de un `FutureProvider`.

## Testing Strategy

| Layer | Qué probar | Enfoque |
|-------|------------|---------|
| Unit | Matriz exhaustiva (27 permisos × 3 roles) contra REQ-091 | Tabla de casos generada; Admin debe tener todos |
| Unit | `PasswordHasher`: determinismo, salts distintos, verificación, sin texto plano | `password_hasher_test.dart` |
| Unit | Login válido/inválido/inactivo/inexistente; bootstrap solo con 0 usuarios | Fakes de repo/hasher |
| Unit | Email duplicado, contraseña corta, autobaja, último administrador | Use cases con repo fake |
| Data | Round-trip `UsuarioCollection`, rol corrupto → recepcionista | Hive temporal |
| Data | DAO/repo: email normalizado, `hayUsuarios`, conteo por rol | `setUp`/`tearDown` de caja |
| State | `SesionNotifier`: login, logout, bootstrap, error | `ProviderContainer` |
| Router | Sin usuarios → `/bootstrap`; sin sesión → `/login`; deep links denegados → `/sin-permisos`; login → `/mascotas` | Overrides de `usuarioActualProvider`/`hayUsuariosProvider` |
| Widget | Login (error/loading), bootstrap, CRUD de usuarios, búsqueda y estados vacíos | `ProviderScope` + fakes |
| Widget | Nav por rol, tabs clínicas y acciones ocultas | Overrides de sesión por rol |
| Regression | Rutas existentes y tests de páginas con sesión de Administrador | `test/helpers/sesion_test_helpers.dart` |

## Migration / Rollout

Sin migración de datos: caja nueva `usuarios`, sin tocar mascotas, clientes, turnos, consultas ni recordatorios. El primer arranque sin usuarios deriva a `/bootstrap`; las instalaciones existentes no pierden datos. Regenerar `usuario_collection.g.dart` con `dart run build_runner build --delete-conflicting-outputs`. Rollback: revertir commits por rebanada y borrar la caja `usuarios`; al quitar el guard, la app vuelve a arrancar en `/mascotas`. Riesgo residual: Hive local no cifrado; el hash protege contraseñas, no la manipulación del archivo.

## Open Questions

- [ ] ¿Recepción debe ver historia clínica en modo lectura? (v1: no, para minimizar exposición de datos clínicos)
- [ ] ¿La baja de clientes debe quedar también para Veterinario? (v1: solo Administrador)
- [ ] ¿Sesión persistida entre reinicios? (v1: no; se evalúa "recordarme" cuando exista backend)
