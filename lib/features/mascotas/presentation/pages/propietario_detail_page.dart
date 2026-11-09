import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/mascota_info_card.dart';

/// Page that displays detailed information about a specific propietario.
class PropietarioDetailPage extends ConsumerWidget {
  final String id;

  const PropietarioDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietarioAsync = ref.watch(getPropietarioByIdProvider(id));

    return Scaffold(
      appBar: const VeteAppBar(
        title: 'Detalle Propietario',
        showLogo: true,
      ),
      body: propietarioAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(
            color: VeteColors.dark().accent,
          ),
        ),
        error: (error, stack) => _ErrorView(
          message: 'Error al cargar propietario',
          onRetry: () => ref.invalidate(getPropietarioByIdProvider(id)),
        ),
        data: (propietario) {
          if (propietario == null) {
            return const Center(child: Text('Propietario no encontrado'));
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(VeteSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DatosPersonalesCard(propietario: propietario),
                SizedBox(height: VeteSpacing.lg),
                _MascotasAsociadasCard(
                  propietarioId: id,
                ),
              ],
            ),
          );
        },
      ),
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: VeteColors.dark().error,
          ),
          SizedBox(height: VeteSpacing.lg),
          Text(
            message,
            style: TextStyle(
              color: VeteColors.dark().error,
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
    final mascotasAsync = ref.watch(mascotasByPropietarioIdProvider(propietarioId));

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
                    color: VeteColors.dark().accent,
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
    return Padding(
      padding: EdgeInsets.all(VeteSpacing.xl),
      child: Column(
        children: [
          Icon(
            Icons.pets_outlined,
            size: 64,
            color: VeteColors.dark().textSecondary,
          ),
          SizedBox(height: VeteSpacing.md),
          Text(
            'Sin mascotas asociadas',
            style: TextStyle(
              color: VeteColors.dark().textSecondary,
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
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: mascotas.length,
      separatorBuilder: (context, index) => Divider(
        color: VeteColors.dark().divider,
        height: 1,
      ),
      itemBuilder: (context, index) {
        final mascota = mascotas[index];
        return ListTile(
          onTap: () => context.push('/mascotas/${mascota.id}'),
          leading: CircleAvatar(
            backgroundColor: VeteColors.dark().surface,
            backgroundImage: mascota.foto != null && mascota.foto!.isNotEmpty
                ? MemoryImage(base64Decode(mascota.foto!))
                : null,
            child: mascota.foto == null || mascota.foto!.isEmpty
                ? Icon(Icons.pets, color: VeteColors.dark().textSecondary)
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
