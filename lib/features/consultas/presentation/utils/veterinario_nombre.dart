import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';

/// Resuelve el nombre legible del veterinario de una [consulta].
///
/// La columna persistida guarda el id de usuario (`veterinario_id`), por lo que
/// la UI debe traducirlo a un nombre. [nombresPorId] es el índice id → nombre
/// de los usuarios cargados. Si el id no está disponible (por ejemplo filas
/// legacy que guardaban el nombre o el usuario aún no cargó), cae al valor
/// almacenado en [Consulta.veterinario].
String resolverNombreVeterinario(
  Consulta consulta,
  Map<String, String> nombresPorId,
) {
  final id = consulta.veterinarioId?.trim();
  if (id != null && id.isNotEmpty) {
    final nombre = nombresPorId[id]?.trim();
    if (nombre != null && nombre.isNotEmpty) return nombre;
  }

  final legado = consulta.veterinario.trim();
  if (legado.isEmpty) return 'No asignado';

  // Filas legacy: `veterinario` guardaba directamente el nombre.
  final nombreLegado = nombresPorId[legado]?.trim();
  if (nombreLegado != null && nombreLegado.isNotEmpty) return nombreLegado;

  return legado;
}
