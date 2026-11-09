import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Servicio de compresión de imágenes.
///
/// Proporciona métodos para comprimir imágenes a dimensiones y calidad específicas.
/// Utiliza isolates (compute) para evitar bloquear el hilo principal de la UI.
class ImageCompressionService {
  /// Ancho máximo por defecto (800px)
  static const int defaultMaxWidth = 800;

  /// Alto máximo por defecto (800px)
  static const int defaultMaxHeight = 800;

  /// Calidad JPEG por defecto (85%)
  static const int defaultQuality = 85;

  /// Comprime una imagen a las dimensiones y calidad especificadas.
  ///
  /// Se ejecuta en un isolate separado para no bloquear la UI.
  ///
  /// Parámetros:
  /// - [imageBytes]: Bytes de la imagen original
  /// - [maxWidth]: Ancho máximo de salida (default: 800)
  /// - [maxHeight]: Alto máximo de salida (default: 800)
  /// - [quality]: Calidad JPEG 0-100 (default: 85)
  ///
  /// Retorna: Bytes de la imagen comprimida en formato JPEG
  ///
  /// Lanza [Exception] si la imagen no puede ser decodificada.
  static Future<Uint8List> compress(
    Uint8List imageBytes, {
    int maxWidth = defaultMaxWidth,
    int maxHeight = defaultMaxHeight,
    int quality = defaultQuality,
  }) async {
    return compute(_compressInIsolate, _CompressionParams(
      imageBytes: imageBytes,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      quality: quality,
    ));
  }

  /// Función interna que se ejecuta en el isolate.
  ///
  /// No debe ser llamada directamente, solo a través de [compress].
  static Uint8List _compressInIsolate(_CompressionParams params) {
    // Decode
    final image = img.decodeImage(params.imageBytes);
    if (image == null) throw Exception('Failed to decode image');

    // Calculate new dimensions maintaining aspect ratio
    int newWidth = image.width;
    int newHeight = image.height;

    if (newWidth > params.maxWidth || newHeight > params.maxHeight) {
      final aspectRatio = newWidth / newHeight;
      if (newWidth > newHeight) {
        newWidth = params.maxWidth;
        newHeight = (newWidth / aspectRatio).round();
      } else {
        newHeight = params.maxHeight;
        newWidth = (newHeight * aspectRatio).round();
      }
    }

    // Resize
    final resized = img.copyResize(
      image,
      width: newWidth,
      height: newHeight,
      interpolation: img.Interpolation.linear,
    );

    // Encode as JPEG with quality
    return Uint8List.fromList(img.encodeJpg(resized, quality: params.quality));
  }
}

/// Parámetros para la compresión de imágenes.
///
/// Clase interna usada para pasar parámetros al isolate.
class _CompressionParams {
  final Uint8List imageBytes;
  final int maxWidth;
  final int maxHeight;
  final int quality;

  _CompressionParams({
    required this.imageBytes,
    required this.maxWidth,
    required this.maxHeight,
    required this.quality,
  });
}
