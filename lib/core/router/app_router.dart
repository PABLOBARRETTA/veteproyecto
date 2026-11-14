import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascota_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascota_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascotas_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietarios_page.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/presentation/pages/configuracion_recordatorios_page.dart';
import 'package:veteproyecto/features/recordatorios/presentation/pages/recordatorios_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_detail_page.dart';

final appRouter = GoRouter(
  initialLocation: '/mascotas',
  routes: [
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
          path: '/consultas/nueva',
          builder: (context, state) {
            final mascotaId = state.extra as String;
            return ConsultaFormPage(mascotaId: mascotaId);
          },
        ),
      ],
    ),
  ],
);

class HomeShell extends ConsumerStatefulWidget {
  final Widget child;
  const HomeShell({super.key, required this.child});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _selectedIndex = 0;

  static const _routes = [
    '/mascotas',
    '/propietarios',
    '/agenda',
    '/recordatorios',
  ];

  Widget _badgeIcon(String clave, IconData icon, int cantidad) {
    return Badge(
      key: Key(clave),
      isLabelVisible: cantidad > 0,
      label: Text('$cantidad'),
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badgeCount = ref.watch(badgeCountProvider);

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) {
          setState(() => _selectedIndex = i);
          GoRouter.of(context).go(_routes[i]);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.pets),
            label: 'Mascotas',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people),
            label: 'Propietarios',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_today),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: _badgeIcon(
              'badge_recordatorios',
              Icons.notifications_outlined,
              badgeCount,
            ),
            selectedIcon: _badgeIcon(
              'badge_recordatorios_activo',
              Icons.notifications,
              badgeCount,
            ),
            label: 'Recordatorios',
          ),
        ],
      ),
    );
  }
}
