import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';

/// Caso de uso para editar una entrada existente de la lista de espera.
///
/// Valida que la mascota exista siempre, y que el veterinario exista si se
/// indicó una preferencia (es opcional: `null` significa "sin preferencia").
class UpdateListaEsperaEntryUseCase {
  final IListaEsperaRepository _listaEsperaRepository;
  final IMascotasRepository _mascotasRepository;
  final IVeterinariosRepository _veterinariosRepository;

  const UpdateListaEsperaEntryUseCase(
    this._listaEsperaRepository,
    this._mascotasRepository,
    this._veterinariosRepository,
  );

  /// Lanza [MascotaNotFoundException] si [mascotaId] no existe.
  /// Lanza [VeterinarioNotFoundException] si se indicó [veterinarioId] y no existe.
  /// Lanza [ListaEsperaEntryNotFoundException] (desde el repositorio) si la
  /// entrada a actualizar no existe.
  Future<ListaEsperaEntry> call({
    required String id,
    required String mascotaId,
    String? veterinarioId,
    required String motivo,
    String? observaciones,
  }) async {
    final mascota = await _mascotasRepository.getById(mascotaId);
    if (mascota == null) {
      throw MascotaNotFoundException(mascotaId);
    }

    if (veterinarioId != null) {
      final veterinario = await _veterinariosRepository.getById(veterinarioId);
      if (veterinario == null) {
        throw VeterinarioNotFoundException(veterinarioId);
      }
    }

    final actual = await _listaEsperaRepository.getById(id);
    if (actual == null) {
      throw ListaEsperaEntryNotFoundException(id);
    }

    final actualizado = ListaEsperaEntry(
      id: actual.id,
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      fechaSolicitud: actual.fechaSolicitud,
      estado: actual.estado,
      observaciones: observaciones,
    );

    await _listaEsperaRepository.update(actualizado);
    return actualizado;
  }
}
