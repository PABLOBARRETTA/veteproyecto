import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/datos_clinica.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';

class ConstruirMensajeUseCase {
  const ConstruirMensajeUseCase({
    DatosClinica datosClinica = DatosClinica.porDefecto,
  }) : _datosClinica = datosClinica;

  final DatosClinica _datosClinica;

  String call(Alerta alerta) {
    return '${_cuerpo(alerta)}$_pie';
  }

  String grupal(List<Alerta> alertas) {
    if (alertas.isEmpty) return '';
    if (alertas.length == 1) return call(alertas.first);

    final propietario = alertas.first.propietarioNombre;
    final lineas = alertas.map(_linea).join('\n');
    return 'Hola $propietario, te recordamos:\n$lineas$_pie';
  }

  String _cuerpo(Alerta alerta) {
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

  String _linea(Alerta alerta) {
    final mascota = alerta.mascotaNombre;

    switch (alerta.tipo) {
      case TipoAlerta.turno:
        final fecha = DateFormatters.formatDateTime(alerta.fechaEvento);
        return '• Turno de $mascota el $fecha. Motivo: ${alerta.motivo}.';
      case TipoAlerta.vacunacion:
        final fecha = DateFormatters.formatDate(alerta.fechaEvento);
        return '• Vacunación de $mascota vence el $fecha.';
      case TipoAlerta.desparasitacion:
        final fecha = DateFormatters.formatDate(alerta.fechaEvento);
        return '• Desparasitación de $mascota vence el $fecha.';
    }
  }

  /// Pie con el nombre y los datos de contacto de la clínica.
  String get _pie {
    final partes = <String>[
      _datosClinica.nombre,
      if (_datosClinica.telefono.trim().isNotEmpty)
        'Tel. ${_datosClinica.telefono.trim()}',
      if ((_datosClinica.direccion ?? '').trim().isNotEmpty)
        _datosClinica.direccion!.trim(),
    ];
    return '\n\n—\n${partes.join(' · ')}';
  }
}
