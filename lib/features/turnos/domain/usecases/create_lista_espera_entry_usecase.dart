import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';

/// Caso de uso para agregar una mascota a la lista de espera (REQ-005),
/// de forma independiente a la cancelación de un turno.
///
/// Valida que la mascota exista siempre, y que el veterinario exista si se
/// indicó una preferencia (es opcional: `null` significa "sin preferencia").
class CreateListaEsperaEntryUseCase {
  final IListaEsperaRepository _listaEsperaRepository;
  final IMascotasRepository _mascotasRepository;
  final IVeterinariosRepository _veterinariosRepository;

  const CreateListaEsperaEntryUseCase(
    this._listaEsperaRepository,
    this._mascotasRepository,
    this._veterinariosRepository,
  );

  /// Lanza [MascotaNotFoundException] si [mascotaId] no existe.
  /// Lanza [VeterinarioNotFoundException] si se indicó [veterinarioId] y no existe.
  Future<ListaEsperaEntry> call({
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

    final entry = ListaEsperaEntry.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      observaciones: observaciones,
    );

    await _listaEsperaRepository.create(entry);
    return entry;
  }
}