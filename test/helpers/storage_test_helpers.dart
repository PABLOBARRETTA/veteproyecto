import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/core/services/supabase_storage_service.dart';

class FakeStorageService extends SupabaseStorageService {
  FakeStorageService(SupabaseClient client) : super(supabase: client);

  @override
  Future<String> subirAdjunto({
    required String consultaId,
    required String filename,
    required Uint8List bytes,
    String? contentType,
  }) async {
    return 'https://fake.supabase.co/adjuntos_medicos/$consultaId/$filename';
  }

  @override
  Future<String> subirFotoMascota({
    required String mascotaId,
    required Uint8List bytes,
  }) async {
    return 'https://fake.supabase.co/fotos_mascotas/$mascotaId/foto.jpg';
  }
}
