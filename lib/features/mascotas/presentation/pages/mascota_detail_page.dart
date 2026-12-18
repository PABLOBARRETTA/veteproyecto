import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/historia_clinica_page.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/desparasitacion_tab.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/vacunacion_tab.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/mascota_detail_header.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/mascota_info_card.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

/// Page that displays detailed information about a specific pet.
class MascotaDetailPage extends ConsumerWidget {
  final String mascotaId;

  const MascotaDetailPage({super.key, required this.mascotaId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascotaAsync = ref.watch(mascotaByIdProvider(mascotaId));
    final puedeEditarMascota = ref.watch(puedeProvider(Permiso.mascotasEditar));
    final puedeDarDeBajaMascota =
        ref.watch(puedeProvider(Permiso.mascotasDarDeBaja));
    final puedeReactivarMascota =
        ref.watch(puedeProvider(Permiso.mascotasReactivar));
    final puedeVerHistoriaClinica =
        ref.watch(puedeProvider(Permiso.historiaClinicaVer));

    return mascotaAsync.when(
      loading: () => Scaffold(
        appBar: const VeteAppBar(
          title: 'Cargando...',
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const VeteAppBar(
          title: 'Error',
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error al cargar mascota: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Volver'),
              ),
            ],
          ),
        ),
      ),
      data: (mascota) {
        if (mascota == null) {
          return Scaffold(
            appBar: const VeteAppBar(
              title: 'No encontrada',
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Mascota no encontrada'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Volver'),
                  ),
                ],
              ),
            ),
          );
        }

        final menuItems = <PopupMenuEntry<String>>[
          if (puedeEditarMascota)
            const PopupMenuItem(
              value: 'editar',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined),
                  SizedBox(width: 8),
                  Text('Editar'),
                ],
              ),
            ),
          if (mascota.estado && puedeDarDeBajaMascota)
            const PopupMenuItem(
              value: 'dar_baja',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Dar de baja'),
                ],
              ),
            )
          else if (!mascota.estado && puedeReactivarMascota)
            const PopupMenuItem(
              value: 'reactivar',
              child: Row(
                children: [
                  Icon(Icons.restore),
                  SizedBox(width: 8),
                  Text('Reactivar'),
                ],
              ),
            ),
        ];

        final tabs = <Tab>[
          const Tab(text: 'Información'),
          if (puedeVerHistoriaClinica) ...const [
            Tab(text: 'Historia Clínica'),
            Tab(text: 'Vacunación'),
            Tab(text: 'Desparasitaciones'),
          ],
        ];
        final tabViews = <Widget>[
          SingleChildScrollView(
            child: Column(
              children: [
                MascotaInfoCard(
                  title: 'Datos generales',
                  rows: [
                    InfoRow(
                      label: 'Raza',
                      value: mascota.raza ?? 'Sin especificar',
                    ),
                    InfoRow(
                      label: 'Sexo',
                      value: _formatSexo(mascota.sexo.name),
                    ),
                    InfoRow(
                      label: 'Fecha nacimiento',
                      value: mascota.fechaNacimiento != null
                          ? '${DateFormatters.formatDate(mascota.fechaNacimiento!)} (${_calcularEdad(mascota.fechaNacimiento)})'
                          : 'Sin datos',
                    ),
                    InfoRow(
                      label: 'Peso',
                      value: mascota.peso != null
                          ? '${mascota.peso!.toStringAsFixed(2)} kg'
                          : 'Sin datos',
                    ),
                  ],
                ),
                MascotaInfoCard(
                  title: 'Registro',
                  rows: [
                    InfoRow(
                      label: 'Fecha de alta',
                      value: DateFormatters.formatDate(mascota.fechaAlta),
                    ),
                    if (mascota.fechaBaja != null)
                      InfoRow(
                        label: 'Fecha de baja',
                        value: DateFormatters.formatDate(mascota.fechaBaja!),
                      ),
                  ],
                ),
                _PropietarioSection(
                  propietarioId: mascota.propietarioId,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          if (puedeVerHistoriaClinica) ...[
            HistoriaClinicaPage(
              mascotaId: mascota.id,
            ),
            VacunacionTab(
              mascotaId: mascota.id,
            ),
            DesparasitacionTab(
              mascotaId: mascota.id,
            ),
          ],
        ];

        return Scaffold(
          appBar: VeteAppBar(
            title: mascota.nombre,
            actions: [
              if (menuItems.isNotEmpty)
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    Permiso? permiso;
                    if (value == 'editar') {
                      permiso = Permiso.mascotasEditar;
                    } else if (value == 'dar_baja') {
                      permiso = Permiso.mascotasDarDeBaja;
                    } else if (value == 'reactivar') {
                      permiso = Permiso.mascotasReactivar;
                    }
                    if (permiso == null) return;

                    await ejecutarConPermiso(
                      context: context,
                      puede: ref.read(puedeProvider(permiso)),
                      accion: () async {
                        if (value == 'editar') {
                          context.push('/mascotas/${mascota.id}/editar');
                        } else if (value == 'dar_baja') {
                          final confirmed =
                              await _showConfirmDialog(context, mascota);
                          if (confirmed == true && context.mounted) {
                            await _darDeBaja(ref, context, mascota);
                          }
                        } else if (value == 'reactivar') {
                          await _reactivar(ref, context, mascota);
                        }
                      },
                    );
                  },
                  itemBuilder: (context) => menuItems,
                ),
            ],
          ),
          body: DefaultTabController(
            length: tabs.length,
            child: Column(
              children: [
                MascotaDetailHeader(mascota: mascota),
                if (tabs.length > 1)
                  TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: tabs,
                  ),
                Expanded(
                  child: tabs.length == 1
                      ? tabViews.first
                      : TabBarView(
                          children: tabViews,
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _calcularEdad(DateTime? fecha) {
    if (fecha == null) return 'Sin datos';
    final hoy = DateTime.now();
    int anios = hoy.year - fecha.year;
    if (hoy.month < fecha.month ||
        (hoy.month == fecha.month && hoy.day < fecha.day)) {
      anios--;
    }
    return '$anios año${anios == 1 ? "" : "s"}';
  }

  String _formatSexo(String sexo) {
    switch (sexo.toLowerCase()) {
      case 'macho':
        return 'Macho';
      case 'hembra':
        return 'Hembra';
      default:
        return sexo;
    }
  }

  Future<bool?> _showConfirmDialog(BuildContext context, Mascota mascota) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar baja'),
        content: Text(
          '¿Está seguro que desea dar de baja a ${mascota.nombre}? Esta acción se puede revertir desde la gestión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Dar de baja'),
          ),
        ],
      ),
    );
  }

  Future<void> _darDeBaja(
      WidgetRef ref, BuildContext context, Mascota mascota) async {
    try {
      final deleteUseCase = ref.read(deleteMascotaUseCaseProvider);
      final success = await deleteUseCase.call(mascota.id);

      if (context.mounted) {
        if (success) {
          ref.invalidate(mascotasListProvider);
          ref.invalidate(mascotasSearchProvider);
          ref.invalidate(mascotasPagedProvider);
          ref.invalidate(mascotaByIdProvider(mascota.id));
          ref.invalidate(
            mascotasByPropietarioIdProvider(mascota.propietarioId),
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mascota dada de baja correctamente'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al dar de baja la mascota'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _reactivar(
    WidgetRef ref,
    BuildContext context,
    Mascota mascota,
  ) async {
    try {
      final reactivateUseCase = ref.read(reactivateMascotaUseCaseProvider);
      final success = await reactivateUseCase.call(mascota.id);

      if (context.mounted) {
        if (success) {
          ref.invalidate(mascotasListProvider);
          ref.invalidate(mascotasSearchProvider);
          ref.invalidate(mascotasPagedProvider);
          ref.invalidate(mascotaByIdProvider(mascota.id));
          ref.invalidate(
            mascotasByPropietarioIdProvider(mascota.propietarioId),
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mascota reactivada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al reactivar la mascota'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

/// Read-only owner section for the mascota detail view (REQ-018).
class _PropietarioSection extends ConsumerWidget {
  final String propietarioId;

  const _PropietarioSection({required this.propietarioId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietarioAsync =
        ref.watch(getPropietarioByIdProvider(propietarioId));

    return propietarioAsync.when(
      loading: () => const MascotaInfoCard(
        title: 'Cliente',
        rows: [
          InfoRow(label: 'Estado', value: 'Cargando datos del cliente...'),
        ],
      ),
      error: (_, __) => const MascotaInfoCard(
        title: 'Cliente',
        rows: [
          InfoRow(
            label: 'Estado',
            value: 'Información de cliente no disponible',
          ),
        ],
      ),
      data: (propietario) {
        if (propietario == null) {
          return const MascotaInfoCard(
            title: 'Cliente',
            rows: [
              InfoRow(
                label: 'Estado',
                value: 'Información de cliente no disponible',
              ),
            ],
          );
        }

        return Column(
          children: [
            MascotaInfoCard(
              title: 'Cliente',
              rows: [
                InfoRow(
                  label: 'Nombre completo',
                  value: '${propietario.nombre} ${propietario.apellido}',
                ),
                InfoRow(label: 'DNI', value: propietario.dni ?? 'Sin datos'),
                InfoRow(label: 'Teléfono', value: propietario.telefono),
                InfoRow(
                    label: 'Email', value: propietario.email ?? 'Sin datos'),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () =>
                      context.push('/propietarios/${propietario.id}'),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Ver perfil completo'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
