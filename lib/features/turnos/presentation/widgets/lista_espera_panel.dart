import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';

String _formatHora(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _formatFecha(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Panel de lista de espera con promoción manual de un clic (ADR-2,
/// REQ-006/REQ-007).
///
/// Muestra TODAS las [PromocionPropuesta] disponibles ahora mismo
/// (`promocionesDisponiblesProvider`, recalculado por sondeo periódico),
/// visibles en cualquier dispositivo que tenga la Agenda abierta — no solo
/// en el que canceló el turno. Puede haber más de una tarjeta simultánea
/// (una por veterinario con hueco liberado y candidatos esperando). La
/// promoción SOLO ocurre cuando el operador toca "Promover" y confirma el
/// diálogo: una única invocación de `PromoteListaEsperaEntryUseCase` por
/// confirmación, nunca un efecto automático.
class ListaEsperaPanel extends ConsumerStatefulWidget {
  const ListaEsperaPanel({super.key});

  @override
  ConsumerState<ListaEsperaPanel> createState() => _ListaEsperaPanelState();
}

class _ListaEsperaPanelState extends ConsumerState<ListaEsperaPanel> {
  // Oculta tarjetas en esta sesión/dispositivo: al descartar manualmente, o
  // apenas se confirma una promoción exitosa (feedback inmediato sin esperar
  // el próximo sondeo). El origen de verdad sigue siendo
  // `promocionesDisponiblesProvider`; esto es solo una capa de UI.
  final Set<String> _ocultos = {};

  void _ocultar(String turnoId) {
    setState(() => _ocultos.add(turnoId));
  }

  @override
  Widget build(BuildContext context) {
    final propuestas = (ref.watch(promocionesDisponiblesProvider).valueOrNull ??
            const <PromocionPropuesta>[])
        .where((p) => !_ocultos.contains(p.turnoLiberado.id))
        .toList();

    if (propuestas.isEmpty) return const SizedBox.shrink();

    return Column(
      key: const Key('lista_espera_panel'),
      children: propuestas
          .map((propuesta) => _PromocionCard(
                key: Key('promocion_card_${propuesta.turnoLiberado.id}'),
                propuesta: propuesta,
                onOcultar: () => _ocultar(propuesta.turnoLiberado.id),
              ))
          .toList(),
    );
  }
}

class _PromocionCard extends ConsumerStatefulWidget {
  final PromocionPropuesta propuesta;
  final VoidCallback onOcultar;

  const _PromocionCard({
    super.key,
    required this.propuesta,
    required this.onOcultar,
  });

  @override
  ConsumerState<_PromocionCard> createState() => _PromocionCardState();
}

class _PromocionCardState extends ConsumerState<_PromocionCard> {
  String? _error;
  bool _promoviendo = false;

  Future<bool> _confirmarEnDialogo(ListaEsperaEntry candidato) async {
    final turno = widget.propuesta.turnoLiberado;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('dialogo_confirmar_promocion'),
        title: const Text('Confirmar promoción'),
        content: Text(
          'Se creará un turno para "${candidato.motivo}" en el hueco liberado '
          'del ${_formatFecha(turno.fechaHoraInicio)}, '
          'de ${_formatHora(turno.fechaHoraInicio)} a ${_formatHora(turno.fechaHoraFin)}. '
          '¿Confirmar la promoción?',
        ),
        actions: [
          TextButton(
            key: const Key('btn_cancelar_promocion'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('btn_confirmar_promocion'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return confirmado == true;
  }

  Future<void> _promover(ListaEsperaEntry candidato) async {
    // Aprobación explícita del operador antes de invocar nada (ADR-2).
    if (!await _confirmarEnDialogo(candidato)) return;
    if (!mounted || _promoviendo) return;

    setState(() {
      _promoviendo = true;
      _error = null;
    });
    final turno = widget.propuesta.turnoLiberado;
    try {
      // Única invocación por confirmación (REQ-007).
      await ref.read(promoteListaEsperaEntryUseCaseProvider).call(
            listaEsperaEntryId: candidato.id,
            veterinarioId: turno.veterinarioId,
            fechaHoraInicio: turno.fechaHoraInicio,
            fechaHoraFin: turno.fechaHoraFin,
          );
      // Éxito: ocultamos esta tarjeta ya mismo (no hace falta esperar el
      // próximo sondeo) y refrescamos la agenda.
      widget.onOcultar();
      ref.invalidate(promocionesDisponiblesProvider);
      ref.invalidate(turnosByRangoFechaProvider);
    } on TurnoOverlapException catch (e) {
      // Esc.7.2: el hueco ya no está libre — la candidata no se consume.
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _promoviendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final turno = widget.propuesta.turnoLiberado;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.all(VeteSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(VeteSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Lista de espera — hueco liberado',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: Key('btn_descartar_propuesta_${turno.id}'),
                  tooltip: 'Descartar propuesta',
                  icon: const Icon(Icons.close),
                  onPressed: widget.onOcultar,
                ),
              ],
            ),
            Text(
              '${_formatFecha(turno.fechaHoraInicio)} · '
              '${_formatHora(turno.fechaHoraInicio)} - ${_formatHora(turno.fechaHoraFin)}',
              style: theme.textTheme.bodyMedium,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: VeteSpacing.sm),
                child: Text(
                  _error!,
                  key: Key('lista_espera_error_${turno.id}'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: VeteSpacing.sm),
            ...widget.propuesta.candidatos.map(
              (candidato) => ListaEsperaTile(
                candidato: candidato,
                onPromover:
                    _promoviendo ? null : () => _promover(candidato),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de un candidato de la lista de espera con su acción "Promover".
class ListaEsperaTile extends StatelessWidget {
  final ListaEsperaEntry candidato;
  final VoidCallback? onPromover;

  const ListaEsperaTile({
    super.key,
    required this.candidato,
    required this.onPromover,
  });

  @override
  Widget build(BuildContext context) {
    final solicitud = candidato.fechaSolicitud;
    final preferencia = candidato.veterinarioId == null
        ? 'Sin preferencia de veterinario'
        : 'Prefiere veterinario ${candidato.veterinarioId}';
    return ListTile(
      key: Key('lista_espera_tile_${candidato.id}'),
      contentPadding: EdgeInsets.zero,
      title: Text(candidato.motivo),
      subtitle: Text(
        'Solicitado: ${_formatFecha(solicitud)} ${_formatHora(solicitud)} · $preferencia',
      ),
      trailing: FilledButton(
        key: Key('btn_promover_${candidato.id}'),
        onPressed: onPromover,
        child: const Text('Promover'),
      ),
    );
  }
}