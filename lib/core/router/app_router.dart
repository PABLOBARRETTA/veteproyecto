import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/router/route_permissions.dart';
import 'package:veteproyecto/features/configuracion/presentation/pages/configuracion_clinica_page.dart';
import 'package:veteproyecto/features/facturacion/presentation/pages/comprobantes_page.dart';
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
import 'package:veteproyecto/features/caja/presentation/pages/caja_page.dart';
import 'package:veteproyecto/features/cobros/presentation/pages/cobros_page.dart';
import 'package:veteproyecto/features/pedidos_proveedores/presentation/pages/pedido_proveedor_form_page.dart';
import 'package:veteproyecto/features/pedidos_proveedores/presentation/pages/pedidos_proveedores_page.dart';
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
import 'package:veteproyecto/features/usuarios/presentation/pages/recuperar_password_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/restablecer_password_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/sin_permisos_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/usuario_form_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/usuarios_page.dart';

/// Construye las rutas de la app (extraído para tests de matching/guardas).
List<RouteBase> construirRutas() {
  return [
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(
      path: '/recuperar-password',
      builder: (context, state) => const RecuperarPasswordPage(),
    ),
    GoRoute(
      path: '/restablecer-password',
      builder: (context, state) => const RestablecerPasswordPage(),
    ),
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
          path: '/pedidos-proveedores',
          builder: (context, state) => const PedidosProveedoresPage(),
          routes: [
            GoRoute(
              path: 'nuevo',
              builder: (context, state) => const PedidoProveedorFormPage(),
            ),
            GoRoute(
              path: ':id/editar',
              builder: (context, state) =>
                  PedidoProveedorFormPage(pedidoId: state.pathParameters['id']),
            ),
          ],
        ),
        GoRoute(
          path: '/ventas/nueva',
          builder: (context, state) => const NuevaVentaPage(),
        ),
        GoRoute(
          path: '/cobros',
          builder: (context, state) => const CobrosPage(),
        ),
        GoRoute(
          path: '/caja',
          builder: (context, state) => const CajaPage(),
        ),
        GoRoute(
          path: '/reportes',
          builder: (context, state) => const ReportesPage(),
          routes: [
            GoRoute(
              path: 'comprobantes',
              builder: (context, state) => const ComprobantesPage(),
            ),
          ],
        ),
        GoRoute(
          path: '/consultas/nueva',
          builder: (context, state) {
            final params = state.uri.queryParameters;
            final extra = state.extra;
            final mascotaId =
                extra is String ? extra : params['mascotaId'] ?? '';
            return ConsultaFormPage(
              mascotaId: mascotaId,
              turnoId: params['turnoId'],
              propietarioId: params['propietarioId'],
              veterinarioId: params['veterinarioId'],
            );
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
        GoRoute(
          path: '/configuracion',
          builder: (context, state) => const ConfiguracionClinicaPage(),
        ),
      ],
    ),
  ];
}

/// Rutas accesibles sin una sesión de negocio: login y recuperación de
/// contraseña (que usa una sesión temporal de Supabase).
const Set<String> _rutasPublicasSinSesion = {
  '/login',
  '/recuperar-password',
  '/restablecer-password',
};

/// Redirección global según sesión, bootstrap y permisos (REQ-063/064/093).
String? resolverRedireccion({
  required String location,
  required bool hayUsuarios,
  required Usuario? usuario,
  bool recuperacionPassword = false,
}) {
  final path = Uri.parse(location).path;

  // 0. Flujo de recuperación de contraseña: se fuerza la pantalla de
  //    restablecimiento aunque no haya una sesión de negocio abierta, porque
  //    Supabase maneja una sesión temporal de recuperación.
  if (recuperacionPassword) {
    return path == '/restablecer-password' ? null : '/restablecer-password';
  }

  // 1. Sin usuarios: bootstrap permitido; el resto → /bootstrap.
  if (!hayUsuarios) {
    return path == '/bootstrap' ? null : '/bootstrap';
  }

  // 2. Sin sesión: se permiten las rutas públicas; el resto → /login.
  if (usuario == null) {
    if (_rutasPublicasSinSesion.contains(path)) return null;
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
  final refresh =
      GoRouterRefreshStream(ref.read(sesionProvider.notifier).stream);
  final router = GoRouter(
    initialLocation: '/mascotas',
    refreshListenable: refresh,
    redirect: (_, state) => resolverRedireccion(
      location: state.matchedLocation,
      hayUsuarios: ref.read(hayUsuariosProvider),
      usuario: ref.read(usuarioActualProvider),
      recuperacionPassword: ref.read(sesionProvider).recuperacionPassword,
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
      route: '/pedidos-proveedores',
      label: 'Pedidos',
      icon: Icons.local_shipping_outlined,
      selectedIcon: Icons.local_shipping,
    ),
    _NavItem(
      route: '/ventas/nueva',
      label: 'Vender',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale,
    ),
    _NavItem(
      route: '/cobros',
      label: 'Cobros',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
    _NavItem(
      route: '/caja',
      label: 'Caja',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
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
    _NavItem(
      route: '/configuracion',
      label: 'Configuración',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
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
      case '/pedidos-proveedores':
        return MatrizPermisos.puede(rol, Permiso.pedidosProveedorVer);
      case '/ventas/nueva':
        return MatrizPermisos.puede(rol, Permiso.ventasCrear);
      case '/cobros':
        return MatrizPermisos.puede(rol, Permiso.cobrosVer);
      case '/caja':
        return MatrizPermisos.puede(rol, Permiso.cajaVer);
      case '/reportes':
        return MatrizPermisos.puede(rol, Permiso.reportesVer);
      case '/usuarios':
        return MatrizPermisos.puede(rol, Permiso.usuariosVer);
      case '/configuracion':
        return MatrizPermisos.puede(rol, Permiso.configuracionGestionar);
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

  Widget _badgeIcon(String clave, IconData icon, int cantidad, {Color? color}) {
    return Badge(
      key: Key(clave),
      isLabelVisible: cantidad > 0,
      label: Text('$cantidad'),
      child: Icon(icon, color: color),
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
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            _DesktopSidebar(
              items: items,
              selectedIndex: selected,
              badgeCount: badgeCount,
              usuario: usuario,
              onSelect: (i) => context.go(items[i].route),
              onLogout: () => ref.read(sesionProvider.notifier).logout(),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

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

class _DesktopSidebar extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final int badgeCount;
  final Usuario? usuario;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  const _DesktopSidebar({
    required this.items,
    required this.selectedIndex,
    required this.badgeCount,
    required this.usuario,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0A2540);
    const accent = Color(0xFF00B4D8);

    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: primary,
        boxShadow: [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 12,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Image.asset(
                      'assets/images/logovet.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'puntoVet',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Gestión veterinaria',
                          style: TextStyle(
                            color: Color(0xFF9FB3C8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Divider(color: Color(0xFF1E3A57), height: 1),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = index == selectedIndex;
                  final iconData =
                      selected ? (item.selectedIcon ?? item.icon) : item.icon;
                  final iconWidget = item.conBadge
                      ? Badge(
                          key: Key(
                            selected
                                ? 'badge_recordatorios_activo'
                                : 'badge_recordatorios',
                          ),
                          isLabelVisible: badgeCount > 0,
                          label: Text('$badgeCount'),
                          child: Icon(
                            iconData,
                            color: selected ? accent : const Color(0xFFB7C9DA),
                            size: 22,
                          ),
                        )
                      : Icon(
                          iconData,
                          color: selected ? accent : const Color(0xFFB7C9DA),
                          size: 22,
                        );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: selected
                          ? accent.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onSelect(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              iconWidget,
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFFD3DFEA),
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              if (selected)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Divider(color: Color(0xFF1E3A57), height: 1),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: accent.withValues(alpha: 0.2),
                    child: Text(
                      (usuario?.nombre.isNotEmpty == true
                              ? usuario!.nombre[0]
                              : 'U')
                          .toUpperCase(),
                      style: const TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      usuario?.nombre ?? 'Usuario',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('cerrar_sesion'),
                    icon: const Icon(Icons.logout, color: Color(0xFFB7C9DA)),
                    tooltip: 'Cerrar sesión',
                    onPressed: onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
