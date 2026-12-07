import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/lista_espera_form_page.dart';

/// Pantalla de gestión de la lista de espera (REQ-005): lista las entradas
/// en estado `esperando` (todas, sin filtrar por veterinario) y permite
/// cancelarlas manualmente o agregar una nueva.
class ListaEsperaListPage extends ConsumerWidget {
  const ListaEsperaListPage({super.key});

  Future<void> _agregar(BuildContext context, WidgetRef ref) async {
    final resultado = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ListaEsperaFormPage()),
    );
    if (resultado != null) {
      ref.invalidate(listaEsperaCandidatosProvider);
    }
  }

  Future<void> _editar(
    BuildContext context,
    WidgetRef ref,
    ListaEsperaEntry entry,
  ) async {
    final resultado = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ListaEsperaFormPage(existingEntry: entry),
      ),
    );
    if (resultado != null) {
      ref.invalidate(listaEsperaCandidatosProvider);
    }
  }

  Future<void> _cancelar(
    BuildContext context,
    WidgetRef ref,
    ListaEsperaEntry entry,
  ) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar entrada'),
        content: Text('¿Cancelar la espera de "${entry.motivo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    try {
      await ref.read(cancelListaEsperaEntryUseCaseProvider).call(entry.id);
      ref.invalidate(listaEsperaCandidatosProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo cancelar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidatosAsync = ref.watch(listaEsperaCandidatosProvider);

    return Scaffold(
      appBar: const VeteAppBar(title: 'Lista de espera'),
      body: candidatosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
        data: (candidatos) {
          if (candidatos.isEmpty) {
            return const Center(
              child: Text('No hay nadie en la lista de espera'),
            );
          }
          return ListView.builder(
            key: const Key('lista_espera_list'),
            padding: const EdgeInsets.all(VeteSpacing.md),
            itemCount: candidatos.length,
            itemBuilder: (context, index) {
              final entry = candidatos[index];
              return _ListaEsperaListTile(
                entry: entry,
                onEditar: () => _editar(context, ref, entry),
                onCancelar: () => _cancelar(context, ref, entry),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('fab_agregar_lista_espera'),
        tooltip: 'Agregar a lista de espera',
        onPressed: () => _agregar(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ListaEsperaListTile extends ConsumerWidget {
  final ListaEsperaEntry entry;
  final VoidCallback onEditar;
  final VoidCallback onCancelar;

  const _ListaEsperaListTile({
    required this.entry,
    required this.onEditar,
    required this.onCancelar,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascotaNombre =
        ref.watch(mascotaByIdProvider(entry.mascotaId)).valueOrNull?.nombre ??
            entry.mascotaId;
    final veterinarioId = entry.veterinarioId;
    final veterinarioNombre = veterinarioId == null
        ? 'Sin preferencia'
        : (ref.watch(veterinarioByIdProvider(veterinarioId)).valueOrNull?.nombre ??
            veterinarioId);

    return Card(
      key: Key('lista_espera_list_tile_${entry.id}'),
      child: ListTile(
        title: Text('$mascotaNombre — ${entry.motivo}'),
        subtitle: Text(
          'Veterinario: $veterinarioNombre · '
          'Solicitado: ${DateFormat('dd/MM/yyyy HH:mm').format(entry.fechaSolicitud)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: Key('btn_editar_lista_espera_${entry.id}'),
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEditar,
            ),
            IconButton(
              key: Key('btn_cancelar_lista_espera_${entry.id}'),
              tooltip: 'Cancelar',
              icon: const Icon(Icons.cancel_outlined),
              onPressed: onCancelar,
            ),
          ],
        ),
      ),
    );
  }
}