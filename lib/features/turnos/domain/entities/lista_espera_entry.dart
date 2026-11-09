import 'package:uuid/uuid.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';

/// Entidad de dominio para entradas de lista de espera.
class ListaEsperaEntry {
  final String id;
  final String mascotaId;
  final String? veterinarioId; // null = sin preferencia (cualquier veterinario)
  final String motivo;
  final DateTime fechaSolicitud; // usado para orden FIFO
  final ListaEsperaEstado estado;
  final String? observaciones;

  ListaEsperaEntry({
    required this.id,
    required this.mascotaId,
    this.veterinarioId,
    required this.motivo,
    required this.fechaSolicitud,
    required this.estado,
    this.observaciones,
  }) {
    if (motivo.trim().length < 3) {
      throw ArgumentError('Motivo debe tener al menos 3 caracteres');
    }
    if (mascotaId.trim().isEmpty) {
      throw ArgumentError('mascotaId requerido');
    }
  }

  /// Factory constructor con generación de UUID v4 y valores por defecto
  factory ListaEsperaEntry.create({
    required String mascotaId,
    String? veterinarioId,
    required String motivo,
    String? observaciones,
  }) {
    const uuid = Uuid();
    return ListaEsperaEntry(
      id: uuid.v4(),
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      fechaSolicitud: DateTime.now(),
      estado: ListaEsperaEstado.esperando,
      observaciones: observaciones,
    );
  }

  /// Creates a copy of this ListaEsperaEntry with the given fields replaced
  ListaEsperaEntry copyWith({
    String? id,
    String? mascotaId,
    String? veterinarioId,
    String? motivo,
    DateTime? fechaSolicitud,
    ListaEsperaEstado? estado,
    String? observaciones,
  }) {
    return ListaEsperaEntry(
      id: id ?? this.id,
      mascotaId: mascotaId ?? this.mascotaId,
      veterinarioId: veterinarioId ?? this.veterinarioId,
      motivo: motivo ?? this.motivo,
      fechaSolicitud: fechaSolicitud ?? this.fechaSolicitud,
      estado: estado ?? this.estado,
      observaciones: observaciones ?? this.observaciones,
    );
  }
}
