import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/cobros/presentation/pages/cobro_page.dart';
import 'package:veteproyecto/features/cobros/presentation/utils/conceptos_cobro.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/normalizar_telefono_usecase.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_form_page.dart';

/// Detalle de un turno (04-design.md, REQ-002/REQ-005).
///
/// Observa [turnoByIdProvider] para sobrevivir a mutaciones y soportar deep
/// links `/agenda/:id`. Las acciones se derivan de [TurnoEstado.canTransitionTo]
/// y, tras cada mutación, se invalidan agenda y detalle (REQ-008). La derivación
/// a consulta es manual: solo se navega a `/consultas/nueva` si el operador la
/// acepta; nunca se crea una `Consulta` automáticamente (REQ-004).
class TurnoDetailPage extends ConsumerWidget {
  final String turnoId;

  const TurnoDetailPage({super.key, required this.turnoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final turnoAsync = ref.watch(turnoByIdProvider(turnoId));

    return Scaffold(
      appBar: const VeteAppBar(title: 'Detalle de Turno'),
      body: turnoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(VeteSpacing.md),
            child: Text('Error al cargar turno: $error'),
          ),
        ),
        data: (turno) {
          if (turno == null) return const _TurnoNoEncontrado();
          return _TurnoDetalleContenido(turno: turno);
        },
      ),
    );
  }
}

class _TurnoNoEncontrado extends StatelessWidget {
  const _TurnoNoEncontrado();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off, size: 64, color: Colors.grey),
          const SizedBox(height: VeteSpacing.md),
          const Text('Turno no encontrado'),
          const SizedBox(height: VeteSpacing.md),
          ElevatedButton(
            key: const Key('btn_volver_agenda'),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/agenda');
              }
            },
            child: const Text('Volver'),
          ),
        ],
      ),
    );
  }
}

class _TurnoDetalleContenido extends ConsumerWidget {
  final Turno turno;

  const _TurnoDetalleContenido({required this.turno});

  ChipType _chipType(TurnoEstado estado) => switch (estado) {
        TurnoEstado.pendiente => ChipType.warning,
        TurnoEstado.confirmado => ChipType.info,
        TurnoEstado.atendido => ChipType.success,
        TurnoEstado.cancelado => ChipType.error,
        TurnoEstado.ausente => ChipType.error,
      };

  bool get _puedeConfirmar => turno.estado == TurnoEstado.pendiente;
  bool get _puedeMarcarAtendido =>
      turno.estado.canTransitionTo(TurnoEstado.atendido);
  bool get _puedeMarcarAusente =>
      turno.estado.canTransitionTo(TurnoEstado.ausente);
  bool get _puedeCancelar =>
      turno.estado.canTransitionTo(TurnoEstado.cancelado);
  bool get _puedeReprogramar => turno.estado == TurnoEstado.confirmado;
  bool get _puedeRecordar =>
      turno.estado == TurnoEstado.pendiente ||
      turno.estado == TurnoEstado.confirmado;
  bool get _puedeGenerarCobro => turno.estado == TurnoEstado.atendido;

  void _mostrarMensaje(BuildContext context, String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  Future<void> _confirmar(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(confirmTurnoUseCaseProvider).call(turno.id);
      invalidateTurnosProviders(ref.invalidate, turnoId: turno.id);
      invalidateRecordatorios(ref.invalidate);
      if (!context.mounted) return;
      _mostrarMensaje(context, 'Turno confirmado');
    } catch (e) {
      if (!context.mounted) return;
      _mostrarMensaje(context, 'No se pudo confirmar el turno: $e');
    }
  }

  Future<void> _cancelar(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(cancelTurnoUseCaseProvider).call(turno.id);
      ref.invalidate(promocionesDisponiblesProvider);
      invalidateTurnosProviders(ref.invalidate, turnoId: turno.id);
      invalidateRecordatorios(ref.invalidate);
      if (!context.mounted) return;
      _mostrarMensaje(context, 'Turno cancelado');
    } catch (e) {
      if (!context.mounted) return;
      _mostrarMensaje(context, 'No se pudo cancelar el turno: $e');
    }
  }

  Future<void> _marcarAusente(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(markTurnoAusenteUseCaseProvider).call(turno.id);
      ref.invalidate(promocionesDisponiblesProvider);
      invalidateTurnosProviders(ref.invalidate, turnoId: turno.id);
      invalidateRecordatorios(ref.invalidate);
      if (!context.mounted) return;
      _mostrarMensaje(context, 'Turno marcado como ausente');
    } catch (e) {
      if (!context.mounted) return;
      _mostrarMensaje(context, 'No se pudo marcar el turno como ausente: $e');
    }
  }

  Future<void> _marcarAtendido(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(markTurnoAtendidoUseCaseProvider).call(turno.id);
      invalidateTurnosProviders(ref.invalidate, turnoId: turno.id);
      invalidateRecordatorios(ref.invalidate);
      if (!context.mounted) return;

      final abrirConsulta = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Turno atendido'),
          content: const Text('¿Deseás abrir una consulta para la mascota?'),
          actions: [
            TextButton(
              key: const Key('btn_derivacion_rechazar'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Ahora no'),
            ),
            TextButton(
              key: const Key('btn_derivacion_aceptar'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Abrir consulta'),
            ),
          ],
        ),
      );

      if (abrirConsulta == true && context.mounted) {
        context.push(
          '/consultas/nueva?turnoId=${turno.id}',
          extra: turno.mascotaId,
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      _mostrarMensaje(context, 'No se pudo marcar el turno como atendido: $e');
    }
  }

  Future<void> _reprogramar(BuildContext context, WidgetRef ref) async {
    final resultado = await Navigator.of(context).push<Turno>(
      MaterialPageRoute(builder: (_) => TurnoFormPage(existingTurno: turno)),
    );
    if (resultado != null) {
      invalidateTurnosProviders(ref.invalidate, turnoId: turno.id);
      invalidateRecordatorios(ref.invalidate);
    }
  }

  Future<void> _recordar(
    BuildContext context,
    WidgetRef ref,
    Alerta alerta,
  ) async {
    try {
      final abierto = await ref.read(abrirWhatsAppUseCaseProvider).call(alerta);
      if (!context.mounted) return;

      if (!abierto) {
        _mostrarMensaje(
          context,
          'No se pudo abrir WhatsApp. El recordatorio sigue pendiente.',
        );
        return;
      }

      await ref.read(marcarAlertaGestionadaUseCaseProvider).call(alerta);
      invalidateRecordatorios(ref.invalidate);
      if (!context.mounted) return;
      _mostrarMensaje(
        context,
        'WhatsApp abierto. Recordatorio marcado como gestionado.',
      );
    } catch (e) {
      if (!context.mounted) return;
      _mostrarMensaje(context, 'No se pudo recordar el turno: $e');
    }
  }

  void _generarCobro(BuildContext context, String? propietarioId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CobroPage(
          mascotaId: turno.mascotaId,
          turnoId: turno.id,
          propietarioId: propietarioId,
          titulo: 'Cobro de turno',
          conceptosIniciales: conceptosDesdeTurno(turno),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascotaAsync = ref.watch(mascotaByIdProvider(turno.mascotaId));
    final mascota = mascotaAsync.valueOrNull;
    final propietarioAsync = mascota == null
        ? null
        : ref.watch(getPropietarioByIdProvider(mascota.propietarioId));
    final propietario = propietarioAsync?.valueOrNull;

    final alertaRecordatorio = mascota == null || propietario == null
        ? null
        : Alerta(
            clave: '${TipoAlerta.turno.name}:${turno.id}:'
                '${turno.fechaHoraInicio.toIso8601String()}',
            tipo: TipoAlerta.turno,
            mascotaId: mascota.id,
            mascotaNombre: mascota.nombre,
            propietarioId: propietario.id,
            propietarioNombre: propietario.nombre,
            fechaEvento: turno.fechaHoraInicio,
            motivo: turno.motivo,
            telefonoRaw: propietario.telefono,
          );
    final telefonoValido = alertaRecordatorio != null &&
        const NormalizarTelefonoUseCase()
            .validarTelefono(alertaRecordatorio.telefonoRaw);

    final mascotaNombre = mascota?.nombre ?? turno.mascotaId;
    final veterinarioNombre = ref
            .watch(veterinarioByIdProvider(turno.veterinarioId))
            .valueOrNull
            ?.nombre ??
        turno.veterinarioId;

    return ListView(
      padding: const EdgeInsets.all(VeteSpacing.md),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.pets),
                title: const Text('Mascota'),
                subtitle: Text(mascotaNombre),
              ),
              ListTile(
                leading: const Icon(Icons.medical_services_outlined),
                title: const Text('Veterinario'),
                subtitle: Text(veterinarioNombre),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Estado'),
                trailing: VeteChip(
                  key: const Key('turno_estado_chip'),
                  label: turno.estado.label,
                  type: _chipType(turno.estado),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.schedule),
                title: const Text('Horario'),
                subtitle: Text(
                  '${DateFormatters.formatDateTime(turno.fechaHoraInicio)} - '
                  '${DateFormatters.formatDateTime(turno.fechaHoraFin)}',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.notes),
                title: const Text('Motivo'),
                subtitle: Text(turno.motivo),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Observaciones'),
                subtitle: Text(turno.observaciones ?? 'Sin observaciones'),
              ),
            ],
          ),
        ),
        const SizedBox(height: VeteSpacing.lg),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.history),
                title: Text('Auditoría'),
              ),
              ListTile(
                title: const Text('Fecha de alta'),
                subtitle: Text(DateFormatters.formatDateTime(turno.fechaAlta)),
              ),
              ListTile(
                title: const Text('Última modificación'),
                subtitle: Text(
                  turno.fechaUltimaModificacion == null
                      ? 'Sin modificaciones'
                      : DateFormatters.formatDateTime(
                          turno.fechaUltimaModificacion!,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: VeteSpacing.lg),
        _buildAcciones(
          context,
          ref,
          alertaRecordatorio: alertaRecordatorio,
          telefonoValido: telefonoValido,
          propietarioId: propietario?.id,
        ),
      ],
    );
  }

  Widget _buildAcciones(
    BuildContext context,
    WidgetRef ref, {
    required Alerta? alertaRecordatorio,
    required bool telefonoValido,
    required String? propietarioId,
  }) {
    final acciones = <Widget>[
      if (_puedeRecordar)
        OutlinedButton.icon(
          key: const Key('btn_recordar_whatsapp'),
          onPressed: telefonoValido && alertaRecordatorio != null
              ? () => _recordar(context, ref, alertaRecordatorio)
              : null,
          icon: const Icon(Icons.chat_outlined),
          label: const Text('Recordar por WhatsApp'),
        ),
      if (_puedeConfirmar)
        FilledButton.icon(
          key: const Key('btn_confirmar_turno'),
          onPressed: () => _confirmar(context, ref),
          icon: const Icon(Icons.check),
          label: const Text('Confirmar'),
        ),
      if (_puedeMarcarAtendido)
        FilledButton.icon(
          key: const Key('btn_marcar_atendido'),
          onPressed: () => _marcarAtendido(context, ref),
          icon: const Icon(Icons.task_alt),
          label: const Text('Marcar atendido'),
        ),
      if (_puedeMarcarAusente)
        OutlinedButton.icon(
          key: const Key('btn_marcar_ausente'),
          onPressed: () => _marcarAusente(context, ref),
          icon: const Icon(Icons.person_off),
          label: const Text('Marcar ausente'),
        ),
      if (_puedeCancelar)
        OutlinedButton.icon(
          key: const Key('btn_cancelar_turno'),
          onPressed: () => _cancelar(context, ref),
          icon: const Icon(Icons.event_busy),
          label: const Text('Cancelar'),
        ),
      if (_puedeReprogramar)
        OutlinedButton.icon(
          key: const Key('btn_reprogramar_turno'),
          onPressed: () => _reprogramar(context, ref),
          icon: const Icon(Icons.edit_calendar),
          label: const Text('Reprogramar'),
        ),
      if (_puedeGenerarCobro)
        FilledButton.icon(
          key: const Key('btn_generar_cobro'),
          onPressed: () => _generarCobro(context, propietarioId),
          icon: const Icon(Icons.payments_outlined),
          label: const Text('Generar cobro'),
        ),
    ];

    if (acciones.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: VeteSpacing.sm),
        child: Text(
          'Este turno no admite acciones.',
          key: Key('turno_sin_acciones'),
        ),
      );
    }

    return Wrap(
      spacing: VeteSpacing.sm,
      runSpacing: VeteSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...acciones,
        if (_puedeRecordar && !telefonoValido)
          const Text(
            'Sin teléfono válido para WhatsApp',
            key: Key('turno_sin_telefono_valido'),
          ),
      ],
    );
  }
}
