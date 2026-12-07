import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/abrir_whatsapp_usecase.dart';

Alerta _alerta({String telefono = '+54 9 11 1234-5678'}) {
  return Alerta(
    clave: 'turno:t1:2026-06-01T10:00:00.000',
    tipo: TipoAlerta.turno,
    mascotaId: 'm1',
    mascotaNombre: 'Luna',
    propietarioId: 'p1',
    propietarioNombre: 'Ana',
    fechaEvento: DateTime(2026, 6, 1, 10),
    motivo: 'Control',
    telefonoRaw: telefono,
  );
}

void main() {
  group('AbrirWhatsAppUseCase — REQ-004 / REQ-005', () {
    test('construye wa.me con teléfono normalizado y mensaje prellenado', () async {
      Uri? lanzada;
      final useCase = AbrirWhatsAppUseCase(
        launcher: (uri) async {
          lanzada = uri;
          return true;
        },
      );

      final resultado = await useCase(_alerta());

      expect(resultado, isTrue);
      expect(lanzada, isNotNull);
      expect(lanzada!.host, 'wa.me');
      expect(lanzada!.path, '/5491112345678');
      expect(lanzada!.queryParameters['text'], contains('Luna'));
    });

    test('teléfono inválido no construye deep link ni lanza la app', () async {
      var lanzado = false;
      final useCase = AbrirWhatsAppUseCase(
        launcher: (uri) async {
          lanzado = true;
          return true;
        },
      );

      final uri = useCase.construirUri(_alerta(telefono: 'abc'));
      final resultado = await useCase(_alerta(telefono: 'abc'));

      expect(uri, isNull);
      expect(resultado, isFalse);
      expect(lanzado, isFalse);
    });

    test('si el lanzamiento externo falla devuelve false', () async {
      final useCase = AbrirWhatsAppUseCase(launcher: (uri) async => false);

      final resultado = await useCase(_alerta());

      expect(resultado, isFalse);
    });

    test('callGrupo construye un único deep link consolidado', () async {
      Uri? lanzada;
      final useCase = AbrirWhatsAppUseCase(
        launcher: (uri) async {
          lanzada = uri;
          return true;
        },
      );

      final resultado = await useCase.callGrupo([_alerta(), _alerta()]);

      expect(resultado, isTrue);
      expect(lanzada!.host, 'wa.me');
      expect(lanzada!.path, '/5491112345678');
      expect(lanzada!.queryParameters['text'], contains('te recordamos'));
    });
  });
}
