import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/normalizar_telefono_usecase.dart';

/// Ítem de la bandeja de recordatorios (REQ-003/REQ-004).
///
/// Muestra tipo, mascota, propietario, fecha del evento, motivo y el estado de
/// vencimiento. La acción de WhatsApp queda deshabilitada con el motivo visible
/// cuando el teléfono no es enrutable (REQ-005).
class AlertaCard extends StatelessWidget {
  final Alerta alerta;
  final VoidCallback onWhatsApp;
  final bool enviando;

  const AlertaCard({
    super.key,
    required this.alerta,
    required this.onWhatsApp,
    this.enviando = false,
  });

  static const NormalizarTelefonoUseCase _normalizarTelefono =
      NormalizarTelefonoUseCase();

  ChipType _chipType(TipoAlerta tipo) => switch (tipo) {
        TipoAlerta.turno => ChipType.info,
        TipoAlerta.vacunacion => ChipType.success,
        TipoAlerta.desparasitacion => ChipType.warning,
      };

  String _fecha() {
    if (alerta.tipo == TipoAlerta.turno) {
      return DateFormatters.formatDateTime(alerta.fechaEvento);
    }
    return DateFormatters.formatDate(alerta.fechaEvento);
  }

  @override
  Widget build(BuildContext context) {
    final telefonoValido =
        _normalizarTelefono.validarTelefono(alerta.telefonoRaw);
    final puedeEnviar = telefonoValido && !enviando;

    return Card(
      key: Key('alerta_card_${alerta.clave}'),
      child: Padding(
        padding: const EdgeInsets.all(VeteSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                VeteChip(
                  label: alerta.tipo.label,
                  type: _chipType(alerta.tipo),
                ),
                if (alerta.vencida) ...[
                  const SizedBox(width: VeteSpacing.sm),
                  const VeteChip(
                    label: 'Vencida',
                    type: ChipType.error,
                  ),
                ],
                const Spacer(),
                Text(
                  _fecha(),
                  key: Key('fecha_alerta_${alerta.clave}'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: VeteSpacing.sm),
            Text(
              alerta.mascotaNombre,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Propietario: ${alerta.propietarioNombre}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: VeteSpacing.xs),
            Text(alerta.motivo),
            const SizedBox(height: VeteSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (!telefonoValido)
                  Expanded(
                    child: Text(
                      'Sin teléfono válido para WhatsApp',
                      key: Key('motivo_telefono_invalido_${alerta.clave}'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                const SizedBox(width: VeteSpacing.sm),
                FilledButton.icon(
                  key: Key('btn_whatsapp_${alerta.clave}'),
                  onPressed: puedeEnviar ? onWhatsApp : null,
                  icon: enviando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
