import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseStorageService {
  static const String adjuntosBucket = 'adjuntos_medicos';
  static const String fotosMascotasBucket = 'fotos_mascotas';
  static const String logosClinicaBucket = 'logos_clinica';

  final SupabaseClient _supabase;

  SupabaseStorageService({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  Future<String> subirArchivo({
    required String bucket,
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) async {
    final bucketApi = _supabase.storage.from(bucket);
    await bucketApi.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: true),
    );
    return bucketApi.getPublicUrl(path);
  }

  Future<String> subirAdjunto({
    required String consultaId,
    required String filename,
    required Uint8List bytes,
    String? contentType,
  }) {
    final extension = _extension(filename, contentType);
    final path = 'consultas/$consultaId/${const Uuid().v4()}.$extension';
    return subirArchivo(
      bucket: adjuntosBucket,
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  Future<String> subirFotoMascota({
    required String mascotaId,
    required Uint8List bytes,
  }) {
    final path = 'mascotas/$mascotaId/${const Uuid().v4()}.jpg';
    return subirArchivo(
      bucket: fotosMascotasBucket,
      path: path,
      bytes: bytes,
      contentType: 'image/jpeg',
    );
  }

  /// Sube el logo de la clínica y devuelve su URL pública.
  ///
  /// La imagen se guarda con un nombre único para evitar servir una versión
  /// cacheada cuando el administrador reemplaza el logo.
  Future<String> subirLogoClinica({
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) {
    final extension = contentType == 'image/png' ? 'png' : 'jpg';
    final path = 'clinica/logo-${const Uuid().v4()}.$extension';
    return subirArchivo(
      bucket: logosClinicaBucket,
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  String _extension(String filename, String? contentType) {
    final nombre = filename.split(RegExp(r'[\\/]')).last;
    final punto = nombre.lastIndexOf('.');
    if (punto >= 0 && punto < nombre.length - 1) {
      return nombre.substring(punto + 1).toLowerCase();
    }
    return contentType == 'application/pdf' ? 'pdf' : 'jpg';
  }
}
