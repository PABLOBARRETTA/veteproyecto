import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/clinica_config.dart';
import '../../domain/repositories/i_clinica_config_repository.dart';

/// Implementación de [IClinicaConfigRepository] sobre Supabase.
///
/// La configuración se guarda en una fila única (`id = 1`) para que todos los
/// dispositivos de la clínica compartan los mismos datos institucionales.
class ClinicaConfigRepositorySupabaseImpl implements IClinicaConfigRepository {
  static const String tabla = 'clinica_config';
  static const int _id = 1;

  final SupabaseClient _supabase;

  ClinicaConfigRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<ClinicaConfig> getConfig() async {
    final fila = await _supabase
        .from(tabla)
        .select()
        .eq('id', _id)
        .maybeSingle();
    if (fila == null) return ClinicaConfig.porDefecto;
    return _mapFila(fila);
  }

  @override
  Future<void> guardarConfig(ClinicaConfig config) async {
    if (!config.esValida) return;
    await _supabase.from(tabla).upsert({
      'id': _id,
      'nombre': config.nombre.trim(),
      'telefono': config.telefono.trim(),
      'direccion': _limpiar(config.direccion),
      'cuit': _limpiar(config.cuit),
      'email': _limpiar(config.email),
      'logo_url': _limpiar(config.logoUrl),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  ClinicaConfig _mapFila(Map<String, dynamic> fila) {
    return ClinicaConfig(
      nombre: fila['nombre'] as String? ?? ClinicaConfig.porDefecto.nombre,
      telefono:
          fila['telefono'] as String? ?? ClinicaConfig.porDefecto.telefono,
      direccion: fila['direccion'] as String?,
      cuit: fila['cuit'] as String?,
      email: fila['email'] as String?,
      logoUrl: fila['logo_url'] as String?,
    );
  }

  String? _limpiar(String? valor) {
    final limpio = valor?.trim();
    return (limpio == null || limpio.isEmpty) ? null : limpio;
  }
}
