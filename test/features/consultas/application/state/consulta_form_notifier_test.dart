import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/application/state/consulta_form_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

void main() {
  group('ConsultaFormNotifier', () {
    late ConsultaFormNotifier notifier;

    setUp(() {
      notifier = ConsultaFormNotifier(mascotaId: 'mascota-1');
    });

    test('should add adjunto and increment count', () {
      final adjunto = AttachmentFile(
        base64Data: 'base64data',
        filename: 'test.jpg',
        type: AttachmentType.image,
        sizeBytes: 1024,
        uploadedAt: DateTime(2024, 1, 1),
      );

      notifier.addAdjunto(adjunto);

      expect(notifier.state.adjuntos.length, 1);
      expect(notifier.state.adjuntos.first.filename, 'test.jpg');
    });

    test('should remove adjunto and decrement count', () {
      final adjunto = AttachmentFile(
        base64Data: 'base64data',
        filename: 'test.jpg',
        type: AttachmentType.image,
        sizeBytes: 1024,
        uploadedAt: DateTime(2024, 1, 1),
      );
      notifier.addAdjunto(adjunto);

      notifier.removeAdjunto(0);

      expect(notifier.state.adjuntos, isEmpty);
    });
  });
}
