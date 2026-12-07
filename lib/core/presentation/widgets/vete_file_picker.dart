import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/services/image_compression_service.dart';
import 'package:veteproyecto/core/services/pdf_validation_service.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

/// Widget para seleccionar y gestionar múltiples archivos (imágenes + PDFs).
///
/// Características:
/// - Soporte para hasta N archivos simultáneos (configurable)
/// - Grid de previsualización 3x3
/// - Compresión automática de imágenes (~160KB target)
/// - Validación de tamaño PDF (máx 2MB)
/// - Thumbnails para imágenes, icono para PDFs
/// - Botón de eliminación por archivo
///
/// Ejemplo de uso:
/// ```dart
/// VeteFilePicker(
///   maxFiles: 5,
///   initialFiles: [],
///   onFilesChanged: (files) {
///     print('Files updated: ${files.length}');
///   },
/// )
/// ```
class VeteFilePicker extends StatefulWidget {
  /// Número máximo de archivos permitidos
  final int maxFiles;

  /// Archivos iniciales (para edición)
  final List<AttachmentFile> initialFiles;

  /// Callback cuando cambia la lista de archivos
  final ValueChanged<List<AttachmentFile>> onFilesChanged;

  /// Si es false, deshabilita la selección de archivos (soft-lock/storage)
  final bool enabled;

  const VeteFilePicker({
    super.key,
    this.maxFiles = 5,
    this.initialFiles = const [],
    required this.onFilesChanged,
    this.enabled = true,
  });

  @override
  State<VeteFilePicker> createState() => _VeteFilePickerState();
}

class _VeteFilePickerState extends State<VeteFilePicker> {
  late List<AttachmentFile> _files;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _files = List.from(widget.initialFiles);
  }

  /// Abre el selector de archivos y procesa los seleccionados
  Future<void> _pickFiles() async {
    if (_files.length >= widget.maxFiles) return;

    setState(() => _isLoading = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
        allowMultiple: true,
      );

      if (result == null) {
        setState(() => _isLoading = false);
        return;
      }

      for (final file in result.files) {
        if (_files.length >= widget.maxFiles) break;

        // Validate extension
        final ext = file.extension?.toLowerCase();
        if (ext == null || !['jpg', 'jpeg', 'png', 'pdf'].contains(ext)) {
          _showError('Formato no soportado. Solo JPG, PNG, PDF.');
          continue;
        }

        // Process file
        final bytes = file.bytes!;
        late Uint8List data;
        AttachmentType type;

        if (ext == 'pdf') {
          // Validate PDF size (fuente única: PdfValidationService, REQ-027)
          try {
            PdfValidationService.validateSize(bytes.length);
          } on PdfSizeException catch (e) {
            _showError(e.message);
            continue;
          }
          data = bytes;
          type = AttachmentType.pdf;
        } else {
          // Compress image
          data = await ImageCompressionService.compress(bytes);
          type = AttachmentType.image;
        }

        // Add to list (bytes se suben a Storage al guardar la consulta)
        final attachment = AttachmentFile(
          bytes: data,
          filename: file.name,
          type: type,
          sizeBytes: data.length,
          uploadedAt: DateTime.now(),
        );

        setState(() => _files.add(attachment));
      }

      widget.onFilesChanged(_files);
    } catch (e) {
      _showError('Error al procesar archivos: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Elimina un archivo de la lista
  void _removeFile(int index) {
    setState(() => _files.removeAt(index));
    widget.onFilesChanged(_files);
  }

  /// Muestra un mensaje de error
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final veteColors = Theme.of(context).extension<VeteColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selection button + counter
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Tooltip(
              message: widget.enabled
                  ? ''
                  : 'Campo bloqueado en consultas finalizadas',
              child: ElevatedButton.icon(
                onPressed:
                    _files.length < widget.maxFiles &&
                            !_isLoading &&
                            widget.enabled
                        ? _pickFiles
                        : null,
                icon: _isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.attach_file),
                label: Text('Adjuntar archivos'),
              ),
            ),
            Text(
              '${_files.length}/${widget.maxFiles} archivos',
              style: TextStyle(color: veteColors.textSecondary),
            ),
          ],
        ),

        SizedBox(height: VeteSpacing.md),

        // Preview grid
        if (_files.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: VeteSpacing.sm,
              mainAxisSpacing: VeteSpacing.sm,
              childAspectRatio: 1.0,
            ),
            itemCount: _files.length,
            itemBuilder: (context, index) {
              final file = _files[index];
              return FilePreviewCard(
                file: file,
                onRemove: () => _removeFile(index),
              );
            },
          ),
      ],
    );
  }
}

/// Card de previsualización de archivo individual.
///
/// Público y reutilizable: [ConsultaDetailPage] lo usa en modo solo-lectura
/// (sin [onRemove]) para no duplicar el blindaje ante Base64 corrupto.
class FilePreviewCard extends StatelessWidget {
  final AttachmentFile file;
  final VoidCallback? onRemove;

  const FilePreviewCard({
    super.key,
    required this.file,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final veteColors = Theme.of(context).extension<VeteColors>()!;

    final isCorrupt = file.type == AttachmentType.image &&
        file.bytes == null &&
        file.url.isEmpty;

    Widget imageErrorBuilder(context, error, stackTrace) => Center(
          key: const Key('corrupt_file_indicator'),
          child: Icon(Icons.broken_image, size: 32, color: veteColors.error),
        );

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: veteColors.divider),
            borderRadius: BorderRadius.circular(8),
          ),
          child: file.type == AttachmentType.image
              ? (isCorrupt
                  ? Center(
                      key: const Key('corrupt_file_indicator'),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image,
                              size: 32, color: veteColors.error),
                          const SizedBox(height: 4),
                          const Text(
                            'Archivo dañado',
                            style: TextStyle(fontSize: 10),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: file.bytes != null
                          ? Image.memory(
                              file.bytes!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: imageErrorBuilder,
                            )
                          : Image.network(
                              file.url,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: imageErrorBuilder,
                            ),
                    ))
              : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.picture_as_pdf,
                          size: 32, color: veteColors.error),
                      SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Text(
                          file.filename,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ),
        ),

        // Remove button (solo si onRemove fue provisto, ej: modo edición)
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: veteColors.error,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
