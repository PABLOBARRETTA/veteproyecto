import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/application/state/consulta_form_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

void main() {
  group('ConsultaFormNotifier', () {
    late ConsultaFormNotifier notifier;

    setUp(() {
      notifier = ConsultaFormNotifier(mascotaId: 'mascota-1');
    });

    test('should add adjunto and increment count', () {
      final adjunto = AttachmentFile(
        url: 'https://example.com/adjunto.png',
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
        url: 'https://example.com/adjunto.png',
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

  group('ConsultaFormNotifier desparasitación (REQ-011)', () {
    late ConsultaFormNotifier notifier;
    final refuerzo = DateTime(2027, 2, 10);

    setUp(() {
      notifier = ConsultaFormNotifier(mascotaId: 'mascota-1');
    });

    test('should set and clear fechaVencimientoDesparasitacion', () {
      notifier.updateFechaVencimientoDesparasitacion(refuerzo);
      expect(notifier.state.fechaVencimientoDesparasitacion, refuerzo);

      notifier.updateFechaVencimientoDesparasitacion(null);
      expect(notifier.state.fechaVencimientoDesparasitacion, isNull);
    });

    test('should clear conditional fields when tipoEvento changes', () {
      notifier.updateFechaVencimientoDesparasitacion(refuerzo);
      notifier.updateProductoDesparasitante('Antipulgas');
      notifier.updateNombreVacuna('Rabia');
      notifier.updateLoteVacuna('L-2026-42');
      notifier.updateFechaVencimientoVacuna(DateTime(2027, 1, 1));
      notifier.updateProtocoloAnestesia('General');

      notifier.updateTipoEvento(TipoEvento.vacunacion);

      expect(notifier.state.tipoEvento, TipoEvento.vacunacion);
      expect(notifier.state.fechaVencimientoDesparasitacion, isNull);
      expect(notifier.state.productoDesparasitante, isNull);
      expect(notifier.state.nombreVacuna, isNull);
      expect(notifier.state.loteVacuna, isNull);
      expect(notifier.state.fechaVencimientoVacuna, isNull);
      expect(notifier.state.protocoloAnestesia, isNull);
    });

    test('should set and clear nombreVacuna', () {
      notifier.updateNombreVacuna('Rabia');
      expect(notifier.state.nombreVacuna, 'Rabia');

      notifier.updateNombreVacuna(null);
      expect(notifier.state.nombreVacuna, isNull);
    });

    test('should block updates when consulta is finalizada', () {
      notifier.updateEstado(ConsultaEstado.finalizada);

      notifier.updateFechaVencimientoDesparasitacion(refuerzo);

      expect(notifier.state.fechaVencimientoDesparasitacion, isNull);
    });
  });
}
