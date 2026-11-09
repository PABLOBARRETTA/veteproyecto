import 'dart:convert';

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
/// - Preview with 150x150px constraint
/// - Error handling with SnackBar
/// - Kanagawa design tokens compliance
///
/// **Usage:**
/// ```dart
/// VeteImagePicker(
///   onImageSelected: (base64Image) {
///     // Handle image selection
///   },
///   initialImage: existingBase64Image, // Optional
/// )
/// ```
class VeteImagePicker extends ConsumerStatefulWidget {
  /// Callback invoked when an image is selected or removed.
  ///
  /// - Non-null base64 string when image is selected
  /// - null when image is removed
  final void Function(String? base64Image) onImageSelected;

  /// Optional initial image to display in preview mode.
  ///
  /// Must be a valid base64-encoded image string.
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
  String? _imageBase64;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _imageBase64 = widget.initialImage;
  }

  /// Picks an image using [ImagePickerService] and handles compression.
  ///
  /// Shows loading state during operation.
  /// On success: updates preview and calls [onImageSelected].
  /// On error: displays SnackBar with error message.
  /// On cancel: returns to idle state without changes.
  Future<void> _pickImage() async {
    setState(() => _isLoading = true);

    try {
      // Delegate compression to ImagePickerService
      final service = ref.read(imagePickerServiceProvider);
      final base64Image = await service.pickAndCompressImage();

      if (base64Image == null) {
        // User cancelled picker
        setState(() => _isLoading = false);
        return;
      }

      // Update state and notify parent
      setState(() {
        _imageBase64 = base64Image;
        _isLoading = false;
      });

      widget.onImageSelected(base64Image);
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Error al procesar la imagen');
    }
  }

  /// Removes the current image and notifies parent.
  void _removeImage() {
    setState(() => _imageBase64 = null);
    widget.onImageSelected(null);
  }

  /// Shows error feedback using SnackBar with Kanagawa error color.
  void _showError(String message) {
    if (!mounted) return;
    final colors = VeteColors.dark();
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

    if (_imageBase64 != null) {
      return _buildPreview();
    }

    return _buildButton();
  }

  /// Builds the "Agregar foto" button with Kanagawa accent color.
  Widget _buildButton() {
    final colors = VeteColors.dark();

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

  /// Builds the image preview with 150x150px constraint.
  ///
  /// Shows:
  /// - Rounded border with Kanagawa accent color
  /// - Remove button (X) in top-right corner
  /// - Base64-decoded image with cover fit
  Widget _buildPreview() {
    final colors = VeteColors.dark();
    final bytes = base64Decode(_imageBase64!);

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
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
            ),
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
