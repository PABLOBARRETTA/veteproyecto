import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/historial_visitas_card.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/mascota_info_card.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

/// Page that displays detailed information about a specific propietario.
class PropietarioDetailPage extends ConsumerWidget {
  final String id;

  const PropietarioDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final propietarioAsync = ref.watch(getPropietarioByIdProvider(id));
    final puedeEditarCliente = ref.watch(puedeProvider(Permiso.clientesEditar));
    final puedeDarDeBajaCliente =
        ref.watch(puedeProvider(Permiso.clientesDarDeBaja));

    final propietario = propietarioAsync.valueOrNull;

    final menuItems = <PopupMenuEntry<String>>[
      if (puedeEditarCliente)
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
      if (propietario != null && propietario.estado && puedeDarDeBajaCliente)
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
      else if (propietario != null && !propietario.estado && puedeEditarCliente)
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

    return Scaffold(
      appBar: VeteAppBar(
        title: 'Detalle Cliente',
        showLogo: true,
        actions: [
          if (propietario != null && menuItems.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (value) async {
                Permiso? permiso;
                if (value == 'editar' || value == 'reactivar') {
                  permiso = Permiso.clientesEditar;
                } else if (value == 'dar_baja') {
                  permiso = Permiso.clientesDarDeBaja;
                }
                if (permiso == null) return;

                await ejecutarConPermiso(
                  context: context,
                  puede: ref.read(puedeProvider(permiso)),
                  accion: () async {
                    if (value == 'editar') {
                      context.push('/propietarios/${propietario.id}/editar');
                    } else if (value == 'dar_baja') {
                      final confirmed =
                          await _showConfirmDialog(context, propietario);
                      if (confirmed == true && context.mounted) {
                        await _darDeBaja(ref, context, propietario);
                      }
                    } else if (value == 'reactivar') {
                      await _reactivar(ref, context, propietario);
                    }
                  },
                );
              },
              itemBuilder: (context) => menuItems,
            ),
        ],
      ),
      body: propietarioAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(
            color: colors.accent,
          ),
        ),
        error: (error, stack) => _ErrorView(
          message: 'Error al cargar cliente',
          onRetry: () => ref.invalidate(getPropietarioByIdProvider(id)),
        ),
        data: (propietario) {
          if (propietario == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 64, color: Colors.grey),
                  SizedBox(height: VeteSpacing.lg),
                  const Text('Cliente no encontrado'),
                  SizedBox(height: VeteSpacing.lg),
                  ElevatedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Volver'),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(VeteSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _EstadoChip(propietario: propietario),
                SizedBox(height: VeteSpacing.md),
                _DatosPersonalesCard(propietario: propietario),
                SizedBox(height: VeteSpacing.lg),
                _MascotasAsociadasCard(
                  propietarioId: id,
                ),
                SizedBox(height: VeteSpacing.lg),
                HistorialVisitasCard(propietarioId: id),
                SizedBox(height: VeteSpacing.lg),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<bool?> _showConfirmDialog(
    BuildContext context,
    Propietario propietario,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar baja'),
        content: Text(
          '¿Está seguro que desea dar de baja a '
          '${propietario.nombre} ${propietario.apellido}? '
          'Esta acción se puede revertir desde la gestión.',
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
    WidgetRef ref,
    BuildContext context,
    Propietario propietario,
  ) async {
    try {
      final deleteUseCase = ref.read(deletePropietarioUseCaseProvider);
      final success = await deleteUseCase.call(propietario.id);

      if (context.mounted) {
        if (success) {
          invalidatePropietariosProviders(
            ref.invalidate,
            propietarioId: propietario.id,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente dado de baja correctamente'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al dar de baja el cliente'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } on PropietarioValidationException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
          ),
        );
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
    Propietario propietario,
  ) async {
    try {
      final reactivateUseCase = ref.read(reactivatePropietarioUseCaseProvider);
      final success = await reactivateUseCase.call(propietario.id);

      if (context.mounted) {
        if (success) {
          invalidatePropietariosProviders(
            ref.invalidate,
            propietarioId: propietario.id,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente reactivado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al reactivar el cliente'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } on PropietarioValidationException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
          ),
        );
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

/// Chip semántico con el estado del propietario (REQ-003/004).
class _EstadoChip extends StatelessWidget {
  final Propietario propietario;

  const _EstadoChip({required this.propietario});

  @override
  Widget build(BuildContext context) {
    return VeteChip(
      key: const Key('propietario-estado-chip'),
      label: propietario.estado ? 'Activo' : 'Inactivo',
      type: propietario.estado ? ChipType.success : ChipType.error,
    );
  }
}

/// Widget to display error state with retry button
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: colors.error,
          ),
          SizedBox(height: VeteSpacing.lg),
          Text(
            message,
            style: TextStyle(
              color: colors.error,
              fontSize: 16,
            ),
          ),
          SizedBox(height: VeteSpacing.lg),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

/// Card displaying propietario personal data
class _DatosPersonalesCard extends StatelessWidget {
  final Propietario propietario;

  const _DatosPersonalesCard({required this.propietario});

  @override
  Widget build(BuildContext context) {
    return MascotaInfoCard(
      title: 'Datos Personales',
      rows: [
        InfoRow(
          label: 'Nombre Completo',
          value: '${propietario.nombre} ${propietario.apellido}',
        ),
        InfoRow(
          label: 'DNI',
          value: propietario.dni ?? 'Sin datos',
        ),
        InfoRow(
          label: 'Teléfono',
          value: propietario.telefono,
        ),
        InfoRow(
          label: 'Email',
          value: propietario.email ?? 'Sin datos',
        ),
        InfoRow(
          label: 'Dirección',
          value: propietario.direccion ?? 'Sin datos',
        ),
        InfoRow(
          label: 'CUIT',
          value: propietario.cuit ?? 'Sin datos',
        ),
        InfoRow(
          label: 'Condición frente al IVA',
          value: propietario.condicionIva?.displayName ?? 'Sin datos',
        ),
        InfoRow(
          label: 'Fecha de alta',
          value: DateFormatters.formatDate(propietario.fechaAlta),
        ),
        if (propietario.fechaBaja != null)
          InfoRow(
            label: 'Fecha de baja',
            value: DateFormatters.formatDate(propietario.fechaBaja!),
          ),
      ],
    );
  }
}

/// Card displaying associated mascotas
class _MascotasAsociadasCard extends ConsumerWidget {
  final String propietarioId;

  const _MascotasAsociadasCard({required this.propietarioId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final mascotasAsync =
        ref.watch(mascotasByPropietarioIdProvider(propietarioId));

    return VeteCard(
      child: Padding(
        padding: EdgeInsets.all(VeteSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Mascotas Asociadas',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: VeteSpacing.md),

            // AsyncValue handler
            mascotasAsync.when(
              loading: () => Center(
                child: Padding(
                  padding: EdgeInsets.all(VeteSpacing.lg),
                  child: CircularProgressIndicator(
                    color: colors.accent,
                  ),
                ),
              ),
              error: (error, _) => _ErrorView(
                message: 'Error al cargar mascotas',
                onRetry: () => ref.invalidate(
                  mascotasByPropietarioIdProvider(propietarioId),
                ),
              ),
              data: (mascotas) {
                if (mascotas.isEmpty) {
                  return const _EmptyState();
                }
                return _MascotasList(mascotas: mascotas);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget to display empty state when no mascotas
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return Padding(
      padding: EdgeInsets.all(VeteSpacing.xl),
      child: Column(
        children: [
          Icon(
            Icons.pets_outlined,
            size: 64,
            color: colors.textSecondary,
          ),
          SizedBox(height: VeteSpacing.md),
          Text(
            'Sin mascotas asociadas',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget to display list of mascotas
class _MascotasList extends StatelessWidget {
  final List<Mascota> mascotas;

  const _MascotasList({required this.mascotas});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: mascotas.length,
      separatorBuilder: (context, index) => Divider(
        color: colors.divider,
        height: 1,
      ),
      itemBuilder: (context, index) {
        final mascota = mascotas[index];
        return ListTile(
          onTap: () => context.push('/mascotas/${mascota.id}'),
          leading: CircleAvatar(
            backgroundColor: colors.surface,
            backgroundImage: (mascota.foto?.startsWith('http') ?? false)
                ? NetworkImage(mascota.foto!)
                : null,
            child: !(mascota.foto?.startsWith('http') ?? false)
                ? Icon(Icons.pets, color: colors.textSecondary)
                : null,
          ),
          title: Text(mascota.nombre),
          subtitle: Text(mascota.especie.name),
          trailing: VeteChip(
            label: mascota.estado ? 'Activo' : 'Dado de baja',
            type: mascota.estado ? ChipType.success : ChipType.error,
          ),
        );
      },
    );
  }
}
