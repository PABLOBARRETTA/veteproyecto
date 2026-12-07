import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/router/route_permissions.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/inventario/presentation/pages/inventario_page.dart';
import 'package:veteproyecto/features/inventario/presentation/pages/nueva_venta_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascota_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascota_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascotas_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietarios_page.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/presentation/pages/configuracion_recordatorios_page.dart';
import 'package:veteproyecto/features/recordatorios/presentation/pages/recordatorios_page.dart';
import 'package:veteproyecto/features/reportes/presentation/pages/reportes_page.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_detail_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/veterinario_form_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/veterinarios_page.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/roles/matriz_permisos.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/bootstrap_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/login_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/sin_permisos_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/usuario_form_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/usuarios_page.dart';

/// Construye las rutas de la app (extraído para tests de matching/guardas).
List<RouteBase> construirRutas() {
  return [
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(
      path: '/bootstrap',
      builder: (context, state) => const BootstrapPage(),
    ),
    GoRoute(
      path: '/sin-permisos',
      builder: (context, state) => const SinPermisosPage(),
    ),
    ShellRoute(
      builder: (context, state, child) => HomeShell(child: child),
      routes: [
        GoRoute(
          path: '/mascotas',
          builder: (context, state) => const MascotasPage(),
          routes: [
            GoRoute(
              path: 'nueva',
              builder: (context, state) => const MascotaFormPage(),
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return MascotaDetailPage(mascotaId: id);
              },
              routes: [
                GoRoute(
                  path: 'editar',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return MascotaFormPage(mascotaId: id);
                  },
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/propietarios',
          builder: (context, state) => const PropietariosPage(),
          routes: [
            GoRoute(
              path: 'nuevo',
              builder: (context, state) => const PropietarioFormPage(),
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return PropietarioDetailPage(id: id);
              },
              routes: [
                GoRoute(
                  path: 'editar',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return PropietarioFormPage(propietarioId: id);
                  },
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/agenda',
          builder: (context, state) => const AgendaPage(),
          routes: [
            GoRoute(
              path: 'veterinarios',
              builder: (context, state) => const VeterinariosPage(),
              routes: [
                GoRoute(
                  path: 'nuevo',
                  builder: (context, state) => const VeterinarioFormPage(),
                ),
                GoRoute(
                  path: ':id/editar',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    final extra = state.extra;
                    return VeterinarioFormPage(
                      veterinarioId: id,
                      initialVeterinario: extra is Veterinario ? extra : null,
                    );
                  },
                ),
              ],
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return TurnoDetailPage(turnoId: id);
              },
            ),
          ],
        ),
        GoRoute(
          path: '/recordatorios',
          builder: (context, state) => const RecordatoriosPage(),
          routes: [
            GoRoute(
              path: 'configuracion',
              builder: (context, state) =>
                  const ConfiguracionRecordatoriosPage(),
            ),
          ],
        ),
        GoRoute(
          path: '/inventario',
          builder: (context, state) => const InventarioPage(),
        ),
        GoRoute(
          path: '/ventas/nueva',
          builder: (context, state) => const NuevaVentaPage(),
        ),
        GoRoute(
          path: '/reportes',
          builder: (context, state) => const ReportesPage(),
        ),
        GoRoute(
          path: '/consultas/nueva',
          builder: (context, state) {
            final mascotaId = state.extra as String;
            return ConsultaFormPage(mascotaId: mascotaId);
          },
        ),
        GoRoute(
          path: '/usuarios',
          builder: (context, state) => const UsuariosPage(),
          routes: [
            GoRoute(
              path: 'nuevo',
              builder: (context, state) => const UsuarioFormPage(),
            ),
            GoRoute(
              path: ':id/editar',
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                final extra = state.extra;
                return UsuarioFormPage(
                  usuarioId: id,
                  initialUsuario: extra is Usuario ? extra : null,
                );
              },
            ),
          ],
        ),
      ],
    ),
  ];
}

/// Redirección global según sesión, bootstrap y permisos (REQ-063/064/093).
String? resolverRedireccion({
  required String location,
  required bool hayUsuarios,
  required Usuario? usuario,
}) {
  final path = Uri.parse(location).path;

  // 1. Sin usuarios: bootstrap permitido; el resto → /bootstrap.
  if (!hayUsuarios) {
    return path == '/bootstrap' ? null : '/bootstrap';
  }

  // 2. Sin sesión: /login permitido; /bootstrap → /login; resto → /login.
  if (usuario == null) {
    if (path == '/login') return null;
    if (path == '/bootstrap') return '/login';
    return '/login';
  }

  // 3. Con sesión: /login y /bootstrap → /mascotas.
  if (path == '/login' || path == '/bootstrap') {
    return '/mascotas';
  }

  // /sin-permisos requiere sesión activa (permitido).
  if (path == '/sin-permisos') return null;

  // 4. Permiso por ruta.
  final permiso = permisoDeRuta(path);
  if (permiso == null) return null;
  if (!MatrizPermisos.puede(usuario.rol, permiso)) {
    return '/sin-permisos';
  }

  return null;
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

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
    routes: construirRutas(),
  );
  ref.onDispose(() {
    refresh.dispose();
    router.dispose();
  });
  return router;
});

/// Compatibilidad: router basado en providers (sin overrides usa defaults).
final GoRouter appRouter = GoRouter(
  initialLocation: '/mascotas',
  routes: construirRutas(),
);

class _NavItem {
  final String route;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final bool conBadge;

  const _NavItem({
    required this.route,
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.conBadge = false,
  });
}

class HomeShell extends ConsumerWidget {
  final Widget child;
  const HomeShell({super.key, required this.child});

  static const _items = <_NavItem>[
    _NavItem(route: '/mascotas', label: 'Mascotas', icon: Icons.pets),
    _NavItem(route: '/propietarios', label: 'Clientes', icon: Icons.people),
    _NavItem(
      route: '/agenda',
      label: 'Agenda',
      icon: Icons.calendar_today,
    ),
    _NavItem(
      route: '/recordatorios',
      label: 'Recordatorios',
      icon: Icons.notifications_outlined,
      selectedIcon: Icons.notifications,
      conBadge: true,
    ),
    _NavItem(
      route: '/inventario',
      label: 'Inventario',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
    ),
    _NavItem(
      route: '/ventas/nueva',
      label: 'Vender',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale,
    ),
    _NavItem(
      route: '/reportes',
      label: 'Reportes',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
    ),
    _NavItem(
      route: '/usuarios',
      label: 'Usuarios',
      icon: Icons.manage_accounts_outlined,
      selectedIcon: Icons.manage_accounts,
    ),
  ];

  bool _visible(_NavItem item, RolUsuario? rol) {
    if (rol == null) return false;
    switch (item.route) {
      case '/mascotas':
        return MatrizPermisos.puede(rol, Permiso.mascotasVer);
      case '/propietarios':
        return MatrizPermisos.puede(rol, Permiso.clientesVer);
      case '/agenda':
        return MatrizPermisos.puede(rol, Permiso.turnosVer);
      case '/recordatorios':
        return MatrizPermisos.puede(rol, Permiso.recordatoriosVer);
      case '/inventario':
        return MatrizPermisos.puede(rol, Permiso.inventarioVer);
      case '/ventas/nueva':
        return MatrizPermisos.puede(rol, Permiso.ventasCrear);
      case '/reportes':
        return MatrizPermisos.puede(rol, Permiso.reportesVer);
      case '/usuarios':
        return MatrizPermisos.puede(rol, Permiso.usuariosVer);
      default:
        return false;
    }
  }

  int _selectedIndex(List<_NavItem> items, String location) {
    var idx = 0;
    for (var i = 0; i < items.length; i++) {
      if (location == items[i].route ||
          location.startsWith('${items[i].route}/')) {
        idx = i;
      }
    }
    return idx;
  }

  Widget _badgeIcon(String clave, IconData icon, int cantidad) {
    return Badge(
      key: Key(clave),
      isLabelVisible: cantidad > 0,
      label: Text('$cantidad'),
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badgeCount = ref.watch(badgeCountProvider);
    final usuario = ref.watch(usuarioActualProvider);
    final items = _items.where((i) => _visible(i, usuario?.rol)).toList();
    if (items.isEmpty) {
      return Scaffold(body: child);
    }

    final location = GoRouterState.of(context).uri.path;
    final selected = _selectedIndex(items, location);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Vete'),
        actions: [
          IconButton(
            key: const Key('cerrar_sesion'),
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(sesionProvider.notifier).logout(),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        labelBehavior: items.length > 5
            ? NavigationDestinationLabelBehavior.onlyShowSelected
            : NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => context.go(items[i].route),
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: item.conBadge
                  ? _badgeIcon(
                      'badge_recordatorios',
                      item.icon,
                      badgeCount,
                    )
                  : Icon(item.icon),
              selectedIcon: item.selectedIcon == null && !item.conBadge
                  ? null
                  : item.conBadge
                      ? _badgeIcon(
                          'badge_recordatorios_activo',
                          item.selectedIcon ?? item.icon,
                          badgeCount,
                        )
                      : Icon(item.selectedIcon!),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

