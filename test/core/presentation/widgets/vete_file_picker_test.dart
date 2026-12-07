import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

/// Valid 1x1 PNG so Image.memory decodes without throwing in tests.
const _validImageBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

final _validPngBytes = base64Decode(_validImageBase64);

void main() {
  Widget buildWidget({
    int maxFiles = 5,
    List<AttachmentFile> initialFiles = const [],
    required ValueChanged<List<AttachmentFile>> onFilesChanged,
  }) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: VeteFilePicker(
          maxFiles: maxFiles,
          initialFiles: initialFiles,
          onFilesChanged: onFilesChanged,
        ),
      ),
    );
  }
  
  group('VeteFilePicker Widget', () {
    testWidgets('should show empty state with 0 files', (tester) async {
      // Arrange
      await tester.pumpWidget(buildWidget(onFilesChanged: (_) {}));
      
      // Assert
      expect(find.text('0/5 archivos'), findsOneWidget);
      expect(find.text('Adjuntar archivos'), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
    });
    
    testWidgets('should show counter with initial files', (tester) async {
      // Arrange
      final files = [
        AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      expect(find.text('1/5 archivos'), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);
    });
    
    testWidgets('should disable button when maxFiles reached', (tester) async {
      // Arrange
      final files = List.generate(
        5,
        (i) => AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test$i.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      );
      
      await tester.pumpWidget(buildWidget(
        maxFiles: 5,
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      expect(find.text('5/5 archivos'), findsOneWidget);
      final button = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(button.onPressed, isNull); // Disabled
    });
    
    testWidgets('should show grid with 3 columns', (tester) async {
      // Arrange
      final files = List.generate(
        3,
        (i) => AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test$i.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      );
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      final gridView = tester.widget<GridView>(find.byType(GridView));
      final delegate = gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 3);
    });
    
    testWidgets('should show PDF icon for PDF files', (tester) async {
      // Arrange
      final files = [
        AttachmentFile(
          url: 'https://example.com/test.pdf',
          filename: 'test.pdf',
          type: AttachmentType.pdf,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);
      expect(find.text('test.pdf'), findsOneWidget);
    });
    
    testWidgets('should show remove button on each card', (tester) async {
      // Arrange
      final files = [
        AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      expect(find.byIcon(Icons.close), findsOneWidget);
    });
    
    testWidgets('should call onFilesChanged when file removed', (tester) async {
      // Arrange
      final files = [
        AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      List<AttachmentFile>? changedFiles;
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (f) => changedFiles = f,
      ));
      
      // Act
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      
      // Assert
      expect(changedFiles, isNotNull);
      expect(changedFiles!.length, 0);
      expect(find.text('0/5 archivos'), findsOneWidget);
    });
    
    testWidgets('should show image preview for image files', (tester) async {
      // Arrange
      // Create a simple 1x1 PNG base64
      const simpleImage = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final files = [
        AttachmentFile(
          bytes: base64Decode(simpleImage),
          filename: 'test.png',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      expect(find.byType(Image), findsOneWidget);
    });
    
    testWidgets('should update counter when files are removed', (tester) async {
      // Arrange
      final files = List.generate(
        3,
        (i) => AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test$i.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      );
      
      await tester.pumpWidget(buildWidget(
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      expect(find.text('3/5 archivos'), findsOneWidget);
      
      // Act - Remove first file
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pump();
      
      // Assert
      expect(find.text('2/5 archivos'), findsOneWidget);
    });
    
    testWidgets('should enable button when files < maxFiles', (tester) async {
      // Arrange
      final files = [
        AttachmentFile(
          bytes: _validPngBytes,
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 1000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      await tester.pumpWidget(buildWidget(
        maxFiles: 5,
        initialFiles: files,
        onFilesChanged: (_) {},
      ));
      
      // Assert
      final button = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(button.onPressed, isNotNull); // Enabled
    });
  });
}
