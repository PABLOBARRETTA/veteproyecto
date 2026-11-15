import 'package:meta/meta.dart';

enum TipoVisitaCliente { turno, consulta }

@immutable
class VisitaCliente {
  final String id;
  final TipoVisitaCliente tipo;
  final DateTime fecha;
  final String mascotaId;
  final String mascotaNombre;
  final String titulo;
  final String estado;
  final String referenciaId;

  const VisitaCliente({
    required this.id,
    required this.tipo,
    required this.fecha,
    required this.mascotaId,
    required this.mascotaNombre,
    required this.titulo,
    required this.estado,
    required this.referenciaId,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VisitaCliente &&
        other.id == id &&
        other.tipo == tipo &&
        other.fecha == fecha &&
        other.mascotaId == mascotaId &&
        other.mascotaNombre == mascotaNombre &&
        other.titulo == titulo &&
        other.estado == estado &&
        other.referenciaId == referenciaId;
  }

  @override
  int get hashCode => Object.hash(
        id,
        tipo,
        fecha,
        mascotaId,
        mascotaNombre,
        titulo,
        estado,
        referenciaId,
      );

  @override
  String toString() {
    return 'VisitaCliente(id: $id, tipo: ${tipo.name}, fecha: $fecha, '
        'mascotaId: $mascotaId, mascotaNombre: $mascotaNombre, '
        'titulo: $titulo, estado: $estado, referenciaId: $referenciaId)';
  }
}
