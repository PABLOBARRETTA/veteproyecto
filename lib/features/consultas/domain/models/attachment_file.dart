import 'dart:typed_data';

/// Tipos de archivos adjuntos soportados
enum AttachmentType {
  /// Imágenes (JPG, PNG)
  image,

  /// Documentos PDF
  pdf,
}

/// Extension para serialización de AttachmentType
extension AttachmentTypeExtension on AttachmentType {
  String toJson() {
    switch (this) {
      case AttachmentType.image:
        return 'image';
      case AttachmentType.pdf:
        return 'pdf';
    }
  }

  static AttachmentType fromJson(String json) {
    switch (json) {
      case 'image':
        return AttachmentType.image;
      case 'pdf':
        return AttachmentType.pdf;
      default:
        throw ArgumentError('Tipo de adjunto inválido: $json');
    }
  }

  static AttachmentType fromFilename(String filename) {
    final nombre = filename.split(RegExp(r'[\\/]')).last.toLowerCase();
    return nombre.endsWith('.pdf') ? AttachmentType.pdf : AttachmentType.image;
  }
}

/// Helper class para archivos adjuntos en consultas.
///
/// [bytes] se usa mientras el archivo está pendiente de subida; [url] contiene
/// la URL pública devuelta por Supabase Storage una vez persistido.
class AttachmentFile {
  final String url;
  final Uint8List? bytes;
  final String filename;
  final AttachmentType type;
  final int sizeBytes;
  final DateTime uploadedAt;

  AttachmentFile({
    this.url = '',
    this.bytes,
    required this.filename,
    required this.type,
    required this.sizeBytes,
    required this.uploadedAt,
  });

  factory AttachmentFile.fromUrl(
    String url, {
    String? filename,
    AttachmentType? type,
    int sizeBytes = 0,
    DateTime? uploadedAt,
  }) {
    return AttachmentFile(
      url: url,
      filename: filename ?? 'adjunto',
      type: type ?? AttachmentTypeExtension.fromFilename(url),
      sizeBytes: sizeBytes,
      uploadedAt: uploadedAt ?? DateTime.now(),
    );
  }

  bool get isPending => bytes != null && url.isEmpty;

  String? get contentType =>
      type == AttachmentType.pdf ? 'application/pdf' : 'image/jpeg';

  /// Retorna el tamaño estimado de almacenamiento en bytes
  int get estimatedStorageBytes => sizeBytes;

  /// Serializa a Map para persistencia
  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'filename': filename,
      'type': type.toJson(),
      'sizeBytes': sizeBytes,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  /// Deserializa desde Map
  factory AttachmentFile.fromMap(Map<String, dynamic> map) {
    return AttachmentFile(
      url: map['url'] as String? ?? '',
      filename: map['filename'] as String? ?? 'adjunto',
      type: map['type'] != null
          ? AttachmentTypeExtension.fromJson(map['type'] as String)
          : AttachmentType.image,
      sizeBytes: map['sizeBytes'] as int? ?? 0,
      uploadedAt: map['uploadedAt'] != null
          ? DateTime.parse(map['uploadedAt'] as String)
          : DateTime.now(),
    );
  }
}
