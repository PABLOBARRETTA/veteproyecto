import 'package:meta/meta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';

@immutable
class Alerta {
  final String clave;
  final TipoAlerta tipo;
  final String mascotaId;
  final String mascotaNombre;
  final String propietarioId;
  final String propietarioNombre;
  final DateTime fechaEvento;
  final String motivo;
  final bool vencida;
  final String telefonoRaw;

  const Alerta({
    required this.clave,
    required this.tipo,
    required this.mascotaId,
    required this.mascotaNombre,
    required this.propietarioId,
    required this.propietarioNombre,
    required this.fechaEvento,
    required this.motivo,
    this.vencida = false,
    required this.telefonoRaw,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Alerta && other.clave == clave;
  }

  @override
  int get hashCode => clave.hashCode;

  @override
  String toString() {
    return 'Alerta(clave: $clave, tipo: ${tipo.name}, mascotaId: $mascotaId, '
        'fechaEvento: $fechaEvento, vencida: $vencida)';
  }
}
