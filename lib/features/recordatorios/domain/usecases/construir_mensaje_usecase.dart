import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';

class ConstruirMensajeUseCase {
  const ConstruirMensajeUseCase();

  String call(Alerta alerta) {
    final mascota = alerta.mascotaNombre;
    final propietario = alerta.propietarioNombre;

    switch (alerta.tipo) {
      case TipoAlerta.turno:
        final fecha = DateFormatters.formatDateTime(alerta.fechaEvento);
        return 'Hola $propietario, te recordamos el turno de $mascota el '
            '$fecha. Motivo: ${alerta.motivo}.';
      case TipoAlerta.vacunacion:
        final fecha = DateFormatters.formatDate(alerta.fechaEvento);
        return 'Hola $propietario, te recordamos que la vacunación de $mascota '
            'vence el $fecha.';
      case TipoAlerta.desparasitacion:
        final fecha = DateFormatters.formatDate(alerta.fechaEvento);
        return 'Hola $propietario, te recordamos que la desparasitación de '
            '$mascota vence el $fecha.';
    }
  }
}
