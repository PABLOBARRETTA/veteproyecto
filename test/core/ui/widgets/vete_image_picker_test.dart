import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/core/providers/image_picker_provider.dart';
import 'package:veteproyecto/core/services/image_picker_service.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/widgets/vete_image_picker.dart';

// Mock ImagePickerService
class MockImagePickerService extends Mock implements ImagePickerService {}

void main() {
  group('VeteImagePicker Widget Tests', () {
    late MockImagePickerService mockService;

    setUp(() {
      mockService = MockImagePickerService();
    });

    testWidgets('Shows "Agregar foto" button when no image', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(onImageSelected: (_) {}),
            ),
          ),
        ),
      );

      expect(find.text('Agregar foto'), findsOneWidget);
      expect(find.byIcon(Icons.add_photo_alternate), findsOneWidget);
    });

    testWidgets('Shows preview when initialImage is provided', (tester) async {
      // 1x1 red pixel PNG encoded in base64
      const base64Image =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(
                onImageSelected: (_) {},
                initialImage: base64Image,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget); // X button to remove
    });

    testWidgets('Tapping button calls ImagePickerService', (tester) async {
      when(() => mockService.pickAndCompressImage())
          .thenAnswer((_) async => null);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(onImageSelected: (_) {}),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Agregar foto'));
      await tester.pump();

      verify(() => mockService.pickAndCompressImage()).called(1);
    });

    testWidgets('Valid image selected shows preview and calls callback',
        (tester) async {
      const base64Image =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      String? capturedImage;

      when(() => mockService.pickAndCompressImage())
          .thenAnswer((_) async => base64Image);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(
                onImageSelected: (image) => capturedImage = image,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Agregar foto'));
      await tester.pump(); // Start async operation
      await tester.pump(); // Complete async operation

      expect(find.byType(Image), findsOneWidget);
      expect(capturedImage, equals(base64Image));
    });

    testWidgets('User cancels picker - no changes', (tester) async {
      String? capturedImage = 'initial';

      when(() => mockService.pickAndCompressImage())
          .thenAnswer((_) async => null); // User cancelled

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(
                onImageSelected: (image) => capturedImage = image,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Agregar foto'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Agregar foto'), findsOneWidget); // Button still visible
      expect(capturedImage, equals('initial')); // Callback not called
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('Tapping X button removes image and calls callback with null',
        (tester) async {
      const base64Image =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      String? capturedImage;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(
                onImageSelected: (image) => capturedImage = image,
                initialImage: base64Image,
              ),
            ),
          ),
        ),
      );

      // Verify preview is shown
      expect(find.byType(Image), findsOneWidget);

      // Tap X button
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();

      // Verify image removed and callback called with null
      expect(find.byType(Image), findsNothing);
      expect(find.text('Agregar foto'), findsOneWidget);
      expect(capturedImage, isNull);
    });

    testWidgets('Service error shows SnackBar with error message',
        (tester) async {
      when(() => mockService.pickAndCompressImage())
          .thenThrow(Exception('Image processing failed'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(onImageSelected: (_) {}),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Agregar foto'));
      await tester.pump(); // Start async operation
      await tester.pump(); // Complete async operation

      // Find SnackBar with error message
      expect(find.text('Error al procesar la imagen'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('Preview image size is 150x150px', (tester) async {
      const base64Image =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(
                onImageSelected: (_) {},
                initialImage: base64Image,
              ),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.ancestor(
          of: find.byType(Image),
          matching: find.byType(Container),
        ).first,
      );

      expect(container.constraints?.maxWidth, equals(150));
      expect(container.constraints?.maxHeight, equals(150));
    });

    testWidgets('Button uses VeteColors.accent', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(onImageSelected: (_) {}),
            ),
          ),
        ),
      );

      final button = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );

      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byType(OutlinedButton),
          matching: find.byIcon(Icons.add_photo_alternate),
        ),
      );

      final colors = VeteColors.dark();
      expect(icon.color, equals(colors.accent));
    });

    testWidgets('Loading state shows CircularProgressIndicator',
        (tester) async {
      const base64Image =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      // Create a delayed future that we can control
      var completer = false;
      when(() => mockService.pickAndCompressImage()).thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 100));
        return base64Image;
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imagePickerServiceProvider.overrideWithValue(mockService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VeteImagePicker(onImageSelected: (_) {}),
            ),
          ),
        ),
      );

      // Tap button to start loading
      await tester.tap(find.text('Agregar foto'));
      await tester.pump(); // Start async operation

      // Verify loading indicator is shown
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Agregar foto'), findsNothing);

      // Complete the async operation
      await tester.pumpAndSettle();
    });
  });
}
