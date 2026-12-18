import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/image_picker_provider.dart';
import '../../services/image_picker_service.dart';
import '../tokens/vete_colors.dart';
import '../tokens/vete_radii.dart';
import '../tokens/vete_spacing.dart';

/// Widget for picking and compressing images using the Vete design system.
///
/// Features:
/// - Image picking via [ImagePickerService] (delegates compression)
/// - Preview with 150x150px constraint (local bytes or stored URL)
/// - Error handling with SnackBar
/// - Kanagawa design tokens compliance
class VeteImagePicker extends ConsumerStatefulWidget {
  /// Callback invoked when an image is selected or removed.
  ///
  /// - Compressed bytes when a new image is selected
  /// - null when image is removed
  final void Function(Uint8List? bytes) onImageSelected;

  /// Optional public URL of an already stored image to display in preview.
  final String? initialImage;

  const VeteImagePicker({
    super.key,
    required this.onImageSelected,
    this.initialImage,
  });

  @override
  ConsumerState<VeteImagePicker> createState() => _VeteImagePickerState();
}

class _VeteImagePickerState extends ConsumerState<VeteImagePicker> {
  Uint8List? _newBytes;
  bool _removed = false;
  bool _isLoading = false;

  String? get _storedUrl => _removed ? null : widget.initialImage;

  Future<void> _pickImage() async {
    setState(() => _isLoading = true);

    try {
      final service = ref.read(imagePickerServiceProvider);
      final bytes = await service.pickAndCompressImage();

      if (bytes == null) {
        setState(() => _isLoading = false);
        return;
      }

      setState(() {
        _newBytes = bytes;
        _removed = false;
        _isLoading = false;
      });

      widget.onImageSelected(bytes);
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Error al procesar la imagen');
    }
  }

  void _removeImage() {
    setState(() {
      _newBytes = null;
      _removed = true;
    });
    widget.onImageSelected(null);
  }

  void _showError(String message) {
    if (!mounted) return;
    final colors = Theme.of(context).extension<VeteColors>()!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: colors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_newBytes != null || _storedUrl != null) {
      return _buildPreview();
    }

    return _buildButton();
  }

  Widget _buildButton() {
    final colors = Theme.of(context).extension<VeteColors>()!;

    return OutlinedButton.icon(
      onPressed: _pickImage,
      icon: Icon(
        Icons.add_photo_alternate,
        color: colors.accent,
      ),
      label: Text(
        'Agregar foto',
        style: TextStyle(color: colors.accent),
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: colors.accent),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VeteRadii.md),
        ),
        padding: EdgeInsets.all(VeteSpacing.lg),
      ),
    );
  }

  Widget _buildPreview() {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final image = _newBytes != null
        ? Image.memory(_newBytes!, fit: BoxFit.cover)
        : Image.network(
            _storedUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Center(
              child: Icon(Icons.broken_image, color: colors.error),
            ),
          );

    return Stack(
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(VeteRadii.md),
            border: Border.all(
              color: colors.accent,
              width: 2,
            ),
          ),
          constraints: const BoxConstraints(
            maxWidth: 150,
            maxHeight: 150,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(VeteRadii.md),
            child: image,
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            icon: Icon(
              Icons.close,
              color: colors.error,
            ),
            onPressed: _removeImage,
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
            ),
          ),
        ),
      ],
    );
  }
}
