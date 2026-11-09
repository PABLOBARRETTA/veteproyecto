import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';

/// Inserta veterinarios de ejemplo para desarrollo si la caja está vacía.
/// Idempotente: no duplica registros si ya hay datos.
Future<void> seedVeterinariosIfEmpty(Box<VeterinarioCollection> veterinariosBox) async {
  if (veterinariosBox.isNotEmpty) return;

  final seedData = [
    Veterinario.create(nombre: 'Dra. Ana García', especialidad: 'Medicina general'),
    Veterinario.create(nombre: 'Dr. Luis Fernández', especialidad: 'Cirugía'),
    Veterinario.create(nombre: 'Dra. Marta Sosa', especialidad: 'Dermatología'),
  ];

  for (final veterinario in seedData) {
    await veterinariosBox.put(veterinario.id, VeterinarioCollection.fromEntity(veterinario));
  }
}
