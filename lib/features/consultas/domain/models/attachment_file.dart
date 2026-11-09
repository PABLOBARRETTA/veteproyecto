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
}

/// Helper class para archivos adjuntos en consultas
class AttachmentFile {
  final String base64Data;
  final String filename;
  final AttachmentType type;
  final int sizeBytes;
  final DateTime uploadedAt;

  AttachmentFile({
    required this.base64Data,
    required this.filename,
    required this.type,
    required this.sizeBytes,
    required this.uploadedAt,
  });

  /// Retorna el tamaño estimado de almacenamiento en bytes
  /// (basado en la longitud del string base64)
  int get estimatedStorageBytes => base64Data.length;

  /// Serializa a Map para persistencia
  Map<String, dynamic> toMap() {
    return {
      'base64Data': base64Data,
      'filename': filename,
      'type': type.toJson(),
      'sizeBytes': sizeBytes,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  /// Deserializa desde Map
  factory AttachmentFile.fromMap(Map<String, dynamic> map) {
    return AttachmentFile(
      base64Data: map['base64Data'] as String,
      filename: map['filename'] as String,
      type: AttachmentTypeExtension.fromJson(map['type'] as String),
      sizeBytes: map['sizeBytes'] as int,
      uploadedAt: DateTime.parse(map['uploadedAt'] as String),
    );
  }
}

