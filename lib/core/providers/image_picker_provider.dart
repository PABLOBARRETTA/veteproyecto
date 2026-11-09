import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/image_picker_service.dart';
import '../services/image_picker_service_impl.dart';

/// Provider for ImagePickerService dependency injection
///
/// Allows easy mocking in tests and consistent service access throughout the app.
final imagePickerServiceProvider = Provider<ImagePickerService>((ref) {
  return ImagePickerServiceImpl();
});
