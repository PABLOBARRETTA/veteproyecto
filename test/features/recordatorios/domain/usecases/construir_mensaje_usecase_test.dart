import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/construir_mensaje_usecase.dart';

Alerta _alerta({
  required TipoAlerta tipo,
  required DateTime fechaEvento,
  String motivo = 'Control anual',
}) {
  return Alerta(
    clave: '${tipo.name}:m1:${fechaEvento.toIso8601String()}',
    tipo: tipo,
    mascotaId: 'm1',
    mascotaNombre: 'Luna',
    propietarioId: 'p1',
    propietarioNombre: 'Ana',
    fechaEvento: fechaEvento,
    motivo: motivo,
    telefonoRaw: '+54 9 11 1234-5678',
  );
}

void main() {
  const useCase = ConstruirMensajeUseCase();

  group('ConstruirMensajeUseCase — REQ-010', () {
    test('turno menciona mascota, fecha y motivo', () {
      final fecha = DateTime(2026, 6, 1, 10, 30);
      final mensaje = useCase(_alerta(tipo: TipoAlerta.turno, fechaEvento: fecha));

      expect(mensaje, contains('Ana'));
      expect(mensaje, contains('Luna'));
      expect(mensaje, contains(DateFormatters.formatDateTime(fecha)));
      expect(mensaje, contains('Control anual'));
    });

    test('vacunación menciona mascota y fecha de vencimiento', () {
      final fecha = DateTime(2026, 6, 15);
      final mensaje =
          useCase(_alerta(tipo: TipoAlerta.vacunacion, fechaEvento: fecha));

      expect(mensaje, contains('Luna'));
      expect(mensaje, contains('vacunación'));
      expect(mensaje, contains(DateFormatters.formatDate(fecha)));
    });

    test('desparasitación menciona mascota y fecha de refuerzo', () {
      final fecha = DateTime(2026, 6, 20);
      final mensaje = useCase(
        _alerta(tipo: TipoAlerta.desparasitacion, fechaEvento: fecha),
      );

      expect(mensaje, contains('Luna'));
      expect(mensaje, contains('desparasitación'));
      expect(mensaje, contains(DateFormatters.formatDate(fecha)));
    });

    test('grupal consolida varias alertas en un único mensaje', () {
      final mensaje = useCase.grupal([
        _alerta(
          tipo: TipoAlerta.turno,
          fechaEvento: DateTime(2026, 6, 1, 10, 30),
        ),
        _alerta(
          tipo: TipoAlerta.vacunacion,
          fechaEvento: DateTime(2026, 6, 1),
        ),
      ]);

      expect(mensaje, contains('te recordamos'));
      expect(mensaje, contains('Turno de Luna'));
      expect(mensaje, contains('Vacunación de Luna'));
      expect(RegExp('Hola').allMatches(mensaje), hasLength(1));
    });
  });
}
